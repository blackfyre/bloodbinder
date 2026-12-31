#!/bin/sh
# Builds the documentation site with the program of a copy of the project: BLOODBINDER_ROOT=COPY tools/site.sh PAGES, where PAGES is the folder with the
# site's files. The result is in COPY/out/site/site. tools/try-blood.sh does this for two versions of Blood and compares both with tools/compare-sites.pl.
set -eu
here=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
root=${BLOODBINDER_ROOT:-$here}
export BLOODBINDER_ROOT="$root"
[ $# -eq 1 ] || { echo "usage: tools/site.sh PAGES" >&2; exit 2; }
pages=$(CDPATH='' cd -- "$1" && pwd)
out="$root/out/site"
# A Blood release that is tried can change the copy. Nothing is deleted, written or read through a link that a container left: it could lead to any
# file of the user. Other things than files and folders could make a reader wait for ever.
plain() {
  if [ -L "$root/out" ] || [ -L "$out" ] || { [ -e "$out" ] && [ -n "$(find "$out" ! -type f ! -type d | head -n 1)" ]; }; then
    echo "error: out/site: expected folders and files, without links" >&2; exit 1
  fi
}
[ -L "$root/out" ] || rm -rf "$out"
plain
mkdir -p "$out"
cp -r "$pages" "$out/pages"
# The time is fixed, so that a later version whose pages depend on it still gives the same twice.
"$here/dev" sh -c 'out=out/site && { blood build -o $out/bloodbinder > $out/build.log 2>&1 || { cat $out/build.log; exit 1; }; } &&
  $out/bloodbinder build $out/pages --out $out/site --strict --clock 2026-12-31T18:30:00Z'
plain
[ -f "$out/site/index.html" ] || { echo "error: out/site/site/index.html: expected the home page of the documentation"; exit 1; }
