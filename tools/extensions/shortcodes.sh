#!/bin/sh
# Runs against the finished program in the ordinary account's container.
# shellcheck disable=SC2016 # literal template expressions and source program text
set -eu
mkdir "$HOME/shortcode-check"
cd "$HOME/shortcode-check"
work=$PWD
log=$work/log
clock=2026-12-31T18:30:00Z

fail() { echo "FAIL  $1" >&2; cat "$log" >&2; exit 1; }
build() {
  code=0
  bloodbinder build . --clock "$clock" "$@" > "$log" 2>&1 || code=$?
}
source_page() {
  perl -MJSON::PP -0777 -ne 'print encode_json({page => {path => "note.md", body => $_}}), "\n"' > extensions/books/pages.json
}
state() {
  find public .bloodbinder -type f -exec sha256sum {} + | sort -k2
}
expect_failure() {
  where=$1
  detail=$2
  [ "$code" -eq 1 ] || fail "expected exit 1, got $code"
  grep -F "$where" "$log" | grep -qF "$detail" || fail "expected $where and $detail"
  state > "$work/after"
  cmp -s "$work/before" "$work/after" || fail 'the failed build changed the output or its records'
}
expect_text() { grep -qF -- "$2" "$1" || fail "expected $2 in $1"; }

mkdir -p site/extensions/books site/templates/shortcodes site/templates/markdown
cd site
cat > bloodbinder.toml <<'SETTINGS'
raw_html = true
[extensions.books]
run = true
SETTINGS
cat > extensions/books/extension.toml <<'EXTENSION'
interface = 1
kind = "content-source"
run = ["sh", "books.sh"]
EXTENSION
printf 'touch "%s/ran"\n' "$work" > extensions/books/books.sh
cat >> extensions/books/books.sh <<'PROGRAM'
IFS= read -r request || exit 1
printf '%s\n' "$request" | perl -MJSON::PP -ne 'print encode_json({page => {path => "clock.md", body => decode_json($_)->{time}}}), "\n"'
cat pages.json
printf '%s\n' '{"done":true}'
PROGRAM
printf '# Home\n\n:::badge label="Local" /\n' > index.md
printf '<span class="badge">{{ shortcode.args.label }}</span>\n' > templates/shortcodes/badge.html
printf '<aside><a href="{{ shortcode.args.url }}">{{ shortcode.args.title }}</a>{{ shortcode.content }}</aside>\n' > templates/shortcodes/note.html
printf '<div class="table" tabindex="0"><table{{ element.html_attributes }}><thead><tr>{%% for cell in element.head %%}<th scope="col">{{ cell.content }}</th>{%% endfor %%}</tr></thead><tbody>{%% for row in element.rows %%}<tr>{%% for cell in row %%}<td>{{ cell.content }}</td>{%% endfor %%}</tr>{%% endfor %%}</tbody></table></div>\n' > templates/markdown/table.html
printf '<aside>Body omitted.</aside>\n' > templates/shortcodes/omit.html
printf '{%%\n' > templates/shortcodes/note.feed.html
source_page <<'PAGE'
# Source

:::note title="<script>alert(1)</script>" url="javascript:alert(1)"

<script>removed-body</script>

| Tool | Link |
| --- | --- |
| *Saw* | [Home](/index.md) |
| Plain | [Bad](javascript:bad) |
{onclick=bad}

:::
PAGE
build --allow-run books
[ "$code" -eq 0 ] && [ -f ../ran ] || fail 'the source page did not build'
html=public/books/note/index.html
expect_text "$html" '<aside><a href="#">&lt;script&gt;alert(1)&lt;/script&gt;</a>'
expect_text "$html" '<td><em>Saw</em></td><td><a href="/">Home</a></td>'
expect_text public/books/clock/index.html "$clock"
expect_text "$log" 'extension books:'
expect_text "$log" 'the attribute `onclick` is left out'
expect_text "$log" 'the address "javascript:bad"'
if grep -E '<script>|javascript:|onclick=|removed-body' "$html"; then fail 'source markup or an unsafe address reached the page'; fi
build --allow-run books --out again
[ "$code" -eq 0 ] || fail "the second build exited with $code"
diff -qr public again || fail 'two builds at the same clock produced different output'
state > "$work/before"
build --allow-run books --strict
expect_failure 'books/note.md' 'the attribute `onclick` is left out'
expect_text "$log" '--strict takes each as an error'
echo 'ok    shortcode arguments, body and cells keep source restrictions and repeatable output'

