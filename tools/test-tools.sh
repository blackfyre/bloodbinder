#!/bin/sh
# Shows that the checks can fail: makes one deliberate mistake at a time in a copy of the project and expects the right part of
# tools/check.sh to refuse it with the right message. Then does the same for the scripts that follow Blood's releases.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
base="${XDG_CACHE_HOME:-$HOME/.cache}/bloodbinder"
mkdir -p "$base"
work=$(mktemp -d "$base/test.XXXXXX")
export BLOODBINDER_CACHE_VOLUME="bloodbinder-test-$$"
trap 'rm -rf "$work"; podman volume rm "$BLOODBINDER_CACHE_VOLUME" > /dev/null 2>&1 || :' EXIT
(cd "$root" && git ls-files -co --exclude-standard -z | tar --null -T - -cf "$work/files.tar")
"$root/dev" true

ok() { echo "ok    $1"; }
bad() { echo "FAIL  $1"; sed 's/^/      /' "$2"; echo "$1" >> "$work/failed"; }
fresh() { rm -rf "$1"; mkdir -p "$1"; tar -xf "$work/files.tar" -C "$1"; }

# mistake PART TEXT CHANGE: after the shell command CHANGE in a fresh copy, PART fails and its output has TEXT.
mistake() {
  copy="$work/$1"; log="$work/$1.log"; name="$1 notices: $3"
  fresh "$copy"
  (cd "$copy" && eval "$3")
  if BLOODBINDER_ROOT="$copy" "$root/tools/check.sh" "$1" > "$log" 2>&1; then bad "$name (passed)" "$log"
  elif grep -qF -- "$2" "$log"; then ok "$name"
  else bad "$name (without '$2')" "$log"; fi
}
# expect NAME CODE TEXT COMMAND...: COMMAND ends with CODE and its output has TEXT.
expect() {
  name=$1 want=$2 text=$3; shift 3
  log=$(mktemp "$work/expect.XXXXXX"); code=0
  "$@" > "$log" 2>&1 || code=$?
  if [ "$code" = "$want" ] && grep -qF -- "$text" "$log"; then ok "$name"; else bad "$name (exit $code)" "$log"; fi
}

{
  mistake pins 'workspace.blood pins' "sed -i 's/toolchain: \".*\"/toolchain: \"0.0.1\"/' workspace.blood"
  mistake pins 'container/Containerfile pins' "sed -i 's/^ARG BLOOD_VERSION=.*/ARG BLOOD_VERSION=0.0.1/' container/Containerfile"
  mistake pins 'spikes/theme/package.blood pins' "sed -i '/toolchain/d' spikes/theme/package.blood"
  mistake imports "package 'md' may not be used" "echo 'fn f() { md.parse() }' >> src/main.blood"
  mistake imports "package 'regex' may not be used" "echo 'fn f() { regex.compile() }' > src/content.blood"
  mistake imports "package 'http' is not on the list" "sed -i 's/deps: \[/&Dep { name: \"http\", source: .Blood }, /' package.blood"
  mistake imports 'could not read the name' "sed -i 's/deps: \[/&Dep { source: .Git { url: \"x\" }, name: \"http\" }, /' package.blood"
} > "$work/1.out" &
{
  mistake check 'type_mismatch' "echo 'pub const WRONG: str = 1' >> src/main.blood"
  mistake check 'type_mismatch' "echo 'pub const WRONG: str = 1' >> packages/highlight/src/highlight.blood"
  mistake test 'assert failed' "sed -i 's/== \"bloodbinder/== \"other/' src/main_tests.blood"
  mistake test 'assert failed' "sed -i 's/== \"/== \"9/' packages/highlight/src/highlight_tests.blood"
  mistake lint 'needless_clone' "printf 'fn f(a: str) -> str { let b = a.clone()\n b.clone() }\n' >> src/main.blood"
} > "$work/2.out" &
{
  mistake openspec 'FAIL  openspec' "sed -i 's/SHALL/will/g' openspec/changes/folder-to-site/specs/blood-tracking/spec.md"
} > "$work/3.out" &
{
  mistake spikes 'FAIL  theme does not build' "echo 'nonsense' >> spikes/theme/main.blood"
  mistake spikes 'FAIL  a table goes through its hook' "sed -i 's/scroll/other/' spikes/markdown/hooks/table.html"
} > "$work/4.out" &
{
  sum=$(printf '%064d' 0)
  passed="version=9.9.9\nstatus=passed\nsha256=$sum\nstep=\nerror=\n"
  failed="version=9.9.9\nstatus=failed\nsha256=$sum\nstep=lint\nerror=@all \`x\` \$(touch $work/ran) </a>\n"
  # shellcheck disable=SC2059,SC2329 # the text holds the line breaks
  issue() { printf "$1" | "$root/tools/blood-issue.sh"; }
  expect 'a passed trial is recorded with its checksum' 0 "\`$sum\`" issue "$passed"
  expect 'a failed trial names its step' 0 'Title: Blood 9.9.9: the trial failed at "lint"' issue "$failed"
  # shellcheck disable=SC2016 # the text must appear as it is
  expect "a release's text stays in a code block" 0 '    @all `x` $(touch' issue "$failed"
  if [ -e "$work/ran" ]; then bad "a release's text is not run" /dev/null; else ok "a release's text is not run"; fi
  expect 'a version that is none is refused' 2 'no valid version' issue "version=9.9.9;id\nstatus=passed\n"
  expect 'a step that is none is refused' 2 'no valid step' issue "version=9.9.9\nstatus=failed\nsha256=$sum\nstep=a b\n"
  expect 'a status that is none is refused' 2 'no valid status' issue "version=9.9.9\nstatus=\nsha256=$sum\n"
  expect 'the trial refuses a version that is none' 2 'expected a version' "$root/tools/try-blood.sh" '0.0.1;id'
  expect 'the trial refuses to go back' 2 'is older than' "$root/tools/try-blood.sh" 0.0.1
  fresh "$work/newest"
  sed -i 's/^ARG BLOOD_VERSION=.*/ARG BLOOD_VERSION=999.0.0/' "$work/newest/container/Containerfile"
  expect 'the trial ends early without a newer release' 0 'no Blood release is newer' "$work/newest/tools/try-blood.sh"
  sed -i 's/^ARG BLOOD_VERSION=.*/ARG BLOOD_VERSION=0.0.1/' "$work/newest/container/Containerfile"
  expect 'the trial finds a newer release' 0 '0.' "$work/newest/tools/try-blood.sh" --newest
} > "$work/5.out" &
wait
cat "$work"/[1-5].out
count=$(cat "$work"/[1-5].out | grep -c '^ok ')
if [ -f "$work/failed" ] || [ "$count" -ne 26 ]; then echo "$count of 26 are as expected"; exit 1; fi
