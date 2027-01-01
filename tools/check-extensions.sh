#!/bin/sh
# Shows with the released program that no program of an extension runs without an agreement, that the three examples build, that a build that fails leaves the
# output as it was, and that no process and no copy remains: tools/check-extensions.sh, after tools/release.sh. What it does is in tools/extensions/inside.sh.
# It runs in containers without a network, once as an ordinary user and once as the administrator of the container. Needs Podman.
set -eu
here=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
# BLOODBINDER_ROOT checks another copy of the project, as in tools/check.sh. Its program runs only inside the containers.
root=${BLOODBINDER_ROOT:-$here}
export BLOODBINDER_ROOT="$root"
name=bloodbinder-linux-x86_64
if [ -L "$root/out" ] || [ -L "$root/out/release" ] || [ -L "$root/out/release/$name" ] || [ ! -f "$root/out/release/$name" ]; then
  echo "error: out/release/$name: expected a file and not a link; run tools/release.sh first"; exit 1
fi
mkdir -p "${XDG_CACHE_HOME:-$HOME/.cache}/bloodbinder"
work=$(mktemp -d "${XDG_CACHE_HOME:-$HOME/.cache}/bloodbinder/extensions.XXXXXX")
trap 'chmod -R u+w "$work"; rm -rf "$work"' EXIT
mkdir "$work/bin" "$work/user" "$work/administrator"
cp "$root/out/release/$name" "$work/bin/bloodbinder"
# The container of the project has Perl and `script`, which make a terminal. The first run builds it.
"$here/dev" true
image=$("$here/dev" --image)

# inside WHO OPTION...: nothing can be written except the home folder and /tmp. `--init` takes up the processes that have ended.
inside() {
  who=$1; shift
  podman run --rm --init --network none --read-only --tmpfs /tmp --security-opt label=disable --memory 3g --cpus 4 --timeout 300 "$@" -e HOME=/home/ann -e XDG_CACHE_HOME= -e XDG_STATE_HOME= \
    -v "$work/$who:/home/ann" -w /home/ann -v "$work/bin:/usr/local/bin:ro" -v "$here/tools:/tools:ro" "$image" sh -c '
      status=0
      sh /tools/extensions/inside.sh "$1" || status=1
      if [ "$1" = user ]; then sh /tools/extensions/shortcodes.sh || status=1; fi
      exit "$status"
    ' sh "$who" > "$work/$who.log" 2>&1 || echo "$who" >> "$work/failed"
}
inside user --userns keep-id &
inside administrator &
wait
cat "$work/user.log" "$work/administrator.log"
[ ! -s "$work/failed" ] || { sed 's/^/FAIL  the checks as /' "$work/failed"; exit 1; }
