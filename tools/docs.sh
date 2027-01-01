#!/bin/sh
# Builds the documentation in docs/site with the released program, and follows the quick start, publishing and extensions with the text of
# these pages: tools/docs.sh, after tools/release.sh. The commands run in containers without a network. The finished site stays in
# out/docs/bloodbinder, because its addresses begin with /bloodbinder/: python3 -m http.server --bind 127.0.0.1 --directory out/docs shows it.
# Needs Podman and Perl.
# shellcheck disable=SC2329 # some functions are called by name
set -eu
here=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
# BLOODBINDER_ROOT checks another copy of the project, as in tools/check.sh. Its text runs only inside the containers.
root=${BLOODBINDER_ROOT:-$here}
export BLOODBINDER_ROOT="$root"
name=bloodbinder-linux-x86_64

mkdir -p "${XDG_CACHE_HOME:-$HOME/.cache}/bloodbinder"
work=$(mktemp -d "${XDG_CACHE_HOME:-$HOME/.cache}/bloodbinder/docs.XXXXXX")
trap 'rm -rf "$work"' EXIT
mkdir "$work/release" "$work/bin" "$work/pages" "$work/site" "$work/ann" "$work/git"
# Nothing is read or written through a link that a container left in the copy, or that the program leaves in its output: it could lead to any file of the user.
links() { [ -L "$root/docs" ] || [ -n "$(find "$@" -type l)" ]; }
if links "$root/docs/site"; then echo "error: docs/site: expected folders and files, without links"; exit 1; fi
without_links() { ! links "$@" || { echo "expected folders and files, without links"; return 1; }; }
for file in "$name" SHA256SUMS; do
  if [ -L "$root/out" ] || [ -L "$root/out/release" ] || [ -L "$root/out/release/$file" ] || [ ! -f "$root/out/release/$file" ]; then
    echo "error: out/release/$file: expected a file and not a link; run tools/release.sh first"; exit 1
  fi
  cp "$root/out/release/$file" "$work/release"
done
cp "$work/release/$name" "$work/bin/bloodbinder"
cp "$here/tools/docs/curl" "$work/bin/curl"
cp -r "$root/docs/site" "$work/site/docs"
"$here/tools/check-release.sh" --images
debian=$(sed -n 's/^FROM \(docker.io[^ ]*debian:trixie-slim@[^ ]*\).*/\1/p' "$here/container/Containerfile")
alpine=$(sed -n 's/^alpine=//p' "$here/tools/check-release.sh")

failed=0
# check NAME COMMAND...
check() {
  what=$1; shift
  if "$@" > "$work/log" 2>&1; then echo "ok    $what"; else echo "FAIL  $what"; sed 's/^/      /' "$work/log"; failed=1; return 1; fi
}
# in_image IMAGE FOLDER COMMAND...: nothing can be written except FOLDER, which is the home folder, and /tmp.
in_image() {
  image=$1 home=$2; shift 2
  # Only an ordinary account can keep an agreement. The terminal answers the question from the example.
  set -- "$image" "$@"
  if [ "$home" = "$work/extensions" ]; then
    set -- --userns keep-id --timeout 120 -e XDG_CACHE_HOME= -e XDG_STATE_HOME= -v "$here/tools/extension-programs/terminal.pl:/terminal.pl:ro" "$@"
  fi
  podman run --rm --init --network none --read-only --tmpfs /tmp --security-opt label=disable --memory 3g --cpus 4 -e HOME=/home/ann -v "$home:/home/ann" -w /home/ann \
    -v "$work/release:/release:ro" -v "$work/bin:/usr/local/bin:ro" -v "$work/pages:/pages:ro" -v "$here/tools/docs:/docs:ro" "$@"
}
page() { perl "$here/tools/docs/page.pl" "$root/docs/site/$1" "$work/pages/$2" "$3"; }
# blocks FOLDER COUNT: so many blocks of commands are there, and none that is not run.
blocks() { [ "$(find "$work/pages/$1" -maxdepth 1 -name '*.sh' | wc -l)" -eq "$2" ] || { echo "expected $2 blocks of commands in these sections of the page"; return 1; }; }

if check 'the documentation, strict' in_image "$debian" "$work/site" bloodbinder build docs --out docs-site --strict; then
  if links "$work/site"; then echo 'error: the finished site: expected folders and files, without links'; exit 1; fi
  rm -rf "$root/out/docs"
  mkdir -p "$root/out/docs"
  cp -r "$work/site/docs-site" "$root/out/docs/bloodbinder"
