#!/bin/sh
# Runs the finished program on real folders, as a person does: ./dev sh tools/command.sh. The tests in src/build_tests.blood run the same commands in memory.
set -eu
cd "$(dirname -- "$0")/.."
out="$PWD/out/command"
[ ! -e "$out" ] || chmod -R u+w "$out"
rm -rf "$out" && mkdir -p "$out"
blood build -o "$out/bloodbinder" > "$out/build.log" 2>&1 || { cat "$out/build.log"; exit 1; }
failed=0
ok() { echo "ok    $1"; }
bad() { echo "FAIL  $1"; sed 's/^/      /' "$out/log"; failed=1; }
# expect NAME CODE TEXT ARGUMENT...: the exit code and a text that the program prints.
expect() {
  name=$1 code=$2 text=$3; shift 3
  got=0; "$out/bloodbinder" "$@" > "$out/log" 2>&1 || got=$?
  if [ "$got" -eq "$code" ] && grep -qF -- "$text" "$out/log"; then ok "$name"; else bad "$name: expected the exit code $code, got $got, and the text: $text"; fi
}

# A copy, because a build keeps its list of files in the source folder.
cp -r docs/site "$out/docs"
for turn in 1 2; do expect "docs/site, strict, build $turn" 0 ' written, 0 unchanged, 0 removed' build "$out/docs" --strict --out "$out/site$turn" --clock 2026-12-31T18:30:00Z; done
if diff -r "$out/site1" "$out/site2" > "$out/log" 2>&1 && [ -s "$out/site1/content/index.html" ]; then ok 'two builds give the same paths with the same bytes'; else bad 'expected the same files from two builds'; fi

mkdir -p "$out/two/guide"
printf '# Home\n\n[Start](guide/start.md)\n' > "$out/two/index.md"
printf '# Start\n' > "$out/two/guide/start.md"
cd "$out/two"
expect 'a folder with two pages, without its name' 0 "3 pages in $out/two/public: 5 files written" build
expect 'a second build has nothing to do' 0 '0 files written, 5 unchanged, 0 removed' build .
cp -r public ../before
# Each of these zones has another day at these times.
mkdir -p "$out/dates/templates"
printf '{%% for p in site.pages %%}{{ p.title }} {{ p.date | default("-") }} {{ p.updated | default("-") }}\n{%% endfor %%}' > "$out/dates/templates/home.html"
printf -- '---\ndate: 2026-12-31T23:30:00+02:00\n---\n' > "$out/dates/a.md"
printf -- '---\ndate: 2026-12-31T22:30:00Z\nupdated: 2027-01-01\n---\n' > "$out/dates/b.md"
printf -- '---\ndate: 2027-01-01\n---\n' > "$out/dates/c.md"
for zone in UTC-14 UTC+12; do TZ=$zone "$out/bloodbinder" build "$out/dates" --out "$out/$zone" > "$out/log" 2>&1 || :; done
if [ "$(TZ=UTC-14 date -d @0 +%d)" != "$(TZ=UTC+12 date -d @0 +%d)" ] && grep -q 2027-01-01 "$out/UTC-14/index.html" && diff -r "$out/UTC-14" "$out/UTC+12" > "$out/log" 2>&1; then ok 'two time zones give the same dates'; else bad 'expected the same dates in two time zones'; fi
# Real Git, in a repository of its own inside the checkout.
mkdir "$out/git"; cd "$out/git"; git init -q; mkdir notes; printf '# Home\n' > notes/index.md
# seen NAME: Git lists the page and nothing else.
seen() { git status --porcelain --untracked-files=all --ignored=no > "$out/log"; if [ "$(cat "$out/log")" = '?? notes/index.md' ]; then ok "$1"; else bad "$1: expected only notes/index.md from git status"; fi; }
"$out/bloodbinder" explain notes/index.md > /dev/null 2>&1 || :
printf '[x](nosuch.md)\n' > notes/bad.md; "$out/bloodbinder" build notes --out "$out/git-site" > /dev/null 2>&1 || :; rm notes/bad.md
ls -A notes > "$out/log"; if [ "$(cat "$out/log")" = index.md ]; then ok 'explain and a build with an error write nothing'; else bad 'expected nothing new in the source folder'; fi
expect 'a first build in a repository' 0 ' written' build notes --strict --out "$out/git-site"
seen 'git status lists nothing of .bloodbinder'
rm notes/.bloodbinder/.gitignore
if git status --porcelain --untracked-files=all | grep -q 'notes/.bloodbinder/output-'; then ok 'without the file, git status lists it'; else bad 'expected the lists in git status'; fi
chmod a-w notes/.bloodbinder
expect 'a folder that cannot be written to, and nothing to do' 0 ' 0 files written' build notes --strict --out "$out/git-site"
if [ -e notes/.bloodbinder/.gitignore ]; then bad 'expected that the folder cannot be written to'; fi
chmod u+w notes/.bloodbinder
git add notes
expect 'a build that has nothing else to do' 0 ' 0 files written' build notes --strict --out "$out/git-site"
git rm -r -q --cached notes/.bloodbinder; git rm -q --cached notes/index.md
seen 'a folder from an earlier version, also one that was committed'
cd "$out/two"
# Without a limit, thirty folders with two links each to the next are read a thousand million times.
for i in $(seq 0 30); do mkdir -p "$out/links/d$i"; echo x > "$out/links/d$i/t.txt"; done
for i in $(seq 0 29); do for name in x y; do ln -s "../d$((i + 1))" "$out/links/d$i/$name"; done; done
printf '# Home\n' > "$out/links/index.md"
expect 'links that double end with an error' 1 'd0/x: error: links in the source folder lead to more than 250000 files and folders' build "$out/links"
printf '[x](nosuch.md)\n' > guide/start.md
expect 'an error in a page' 1 'guide/start.md:1: error: ' build
printf '# Start\n\n```nosuch\nx\n```\n' > guide/start.md
expect 'a warning with --strict' 1 'nothing was written: 1 warning' build --strict
if diff -r public ../before > "$out/log" 2>&1; then ok 'a build that fails leaves the old output'; else bad 'expected the output of the last good build'; fi
expect 'a wrong command' 2 'there is no command biuld' biuld
expect 'explain' 0 'template: page.html' explain guide/start.md
expect 'licences' 0 'GCC Runtime Library Exception' licences
expect 'version' 0 'bloodbinder ' version
printf '# Start\n' > guide/start.md
# The reader is gone before the program writes.
for command in licences 'build --strict'; do
  code=$( { { sleep .3; got=0; "$out/bloodbinder" $command 2> "$out/log" || got=$?; echo "$got" >&3; } | true; } 3>&1)
  if [ "$code" = 0 ]; then ok "$command, and nobody reads the output"; else bad "$command: expected the exit code 0 when nobody reads the output, got $code"; fi
