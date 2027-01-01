#!/bin/sh
# Compares builds without blog settings with the 0.3.0 release. Pass a built program, or add --capture before the released program to print its result.
set -eu
here=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
fixtures="$here/tools/blog-compatibility"
capture=false
if [ "${1:-}" = --capture ]; then capture=true; shift; fi
[ "$#" -eq 1 ] || { echo "usage: tools/check-blog-compatibility.sh [--capture] PROGRAM" >&2; exit 2; }
[ ! -L "$1" ] && [ -f "$1" ] || { echo "error: expected a program file, without links" >&2; exit 2; }
program=$(realpath -- "$1")
image=$("$here/dev" --image)
podman image exists "$image" || "$here/dev" true
base="${XDG_CACHE_HOME:-$HOME/.cache}/bloodbinder"
mkdir -p "$base"
work=$(mktemp -d "$base/blog-compatibility.XXXXXX")
trap 'rm -rf "$work"' EXIT
mkdir "$work/site"
cp "$program" "$work/bloodbinder"
# Use the release inputs so that later changes to the documentation and example can be tested independently.
git -C "$here" archive 23803e7a4c5f252360307ee09ae0eba27cd379fd docs/site tools/look/example > "$work/inputs.tar"
tar -xf "$work/inputs.tar" -C "$work/site"
cp -r "$fixtures/notes" "$work/site/"
cd "$work"
export LC_ALL=C

record() {
  name=$1 source=$2
  shift 2
  code=0
  podman run --rm --init --pull=never --network none --read-only --security-opt label=disable --userns keep-id --memory 3g --cpus 4 \
    -e LC_ALL=C -v "$work/bloodbinder:/bloodbinder:ro" -v "$work/site:/site" -w /site "$image" \
    /bloodbinder build "$source" --out "$name" --clock 2026-12-31T18:30:00Z "$@" > stdout 2> stderr || code=$?
  printf '%s\n' "[$name]" "exit $code" 'stdout:'
  OUT="/site/$name" perl -pe 's/\Q$ENV{OUT}\E/<output>/g' stdout
  printf '%s\n' 'stderr:'
  cat stderr
  printf '%s\n' 'files:'
  if [ -e "site/$name" ] || [ -L "site/$name" ]; then
    [ -z "$(find "site/$name" ! -type f ! -type d -print -quit)" ] || { echo "error: $name: expected files and folders" >&2; return 1; }
    (cd "site/$name" && find . -type f -print0 | sort -z | xargs -0 -r sha256sum)
  fi
}
{
  record notes-site notes
  record notes-strict notes --strict
  record example-site tools/look/example --strict
  record documentation-site docs/site --strict
} > result
if "$capture"; then
  cat result
else
  diff -u "$fixtures/0.3.0.txt" result
  echo "Notes, the example and documentation match the files and diagnostics of 0.3.0"
fi