# Each local error stops an authorised program before its first instruction.
for case in unknown body cell padded; do
  case $case in
    unknown)
      printf ':::missing /\n' > bad.md
      where='bad.md:1: error:'
      detail='unknown shortcode `missing`' ;;
    body)
      printf ':::omit\n\n[Missing](lost.md)\n\n:::\n' > bad.md
      where='bad.md:3: error:'
      detail='the link to "lost.md" leads nowhere' ;;
    cell)
      printf ':::omit\n\n| H |\n| --- |\n| [Missing](lost.md) |\n\n:::\n' > bad.md
      where='bad.md:5: error:'
      detail='the link to "lost.md" leads nowhere' ;;
    padded)
      perl -e 'print "|", " H |" x 1000, "\n|", " --- |" x 1000, "\n", "| x |\n" x 250' > bad.md
      where='bad.md:1: error:'
      detail='including padding, exceed' ;;
  esac
  rm -f ../ran
  build --allow-run books
  expect_failure "$where" "$detail"
  [ ! -e ../ran ] || fail "$case started the authorised source"
done
rm bad.md
echo 'ok    local shortcode and table errors stop an authorised source and keep the output'

cp templates/markdown/table.html "$work/table.html"
started=
for case in shortcode table include extends missing name page-name table-name; do
  cp "$work/table.html" templates/markdown/table.html
  rm -f templates/shortcodes/local.html templates/shortcodes/helper.html templates/home.html ../ran
  printf '# Local\n\n:::local /\n' > bad.md
  template=templates/shortcodes/local.html
  location='shortcode `local` at bad.md:3'
  detail='expected `%}`'
  case $case in
    shortcode) printf '{%%\n' > "$template" ;;
    table|table-name)
      printf '# Local\n\n| H |\n| --- |\n| x |\n' > bad.md
      template=templates/markdown/table.html
      location='table at bad.md:3'
      if [ "$case" = table ]; then printf '<table>{%%\n' > "$template"
      else
        printf '%s\n' '{% if false %}{{ page.titel }}{% endif %}' > "$template"
        detail='unknown name `titel`'
      fi ;;
    include|extends|missing)
      printf '{%%\n' > templates/shortcodes/helper.html
      case $case in
        include) printf '%s\n' '{% if false %}{% include "shortcodes/helper.html" %}{% endif %}' > "$template" ;;
        extends) printf '%s\n' '{% extends "shortcodes/helper.html" %}' > "$template" ;;
        missing)
          printf '%s\n' '{% include "shortcodes/helper.html" %}' > "$template"
          printf '%s\n' '{% include "no-such-template.html" %}' > templates/shortcodes/helper.html
          detail='no-such-template.html' ;;
      esac
      template=templates/shortcodes/helper.html ;;
    name)
      printf '%s\n' '{% if false %}{{ page.titel }}{% endif %}' > "$template"
      detail='unknown name `titel`' ;;
    page-name)
      rm bad.md
      template=templates/home.html
      location=
      printf '%s\n' '{% if false %}{{ page.titel }}{% endif %}{{ page.content }}' > "$template"
      detail='unknown name `titel`' ;;
  esac
  build --allow-run books
  if [ -e ../ran ]; then started="$started $case"; fi
  # A branch that is never taken can still name a broken template.
  if [ -z "$started" ]; then
    expect_failure "$template:1: error:" "$detail"
    [ -z "$location" ] || expect_text "$log" "$location"
  fi
done
[ -z "$started" ] || fail "local template faults started the authorised source:$started"
rm -f bad.md templates/home.html
cp "$work/table.html" templates/markdown/table.html
echo 'ok    local template syntax, dependency and name errors stop an authorised source'

# A broken template that only the source chooses is checked after the source starts.
printf '{%%\n' > templates/shortcodes/late.html
rm -f ../ran
source_page <<'PAGE'
:::late /
PAGE
build --allow-run books
expect_failure 'templates/shortcodes/late.html:1: error:' 'expected `%}`'
[ -e ../ran ] || fail 'a template was checked before the source chose it'
echo 'ok    a source can still choose a template that local pages never use'

# This template is valid to read, but would fail if it ran.
printf '{{ shortcode.args.required }}\n' > templates/shortcodes/badge.html
for case in unknown cell; do
  if [ "$case" = unknown ]; then
    source_page <<'PAGE'