done

code=$( { { sleep .3; got=0; "$out/bloodbinder" explain nosuch.md 2>&1 > /dev/null || got=$?; echo "$got" >&3; } | true; } 3>&1)
if [ "$code" = 1 ]; then ok 'an error, and nobody reads the messages'; else bad "expected the exit code 1 when nobody reads the messages, got $code"; fi

# The rights of a folder do not stop root.
if [ "$(id -u)" -ne 0 ]; then
  printf '# Other\n' > guide/start.md
  chmod a-w public public/guide public/guide/start
  expect 'an output folder without the right to write' 1 'no folder can be made here: Permission denied' build
  chmod -R u+w public
  if diff -r public ../before > "$out/log" 2>&1; then ok 'it is unchanged'; else bad 'expected an unchanged output folder'; fi
  printf '# Start\n' > guide/start.md
  # A folder of the last build that cannot be removed is still ours later.
  mkdir -p more/deep && echo x > more/k.txt && echo x > more/deep/x.txt
  expect 'two more folders' 0 '2 files written' build --strict
  chmod a-w public/more && rm -r more/deep
  expect 'a folder that cannot be removed' 1 'the site was written, but with 1 warning' build --strict
  expect 'the next build tries again' 1 'public/more/deep: warning: this folder held pages that are gone' build --strict
  chmod u+w public/more
  expect 'and removes it as soon as it can' 0 ' unchanged, 0 removed' build --strict
  if [ ! -e public/more/deep ] && [ -e public/more/k.txt ]; then ok 'the folder is gone'; else bad 'expected public/more without the folder deep'; fi
fi
[ "$failed" -ne 0 ] || rm -rf "$out"
exit "$failed"
