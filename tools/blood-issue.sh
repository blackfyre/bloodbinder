#!/bin/sh
# Turns the result of tools/try-blood.sh into the one issue that each Blood version has, open for "failed", for "ready" and for a site that differs.
#   tools/blood-issue.sh < RESULT          prints title and text, needs no network
#   tools/blood-issue.sh --post < RESULT   creates or updates the issue in $GH_REPO with the GitHub CLI
#   tools/blood-issue.sh --find X.Y.Z      prints the number of the version's issue in $GH_REPO, or nothing
# The result comes from a program that nobody has reviewed: every field is checked, and none is ever run or used as Markdown.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
label=blood-release
stop() { echo "blood-issue: $*" >&2; exit 2; }
check() { printf '%s\n' "$2" | grep -qxE "$3" || stop "the result has no valid $1"; }
version_form='[0-9]{1,6}\.[0-9]{1,6}\.[0-9]{1,6}'
# Only maintainers and the workflow can set a label, so an issue by somebody else with the same title is not taken for ours.
find_issue() {
  gh api --paginate "repos/$GH_REPO/issues?labels=$label&state=all&per_page=100" \
    --jq ".[] | select(.pull_request == null and (.title | startswith(\"Blood $1: \"))) | .number" > "$tmp/numbers" ||
    stop "cannot read the issues of $GH_REPO"
  sort -n "$tmp/numbers" | head -n 1
}

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
case "${1:-}" in
  --find) [ $# -eq 2 ] || stop "expected --find X.Y.Z"; check version "$2" "$version_form"; find_issue "$2"; exit 0 ;;
  ''|--post) ;;
  *) stop "unknown option $1" ;;
esac

LC_ALL=C tr -cd '\12\40-\176' > "$tmp/result"
field() { sed -n "s/^$1=//p" "$tmp/result" | head -n 1 | cut -c 1-300; }
version=$(field version) status=$(field status) sha256=$(field sha256) step=$(field step) error=$(field error)
count=$(field count) files=$(sed -n 's/^files=//p' "$tmp/result" | head -n 1 | cut -c 1-5000)
check version "$version" "$version_form"
pin=$(sed -n 's/^ARG BLOOD_VERSION=//p' "$root/container/Containerfile")
guide="${GITHUB_SERVER_URL:-https://github.com}/${GH_REPO:-blackfyre/bloodbinder}/blob/main/docs/blood-releases.md"
log=${RUN_URL:-'(a trial on a developer'\''s machine)'}

case "$status" in
  failed)
    check step "$step" '[a-z_]{1,20}'
    # A release that lists none for us can only fail.
    check checksum "$sha256" '([0-9a-f]{64})?'
    title="Blood $version: the trial failed at \"$step\""
    # Four spaces make the line a code block, in which nothing is a link, a mention or a command.
    cat > "$tmp/body" <<END
The project does not work with Blood $version yet. The pin stays at $pin, and normal checks are not affected.

First error of the step "$step":

    $error

- Log: $log
- Same trial on your machine: \`tools/try-blood.sh $version\`
- What to do: [$guide]($guide)
END
    ;;
  passed)
    check checksum "$sha256" '[0-9a-f]{64}'
    title="Blood $version: ready"
    cat > "$tmp/body" <<END
All checks pass with Blood $version. The pin stays at $pin until somebody commits the change.

| | |
|---|---|
| Version | \`$version\` |
| SHA-256 of \`blood-$version-linux-x86_64.tar.gz\`, as the release lists it | \`$sha256\` |

- Log: $log
- How to move the pin: [$guide]($guide)
END
    ;;
  differs)
    check checksum "$sha256" '[0-9a-f]{64}'
    check 'number of files' "$count" '[1-9][0-9]{0,5}'
    check 'list of files' "$files" '((changed|added|missing):[A-Za-z0-9._/?-]{1,200} ?){1,20}'
    title="Blood $version: the documentation site differs"
    # Four spaces make each line a code block, as above.
    cat > "$tmp/body" <<END
All checks pass with Blood $version, but the documentation site that it builds is not the one of Blood $pin. This is not a failure: somebody has to
look at the difference and decide whether it is right. The pin stays at $pin.

Files that differ: $count. The first of them, at most 20:

$(printf '%s\n' "$files" | tr ' ' '\n' | sed '/^$/d; s/^/    /; s/:/ /')

| | |
|---|---|
| Version | \`$version\` |
| SHA-256 of \`blood-$version-linux-x86_64.tar.gz\`, as the release lists it | \`$sha256\` |

- Log: $log
- Same trial on your machine: \`tools/try-blood.sh $version\`
- What to do: [$guide]($guide)
END
    ;;
  *) stop "the result has no valid status" ;;
esac

if [ "${1:-}" != --post ]; then
  printf 'Title: %s\n\n' "$title"
  cat "$tmp/body"
  exit 0
fi
number=$(find_issue "$version")
if [ -n "$number" ]; then
  gh issue edit "$number" --repo "$GH_REPO" --title "$title" --body-file "$tmp/body"
  gh issue reopen "$number" --repo "$GH_REPO" # does nothing to an open one
else
  gh label create "$label" --repo "$GH_REPO" --force --color 9a6700 --description "Result of the daily trial of a Blood release"
  gh issue create --repo "$GH_REPO" --title "$title" --label "$label" --body-file "$tmp/body"
fi
