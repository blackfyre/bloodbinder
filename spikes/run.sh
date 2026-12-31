#!/bin/sh
# Builds the feasibility trials and repeats their checks. Run it as: ./dev sh spikes/run.sh
# Timings vary with the machine; the lines that start with "ok" and "FAIL" do not.
cd "$(dirname "$0")" || exit 1
failed=0
ok() { if [ "$2" = "$3" ]; then echo "ok    $1"; else echo "FAIL  $1: got '$2', expected '$3'"; failed=1; fi; }

for t in markdown highlight theme images template extension; do
  mkdir -p "$t/out"
  rm -f "$t/out/log.txt" "$t/out/$t"
  (cd "$t" && blood build -o "out/$t" > out/build.log 2>&1 || { echo "FAIL  $t does not build"; cat out/build.log; }) &
done
wait

echo "== markdown"
cd markdown
./out/markdown hooks < sample.md > out/sample.html
ok "a table goes through its hook" "$(grep -c '<div class="scroll"><table>' out/sample.html)" 1
ok "a heading keeps its attributes" "$(grep -c '<h2 id="own-id" class="wide"' out/sample.html)" 1
ok "raw HTML passes" "$(grep -c '<div class="own">' out/sample.html)" 1
ok "a footnote is linked both ways" "$(grep -cE 'id="fnref:1"|id="fn:1"|href="#fnref:1"' out/sample.html)" 3
cd ..

echo "== highlight"
cd highlight
for f in samples/*; do
  l=${f#samples/}
  ./out/highlight grammars "$l" < "$f" > "out/$l.html" 2>> out/log.txt
  # The last output line holds only closing tags. Text without tags must equal the source, and every source line must have its own element.
  sed 's/<[^>]*>//g; s/&lt;/</g; s/&gt;/>/g; s/&amp;/\&/g; $d' "out/$l.html" > out/text
  if cmp -s "$f" out/text; then same=yes; else same=no; fi
  ok "$l keeps its text" "$same" yes
  ok "$l keeps its lines" "$(grep -o '<span class="line">' "out/$l.html" | wc -l)" "$(wc -l < "$f")"
done
ok "an unknown language warns" "$(grep -c 'warning: no grammar for "zig"' out/log.txt)" 1
cd ..

echo "== theme"
cd theme
./out/theme theme.txt > out/theme.css; ok "the theme passes 4.5:1 in both schemes" $? 0
sed 's/#59636e/#b0b0b0/' theme.txt > out/bad.txt
./out/theme out/bad.txt > /dev/null 2>&1; ok "a theme with low contrast is refused" $? 1
cd ..

echo "== images"
cd images
perl -e 'my ($w,$h)=(1600,1000); print "P6\n$w $h\n255\n"; for my $y (0..$h-1) { for my $x (0..$w-1) {
  print pack("C3", $x*255/$w, $y*255/$h, 128+100*sin($x/40)*cos($y/30)) } }' > out/test.ppm
./out/images out/test.ppm 800 out/test.webp out/test.jpg; ok "resize and encode" $? 0
ok "the result is WebP" "$(head -c 12 out/test.webp | tail -c 4)" WEBP
ok "the WebP is lossless (VP8L)" "$(head -c 16 out/test.webp | tail -c 4)" VP8L
cd ..

echo "== template"
cd template
ok "values are escaped" "$(./out/template templates page.html data.json | grep -c 'Tom &amp; &lt;Jerry&gt;')" 1
ok "an unknown name is an error with a place" "$(./out/template templates typo.html data.json 2>&1)" 'typo.html:2: "page.titel" has no value'
./out/template templates page.html data.json 10000
cd ..

echo "== extension"
cd extension
./out/extension > out/log.txt 2>&1; cat out/log.txt
ok "Lua sees no system library" "$(grep -c 'are nil nil nil nil' out/log.txt)" 1
ok "an endless Lua loop is stopped" "$(grep -c 'endless loop stopped' out/log.txt)" 1
ok "a hanging process is given up" "$(grep -c 'hanging extension -> no reply' out/log.txt)" 1
ok "a crashed process is noticed" "$(grep -c 'crashing extension -> the extension stopped' out/log.txt)" 1
exit $failed
