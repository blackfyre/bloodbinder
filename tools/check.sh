#!/bin/sh
# Runs the project's checks: tools/check.sh for all, tools/check.sh PART... for some, --list for their names.
# Needs Podman (through ./dev), Perl, and OpenSpec for the part "openspec". BLOODBINDER_ROOT checks another copy of the
# project with the scripts of this one. Do not run it twice at the same time in one checkout: both use the same compiler state and the same `out` folders.
# shellcheck disable=SC2329 # the parts are called by name
set -eu
here=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
root=${BLOODBINDER_ROOT:-$here}
export BLOODBINDER_ROOT="$root"
parts='pins workflow imports grammars check test addresses lint licences built_in chroma commonmark random example command look release docs extensions openspec schemas spikes'

# The Blood version has to be the same in the workspace, the container and the trials that the checks build.
part_pins() {
  container=$(sed -n 's/^ARG BLOOD_VERSION=//p' "$root/container/Containerfile")
  [ -n "$container" ] || { echo "error: container/Containerfile: expected a line ARG BLOOD_VERSION=X.Y.Z"; return 1; }
  bad=0
  for file in workspace.blood $(cd "$root" && ls spikes/*/package.blood); do
    pin=$(sed -n 's/^ *toolchain: *"\([^"]*\)".*/\1/p' "$root/$file")
    [ "$pin" = "$container" ] && continue
    echo "error: $file pins Blood '$pin', but container/Containerfile pins '$container'"
    bad=1
  done
  return "$bad"
}

part_workflow() { perl "$here/tools/check-workflow.pl" "$root/.github/workflows/check.yml" "$("$here/tools/check.sh" --list)" "$("$here/tools/test-tools.sh" --list)"; }
part_imports() { perl "$here/tools/check-imports.pl" "$root"; }
part_grammars() { perl "$here/tools/check-grammars.pl" "$root/packages/grammars"; }
part_built_in() { perl "$here/tools/built-in.pl" --check "$root"; }
part_check() { "$here/dev" blood check; }
part_test() { "$here/dev" blood test; }
# The same tests, and an error for each access to memory that is not theirs.
part_addresses() { "$here/dev" blood test --asan; }
part_lint() { "$here/dev" blood lint; }
# The licences that the program prints have to be those of what the container puts into it.
part_licences() { "$here/dev" sh tools/licences.sh --check; }
part_chroma() { "$here/dev" sh tools/chroma.sh --check; }
part_commonmark() { "$here/dev" sh tools/commonmark.sh --check; }
part_random() { "$here/dev" sh tools/chroma.sh --random; }
part_command() { "$here/dev" sh tools/command.sh; }
part_example() { "$here/dev" sh tools/example.sh; }
part_look() { "$here/tools/look.sh"; }
# What it leaves in out/release is what it checked.
part_release() {
  "$here/tools/release.sh" && "$here/tools/check-release.sh" &&
    "$here/tools/check-blog-compatibility.sh" "$root/out/release/bloodbinder-linux-x86_64"
}
# It takes the program that the part "release" made. Alone, it makes that program first.
part_docs() { case "$chosen" in *" release "*) ;; *) "$here/tools/release.sh" ;; esac && "$here/tools/docs.sh"; }
# It takes the same program.
part_extensions() { case "$chosen" in *" release "*|*" docs "*) ;; *) "$here/tools/release.sh" ;; esac && "$here/tools/check-extensions.sh"; }
# The messages of extensions against those of the last release, which it finds by its tag.
part_schemas() { perl "$here/tools/check-schemas.pl" "$root"; }
part_openspec() { (cd "$root" && OPENSPEC_TELEMETRY=0 openspec validate --all --strict); }
part_spikes() { "$here/dev" sh spikes/run.sh; }

[ "${1:-}" != --list ] || { echo "$parts"; exit 0; }
# shellcheck disable=SC2086 # one word per part
[ $# -gt 0 ] || set -- $parts
for part; do
  case " $parts " in *" $part "*) ;; *) echo "unknown part '$part'; the parts are: $parts" >&2; exit 2 ;; esac
done
chosen=" $* "
mkdir -p "${XDG_CACHE_HOME:-$HOME/.cache}/bloodbinder"
logs=$(mktemp -d "${XDG_CACHE_HOME:-$HOME/.cache}/bloodbinder/check.XXXXXX")
trap 'rm -rf "$logs"' EXIT

# A lane runs its parts one after the other. Lanes run at the same time; those that share a compiler store are in one lane.
lane() {
  for name; do
    case "$chosen" in *" $name "*) ;; *) continue ;; esac
    begin=$(date +%s)
    if "part_$name" > "$logs/$name" 2>&1; then echo ok > "$logs/$name.result"; fi
    echo "$(($(date +%s) - begin)) s" > "$logs/$name.time"
  done
}
# The image is built once, before the lanes ask for it together. If that fails, the parts that need it fail and say why.
case "$chosen" in *" check "*|*" test "*|*" addresses "*|*" lint "*|*" licences "*|*" chroma "*|*" commonmark "*|*" random "*|*" example "*|*" command "*|*" look "*|*" release "*|*" docs "*|*" extensions "*|*" spikes "*) "$here/dev" true || : ;; esac
lane pins workflow imports grammars built_in schemas &
lane check test addresses lint licences chroma commonmark random example command look release docs extensions &
lane openspec &
lane spikes &
wait

failed=0
for part; do
  echo "== $part, $(cat "$logs/$part.time")"
  cat "$logs/$part"
  # Only a part that reported success counts; one that never ran does not.
  if [ -f "$logs/$part.result" ]; then echo "ok    $part"; else echo "FAIL  $part"; failed=1; fi
done
exit $failed