fi

# The steps have numbers. What follows them on the page is not needed for a first site.
quick() {
  page quick-start.md quick '^[0-9]' &&
    blocks quick 4 && cp -r "$work/pages/quick/files/." "$work/ann" &&
    [ "$(cat "$work/pages/quick"/*.sh | grep -c .)" -eq 5 ] || { echo 'expected five commands in the steps'; return 1; }
  # The last command is the server, which does not end.
  in_image "$debian" "$work/ann" sh /docs/run.sh /pages/quick 1 2 3
}
if check 'the quick start up to the finished site, in a bare Debian 13' quick; then
  same() { in_image "$alpine" "$work/ann" bloodbinder build notes --out site-alpine && without_links "$work/ann/site" "$work/ann/site-alpine" &&
    diff -r "$work/ann/site" "$work/ann/site-alpine"; }
  check 'its site is the same from a bare Alpine' same || :
  browser=$("$here/tools/look.sh" --image)
  address=$(sed -n 's/^Open <\(http:[^>]*\)> in your browser.*/\1/p' "$root/docs/site/quick-start.md")
  opened() { in_image "$browser" "$work/ann" sh -c 'sh /pages/quick/4.sh > /tmp/server 2>&1 & node /docs/open.js "$1" || { cat /tmp/server; exit 1; }' sh "$address"; }
  check "its server, and the site in a browser at $address" opened || :
fi

publish() {
  page publish.md build '^(Build|Below|Look)' && page publish.md git '^Into a branch' && blocks build 3 && blocks git 4 || return 1
  tools=$("$here/dev" --image)
  in_image "$debian" "$work/ann" sh /docs/run.sh /pages/build 1 && without_links "$work/ann/site" &&
    grep -q '<link rel="canonical" href="https://example.org/">' "$work/ann/site/index.html" &&
    in_image "$debian" "$work/ann" sh /docs/run.sh /pages/build 2 3 && without_links "$work/ann/site" "$work/ann/preview" "$work/ann/notes" &&
    grep -q 'href="/docs/workshop/saw/"' "$work/ann/site/index.html" && grep -q 'href="/workshop/saw/"' "$work/ann/preview/index.html" || return 1
  # With the site of the quick start beside the source folder, as a reader has it.
  cp -r "$work/ann/notes" "$work/ann/site" "$work/git"
  # A repository on the same disk stands for the host. The second round has a changed page, and the third is on another computer.
  in_image "$tools" "$work/git" sh -euc '
    git config --global user.name ann; git config --global user.email ann@example.org; git config --global init.defaultBranch main
    git init -q --bare host.git; cd notes; git init -q; git remote add origin ../host.git
    echo notes.example.org > CNAME; git add .; [ -d .bloodbinder ]; [ -z "$(git ls-files .bloodbinder)" ]; git commit -qm "Write notes"; git push -q origin main
    sh /docs/run.sh /pages/git 1 2
    echo "# Other notes" > index.md
    sh /docs/run.sh /pages/git 2
    mkdir ../other; cd ../other; git clone -q ../host.git notes; cd notes
    echo "# Third notes" > index.md
    sh /docs/run.sh /pages/git 3 2
    cd ..; echo "# Fourth notes" > ../notes/index.md; cd ../notes
    sh /docs/run.sh /pages/git 4 2
    cd ../host.git; [ "$(git rev-list --count pages)" = 4 ]
    git show pages:CNAME | grep -x notes.example.org; git show pages:index.html | grep "<h1.*Fourth notes"'
}
check 'the commands to publish a site, also into a branch of Git' publish || :

extensions() {
  page functions.md words '^A filter' && blocks words 1 &&
    page functions.md chart '^A picture' && blocks chart 1 &&
    page elements.md elements '^A picture' && blocks elements 1 &&
    page elements.md tables '^A table' && blocks tables 1 &&
    page shortcodes.md shortcodes '^A note' && blocks shortcodes 1 &&
    page content-sources.md books '.' && blocks books 4 &&
    mkdir "$work/extensions" &&
    in_image "$("$here/dev" --image)" "$work/extensions" sh /docs/extensions.sh
}
check 'the examples of functions, Markdown elements, shortcodes and content sources' extensions || :
exit "$failed"
