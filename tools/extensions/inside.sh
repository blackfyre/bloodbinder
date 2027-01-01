#!/bin/sh
# What tools/check-extensions.sh runs in a container of its own: inside.sh user, or inside.sh administrator. Each program of an extension here begins with a line that leaves the
# file `ran`, which shows whether it started, and the command lines identify its processes.
# shellcheck disable=SC2016,SC2086 # texts with signs of the shell in them, and options of which each word is an argument
set -eu
cd "$HOME"
failed=0
ok() { echo "ok    $1"; }
bad() { echo "FAIL  $1"; sed 's/^/      /' "$HOME/log"; failed=1; }

page='{"page": {"path": "dune.md", "title": "Dune", "body": "A *desert*."}}'
# site FOLDER PROGRAM: a new site with one content source, whose program is the shell text PROGRAM.
site() {
  rm -rf "$1" ran; mkdir -p "$1/extensions/books"
  printf '# Home\n' > "$1/index.md"
  printf '[extensions.books]\nrun = true\n' > "$1/bloodbinder.toml"
  printf "interface = 1\nkind = 'content-source'\nrun = ['sh', 'books.sh']\n" > "$1/extensions/books/extension.toml"
  printf 'touch %s/ran\n%s\n' "$HOME" "$2" > "$1/extensions/books/books.sh"
}
good="echo '$page'; echo '{\"done\": true}'"
# How many processes of the program run, and how many copies of its folder are outside the sites.
processes() { cat /proc/[0-9]*/cmdline 2>/dev/null | tr '\0' '\n' | grep -cxE 'books\.sh|4711' || :; }
copies() {
  dir="$HOME/.cache/bloodbinder/copies"
  if [ ! -e "$dir" ]; then echo 0; return; fi
  find "$dir" -mindepth 1 -maxdepth 1 -print > found || return 1
  wc -l < found
}
# remains NAME: a failure when something is left, and says so.
remains() { p=$(processes) c=$(copies); [ "$p $c" = '0 0' ] || { bad "$1: $p processes and $c copies remain"; return 1; }; }
# All files of the output and of the list that a build keeps, with their bytes.
state() {
  (cd "$1" && find public .bloodbinder -type f -exec sha256sum {} +) > sums && sort -k2 sums
}
run() { code=0; bloodbinder "$@" > log 2>&1 || code=$?; }
terminal() { code=0; perl /tools/extension-programs/terminal.pl "$@" > log 2>&1 || code=$?; }
# starts_nothing NAME CODE TEXT, after `run` or `terminal`.
starts_nothing() {
  if [ -e ran ]; then bad "$1: a program ran"; rm ran
  elif [ "$code" -ne "$2" ] || ! grep -qF -- "$3" log; then bad "$1: expected the exit code $2, got $code, and the text: $3"
  elif remains "$1"; then ok "$1"; fi
}
# builds NAME FILE TEXT ARGUMENT...: the build succeeds, and its file FILE has the line TEXT.
builds() {
  what=$1 file=$2 text=$3; shift 3
  run build "$@"
  if [ "$code" -eq 0 ] && grep -qxF -- "$text" "$file"; then remains "$what" && ok "$what"; else bad "$what: expected the exit code 0, got $code, and in $file the line: $text"; fi
}
asks='Type `yes` to agree: '

