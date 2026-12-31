#!/bin/sh
# Builds the example site of tools/look with the built-in templates and style, and opens each page in a browser, with an accessibility checker. Run it as
# tools/look.sh, outside ./dev: the browser has a container of its own, without a network. With --pictures FOLDER it also writes pictures there.
# With --site it only builds the sites. --image builds the browser's container and prints its name.
set -eu
here=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
# BLOODBINDER_ROOT checks another copy of the project, as in tools/check.sh.
root=${BLOODBINDER_ROOT:-$here}
export BLOODBINDER_ROOT="$root"
container="$here/tools/look/browser"
image="localhost/bloodbinder-look:$(sha256sum "$container/Containerfile" | cut -c1-12)"
if [ "${1:-}" != --site ]; then
  podman image exists "$image" || podman build --memory 4g -t "$image" "$container" >&2
  [ "${1:-}" != --image ] || { echo "$image"; exit 0; }
fi

out="$root/tools/look/out"
# A Blood release that is tried can change the copy. Nothing is deleted, copied or shown to the browser through a link that a container left: it could
# lead to any file of the user.
plain() {
  if [ -L "$root/tools" ] || [ -L "$root/tools/look" ] || [ -n "$(find "$root/tools/look" -type l)" ]; then
    echo "error: tools/look: expected folders and files, without links" >&2; exit 1
  fi
}
plain
rm -rf "$out"
mkdir -p "$out/example" "$out/other"
# Copies, because a build keeps its list of files in the source folder.
cp -r "$root/tools/look/example/." "$out/example"
# The same pages with other settings: another language, words of its own, a theme of its own, and no path in the addresses.
cp -r "$root/tools/look/example/." "$out/other"
cp "$root/tools/look/other.toml" "$out/other/bloodbinder.toml"
cp "$root/tools/look/other-colours.txt" "$out/other/colours.txt"
"$here/dev" sh -c 'out=tools/look/out && { blood build -o $out/bloodbinder > $out/build.log 2>&1 || { cat $out/build.log; exit 1; }; } &&
  $out/bloodbinder build $out/example --out $out/site --strict && $out/bloodbinder build $out/other --out $out/other-site --strict'
plain
[ "${1:-}" != --site ] || exit 0

# look SITE BASE_PATH
look() {
  site=$1 base=$2
  set -- "$image" node /look/check.js /site "$base" ${pictures:+/pictures}
  podman run --rm --name "bloodbinder-look-$$-$(basename "$site")" --init --network none --memory 3g --cpus 4 --userns keep-id --security-opt label=disable \
    -e HOME=/tmp -v "$container/check.js:/look/check.js:ro" -v "$site:/site:ro" ${pictures:+-v "$pictures:/pictures"} "$@"
}
pictures=''
if [ "${1:-}" = --pictures ]; then mkdir -p "$2"; pictures=$(CDPATH='' cd -- "$2" && pwd); fi
failed=0
look "$out/site" /docs/ || failed=1
pictures=''
look "$out/other-site" / || failed=1
exit "$failed"
