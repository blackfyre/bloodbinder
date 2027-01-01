#!/bin/sh
# Checks the local links of the example site and the documentation site in the browser container, without a network.
# It builds the sites with tools/look.sh --site first. Run it as tools/links.sh. BLOODBINDER_ROOT checks another copy of the project, as in tools/check.sh.
set -eu
here=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
root=${BLOODBINDER_ROOT:-$here}
export BLOODBINDER_ROOT="$root"
image=$("$here/tools/look.sh" --image)
"$here/tools/look.sh" --site

out="$root/tools/look/out"
# links SITE BASE_PATH: checks one finished site served below BASE_PATH.
links() {
  site=$1 base=$2
  podman run --rm --name "bloodbinder-links-$$-$(basename "$site")" --init --network none --memory 3g --cpus 4 --userns keep-id --security-opt label=disable \
    -e HOME=/tmp -v "$here/tools/links/check.js:/check.js:ro" -v "$site:/site:ro" "$image" node /check.js /site "$base"
}
failed=0
links "$out/site" /docs/ || failed=1
links "$out/docs-site" /bloodbinder/ || failed=1
exit "$failed"
