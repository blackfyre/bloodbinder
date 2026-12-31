#!/bin/sh
# Checks the finished files of a release, and builds none of them: tools/check-release.sh [FOLDER], by default out/release.
# The program runs in Debian 13 and Alpine images to which nothing was added, and in its own image, without a network. The list of parts is compared
# with the program. Needs Podman; if Docker is there too, the image is also tried with Docker.
# shellcheck disable=SC2329 # some functions are called by name
set -eu
here=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
root=${BLOODBINDER_ROOT:-$here}
files=$(CDPATH='' cd -- "${1:-$root/out/release}" && pwd)
name=bloodbinder-linux-x86_64

# The commands that are tried. `build` is prepared below and comes with task 6.4: add it here, and nothing else has to change.
commands='version explain'

debian=$(sed -n 's/^FROM \(docker.io[^ ]*debian:trixie-slim@[^ ]*\).*/\1/p' "$here/container/Containerfile")
alpine=docker.io/library/alpine:3.25.1@sha256:4982316723c1242097cdb63f1362899011d8f95168da8a619a774453b7d9e1c1
[ -n "$debian" ] || { echo "error: container/Containerfile: expected FROM with debian:trixie-slim and its digest"; exit 1; }

mkdir -p "${XDG_CACHE_HOME:-$HOME/.cache}/bloodbinder"
work=$(mktemp -d "${XDG_CACHE_HOME:-$HOME/.cache}/bloodbinder/release.XXXXXX")
loaded=''
clean_up() {
  # shellcheck disable=SC2086 # an engine and an image
  [ -z "$loaded" ] || printf '%s\n' "$loaded" | while read -r engine image; do $engine rmi "$image" > /dev/null 2>&1 || :; done
  rm -rf "$work"
}
trap clean_up EXIT
failed=0
ok() { echo "ok    $1"; }
bad() { echo "FAIL  $1"; [ ! -f "$work/log" ] || sed 's/^/      /' "$work/log"; failed=1; }

# The example site. `explain` reads it and `build` writes into a copy.
mkdir -p "$work/site/guide" "$work/site/templates"
printf '# Notes\n\n[Start](guide/start.md)\n' > "$work/site/index.md"
# shellcheck disable=SC2016 # the backticks are Markdown
printf -- '---\ntitle: Start\n---\n```rust\nfn main() {}\n```\n' > "$work/site/guide/start.md"

# try PLACE COMMAND...: COMMAND, followed by arguments for the program, runs it in the folder $site.
try() {
  place=$1; shift
  site="$work/site"
  for command in $commands; do
    case "$command" in
      version)
        want="bloodbinder $(sed -n 's/^pub const VERSION: str = "\(.*\)"/\1/p' "$root/src/main.blood")"
        if "$@" version > "$work/log" 2>&1 && [ "$(cat "$work/log")" = "$want" ]; then ok "$place: version"; else bad "$place: version, expected '$want'"; fi ;;
      explain)
        if "$@" explain guide/start.md > "$work/log" 2>&1 && grep -qx 'address: /guide/start/' "$work/log" && grep -qx 'template: page.html' "$work/log"; then
          ok "$place: explain"
        else bad "$place: explain, expected the address /guide/start/ and the template page.html"; fi ;;
      build)
        rm -rf "$work/built" && cp -r "$work/site" "$work/built"
        site="$work/built"
        if "$@" build . > "$work/log" 2>&1 && [ -f "$site/public/index.html" ] && grep -q 'class="tok-' "$site/public/guide/start/index.html" >> "$work/log" 2>&1; then
          ok "$place: build, with coloured code"
        else bad "$place: build, expected public/index.html and coloured code in public/guide/start/index.html"; fi
        find "$site" ! -user "$(id -u)" > "$work/log" 2>&1 || :
        if [ -s "$work/log" ]; then bad "$place: files that do not belong to the user who started it"; else ok "$place: all files belong to the user who started it"; fi
        site="$work/site" ;;
    esac
  done
}
# The options are the same everywhere: no network, and nothing of the system can be written except the site.
in_image() { image=$1; shift; podman run --rm --network none --read-only --security-opt label=disable -v "$files/$name:/bloodbinder:ro" -v "$site:/site" -w /site "$image" /bloodbinder "$@"; }
own_image() {
  engine=$1 image=$2; shift 2
  user=''
  [ "$engine" = podman ] || user="--user=$(id -u):$(id -g)"
  "$engine" run --rm --network none --read-only --security-opt label=disable ${user:+"$user"} -v "$site:/site" "$image" "$@"
}

