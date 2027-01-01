#!/bin/sh
# The examples as printed, with each site in an empty folder in the container of tools/docs.sh.
set -eu
for site in words chart elements tables shortcodes books; do
  cp -r "/pages/$site/files" "$site"
done

cd words
sh /docs/run.sh /pages/words 1
grep -Fx '<h1>USE A SAW!</h1>' public/saw/index.html

cd ../elements
sh /docs/run.sh /pages/elements 1
grep -F '<figure><img src="/dot.svg" alt="A red circle" width="32" height="32">' public/index.html
grep -F '<figcaption>The record button</figcaption>' public/index.html

cd ../tables
sh /docs/run.sh /pages/tables 1
grep -Fx '<div class="table" tabindex="0">' public/index.html
grep -Fx '<table id="supplies" class="stock">' public/index.html
grep -Fx '<caption>Workshop supplies</caption>' public/index.html
grep -F '<td align="left"><em>Oak</em></td><td align="right">1,200</td>' public/index.html
grep -F '<a href="#stock">Ash</a>' public/index.html

cd ../shortcodes
sh /docs/run.sh /pages/shortcodes 1
grep -F '<aside><strong>Before cutting</strong>' public/index.html
grep -F '<p>Check <strong>both</strong> measurements.</p>' public/index.html
grep -Fx '<span class="badge">Metric</span>' public/index.html

cd ../books
perl /terminal.pl wait 'Type `yes` to agree: ' quiet type 'yes\n' -- sh -eu /pages/books/1.sh > ../agreement || { cat ../agreement; exit 1; }
BOOKS_FINGERPRINT=$(grep -xE '[0-9a-f]{64}' ../agreement)
export BOOKS_FINGERPRINT
sh /docs/run.sh /pages/books 2
grep -F 'href="/books/dune/">Dune</a>' public/books/index.html
grep -Fx '<p>A <em>desert</em>.</p>' public/books/dune/index.html
# Withdraw the agreement. The next build has only the fingerprint from the question.
sh /docs/run.sh /pages/books 3
if bloodbinder build; then echo 'expected no build after --remove'; exit 1; fi
sh /docs/run.sh /pages/books 4
echo '# changed' >> extensions/books/books.sh
if sh -eu /pages/books/4.sh > ../changed 2>&1; then echo 'expected the old fingerprint to fail'; exit 1; fi
grep -F 'extension books: not-allowed:' ../changed

cd ../chart
sh /docs/run.sh /pages/chart 1
grep -F "no grammar for the language \`bars\`" /tmp/log
grep -F 'Oak &amp; ash</text><rect y="20" width="80"' public/index.html
grep -F 'Pine</text><rect y="56" width="40"' public/index.html
grep -F '<pre><code>40 &lt; 80' public/index.html

# A label with a script is text, both in a file and on a page from a content source.
printf '%s\n' '```bars' '</text><script>alert(1)</script> 7' '```' > index.md
cp -r ../books/extensions/books extensions
cat ../books/bloodbinder.toml >> bloodbinder.toml
perl -MJSON::PP -0777 -ne 'print encode_json({page => {path => "label.md", body => $_}}), "\n"' index.md > extensions/books/page.json
printf '%s\n' '{"done":true}' >> extensions/books/page.json
echo 'cat page.json' > extensions/books/books.sh
bloodbinder build --allow-run books
for file in public/index.html public/books/label/index.html; do
  grep -F '&lt;/text&gt;&lt;script&gt;alert(1)&lt;/script&gt;</text>' "$file" || { echo "expected an escaped label in $file"; exit 1; }
  if grep -F '<script>' "$file"; then exit 1; fi
done
