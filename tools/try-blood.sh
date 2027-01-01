#!/bin/sh
# Tries a Blood release on a copy of the project: tools/try-blood.sh for the newest one, tools/try-blood.sh X.Y.Z for a
# given one. --newest only prints the newest release if it is newer than the pin. docs/blood-releases.md says what to do with the result.
# Exit code: 0 passed or nothing to try, 1 the release does not work for us, 2 the trial could not be made, 3 all checks passed, but the documentation
# site is not the same as with the pinned version.
# The checksum comes from the release itself: a trial shows that a release works, not where it comes from.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
releases=https://github.com/anomalyco/blood/releases
stop() { echo "try-blood: $*" >&2; exit 2; }
is_version() { case "$1" in *[!0-9.]*) return 1 ;; esac; printf '%s\n' "$1" | grep -qxE '[0-9]+\.[0-9]+\.[0-9]+'; }
newer() { [ "$1" != "$2" ] && [ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | tail -n 1)" = "$1" ]; }

pin=$(sed -n 's/^ARG BLOOD_VERSION=//p' "$root/container/Containerfile")
is_version "$pin" || stop "container/Containerfile: expected ARG BLOOD_VERSION=X.Y.Z"
case "${1:-}" in
  ''|--newest)
    # The address that "latest" leads to ends in the tag. Unlike the API, it has no limit on requests per hour.
    address=$(curl -fsS --proto '=https' --retry 3 -o /dev/null -w '%{redirect_url}' "$releases/latest") || stop "cannot reach $releases"
    version=${address##*/tag/v}
    is_version "$version" || stop "the newest release has no version number"
    if ! newer "$version" "$pin"; then
      echo "no Blood release is newer than the pinned $pin" >&2
      exit 0
    fi
    [ "${1:-}" != --newest ] || { echo "$version"; exit 0; } ;;
  *)
    version=$1
    is_version "$version" || stop "expected a version such as 0.0.29"
    ! newer "$pin" "$version" || stop "$version is older than the pinned $pin; Blood's migration only goes forward" ;;
esac

command -v openspec > /dev/null || stop "OpenSpec is not installed; the checks need it"
sha256='' count='' files=''
# One folder per version, replaced by the next trial of it. The copy has the working tree's files without ignored ones.
work="${XDG_CACHE_HOME:-$HOME/.cache}/bloodbinder/try-$version"
volume="bloodbinder-try-$version-$(printf %s "$work" | sha256sum | cut -c1-8)"
prepare() {
  rm -rf "$work" && mkdir -p "$work/a" "$work/b" &&
    (cd "$root" && git ls-files -co --exclude-standard -z > "$work/files") &&
    perl -0ne 'chomp; print "$_\0" if -e "$ENV{FROM}/$_" || -l "$ENV{FROM}/$_"' "$work/files" > "$work/present" &&
    tar -C "$root" --null -T "$work/present" -cf "$work/files.tar" &&
    tar -xf "$work/files.tar" -C "$work/a" && tar -xf "$work/files.tar" -C "$work/b" &&
    rm "$work/files" "$work/present" "$work/files.tar"
}
FROM="$root" prepare || stop "cannot copy the project to $work"

finish() { # STATUS STEP ERROR
  printf 'version=%s\nstatus=%s\nsha256=%s\nstep=%s\nerror=%s\ncount=%s\nfiles=%s\n' "$version" "$1" "$sha256" "$2" "$3" "$count" "$files" > "$work/result"
  echo "== result, also in $work/result"
  cat "$work/result"
}
# The first line that reads like an error, or else like a warning, or else the last line; as one short line of plain characters.
# Lines about what passed, and the summary line of tools/check.sh, are not errors.
first_error() { # PART LOG
  lines=$(LC_ALL=C tr -cd '\12\40-\176' < "$2" | grep -vE "^ok |^FAIL  $1\$|(failed|refused)=[0-9]|^ *\$" || :)
  for form in '^FAIL ' '(^|[^a-z-])(errors?|rejected|refused|fail|failed|failure|mismatch)([^a-z0-9-]|$)' '(^|[^a-z-])warning([^a-z0-9-]|$)' ''; do
    line=$(printf '%s\n' "$lines" | grep -iE "$form") || continue
    if [ -n "$form" ]; then line=$(printf '%s\n' "$line" | head -n 1); else line=$(printf '%s\n' "$line" | tail -n 1); fi
    break
  done
  printf '%s\n' "$line" | cut -c 1-300
}
fail() { finish failed "$1" "$2"; exit 1; } # STEP ERROR
step() { # NAME COMMAND...
  name=$1; shift
  echo "== $name"
  begin=$(date +%s)
  # ./dev ends a container after this time. The minute more is for a command outside that waits, for example for a pipe that the release left in the copy.
  if timeout "$((BLOODBINDER_TIMEOUT + 60))" "$@" > "$work/$name.log" 2>&1; then cat "$work/$name.log"; return; fi
  if [ $(($(date +%s) - begin)) -ge "$BLOODBINDER_TIMEOUT" ]; then
    printf '\nFAIL  ended after %s seconds without a result\n' "$BLOODBINDER_TIMEOUT" >> "$work/$name.log"
  fi
  cat "$work/$name.log"
  fail "$name" "$(first_error "$name" "$work/$name.log")"
}