if [ "$1" = administrator ]; then
  site books "$good"
  terminal type 'yes\n' -- bloodbinder allow books --source books
  if grep -qF "$asks" log; then bad 'the administrator is not asked'; else starts_nothing 'the administrator is not asked, and hears of --allow-run' 1 'use `--allow-run` for one build'; fi
  if [ -e .local ]; then find .local > log; bad 'the administrator: expected that no agreement is kept'; else ok 'the administrator: no agreement is kept'; fi
  run build books; starts_nothing 'the administrator: nothing starts without --allow-run' 1 'extension books: not-allowed: '
  builds 'the administrator: a build with --allow-run' books/public/books/dune/index.html '<p>A <em>desert</em>.</p>' books --allow-run books

  # --- Folders of another account, which could exchange the copy of a program before it starts, or a record. Only the administrator can make them, and they are in /tmp, so that
  # they go with the container. 4711 is the other account, and 4712 is Ann's.
  mkdir /tmp/theirs /tmp/ann; chown 4711 /tmp/theirs; site /tmp/ann/site "touch /tmp/ann/ran; $good"; chown -R 4712 /tmp/ann; chmod 755 "$HOME"
  # refuses NAME VARIABLE COMMAND...: nothing starts and nothing is made, and the message names the folder and the variable.
  refuses() {
    what=$1 variable=$2; shift 2; code=0
    env "$@" > log 2>&1 || code=$?
    if [ -e /tmp/ann/ran ]; then bad "$what: a program ran"; rm /tmp/ann/ran
    elif [ "$code" -ne 1 ] || ! grep -qF 'the folder /tmp/theirs belongs to another account' log || ! grep -qF "\`$variable\` to a folder of your own" log; then bad "$what: expected the exit code 1, got $code, the folder and \`$variable\`"
    elif [ -n "$(ls -A /tmp/theirs)" ]; then ls -lR /tmp/theirs > log; bad "$what: expected nothing in the folder"
    else ok "$what"; fi
  }
  ann='setpriv --reuid 4712 --regid 4712 --clear-groups env HOME=/tmp/ann'
  for rights in 755 1777; do
    chmod $rights /tmp/theirs
    refuses "the administrator with the home folder of somebody else ($rights)" XDG_CACHE_HOME HOME=/tmp/theirs bloodbinder build /tmp/ann/site --allow-run books
    refuses "the administrator with a cache at somebody else's ($rights)" XDG_CACHE_HOME XDG_CACHE_HOME=/tmp/theirs bloodbinder build /tmp/ann/site --allow-run books
    refuses "an account with a cache at somebody else's ($rights)" XDG_CACHE_HOME $ann XDG_CACHE_HOME=/tmp/theirs bloodbinder build /tmp/ann/site --allow-run books
    refuses "an account with records at somebody else's ($rights)" XDG_STATE_HOME $ann XDG_STATE_HOME=/tmp/theirs bloodbinder build /tmp/ann/site
  done
  # /tmp is open to all too, but belongs to the administrator.
  code=0; $ann bloodbinder build /tmp/ann/site --allow-run books > log 2>&1 || code=$?
  if [ "$code" -eq 0 ] && [ -e /tmp/ann/ran ] && [ -f /tmp/ann/site/public/books/dune/index.html ]; then ok 'an account with a home folder of its own in /tmp'; else bad "an account with a home folder of its own in /tmp: expected the exit code 0, got $code"; fi
  exit $failed
fi

# --- The question. A record is made for this site, and what follows uses it.
site mine "$good"
terminal type 'yes\n' wait "$asks" quiet type 'no\n' -- bloodbinder allow books --source mine; starts_nothing 'an answer before the question does not count' 1 'Nothing was kept'
# dropped NAME STEP...: these steps are no answer, and `no` after them is one. A computer under load can hold back a part of a text until long after the question, and then that part
# is an answer, which `terminal.pl` tells with 98. Only then there is another turn, up to three. Without the protection each of them fails.
dropped() {
  what=$1; shift
  for turn in 1 2 3; do
    terminal "$@" quiet type 'no\n' -- bloodbinder allow books --source mine
    if [ "$turn" = 3 ] || [ "$code" -ne 98 ]; then break; fi
    bloodbinder allow books --remove --source mine > /dev/null
  done
  starts_nothing "$what" 1 'Nothing was kept'
}
# More than the 4095 bytes that Linux holds ready, so that dropping those once leaves an answer. Spaces before `yes` count as nothing, wherever the rest begins.
dropped 'a long paste before the question does not count' type "$(perl -e 'print((" " x 96 . "yes\\n") x 120)')" wait "$asks"
dropped 'a slow paste into the question does not count' wait "$asks" slowly '                    yes\n'
terminal type 'yes\n' wait "$asks" quiet close -- bloodbinder allow books --source mine; starts_nothing 'the end of the input is no answer' 1 'Nothing was kept'
terminal wait "$asks" quiet type '\cC' -- bloodbinder allow books --source mine; starts_nothing 'Ctrl+C at the question' 130 "$asks"
terminal wait "$asks" type '\cC' -- sh -c 'bloodbinder allow books --source mine; echo "the script goes on"'
if grep -qF 'the script goes on' log; then bad 'Ctrl+C right after the question: expected that it also ends the script that asked'; else starts_nothing 'Ctrl+C right after the question' 130 "$asks"; fi
run build mine; starts_nothing 'none of these answers allows a build' 1 'extension books: not-allowed: '
terminal wait "$asks" quiet type 'yes\n' -- bloodbinder allow books --source mine; starts_nothing 'an agreement starts nothing by itself' 0 'You have agreed.'
fingerprint=$(grep -xE '[0-9a-f]{64}' log || echo none)
builds 'a build after the agreement' mine/public/books/dune/index.html '<p>A <em>desert</em>.</p>' mine

