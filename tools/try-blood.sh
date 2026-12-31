#!/bin/sh
# Tries a Blood release on a copy of the project: tools/try-blood.sh for the newest one, tools/try-blood.sh X.Y.Z for a
# given one. --newest only prints the newest release if it is newer than the pin. docs/blood-releases.md says what to do with the result.
# Exit code: 0 passed or nothing to try, 1 the release does not work for us, 2 the trial could not be made.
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
    is_version "$version" || stop "expected a version such as 0.0.28"
    ! newer "$pin" "$version" || stop "$version is older than the pinned $pin; Blood's migration only goes forward" ;;
esac

command -v openspec > /dev/null || stop "OpenSpec is not installed; the checks need it"
archive="blood-$version-linux-x86_64.tar.gz"
sums=$(curl -fsSL --proto '=https' --retry 3 "$releases/download/v$version/SHA256SUMS.txt") || stop "Blood $version has no list of checksums"
sha256=$(printf '%s\n' "$sums" | awk -v name="$archive" '$2 == name { print $1; exit }')
printf '%s\n' "$sha256" | grep -qxE '[0-9a-f]{64}' || stop "Blood $version lists no checksum for $archive"
if [ "$version" = "$pin" ] && ! grep -qx "ARG BLOOD_SHA256=$sha256" "$root/container/Containerfile"; then
  stop "the release lists another checksum for $archive than container/Containerfile pins"
fi

# One folder per version, replaced by the next trial of it. The copy has the working tree's files without ignored ones.
work="${XDG_CACHE_HOME:-$HOME/.cache}/bloodbinder/try-$version"
rm -rf "$work"
mkdir -p "$work/a" "$work/b"
(cd "$root" && git ls-files -co --exclude-standard -z | perl -0ne 'chomp; print "$_\0" if -e || -l' > "$work/files" &&
  tar --null -T "$work/files" -cf "$work/files.tar") || stop "cannot copy the project"
tar -xf "$work/files.tar" -C "$work/a"
tar -xf "$work/files.tar" -C "$work/b"
rm "$work/files" "$work/files.tar"
sed -i "s/^ARG BLOOD_VERSION=.*/ARG BLOOD_VERSION=$version/; s/^ARG BLOOD_SHA256=.*/ARG BLOOD_SHA256=$sha256/" "$work/b/container/Containerfile"

# The release can change the copy, so no script from the copy runs outside the container.
export BLOODBINDER_ROOT="$work/b" BLOODBINDER_CACHE_VOLUME="bloodbinder-try-$version"
image=$("$root/dev" --image)
keep_image=no
! podman image exists "$image" || keep_image=yes
clean_up() {
  podman volume rm "$BLOODBINDER_CACHE_VOLUME" > /dev/null 2>&1 || :
  [ "$keep_image" = yes ] || podman image rm "$image" > /dev/null 2>&1 || :
}
trap clean_up EXIT

finish() { # STATUS STEP ERROR
  printf 'version=%s\nstatus=%s\nsha256=%s\nstep=%s\nerror=%s\n' "$version" "$1" "$sha256" "$2" "$3" > "$work/result"
  echo "== result, also in $work/result"
  cat "$work/result"
}
# The first line that reads like an error, or else like a warning, or else the last line; as one short line of plain characters.
first_error() {
  lines=$(LC_ALL=C tr -cd '\12\40-\176' < "$1" | grep -vE '(failed|refused)=[0-9]' | grep -v '^ *$' || :)
  for words in 'errors?|rejected|refused|fail|failed|failure|mismatch' 'warning'; do
    line=$(printf '%s\n' "$lines" | grep -m 1 -iE "(^|[^a-z-])($words)([^a-z0-9-]|\$)") && break
    line=$(printf '%s\n' "$lines" | tail -n 1)
  done
  printf '%s\n' "$line" | cut -c 1-300
}
step() { # NAME COMMAND...
  name=$1; shift
  echo "== $name"
  if "$@" > "$work/$name.log" 2>&1; then cat "$work/$name.log"; return; fi
  cat "$work/$name.log"
  finish failed "$name" "$(first_error "$work/$name.log")"
  exit 1
}

echo "Blood $version, tried in $work"
# Debian's part of the image does not depend on the release: if it cannot be built, nothing was learnt about the release.
podman build --target system "$work/b/container" > "$work/base.log" 2>&1 || { tail -n 20 "$work/base.log"; stop "cannot build the base image"; }
step container "$root/dev" blood --version
# shellcheck disable=SC2016 # the inner shell expands these
step rewrite "$root/dev" env BLOOD_TOOLCHAIN=local sh -c '
  for folder in . spikes/*/; do
    cd "/work/$folder" || exit 1
    echo "-- $folder"
    if [ -f package.lock ]; then blood pkg update || exit 1; fi
    blood rewrite --to "$1" --apply --allow-dirty || exit 1
  done' sh "$version"
(cd "$work" && diff -ruN --no-dereference -x .blood -x out a b > migration.patch) || [ $? -eq 1 ] || stop "cannot compare the copies"
for part in $("$root/tools/check.sh" --list); do step "$part" "$root/tools/check.sh" "$part"; done
finish passed '' ''
