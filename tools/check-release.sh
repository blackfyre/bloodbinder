#!/bin/sh
# Checks the finished files of a release, and builds none of them: tools/check-release.sh [FOLDER], by default out/release.
# The program runs in Debian 13 and Alpine images to which nothing was added, and in its own image, without a network. The list of parts is compared
# with the program. `--images` only fetches the images that are needed. Needs Podman; if Docker is there too, the image is also tried with Docker.
# shellcheck disable=SC2329 # some functions are called by name
set -eu
here=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
root=${BLOODBINDER_ROOT:-$here}
name=bloodbinder-linux-x86_64

# The commands that are tried. A command that the help names has to be here, or be `help` itself.
commands='version explain build licences'

debian=$(sed -n 's/^FROM \(docker.io[^ ]*debian:trixie-slim@[^ ]*\).*/\1/p' "$here/container/Containerfile")
alpine=docker.io/library/alpine:3.25.1@sha256:4982316723c1242097cdb63f1362899011d8f95168da8a619a774453b7d9e1c1
[ -n "$debian" ] || { echo "error: container/Containerfile: expected FROM with debian:trixie-slim and its digest"; exit 1; }

# Otherwise Podman's messages about the download would be among those of the program.
for image in "$debian" "$alpine"; do podman image exists "$image" || podman pull --quiet "$image" > /dev/null; done
[ "${1:-}" != --images ] || exit 0

given=$(CDPATH='' cd -- "${1:-$root/out/release}" && pwd)
mkdir -p "${XDG_CACHE_HOME:-$HOME/.cache}/bloodbinder"
# Two checks at the same time would load and remove the same image; tools/release.sh takes this lock too.
if [ -z "${BLOODBINDER_RELEASE_LOCK:-}" ]; then
  BLOODBINDER_RELEASE_LOCK=held exec flock -o "${XDG_CACHE_HOME:-$HOME/.cache}/bloodbinder/release.lock" "$here/tools/check-release.sh" "$given"
fi
work=$(mktemp -d "${XDG_CACHE_HOME:-$HOME/.cache}/bloodbinder/release.XXXXXX")
engine=''
# Leaves the images as they were: the user can have one of the same name.
unload() {
  [ -n "$engine" ] || return 0
  if [ -z "$before" ]; then "$engine" rmi "$reference" > /dev/null 2>&1 || :
  elif [ "$before" != "$image" ]; then
    "$engine" tag "$before" "$reference"
    [ "$("$engine" image inspect --format '{{len .RepoTags}}' "$image")" != 0 ] || "$engine" rmi "$image" > /dev/null 2>&1 || :
  fi
  engine=''
}
clean_up() { unload; rm -rf "$work"; }
trap clean_up EXIT
failed=0
ok() { echo "ok    $1"; }
bad() { echo "FAIL  $1"; [ ! -f "$work/log" ] || sed 's/^/      /' "$work/log"; failed=1; }

# From here on only these copies are used: a container that runs in the project's folder can change the files there. For the same reason no link is
# followed: it could lead to any file of the user.
files="$work/files" && mkdir "$files"
for file in "$name" "$name-image.tar" "$name.spdx.json" SHA256SUMS; do
  if [ -L "$given/$file" ] || [ ! -f "$given/$file" ]; then echo "error: $given/$file: expected a file and not a link"; exit 1; fi
  cp "$given/$file" "$files"
done