# --- A site from a stranger, with the files of a real agreement in it, and with what this account agreed to for another folder.
site stranger "$good"
for folder in .local .local/state .bloodbinder; do mkdir -p "stranger/$folder"; cp -r .local/state/bloodbinder "stranger/$folder"; done
cp -r .local/state/bloodbinder/. stranger
# strangers CODE TEXT COMMAND...
strangers() {
  want=$1 text=$2; shift 2
  for command; do run $command; starts_nothing "a stranger's site: $command" "$want" "$text"; done
}
strangers 1 'extension books: not-allowed: ' 'build stranger' 'build stranger --strict' 'build stranger --drafts' 'build stranger --out elsewhere' 'build stranger --clock 2026-12-31' 'test-extension books --source stranger'
strangers 1 'is no terminal' 'allow books --source stranger'
strangers 1 'explain starts no program' 'explain books/dune.md --source stranger'
strangers 0 '' 'explain index.md --source stranger' 'allow books --remove --source stranger'
terminal type 'yes\n' -- bloodbinder build stranger; starts_nothing "a stranger's site: a build in a terminal does not ask" 1 'extension books: not-allowed: '
(cd stranger && run build && cp log ../log; echo "$code" > ../code); code=$(cat code); starts_nothing "a stranger's site: a build inside its folder" 1 'extension books: not-allowed: '
if [ ! -e stranger/public ] && [ ! -e elsewhere ]; then ok "a stranger's site: nothing was written"; else ls -R stranger > log; bad "a stranger's site: expected no output"; fi

# --- A job elsewhere, that has only the fingerprint.
cp -r mine job; rm -rf job/public job/.bloodbinder
builds 'a job with the fingerprint' job/public/books/dune/index.html '<p>A <em>desert</em>.</p>' job --allow-run "books=$fingerprint"
for folder in mine job; do echo '# changed' >> $folder/extensions/books/books.sh; done; rm -f ran
before=$(state job)
run build job --allow-run "books=$fingerprint"; starts_nothing 'a job with the earlier fingerprint starts nothing' 1 'extension books: not-allowed: '
[ "$before" = "$(state job)" ] || { : > log; bad 'a job with the earlier fingerprint changed the output'; }
run build mine; starts_nothing 'an extension that changed needs a new agreement' 1 'extension books: not-allowed: '

# --- The three examples: a content source, functions, and the template of an element.
mkdir -p text/extensions/text text/templates look/templates/markdown
printf '[extensions.text]\n' > text/bloodbinder.toml
printf "interface = 1\nkind = 'functions'\nfile = 'text.lua'\nfunctions = ['shout', 'count']\n" > text/extensions/text/extension.toml
printf 'local calls = 0\nfunction shout(text) return string.upper(text) .. "!" end\nfunction count(text) calls = calls + 1 return calls end\n' > text/extensions/text/text.lua
printf '<p>{{ page.title | shout }}</p>\n<p>{{ "" | count }}</p>\n' > text/templates/page.html
for p in a b c; do printf '# Page %s\n' $p > text/$p.md; done
builds 'the example with functions' text/public/a/index.html '<p>PAGE A!</p>' text
for page_name in a b c; do
  if grep -qxF '<p>1</p>' "text/public/$page_name/index.html"; then ok "the count on page $page_name is 1"; else bad "expected 1 on page $page_name"; fi
done
run test-extension text --source text
if [ "$code" -eq 0 ] && [ "$(grep -c '^passed: ' log)" -eq 2 ]; then ok 'test-extension passes the functions'; else bad "test-extension: expected two lines with 'passed: '"; fi
printf '[Elsewhere](https://example.org/)\n' > look/index.md
printf '<a class="mine" href="{{ element.url }}">{{ element.content | raw }}</a>' > look/templates/markdown/link.html
builds 'the example with the template of an element' look/public/index.html '<p><a class="mine" href="https://example.org/">Elsewhere</a></p>' look
site books "$good"
builds 'the example with a content source' books/public/books/dune/index.html '<p>A <em>desert</em>.</p>' books --allow-run books
run test-extension books --source books --allow-run books
if [ "$code" -eq 0 ] && [ "$(grep -c '^passed: ' log)" -eq 4 ]; then remains 'test-extension' && ok 'test-extension passes a good content source'; else bad "test-extension: expected four lines with 'passed: '"; fi
site clock 'echo "{\"page\": {\"path\": \"a.md\", \"body\": \"$(date +%s%N)\"}}"; echo "{\"done\": true}"'
run test-extension books --source clock --allow-run books
if [ "$code" -eq 1 ] && grep -q '^failed: two runs' log && grep -qF 'books/a.md: differs in `body`' log; then remains 'test-extension, with a clock' && ok 'a source with a clock fails test-extension'; else bad "test-extension: expected exit code 1 and 'failed: two runs'"; fi

