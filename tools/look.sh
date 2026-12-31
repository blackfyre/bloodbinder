#!/bin/sh
# Builds the example site of tools/look and the documentation with the built-in templates and style, and opens each page in a browser, with an
# accessibility checker. Run it as tools/look.sh, outside ./dev: the browser has a container of its own, without a network. With --pictures FOLDER it also writes pictures there.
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
  if [ -L "$root/tools" ] || [ -L "$root/tools/look" ] || [ -L "$root/docs" ] || [ -n "$(find "$root/tools/look" "$root/docs/site" -type l)" ]; then
    echo "error: tools/look and docs/site: expected folders and files, without links" >&2; exit 1
  fi
}
plain
rm -rf "$out"
mkdir -p "$out/example" "$out/other" "$out/docs"
# Copies, because a build keeps its list of files in the source folder.
cp -r "$root/tools/look/example/." "$out/example"
# The same pages with other settings: another language, words of its own, a theme of its own, and no path in the addresses.
cp -r "$root/tools/look/example/." "$out/other"
cp "$root/tools/look/other.toml" "$out/other/bloodbinder.toml"
cp "$root/tools/look/other-colours.txt" "$out/other/colours.txt"
# It also has the colours for the page that the documentation shows as an example.
perl "$here/tools/docs/page.pl" "$root/docs/site/look.md" "$out/page" '^Colours'
mkdir -p "$out/other/templates"
cp "$out/page/files/templates/head.html" "$out/other/templates"
cp "$out/page/files/own.css" "$out/other"
cp -r "$root/docs/site/." "$out/docs"
"$here/dev" sh -c 'out=tools/look/out && { blood build -o $out/bloodbinder > $out/build.log 2>&1 || { cat $out/build.log; exit 1; }; } &&
  $out/bloodbinder build $out/example --out $out/site --strict && $out/bloodbinder build $out/other --out $out/other-site --strict &&
  $out/bloodbinder build $out/docs --out $out/docs-site --strict'
plain
[ "${1:-}" != --site ] || exit 0

# look SITE BASE_PATH LONG: LONG is the page with wide code and tables, or -
look() {
  site=$1 base=$2 long=$3
  set -- "$image" node /look/check.js /site "$base" "$long" ${pictures:+/pictures}
  podman run --rm --name "bloodbinder-look-$$-$(basename "$site")" --init --network none --memory 3g --cpus 4 --userns keep-id --security-opt label=disable \
    -e HOME=/tmp -v "$container/check.js:/look/check.js:ro" -v "$site:/site:ro" ${pictures:+-v "$pictures:/pictures"} "$@"
}
pictures=''
if [ "${1:-}" = --pictures ]; then mkdir -p "$2"; pictures=$(CDPATH='' cd -- "$2" && pwd); fi
shots=$pictures
failed=0
look "$out/site" /docs/ guide/elements/ || failed=1
pictures=''
look "$out/other-site" / guide/elements/ || failed=1
if [ -n "$shots" ]; then mkdir -p "$shots/docs"; pictures="$shots/docs"; fi
look "$out/docs-site" /bloodbinder/ - || failed=1
exit "$failed"