echo "Blood $version, tried in $work"
# A release without the files that we need does not work for us. No answer, or no such release, says nothing.
archive="blood-$version-linux-x86_64.tar.gz"
answer=$(curl -sSL --proto '=https' --retry 3 -o "$work/sums" -w '%{http_code}' "$releases/download/v$version/SHA256SUMS.txt") || stop "cannot reach $releases"
case "$answer" in
  200) ;;
  404) curl -fsSL --proto '=https' --retry 3 -o /dev/null "$releases/tag/v$version" || stop "cannot find a release $version"
       fail release "Blood $version has no SHA256SUMS.txt" ;;
  *) stop "$releases answered $answer" ;;
esac
sha256=$(awk -v name="$archive" '$2 == name { print $1; exit }' "$work/sums")
if ! printf '%s\n' "$sha256" | grep -qxE '[0-9a-f]{64}'; then
  sha256=''
  fail release "Blood $version lists no checksum for $archive"
fi
if [ "$version" = "$pin" ] && ! grep -qx "ARG BLOOD_SHA256=$sha256" "$root/container/Containerfile"; then
  stop "the release lists another checksum for $archive than container/Containerfile pins"
fi
sed -i "s/^ARG BLOOD_VERSION=.*/ARG BLOOD_VERSION=$version/; s/^ARG BLOOD_SHA256=.*/ARG BLOOD_SHA256=$sha256/" "$work/b/container/Containerfile" ||
  stop "cannot write to $work"

# The site as the pinned version makes it, before anything of the release runs, and with a compiler cache that the release never sees. A fault here is ours.
made=yes
BLOODBINDER_ROOT="$work/a" BLOODBINDER_CACHE_VOLUME="$volume-pin" "$root/tools/site.sh" "$work/a/docs/site" > "$work/pinned-site.log" 2>&1 || made=no
podman volume rm "$volume-pin" > /dev/null 2>&1 || :
if [ "$made" = no ]; then
  tail -n 20 "$work/pinned-site.log"
  stop "the pinned Blood $pin does not build the documentation site"
fi

# The release can change the copy. So no script from the copy runs outside the container, and the image stays the one built first.
export BLOODBINDER_ROOT="$work/b" BLOODBINDER_CACHE_VOLUME="$volume" BLOODBINDER_TIMEOUT="${BLOODBINDER_TIMEOUT:-600}"
BLOODBINDER_IMAGE=$("$root/dev" --image)
export BLOODBINDER_IMAGE
keep_image=no
! podman image exists "$BLOODBINDER_IMAGE" || keep_image=yes
clean_up() {
  podman volume rm "$BLOODBINDER_CACHE_VOLUME" > /dev/null 2>&1 || :
  [ "$keep_image" = yes ] || podman image rm "$BLOODBINDER_IMAGE" > /dev/null 2>&1 || :
}
trap clean_up EXIT

# Debian's packages and the download do not depend on how the release behaves: a fault here says nothing about it.
podman build --target download "$work/b/container" > "$work/download.log" 2>&1 || { tail -n 20 "$work/download.log"; stop "cannot download the release or Debian's packages"; }
"$root/tools/look.sh" --image > "$work/browser.log" 2>&1 || { tail -n 20 "$work/browser.log"; stop "cannot download the browser for the checks"; }
"$root/tools/check-release.sh" --images > "$work/download.log" 2>&1 || { tail -n 20 "$work/download.log"; stop "cannot download the images in which the program is tried"; }
step container "$root/dev" blood --version
# shellcheck disable=SC2016 # the inner shell expands these
step rewrite "$root/dev" env BLOOD_TOOLCHAIN=local sh -c '
  for folder in . spikes/*/; do
    cd "/work/$folder" || exit 1
    echo "-- $folder"
    # The update needs the network, which can fail for a moment.
    if [ -f package.lock ]; then blood pkg update || { sleep 20; blood pkg update; } || { sleep 60; blood pkg update; } || exit 1; fi
    blood rewrite --to "$1" --apply --allow-dirty || exit 1
  done
  # The licences of the release are part of the program. A difference is in the patch.
  cd /work && sh tools/licences.sh && perl tools/built-in.pl' sh "$version"
pipes=$(find "$work/b" ! -type f ! -type d ! -type l | wc -l)
[ "$pipes" -eq 0 ] || fail rewrite "the copy holds $pipes things that are no file, folder or link"
(cd "$work" && diff -ruN --no-dereference -x .blood -x out a b > migration.patch) || [ $? -eq 1 ] || stop "cannot compare the copies"
for part in $("$root/tools/check.sh" --list); do
  # It compares files that no version of Blood changes with the tag of our last release, and the copy is no repository.
  if [ "$part" = schemas ]; then echo '== schemas: left out, because it does not depend on Blood'; continue; fi
  step "$part" "$root/tools/check.sh" "$part"
done
# Both programs get the same pages, those of the original.
step site "$root/tools/site.sh" "$work/a/docs/site"
code=0
"$root/tools/compare-sites.pl" "$work/a/out/site/site" "$work/b/out/site/site" > "$work/differences" 2> "$work/compare.log" || code=$?
case "$code" in
  0) finish passed '' '' ;;
  1) count=$(wc -l < "$work/differences") files=$(head -n 20 "$work/differences" | tr '\n' ' ')
     finish differs '' ''
     exit 3 ;;
  *) cat "$work/compare.log"; fail site "$(first_error site "$work/compare.log")" ;;
esac
