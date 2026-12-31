#!/bin/sh
# Renders the examples of the CommonMark specification and prints those whose HTML differs. Run it as: ./dev sh tools/commonmark.sh
# With a number it prints that example in full. With --check it compares the list with docs/commonmark.md.
# The examples are fetched once into the compiler cache. They are under CC BY-SA 4.0 and not part of this repository.
set -eu
version=0.31.2
sha256=d431b29d97b6f73e69d547109cf5081578fac931e72afe95639ebe766c1b2a20
here=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
cache="${XDG_CACHE_HOME:?run this through ./dev}/commonmark"
file="$cache/spec-$version.json"
# The file gets its name only when it is complete and right.
if [ ! -f "$file" ]; then
  mkdir -p "$cache"
  part=$(mktemp "$cache/part.XXXXXX")
  trap 'rm -f "$part"' EXIT
  curl -fsSL --proto '=https' --retry 3 -o "$part" "https://spec.commonmark.org/$version/spec.json"
  echo "$sha256  $part" | sha256sum -c - >&2
  mv "$part" "$file"
fi
cd "$here/tools/commonmark"
mkdir -p out
blood build -o out/commonmark_table > out/build.log 2>&1 || { cat out/build.log >&2; exit 1; }
[ "${1:-}" = --check ] || exec ./out/commonmark_table "$file" "$@"

list="$here/docs/commonmark.md"
./out/commonmark_table "$file" > out/table.tsv
tail -n 1 out/table.tsv
sed '$d' out/table.tsv > out/found.tsv
# The first two cells of each row that starts with a number. Each row also needs a reason that is explained below the table.
sed -n 's/^| \([0-9][0-9]*\) | \([^|]*\) | [^|][^|]* |$/\1\t\2/p' "$list" > out/listed.tsv
if ! diff -u out/listed.tsv out/found.tsv; then
  echo "error: docs/commonmark.md: expected exactly the examples that differ. Lines with + are not on the list, lines with - give the expected HTML"
  exit 1
fi
reasons=$(sed -n 's/^| [0-9][0-9]* | [^|]* |\([^|]*\)|$/\1/p' "$list" | sort -u)
if printf '%s\n' "$reasons" | grep -v '^ [a-z][a-z]*\(, [a-z][a-z]*\)* $'; then
  [ ! -s out/listed.tsv ] || { echo "error: docs/commonmark.md: expected one or more reasons in small letters, separated by commas"; exit 1; }
fi
for reason in $(printf '%s\n' "$reasons" | tr ', ' '\n\n' | sort -u); do
  grep -q -- "^- \*\*$reason:\*\*" "$list" || { echo "error: docs/commonmark.md: expected an explanation of the reason '$reason'"; exit 1; }
done