version=$(sed -n 's/^ *version: *"\([^"]*\)".*/\1/p' "$root/package.blood")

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
        # The program has its version from src/main.blood, everything else has it from package.blood.
        if "$@" version > "$work/log" 2>&1 && [ "$(cat "$work/log")" = "bloodbinder $version" ]; then ok "$place: version"
        else bad "$place: version, expected 'bloodbinder $version' as in package.blood"; fi ;;
      explain)
        if "$@" explain guide/start.md > "$work/log" 2>&1 && grep -qx 'address: /guide/start/' "$work/log" && grep -qx 'template: page.html' "$work/log"; then
          ok "$place: explain"
        else bad "$place: explain, expected the address /guide/start/ and the template page.html"; fi ;;
      licences)
        if "$@" licences > "$work/log" 2>&1 && grep -q 'GCC Runtime Library Exception' "$work/log" && grep -qF "$(sed -n 3p "$root/licences/blood.txt")" "$work/log"; then ok "$place: licences"
        else tail -n 5 "$work/log" > "$work/end"; mv "$work/end" "$work/log"; bad "$place: licences, expected those of Blood and GCC among them"; fi ;;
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
in_image() { from=$1; shift; podman run --rm --network none --read-only --security-opt label=disable -v "$files/$name:/bloodbinder:ro" -v "$site:/site" -w /site "$from" /bloodbinder "$@"; }
own_image() {
  with=$1 from=$2; shift 2
  user=''
  [ "$with" = podman ] || user="--user=$(id -u):$(id -g)"
  "$with" run --rm --network none --read-only --security-opt label=disable ${user:+"$user"} -v "$site:/site" "$from" "$@"
}

(cd "$files" && sha256sum --strict -c SHA256SUMS) > "$work/log" 2>&1 || :
for file in "$name" "$name-image.tar" "$name.spdx.json"; do
  if grep -qxF "$file: OK" "$work/log"; then ok "checksum of $file"; else bad "checksum of $file"; fi
done

# The files are copied into the project's folder of build products, because ./dev shows the container nothing else.
[ ! -L "$root/out" ] || { echo "error: out: expected a folder, not a link"; exit 1; }
mkdir -p "$root/out" && inside=$(mktemp -d "$root/out/parts.XXXXXX")
cp "$files/$name" "$files/$name.spdx.json" "$inside"
if "$here/dev" perl tools/parts.pl --check "out/${inside##*/}/$name.spdx.json" "out/${inside##*/}/$name" > "$work/log" 2>&1; then ok "list of parts: $(cat "$work/log")"; else bad 'list of parts'; fi
# What came after the first x86-64 processors: SSE3 to SSE4.2, AVX and FMA, whose names begin with v, and the smaller additions. `tzcnt` is not
# here, because an older processor runs it as `bsf`.
newer='v[a-z0-9]+|popcnt|lzcnt|movbe|cmpxchg16b|crc32[a-z]*|andn|bextr|bls[a-z]+|bzhi|mulx|rorx|sarx|shlx|shrx|pdep|pext|adcx|adox|aes[a-z0-9]+|sha(1|256)[a-z0-9]+|pclmul[a-z]*|gf2p8[a-z0-9]+|k[a-z]+[bdqw]|rdrand|rdseed'
newer="$newer|fisttp[a-z]*|addsub[a-z]+|hadd[a-z]+|hsub[a-z]+|lddqu|movddup|movs[hl]dup|pabs[bwd]|palignr|phadd[a-z]+|phsub[a-z]+|pmaddubsw|pmulhrsw|pshufb|psign[bwd]"
newer="$newer|blend[a-z]+|pblend[a-z]+|dpp[sd]|extractps|insertps|movntdqa|mpsadbw|packusdw|pcmpeqq|pcmpgtq|pcmp[ei]str[im]|pextr[bdq]|phminposuw|pinsr[bdq]|pmax(sb|sd|ud|uw)"
newer="$newer|pmin(sb|sd|ud|uw)|pmov[sz]x[a-z]+|pmuldq|pmulld|ptest|round[ps][sd]|pextrw[[:space:]].*,[^,%]*\\(.*"
if "$here/dev" sh -c "objdump -d --no-show-raw-insn 'out/${inside##*/}/$name' > /tmp/code && test -s /tmp/code && ! grep -m 3 -E '^ *[0-9a-f]+:[[:space:]]+((lock|rep[a-z]*|data16|bnd|notrack|[cdefgs]s|rex[.A-Z]*) )*($newer)([[:space:]]|\$)' /tmp/code" > "$work/log" 2>&1; then
  ok 'no instruction of a newer x86-64 processor'
