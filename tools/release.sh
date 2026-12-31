#!/bin/sh
# Makes the files of a release in out/release:
#   tools/release.sh           builds the program once, makes the list of its parts, the container image and the checksums from that file
#   tools/release.sh --again   changes none of these files: builds the program two more times without a cache and compares all three
# It publishes nothing. tools/check-release.sh then checks these files; docs/releases.md describes both.
# Needs Podman. BLOODBINDER_ROOT makes the files of another copy of the project.
set -eu
here=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
root=${BLOODBINDER_ROOT:-$here}
export BLOODBINDER_ROOT="$root"
name=bloodbinder-linux-x86_64
out="$root/out/release"

# Generic x86-64: Blood's default needs a processor with AVX2.
build() { "$here/dev" env BLOOD_CPU=generic blood build --release --target x86_64-unknown-linux-musl -o "$1"; }

case "${1:-}" in
  '') ;;
  --again)
    [ -f "$out/$name" ] || { echo "error: out/release/$name: expected the released program; run tools/release.sh first" >&2; exit 2; }
    export BLOODBINDER_CACHE_VOLUME="bloodbinder-again-$$"
    trap 'podman volume rm "$BLOODBINDER_CACHE_VOLUME" > /dev/null 2>&1 || :; [ -L "$root/out" ] || rm -rf "$root/out/again"' EXIT
    [ ! -L "$root/out" ] || { echo "error: out: expected a folder, not a link" >&2; exit 1; }
    mkdir -p "$root/out/again"
    for turn in 1 2; do
      build "out/again/$turn"
      podman volume rm "$BLOODBINDER_CACHE_VOLUME" > /dev/null
    done
    (cd "$root/out" && sha256sum "release/$name" again/1 again/2)
    if cmp "$root/out/again/1" "$root/out/again/2" && cmp "$out/$name" "$root/out/again/1"; then
      echo "the three programs are the same, byte for byte"
      exit 0
    fi
    echo "the programs differ"
    exit 1 ;;
  *) echo "usage: tools/release.sh [--again]" >&2; exit 2 ;;
esac

# Another checkout of the same commit makes the same image. Neither may remove it while the other needs it. With -o Podman does not get the open
# lock file, which SELinux would report.
if [ -z "${BLOODBINDER_RELEASE_LOCK:-}" ]; then
  mkdir -p "${XDG_CACHE_HOME:-$HOME/.cache}/bloodbinder"
  BLOODBINDER_RELEASE_LOCK=held exec flock -o "${XDG_CACHE_HOME:-$HOME/.cache}/bloodbinder/release.lock" "$here/tools/release.sh" "$@"
fi

version=$(sed -n 's/^ *version: *"\([^"]*\)".*/\1/p' "$root/package.blood")
[ -n "$version" ] || { echo "error: package.blood: expected a line version: \"X.Y.Z\"" >&2; exit 1; }
# Only for this checkout: a Blood release that is tried can change the copy, and Git runs programs that a changed .git names. A changed checkout is
# not the commit.
commit=unknown time=0
if [ "$root" = "$here" ] && [ -e "$root/.git" ]; then
  commit=$(git -C "$root" rev-parse HEAD)
  time=$(git -C "$root" log -1 --format=%ct)
  [ -z "$(git -C "$root" status --porcelain)" ] || commit="$commit with changes that are not committed"
fi

# For the same reason nothing is written through a link that a container left: it could lead to any file of the user.
plain() {
  if [ -L "$root/out" ] || [ -L "$out" ] || { [ -e "$out" ] && [ -n "$(find "$out" -mindepth 1 ! -type f)" ]; }; then
    echo "error: out/release: expected a folder with files, without links" >&2; exit 1
  fi
}
[ -L "$root/out" ] || rm -rf "$out"
plain
mkdir -p "$out"
build "out/release/$name"
plain
"$here/dev" perl tools/parts.pl "out/release/$name" "$commit" "$time" > "$out/$name.spdx.json"
plain

# The image takes the finished file. The time of the commit is the time of the image, so that it does not depend on when it is built. It gets its
# name only in the archive, because another checkout can make an image of the same name at the same time.
image=$(podman build --quiet --network none --timestamp "$time" --label "org.opencontainers.image.version=$version" --label "org.opencontainers.image.revision=$commit" \
  --label org.opencontainers.image.licenses=MIT --label org.opencontainers.image.source=https://github.com/blackfyre/bloodbinder \
  -f "$here/container/release/Containerfile" "$out")
podman push --quiet "$image" "docker-archive:$out/$name-image.tar:localhost/bloodbinder:$version"
# The same image can be here under a name already, loaded by the user. Then it stays.
[ "$(podman image inspect --format '{{len .RepoTags}}' "$image")" != 0 ] || podman image rm "$image" > /dev/null 2>&1 || :

(cd "$out" && sha256sum "$name" "$name-image.tar" "$name.spdx.json" > SHA256SUMS)
cat "$out/SHA256SUMS"