:::missing /
PAGE
    detail='unknown shortcode `missing`'
  else
    source_page <<'PAGE'
:::omit

| H |
| --- |
| [Missing](lost.md) |

:::
PAGE
    detail='the link to "lost.md" leads nowhere'
  fi
  build --allow-run books
  expect_failure 'books/note.md' "$detail"
  if grep -F 'templates/shortcodes/badge.html' "$log"; then fail 'a template ran after a Markdown error'; fi
done
echo 'ok    source shortcode and table errors stop template execution'

# A granted value is rejected before Markdown can make it an argument.
printf 'env = ["WORKSHOP_TOKEN"]\n' >> extensions/books/extension.toml
printf 'env = ["WORKSHOP_TOKEN"]\n' >> bloodbinder.toml
printf '%s\n' 'printf '\''{"page":{"path":"note.md","body":":::badge label=\\"%s\\" /"}}\n{"done":true}\n'\'' "$WORKSHOP_TOKEN"' > extensions/books/books.sh
WORKSHOP_TOKEN=sample-workshop-value
export WORKSHOP_TOKEN
build --allow-run books
expect_failure 'extension books: secret:' 'WORKSHOP_TOKEN'
if grep -F "$WORKSHOP_TOKEN" "$log"; then fail 'the granted value appeared in a message'; fi
unset WORKSHOP_TOKEN
echo 'ok    a granted value in shortcode arguments stays out of pages and messages'

# A shortcode can choose a template and pass text. Only a configured content source can start a program.
cd "$work"
mkdir -p plain/templates/shortcodes plain/extensions/badge
cd plain
cat > index.md <<'PAGE'
# Plain

:::badge label="Metric $(touch ran)" /

| Tool | Place |
| :--- | ---: |
| Saw | Bench |
{#tools .wide}
PAGE
printf '<span class="badge">{{ shortcode.args.label }}</span>\n' > templates/shortcodes/badge.html
printf 'touch "%s/plain/ran"\n' "$work" > extensions/badge/badge.sh
build --strict
[ "$code" -eq 0 ] && [ ! -e ran ] || fail 'a shortcode started a program'
expect_text public/index.html '<span class="badge">Metric $(touch ran)</span>'
cat > "$work/expected" <<'HTML'
<div class="table" tabindex="0"><table id="tools" class="wide">
<thead>
<tr>
<th align="left">Tool</th>
<th align="right">Place</th>
</tr>
</thead>
<tbody>
<tr>
<td align="left">Saw</td>
<td align="right">Bench</td>
</tr>
</tbody>
</table></div>
HTML
sed -n '/^<div class="table"/,/<\/table><\/div>/p' public/index.html > "$work/actual"
diff -u "$work/expected" "$work/actual" || fail 'the default table bytes changed'
echo 'ok    a shortcode starts no program and the default table keeps its bytes'

mkdir -p templates/markdown
cat > index.md <<'PAGE'
# Workshop

> | Tool | More |
> | --- | --- |
> | *Saw & file* [A & B](#stock) | ![C & D](https://example.org/tool.png?a=1&b=2) |

## Stock
PAGE
printf '%s\n' '<blockquote class="quoted">{{ element.content }}</blockquote>' > templates/markdown/quote.html
printf '%s\n' '<table class="checked"><thead><tr>{% for cell in element.head %}<th>{{ cell.content }}</th>{% endfor %}</tr></thead><tbody>{% for row in element.rows %}<tr>{% for cell in row %}<td>{{ cell.content }}</td>{% endfor %}</tr>{% endfor %}</tbody></table>' > templates/markdown/table.html
printf '%s\n' '<a class="linked" href="{{ element.url }}">{{ element.content }}</a>' > templates/markdown/link.html
printf '%s\n' '<img class="pictured" src="{{ element.url }}" alt="{{ element.text }}">' > templates/markdown/image.html
build --strict
[ "$code" -eq 0 ] || fail 'the quoted table with checked children did not build'
expected='<blockquote class="quoted"><table class="checked"><thead><tr><th>Tool</th><th>More</th></tr></thead><tbody><tr><td><em>Saw &amp; file</em> <a class="linked" href="#stock">A &amp; B</a></td><td><img class="pictured" src="https://example.org/tool.png?a=1&amp;b=2" alt="C &amp; D"></td></tr></tbody></table>'
expect_text public/index.html "$expected"
expect_text public/index.html '</blockquote>'
echo 'ok    a quotation receives a table with checked and escaped child content exactly once'
