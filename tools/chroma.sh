#!/bin/sh
# Runs Chroma's test files through packages/highlight and prints a table of languages. Run it as: ./dev sh tools/chroma.sh
# With a language it prints the first difference of each of that language's files: ./dev sh tools/chroma.sh python
# With --check it compares the table with packages/grammars/chroma-3.1.1.tsv and the languages to ship with the README beside it, runs the
# shipped grammars alone with Chroma's test files and ours, and prints the languages that are left out.
# With --random it gives random text to every shipped language: ./dev sh tools/chroma.sh --random [SEED [ROUNDS]]. The seed is printed.
# Chroma is fetched once into the compiler cache. Its files are not part of this repository.
set -eu
version=3.1.1
sha256=fd2cf23c32adefd01f6c2308094d83f79130e47a6bfc5a5ab58246556a70877e
here=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
cache="${XDG_CACHE_HOME:?run this through ./dev}/chroma"
folder="$cache/chroma-$version"
# The folder gets its name only when it is complete, so that an interrupted run leaves nothing half done.
if [ ! -d "$folder" ]; then
  mkdir -p "$cache"
  part=$(mktemp -d "$cache/part.XXXXXX")
  trap 'rm -rf "$part"' EXIT
  curl -fsSL --proto '=https' --retry 3 -o "$part/chroma.tar.gz" "https://github.com/alecthomas/chroma/archive/refs/tags/v$version.tar.gz"
  echo "$sha256  $part/chroma.tar.gz" | sha256sum -c - >&2
  tar -xzf "$part/chroma.tar.gz" -C "$part" --no-same-owner
  mv "$part/chroma-$version" "$folder"
  rm -rf "$part"
fi
cd "$here/tools/chroma"
mkdir -p out
blood build -o out/chroma_table > out/build.log 2>&1 || { cat out/build.log >&2; exit 1; }
grammars="$here/packages/grammars"
if [ "${1:-}" = --random ]; then
  seed=${2:-$(od -An -N4 -tu4 /dev/urandom | tr -d ' ')}
  exec ./out/chroma_table "$folder" --random "$grammars" "$seed" "${3:-6000}"
fi
[ "${1:-}" = --check ] || exec ./out/chroma_table "$folder" "$@"

table="$grammars/chroma-$version.tsv"
./out/chroma_table "$folder" > out/table.tsv
if ! diff -u "$table" out/table.tsv; then
  echo "error: ${table#"$here"/}: expected the table above. If the change is right: ./dev sh tools/chroma.sh > ${table#"$here"/}, and correct the README beside it"
  exit 1
fi
names=$(awk -F '\t' '$2 == "same tokens" { printf "%s%s", sep, $1; sep = ", " }' "$table")
if ! grep -qxF -- "$names" "$here/packages/grammars/README.md"; then
  echo "error: packages/grammars/README.md: expected this line with the languages to ship: $names"
  exit 1
fi

for file in "$grammars"/chroma/*; do
  cmp "$file" "$folder/lexers/embedded/${file##*/}" || { echo "error: ${file#"$here"/}: expected the unchanged file of Chroma $version"; exit 1; }
done
missing=$(awk -F '\t' 'NR == FNR { listed[$2] = 1; next } $2 == "same tokens" && !($1 in listed) { print $1 }' "$grammars/origins.tsv" "$table")
[ -z "$missing" ] || { echo "error: packages/grammars/origins.tsv: expected these languages, which are to be shipped: $missing"; exit 1; }
./out/chroma_table "$folder" --shipped "$grammars"
awk -F '\t' 'NR == FNR { listed[tolower($2)] = 1; next } FNR > 1 && !(tolower($1) in listed) { print "left out: " $1 ": " $2 ($5 == "" ? "" : ", " $5) }' "$grammars/origins.tsv" "$table"