(cd "$files" && sha256sum --strict -c SHA256SUMS) > "$work/log" 2>&1 || :
for file in "$name" "$name-image.tar" "$name.spdx.json"; do
  if grep -qxF "$file: OK" "$work/log"; then ok "checksum of $file"; else bad "checksum of $file"; fi
done

# The files are copied into the project's folder of build products, because ./dev shows the container nothing else.
mkdir -p "$root/out" && inside=$(mktemp -d "$root/out/parts.XXXXXX")
cp "$files/$name" "$files/$name.spdx.json" "$inside"
if "$here/dev" perl tools/parts.pl --check "out/${inside##*/}/$name.spdx.json" "out/${inside##*/}/$name" > "$work/log" 2>&1; then ok "list of parts: $(cat "$work/log")"; else bad 'list of parts'; fi
# Blood's default for x86-64 uses AVX2, whose registers are called ymm.
if "$here/dev" sh -c "objdump -d --no-show-raw-insn 'out/${inside##*/}/$name' > /tmp/code && test -s /tmp/code && ! grep -m 3 '%[yz]mm' /tmp/code" > "$work/log" 2>&1; then
  ok 'no instruction needs AVX'
else bad 'expected a program for generic x86-64'; fi
rm -rf "$inside"

try 'Debian 13' in_image "$debian"
try 'Alpine' in_image "$alpine"
for engine in podman docker; do
  if [ "$engine" = docker ] && { ! command -v docker > /dev/null || ! docker info > /dev/null 2>&1 || docker --version | grep -qi podman; }; then
    echo '--    container image with docker: not tried, Docker is not here'
    continue
  fi
  if ! "$engine" load -i "$files/$name-image.tar" > "$work/log" 2>&1; then bad "container image with $engine: expected that it loads"; continue; fi
  image=$(sed -n 's/^Loaded image: *//p' "$work/log")
  # In Podman the number of the image is in the archive. A name can move to an image of another checkout in the meantime.
  [ "$engine" = docker ] || image=$(tar -xOf "$files/$name-image.tar" manifest.json | sed -n 's/.*"Config":"\([0-9a-f]*\)\.json".*/\1/p')
  loaded="$loaded$engine $image
"
  # The image has the program and an empty folder for the site, and the program is the released one.
  id=$("$engine" create "$image")
  "$engine" export "$id" > "$work/image.tar"; "$engine" rm "$id" > /dev/null
  rm -rf "$work/inside" && mkdir "$work/inside"
  tar -xf "$work/image.tar" -C "$work/inside" bloodbinder
  tar -tf "$work/image.tar" > "$work/log"
  if cmp "$files/$name" "$work/inside/bloodbinder" >> "$work/log" 2>&1; then ok "container image with $engine: the released program"; else bad "container image with $engine: another program"; fi
  try "container image with $engine" own_image "$engine" "$image"
done

# When the program learns `build`, the word has to be added above; without this, nobody would notice that it is not tried.
case " $commands " in *' build '*) ;; *)
  if grep -qa 'bloodbinder build' "$files/$name"; then rm -f "$work/log"; bad 'the program has the command build, but tools/check-release.sh does not try it: add it to commands'
  else echo '--    build, and who owns the files that it writes: not tried, the command does not exist yet'; fi ;;
esac
exit $failed
