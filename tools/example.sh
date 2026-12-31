#!/bin/sh
# Builds the example of packages/highlight/README.md as a package of its own, outside this workspace, and compares what it prints with the
# README. Run it as: ./dev sh tools/example.sh
# The highlighter comes through Git: from a commit made for the test out of the files as they are now. With --as-written it comes from the address
# and the commit that the README names, which needs the network. With --show it prints the output and does not compare it.
set -eu
here=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
readme="$here/packages/highlight/README.md"
mkdir -p "${XDG_CACHE_HOME:?run this through ./dev}"
work=$(mktemp -d "$XDG_CACHE_HOME/example.XXXXXX")
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/app/src"
# A block that starts with ```LANGUAGE file=NAME is that file.
awk -v folder="$work/app/" '
  /^```/ { if (name) { close(name); name = "" } else if (match($0, / file=[a-z\/.]+$/)) { name = folder substr($0, RSTART + 6); printf "" > name }; next }
  name { print > name }' "$readme"
for file in package.blood src/main.blood page.html tokens.txt; do
  [ -f "$work/app/$file" ] || { echo "error: ${readme#"$here"/}: expected a block that starts with \`\`\`LANGUAGE file=$file"; exit 1; }
done
# The compiler keeps every repository that it fetches. This one is thrown away, so its store is too.
export XDG_CACHE_HOME="$work/cache"
cd "$work/app"
if [ "${1:-}" != --as-written ]; then
  repo="$work/repo"
  mkdir -p "$repo/packages" "$repo/tools"
  (cd "$here" && cp -r workspace.blood package.blood package.lock src "$repo" && cp -r packages/highlight "$repo/packages" && cp -r tools/chroma "$repo/tools")
  git init -q "$repo"
  git -C "$repo" add packages/highlight/package.blood packages/highlight/src workspace.blood package.blood package.lock src tools/chroma/package.blood tools/chroma/src
  git -C "$repo" -c user.name=example -c user.email=example@localhost commit -qm example
  rev=$(git -C "$repo" rev-parse HEAD)
  sed -i "s|url: \"[^\"]*\"|url: \"file://$repo\"|; s|rev: \"[^\"]*\"|rev: \"$rev\"|" package.blood
fi
if ! { blood pkg lock && blood build -o example; } > build.log 2>&1; then
  cat build.log
  echo "error: ${readme#"$here"/}: expected that its example builds"
  exit 1
fi
code=0
./example > printed.html 2> printed.txt || code=$?
if [ "${1:-}" = --show ]; then cat printed.html printed.txt; exit "$code"; fi
if [ "$code" != 0 ] || ! diff -u page.html printed.html || ! diff -u tokens.txt printed.txt; then
  echo "error: ${readme#"$here"/}: expected that its example prints what it says (exit $code)"
  exit 1
fi
echo "the example of ${readme#"$here"/} builds as a package of its own and prints what the README says"
