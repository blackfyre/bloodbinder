#!/bin/sh
# Copies the licences of what the build container puts into the program to the folder `licences`, from the files that Blood and Debian deliver:
#   ./dev sh tools/licences.sh           copies them; then run tools/built-in.pl and commit both
#   ./dev sh tools/licences.sh --check   copies nothing, and fails when a copy is out of date
# licences/list.tsv has the copy, the title that the command `licences` prints, and the delivered file.
set -eu
cd "$(dirname -- "$0")/.."
bad=0 count=0
tab=$(printf '\t')
{
  read -r _
  while IFS=$tab read -r file title delivered; do
    [ "$delivered" != - ] || continue
    count=$((count + 1))
    [ -n "$title" ] && [ -s "$delivered" ] || { echo "error: licences/list.tsv: $file: expected a title, and a text in the container's file $delivered"; bad=1; continue; }
    if [ "${1:-}" != --check ]; then cp -L "$delivered" "$file"; continue; fi
    cmp "$delivered" "$file" || { echo "error: $file: is not the file $delivered of the container as it is now; run ./dev sh tools/licences.sh and tools/built-in.pl, read the difference and commit both"; bad=1; }
  done
} < licences/list.tsv
# A licence that a later release of Blood adds.
for file in /opt/blood/*; do
  case $file in */README.md | */blood | */blood-dev) continue ;; esac
  [ ! -f "$file" ] || cut -f3 licences/list.tsv | grep -qxF "$file" || { echo "error: licences/list.tsv: the container has $file, which is not on the list; if it is a licence, add it"; bad=1; }
done
[ "$count" -gt 0 ] || { echo "error: licences/list.tsv: expected at least one delivered file"; bad=1; }
[ "$bad" -ne 0 ] || echo "$count licences of the build container"
exit "$bad"