else bad 'expected a program for generic x86-64'; fi
rm -rf "$inside"

try 'Debian 13' in_image "$debian"
try 'Alpine' in_image "$alpine"

# The image holds the released program, and at most the empty folder for the site: some versions of Podman make it already here. Nothing is unpacked
# here, and only an archive of one image with our name is loaded: another one could replace images of the user.
archive="$files/$name-image.tar"
tar -xOf "$archive" manifest.json > "$work/manifest" 2> "$work/log" || :
layer='"[0-9a-f]{64}\.tar"'
if [ "$(wc -l < "$work/manifest")" -le 1 ] && grep -qxE "\[\{\"Config\":\"[0-9a-f]{64}\.json\",\"RepoTags\":\[\"[A-Za-z0-9./:_-]+\"\],\"Layers\":\[$layer(,$layer)*\]\}\]" "$work/manifest"; then
  reference=$(sed -n 's/.*"RepoTags":\["\([^"]*\)"\].*/\1/p' "$work/manifest")
  number=$(sed -n 's/.*"Config":"\([0-9a-f]*\)\.json".*/\1/p' "$work/manifest")
fi
tools='podman docker'
# Exactly the names that Podman writes, each once, so that Podman and Docker read the same description as this script.
tar -tf "$archive" > "$work/names"
if [ "${reference:-}" != "localhost/bloodbinder:$version" ] || [ -n "$(sort "$work/names" | uniq -d)" ] ||
  grep -vxE '[0-9a-f]{64}(\.tar|\.json|/|/layer\.tar|/VERSION|/json)|manifest\.json|repositories' "$work/names" >> "$work/log"; then
  cat "$work/manifest" >> "$work/log"
  bad "container image: expected one image with the name localhost/bloodbinder:$version"
  tools=''
fi
: > "$work/list"; : > "$work/inside"
# shellcheck disable=SC2013 # one word per layer
for layer in $(grep -oE '[0-9a-f]{64}\.tar' "$work/manifest"); do
  tar -xOf "$archive" "$layer" > "$work/layer"
  tar -tf "$work/layer" >> "$work/list"
  tar -xOf "$work/layer" bloodbinder >> "$work/inside" 2> /dev/null || :
done
cp "$work/list" "$work/log"
if [ "$(grep -vx 'site/' "$work/list")" = bloodbinder ] && cmp "$files/$name" "$work/inside" >> "$work/log" 2>&1; then
  ok 'container image: the released program and nothing else'
else bad 'container image: expected the released program and nothing else'; fi

for tool in $tools; do
  if [ "$tool" = docker ] && { ! command -v docker > /dev/null || ! docker info > /dev/null 2>&1 || docker --version | grep -qi podman; }; then
    echo '--    container image with docker: not tried, Docker is not here'
    continue
  fi
  before=$("$tool" image inspect --format '{{.Id}}' "$reference" 2> /dev/null || :)
  if ! "$tool" load -i "$files/$name-image.tar" > "$work/log" 2>&1; then bad "container image with $tool: expected that it loads"; continue; fi
  # Docker can count the number of an image in another way.
  image=$("$tool" image inspect --format '{{.Id}}' "$reference")
  engine=$tool
  if [ "$tool" = podman ] && [ "$image" != "$number" ]; then bad "container image with $tool: expected the image $number, got $image"; fi
  try "container image with $tool" own_image "$tool" "$image"
  unload
done

# Without this, nobody would notice that a command is not tried.
grep -aoE 'bloodbinder [a-z]+ ' "$files/$name" | sort -u | while read -r _ command; do
  case " $commands help " in *" $command "*) ;; *) echo "$command" ;; esac
done > "$work/log"
[ ! -s "$work/log" ] || bad 'the help of the program names a command that tools/check-release.sh does not try: add it to commands'
exit $failed