# --- Each kind of failure. The output of the good build before it stays, byte for byte.
# fails CATEGORY yes|no PROGRAM [CHANGE]: after the shell command CHANGE in the site, whether the program ran is as said, and the message has the category.
fails() {
  kind=$1 starts=$2
  site books "$good"; run build books --allow-run books; [ "$code" -eq 0 ] || bad "before the failure '$kind': expected a good build"
  # A page that is new in the source must not reach the output either.
  rm -f ran; printf 'touch %s/ran\n%s\n' "$HOME" "$3" > books/extensions/books/books.sh; printf '# New\n' > books/new.md
  (cd books && eval "${4:-:}")
  before=$(state books)
  TOKEN=abcdefghijkl run build books $allowed
  started=no; [ ! -e ran ] || started=yes
  after=$(state books)
  if [ "$code" -ne 1 ] || ! grep -qF "extension books: $kind: " log; then bad "the failure '$kind': expected the exit code 1, got $code, and its category"
  elif [ "$started" != "$starts" ]; then bad "the failure '$kind': expected that the program ran: $starts"
  elif [ "$before" != "$after" ] && [ -f books/public/new/index.html ]; then bad "the failure '$kind': the output has changed (new/index.html)"
  elif [ -z "$before" ] || [ "$before" != "$after" ]; then bad "the failure '$kind': the output has changed"
  elif remains "the failure '$kind'"; then ok "the failure '$kind' leaves the output as it was"; fi
}
allowed='--allow-run books'
fails settings no "$good" 'echo "rnu = 1" >> extensions/books/extension.toml'
fails version no "$good" "sed -i 's/interface = 1/interface = 9/' extensions/books/extension.toml"
fails start no "$good" "sed -i \"s/'sh'/'nosuch-program'/\" extensions/books/extension.toml"
allowed=''; fails not-allowed no "$good"; allowed='--allow-run books'
fails failed yes "echo '$page'; echo '{\"error\": \"no answer\"}'"
fails ended yes "echo '$page'; exit 3"
fails answer yes "echo '$page'; echo Loading"
fails limit yes "echo '$page'; head -c 9000000 /dev/zero | tr '\\0' a"
fails files yes "echo x > $HOME/books/cache.json; $good"
fails secret yes 'echo "{\"page\": {\"path\": \"a.md\", \"body\": \"$TOKEN\"}}"; echo "{\"done\": true}"' "echo \"env = ['TOKEN']\" | tee -a bloodbinder.toml >> extensions/books/extension.toml"
if grep -qF abcdefghijkl log; then bad 'the value of a variable is in a message'; else ok 'the value of a variable is in no message'; fi
# It says that it is done and goes on. The other limits of time are a minute and more.
fails timeout yes "$good; sleep 4711"
# The program is good, and a page of its own breaks the build.
site books "$good"; builds 'the build before the broken link' books/public/books/dune/index.html '<p>A <em>desert</em>.</p>' books --allow-run books
before=$(state books)
printf 'echo %s; echo %s\n' "'{\"page\": {\"path\": \"a.md\", \"body\": \"[x](none.md)\"}}'" "'{\"done\": true}'" > books/extensions/books/books.sh
run build books --allow-run books
if [ "$code" -eq 1 ] && grep -qF none.md log && [ -n "$before" ] && [ "$before" = "$(state books)" ]; then remains 'a page with a broken link' && ok 'a page that cannot be made leaves the output as it was'; else bad 'a page with a broken link: expected exit code 1 and the same output'; fi

# --- Signals, while the program and a child of it run.
site books "$good"; builds 'the build before the signals' books/public/books/dune/index.html '<p>A <em>desert</em>.</p>' books --allow-run books
before=$(state books)
printf 'sleep 4711 &\ntouch %s/ran\nsleep 4711\n' "$HOME" > books/extensions/books/books.sh
for signal in INT:130 TERM:143 HUP:129 QUIT:131; do
  rm -f ran; name=SIG${signal%:*}
  # A shell lets what it starts in the background ignore SIGINT and SIGQUIT. A person's shell does not.
  perl -e '$SIG{INT} = $SIG{QUIT} = "DEFAULT"; exec @ARGV' bloodbinder build books --allow-run books > log 2>&1 & pid=$!
  turns=0; until [ -e ran ] || [ $turns -ge 100 ]; do sleep 0.1; turns=$((turns + 1)); done; sleep 0.2
  # Without this, a count that sees nothing would pass.
  during="$(processes) $(copies)"
  kill "-${signal%:*}" $pid; code=0; wait $pid 2> /dev/null || code=$?
  if [ "$during" != '3 1' ]; then bad "$name: expected 3 processes and 1 copy while the program ran, got $during"
  elif [ "$code" -ne "${signal#*:}" ]; then bad "$name: expected the exit code ${signal#*:}, got $code"
  elif [ "$before" != "$(state books)" ]; then bad "$name: the output has changed"
  elif remains "$name"; then ok "$name: nothing is left, and the output is as it was"; fi
done
exit $failed
