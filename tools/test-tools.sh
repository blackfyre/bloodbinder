#!/bin/sh
# Shows that the checks can fail: makes one deliberate mistake at a time in a copy of the project and expects the right part of
# tools/check.sh to refuse it with the right message. Then does the same for the scripts that follow Blood's releases.
# tools/test-tools.sh GROUP... runs only some groups of cases, --list prints their names.
# shellcheck disable=SC2059,SC2329 # the text to print holds the line breaks; functions are called by name
set -eu
# Each group with the number of its cases, written down so that a case that never ran is noticed.
groups='sources:106 build:6 highlight:11 text:6 built_in:16 release:19 spikes:2 look:8 links:2 docs:13 extensions:10 trial:36 versions:6'
names=$(for group in $groups; do printf '%s ' "${group%:*}"; done)
[ "${1:-}" != --list ] || { echo "$names"; exit 0; }
# shellcheck disable=SC2086 # one word per group
[ $# -gt 0 ] || set -- $names
for group; do
  case " $names" in *" $group "*) ;; *) echo "unknown group '$group'; the groups are: $names" >&2; exit 2 ;; esac
done
chosen=" $* "
runs() { case "$chosen" in *" $1 "*) ;; *) return 1 ;; esac; }
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
base="${XDG_CACHE_HOME:-$HOME/.cache}/bloodbinder"
mkdir -p "$base"
work=$(mktemp -d "$base/test.XXXXXX")
export BLOODBINDER_CACHE_VOLUME="bloodbinder-test-$$"
trap 'rm -rf "$work"; podman volume rm "$BLOODBINDER_CACHE_VOLUME" > /dev/null 2>&1 || :' EXIT
(cd "$root" && git ls-files -co --exclude-standard -z | tar --null -T - -cf "$work/files.tar")
# Built once, before the groups ask for them together. The groups "sources" and "trial" need no container.
for group; do case "$group" in sources|trial) ;; *) "$root/dev" true; break ;; esac; done
if runs look || runs links; then "$root/tools/look.sh" --image > /dev/null; fi

ok() { echo "ok    $1"; }
bad() { echo "FAIL  $1"; sed 's/^/      /' "$2"; echo "$1" >> "$work/failed"; }
fresh() { rm -rf "$1"; mkdir -p "$1"; tar -xf "$work/files.tar" -C "$1"; }

# mistake PART TEXT CHANGE: after the shell command CHANGE in a fresh copy, PART fails and its output has TEXT.
mistake() {
  copy="$work/$1"; log="$work/$1.log"; name="$1 notices: $3"
  fresh "$copy"
  (cd "$copy" && eval "$3")
  begin=$(date +%s)
  if BLOODBINDER_ROOT="$copy" "$root/tools/check.sh" "$1" > "$log" 2>&1; then bad "$name (passed)" "$log"
  elif grep -qF -- "$2" "$log"; then ok "$name ($(($(date +%s) - begin)) s)"
  else bad "$name (without '$2')" "$log"; fi
}
# expect NAME CODE TEXT COMMAND...: COMMAND ends with CODE and its output has TEXT.
expect() {
  name=$1 want=$2 text=$3; shift 3
  log=$(mktemp "$work/expect.XXXXXX"); code=0
  "$@" > "$log" 2>&1 || code=$?
  if [ "$code" = "$want" ] && grep -qF -- "$text" "$log"; then ok "$name"; else bad "$name (exit $code)" "$log"; fi
}

# A curl and a gh of our own: these checks must not depend on GitHub or on what Blood released.
mkdir "$work/bin"
cat > "$work/bin/curl" <<'END'
#!/bin/sh
for last; do :; done
case "$last" in
  */releases/latest) [ -n "$LATEST" ] || exit 6; printf '%s' "https://github.com/anomalyco/blood/releases/tag/$LATEST" ;;
  */SHA256SUMS.txt) while [ "$1" != -o ]; do shift; done; echo "$SUMS" > "$2"; printf '%s' "$ANSWER" ;;
  */tag/*) [ -z "$NO_RELEASE" ] || exit 22 ;;
esac
END
cat > "$work/bin/gh" <<'END'
#!/bin/sh
case "$1" in api) [ -z "$ISSUES" ] || printf '%s\n' $ISSUES ;; *) echo "gh $1 $2 $3" ;; esac
END
chmod +x "$work/bin/curl" "$work/bin/gh"
faked() { env PATH="$work/bin:$PATH" XDG_CACHE_HOME="$work/cache" "$@"; }
# schemas NAME CODE TEXT NOW [THEN]: tools/check-schemas.pl ends with CODE and its output has TEXT, in a copy of schemas/ in which NOW was done after the
# release v9.0.0, and THEN before it. Both are Perl. `edit { ... } FILES` changes the JSON of each of these files in $_.
cat > "$work/Edit.pm" <<'END'
package Edit;
use strict; use warnings; use JSON::PP; use Exporter 'import';
our @EXPORT = qw(edit write_file);
sub write_file { my ($path, $text) = @_; open my $out, '>', $path or die "$path: $!"; print $out $text; close $out or die }
sub edit(&@) {
  my ($change, @files) = @_;
  for my $file (map { glob } @files) {
    open my $in, '<', $file or die "$file: $!"; local $/;
    local $_ = JSON::PP->new->utf8->decode(scalar <$in>);
    $change->();
    write_file($file, JSON::PP->new->utf8->canonical->encode($_));
  }
  die 'no file' unless @files;
}
1;
END
schemas() {
  copy=$(mktemp -d "$work/schemas.XXXXXX"); cp -r "$root/schemas" "$copy"
  prepared=0
  # In a hook, Git names its repository in the environment, and the release would be made there.
  # shellcheck disable=SC2046 # one word per name
  (unset $(git rev-parse --local-env-vars); cd "$copy" && perl -I "$work" -MEdit -MFile::Copy -e "${5:-1}" && git init -q . && git add . &&
    git -c user.name=test -c user.email=test@example.org -c commit.gpgsign=false commit -q -m test && git tag --no-sign v9.0.0 &&
    perl -I "$work" -MEdit -MFile::Copy -MFile::Path=remove_tree -e "$4") > "$copy.log" 2>&1 || prepared=$?
  if [ "$prepared" = 0 ]; then expect "schemas: $1" "$2" "$3" perl "$root/tools/check-schemas.pl" "$copy"; else bad "schemas: $1 (not prepared)" "$copy.log"; fi
}
pin=$(sed -n 's/^ARG BLOOD_VERSION=//p' "$root/container/Containerfile")

runs sources && {
  mistake pins 'workspace.blood pins' "sed -i 's/toolchain: \".*\"/toolchain: \"0.0.1\"/' workspace.blood"
  mistake pins 'container/Containerfile pins' "sed -i 's/^ARG BLOOD_VERSION=.*/ARG BLOOD_VERSION=0.0.1/' container/Containerfile"
  mistake pins 'spikes/theme/package.blood pins' "sed -i '/toolchain/d' spikes/theme/package.blood"
  mistake imports "package 'md' may not be used" "echo 'fn f() { md.parse() }' >> src/main.blood"
  for use in 'std.sys.Stdio.eprintln(\"x\")' 'std.os.print(\"x\")' 'dbg(1)' 'std.io.StdoutWriter.new()' 'let w = std.sys.Stdio' 'dbg (1)'; do
    mistake imports 'only src/terminal.blood may write to the terminal' "echo \"fn f() { $use }\" >> src/explain.blood"
  done
  mistake imports "only src/agreement.blood may be in the namespace 'agreement'" "echo 'namespace agreement' > src/agreed.blood"
  for use in 'std.sys.Process.start(c)' 'provide { std.sys.SystemProcess } { }' 'let c = std.sys.Command { }'; do
    mistake imports 'only src/programs.blood may start or end a process' "echo \"fn f() { $use }\" >> src/main.blood"
  done
  # What can start a program is not known by two words only: everything of the library that reaches the system has to be on the list.
  for use in 'std.sys.spawn_io(std.sys.command(\"x\"), o)' 'std.os.execve(a, b, c)' 'std.net.connect(a)' 'std.sys.System.run(c)' 'let s = std.sys' 'std . r#os . execve(a)'; do
    mistake imports 'is not on the list of what this file may use of the system' "echo \"fn f() needs { std.sys.Fs } { $use }\" >> src/explain.blood"
  done
  mistake imports 'src/explain.blood:' "printf 'fn f() { std.\n  os.\n  execve(a) }\n' >> src/explain.blood"
  mistake imports '`std.os.Libc` is not on the list' "echo 'fn f() needs { std.os.Libc } { }' >> src/explain.blood"
  mistake imports 'may have no second name here' "echo 'fn f() { let s = std; s.os.execve(a) }' >> src/explain.blood"
  for use in 'extern fn system(c: *u8) -> i32' '@export fn f() { }' 'namespace std.os'; do
    mistake imports 'no function of the system may be declared' "echo '$use' >> src/explain.blood"
  done
  mistake imports 'no function of the system may be declared or linked' "sed -i 's/ffi: Ffi { }/ffi: Ffi { link: [Link { name: \"c\" }] }/' package.blood"
  mistake imports 'no function of the system may be declared or linked' "sed -i 's/deps: \[/ffi: Ffi { }, &/' packages/highlight/package.blood"
  for name in /dev/stderr /dev//stderr /dev/tty /dev/fd/2 /proc/self/fd/1; do
    mistake imports 'only src/terminal.blood may open the terminal by its name' "echo 'fn f() { std.sys.Fs.write(\"$name\", b) }' >> src/explain.blood"
  done
  mistake imports "package 'regex' may not be used" "echo 'fn f() { regex.compile() }' > src/content.blood"
  mistake imports "package 'md' may not be used" "printf '%s\n' 'fn f() { g(\"\${md.parse(\"x\")}\") }' >> src/main.blood"
  mistake imports "package 'md' may not be used" "printf '%s\n' 'fn f() { g(\"\${if a { \"x\" } else { md.parse(\"\${b}\") }}\") }' >> src/main.blood"
  mistake imports "package 'md' may not be used" "printf '%s\n' '\"#, md.parse(\"x\"))' >> src/main.blood"
  fresh "$work/text"
  printf '%s\n' 'const A: str = "https://yaml.org" // like md.parse' "const B: str = r#\"a \"md.x\" b\"#" >> "$work/text/src/main.blood"
  expect 'imports accepts the names of packages in text and comments' 0 'source files' perl "$root/tools/check-imports.pl" "$work/text"
  mistake imports "package 'http' is not on the list" "sed -i 's/deps: \[/&Dep { name: \"http\", source: .Blood }, /' package.blood"
  mistake imports 'could not read the name' "sed -i 's/deps: \[/&Dep { source: .Git { url: \"x\" }, name: \"http\" }, /' package.blood"
  expect 'workflow accepts the file as it is' 0 'runs every part and every group of cases once' "$root/tools/check.sh" workflow
  mistake workflow "part 'chroma': expected it in exactly one job, got 0" "sed -i 's/ chroma / /' .github/workflows/check.yml"
  mistake workflow "group 'trial': expected it in exactly one job, got 0" "sed -i 's/trial versions/versions/' .github/workflows/check.yml"
  mistake workflow "expected 'needs: [parts, cases]'" "sed -i 's/needs: .*/needs: [parts]/' .github/workflows/check.yml"
  mistake workflow "expected 'if: always()'" "sed -i '/if: always()/d' .github/workflows/check.yml"
  mistake workflow "got 'if: github.event_name" "sed -i \"/name: Expect that/a\\        if: github.event_name == 'push'\" .github/workflows/check.yml"
  mistake workflow "got 'continue-on-error: true'" "sed -i 's/fail-fast: false/&\n    continue-on-error: true/' .github/workflows/check.yml"
  mistake workflow "got 'exclude: [{ parts: look }]'" "sed -i 's/fail-fast: false/&\n      exclude: [{ parts: look }]/' .github/workflows/check.yml"
  mistake workflow "got 'contents: write'" "sed -i 's/contents: read/contents: write/' .github/workflows/check.yml"
  mistake workflow "got 'pull_request_target:'" "sed -i 's/^  pull_request:/  pull_request_target:/' .github/workflows/check.yml"
  mistake workflow "another name than that of the job 'check'" "sed -i 's/^  files:/  check:/' .github/workflows/release.yml"
  mistake workflow "expected 'fetch-depth: 0'" "sed -i '/fetch-depth: 0/d' .github/workflows/check.yml"
  # No result is no success.
  mistake schemas 'found no tag vX.Y.Z of a release' "git init -q . && git add . && git -c user.name=test -c user.email=test@example.org -c commit.gpgsign=false commit -q -m test"
  mistake schemas 'expected the top of a Git repository' "rm -rf .git"
  # The rows of the table in decision 4 of openspec/changes/archive/2027-01-01-extensions/design.md, first what a program gets, then what it gives.
  request=schemas/content-source-1/request.json answer=schemas/content-source-1/answer.json same='5 schemas and 59 examples; 5 of them compared with v9.0.0'
  # shellcheck disable=SC2016 # the changes are Perl
  {
    git init -q --bare "$work/elsewhere.git"
    page='$_->{q($defs)}{page}' theme='edit { $_->{properties}{theme} = { type => "string" } } "'$request'"; edit { $_->{theme} = "dark" } "schemas/content-source-1/request/valid/*";'
    schemas 'nothing changed' 0 "$same" '1' &
    schemas 'a field added to the request' 0 "$same" "$theme" &
    schemas 'a field removed from the request' 1 'request.json: `language` was removed, compared with v9.0.0' 'edit { delete $_->{properties}{language} } "'$request'"' &
    schemas 'a field renamed in the request' 1 'request.json: `language` was removed' 'edit { $_->{properties}{lang} = delete $_->{properties}{language} } "'$request'"' &
    schemas 'another type in the request' 1 'request.json: `drafts` changed its type' 'edit { $_->{properties}{drafts}{type} = ["boolean", "string"] } "'$request'"' &
    schemas 'another limit in the request' 1 "request.json: \`name\` changed 'pattern'" 'edit { $_->{properties}{name}{pattern} = "^[a-z][a-z0-9-]{0,99}\$" } "'$request'"' &
    schemas 'a limit in the request that is gone' 1 "request.json: \`site_folder\` changed 'pattern'" 'edit { delete $_->{properties}{site_folder}{pattern} } "'$request'"' &
    schemas 'a field of the request that is always there now' 0 "$same" 'edit { push @{ $_->{required} }, "theme" } "'$request'"; edit { $_->{theme} = "dark" } "schemas/content-source-1/request/valid/*"' "$theme" &
    schemas 'a field of the request that can be missing now' 1 'request.json: `time` was always there and no longer is' 'edit { pop @{ $_->{required} } } "'$request'"' &
    schemas 'forms that exclude each other in the request' 1 'oneOf: this tool cannot compare it in what an extension gets' 'edit { $_->{properties}{look} = { oneOf => [{ type => "string" }, { type => "null" }] } } "'$request'"' &
    schemas 'a new type for what a function gets' 1 'arguments.json: `[]` changed its type' 'edit { push @{ $_->{q($defs)}{value}{anyOf}[0]{type} }, "null" } "schemas/functions-1/arguments.json"' &
    schemas 'a field added to the answer' 0 "$same" 'edit { '"$page"'{properties}{author} = { type => "string" } } "'$answer'"' &
    schemas 'a field added to the answer that is needed' 1 'answer.json: `page.author` is needed now' 'edit { '"$page"'{properties}{author} = { type => "string" }; push @{ '"$page"'{required} }, "author" } "'$answer'"' &
    schemas 'a field removed from the answer' 1 'answer.json: `page.weight` was removed' 'edit { delete '"$page"'{properties}{weight} } "'$answer'"' &
    schemas 'a field removed from an answer that takes any field' 1 'answer.json: `page.weight` was removed' 'edit { delete '"$page"'{properties}{weight}; delete '"$page"'{additionalProperties} } "'$answer'"' &
    schemas 'a field renamed in the answer' 1 'answer.json: `page.weight` was removed' 'edit { '"$page"'{properties}{order} = delete '"$page"'{properties}{weight} } "'$answer'"' &
    schemas 'another type in the answer' 1 'answer.json: `page.weight` could be of the type integer and no longer can' 'edit { '"$page"'{properties}{weight}{type} = "string" } "'$answer'"' &
    schemas 'a wider type in the answer' 0 "$same" 'edit { '"$page"'{properties}{weight}{type} = "number" } "'$answer'"' &
    schemas 'a new limit in the answer' 1 'answer.json: `page.title` could be longer' 'edit { '"$page"'{properties}{title}{maxLength} = 200 } "'$answer'"' &
    schemas 'another pattern in the answer' 1 'answer.json: `page.date` has another pattern' 'edit { '"$page"'{properties}{date}{pattern} = "^[0-9-]+\$" } "'$answer'"' &
    schemas 'another pattern beside the old one' 0 "$same" 'edit { my $d = '"$page"'{properties}; $d->{date} = { type => "string", anyOf => [{ pattern => $d->{date}{pattern} }, { pattern => "^[0-9]{4}\$" }] } } "'$answer'"' &
    schemas 'a field of the answer that is needed now' 1 'answer.json: `page.title` is needed now' 'edit { push @{ '"$page"'{required} }, "title" } "'$answer'"' &
    schemas 'a message that is gone' 1 'answer.json: the message with `warning` fits no form any more' 'edit { splice @{ $_->{oneOf} }, 1, 1 } "'$answer'"' &
    schemas 'a second form for an old message' 1 'answer.json: the message could fit more than one form now' 'edit { push @{ $_->{oneOf} }, { type => "object", required => ["error"], properties => { error => { type => "string" }, code => { type => "integer" } } } } "'$answer'"' &
    schemas 'a type that a function can no longer return' 1 'result.json: the message of the type boolean fits no form any more' 'edit { pop @{ $_->{q($defs)}{value}{anyOf}[0]{type} } } "schemas/functions-1/result.json"' &
    schemas 'a key of extension.toml that is needed now' 1 'extension.json: `env` is needed now' 'edit { push @{ $_->{oneOf}[1]{required} }, "env" } "schemas/extension.json"' &
    wait

    # A new version is a folder with a higher number, which its request and extension.json name too.
    second='system("cp", "-r", "schemas/content-source-1", "schemas/content-source-2") and die; edit { $_->{interface} = 2 } "schemas/content-source-2/request/*/*"; unlink glob "schemas/extension/invalid/extension-for-a-newer*";
      edit { $_->{properties}{interface}{const} = 2; delete $_->{properties}{drafts} } "schemas/content-source-2/request.json";
      edit { my $new = JSON::PP->new->decode(JSON::PP->new->encode($_->{oneOf}[1])); $new->{properties}{interface}{const} = 2; push @{ $_->{oneOf} }, $new } "schemas/extension.json";'
    schemas 'a field removed in a new version' 0 '5 of them compared with v9.0.0' "$second" &
    schemas 'a field removed in the old version beside a new one' 1 'content-source-1/request.json: `drafts` was removed' "$second"'edit { delete $_->{properties}{drafts} } "'$request'"' &
    schemas 'a new version in place of the old one' 0 'schemas/content-source-1 is gone since v9.0.0, and schemas/content-source-2 is there' "$second"'remove_tree("schemas/content-source-1"); edit { splice @{ $_->{oneOf} }, 1, 1 } "schemas/extension.json"; edit { $_->{interface} = 2 if $_->{kind} eq "content-source" } "schemas/extension/valid/*", "schemas/extension/refused/*"' &
    schemas 'a new folder whose messages name the old version' 1 'content-source-2/request.json: `interface`: expected const 2' "$second"'edit { $_->{properties}{interface}{const} = 1 } "schemas/content-source-2/request.json"' &
    schemas 'a version that is gone' 1 'schemas/functions-1: was removed since v9.0.0, and there is no higher version' 'remove_tree("schemas/functions-1")' &
    schemas 'a version number that was given before' 1 'schemas/functions-1: expected a higher number than 2' 'system("cp", "-r", "schemas/functions-2", "schemas/functions-1") and die' \
      'rename "schemas/functions-1", "schemas/functions-2" or die; edit { $_->{oneOf}[0]{properties}{interface}{const} = 2 } "schemas/extension.json"' &
    schemas 'a schema that is gone' 1 'answer.json: was removed since v9.0.0' 'unlink "'$answer'"' &

    # What cannot be read or understood is no success.
    schemas 'a release without schemas' 0 'v9.0.0 has no schemas, so there is nothing to compare them with' 'rename "kept", "schemas" or die' 'rename "schemas", "kept" or die' &
    schemas 'no tag of a release' 1 'found no tag vX.Y.Z of a release' 'system "git tag -d v9.0.0"' &
    schemas 'a tag without its commit' 1 'cannot read the tag' 'chomp(my $o = `git rev-parse HEAD`); $o =~ s{^..}{.git/objects/$&/}; unlink $o or die' &
    schemas 'a tag without its files' 1 'cannot read the files of v9.0.0' 'chomp(my $o = `git rev-parse HEAD^{tree}`); $o =~ s{^..}{.git/objects/$&/}; unlink $o or die' &
    schemas 'a tag without one of the schemas' 1 'v9.0.0: cannot read schemas/extension.json' 'chomp(my $o = `git rev-parse HEAD:schemas/extension.json`); $o =~ s{^..}{.git/objects/$&/}; unlink $o or die' &
    schemas 'a release whose schema is no JSON' 1 'v9.0.0: schemas/content-source-1/answer.json: expected' 'copy("kept", "'$answer'") or die' 'copy("'$answer'", "kept") or die; write_file("'$answer'", "{")' &
    # What was released later, and what could show another release than the last one.
    commit='system("git add -A . && git -c user.name=test -c user.email=test\@example.org -c commit.gpgsign=false commit -q -m later && git tag --no-sign v9.0.1") and die;'
    cut='edit { delete $_->{properties}{language} } "'$request'";'
    schemas 'a break in the commit of the newest tag' 1 '`language` was removed, compared with v9.0.0' "$cut$commit" &
    schemas 'a break after the commit of the newest tag' 1 '`language` was removed, compared with v9.0.1' "write_file('later', '');$commit$cut" &
    schemas 'a release that lost the schemas' 1 'v9.0.1 has no schemas, and v9.0.0 before it has some' 'rename "schemas", "kept" or die;'"$commit"'rename "kept", "schemas" or die' &
    schemas 'tags that Git would show in columns' 1 '`language` was removed, compared with v10.0.0' "$cut"'system "git config column.ui always,row; git tag --no-sign v8.0.0; git tag --no-sign v10.0.0; git -c user.name=test -c user.email=test\@example.org -c commit.gpgsign=false commit -q --allow-empty -m later"' &
    schemas 'a release that was replaced in this clone' 1 '`language` was removed, compared with v9.0.0' "$cut"'system(q(git replace $(git rev-parse HEAD:'$request') $(git hash-object -w '$request'))) and die' &
    (export GIT_DIR="$work/elsewhere.git"; schemas 'the repository of a hook' 1 '`language` was removed, compared with v9.0.0' "$cut") &
    schemas 'a word that the tool does not know' 1 "this tool does not know 'format' of JSON Schema" 'edit { '"$page"'{properties}{title}{format} = "date" } "'$answer'"' &
    schemas 'a name that is there twice' 1 "the name 'type' is there twice" 'write_file("'$answer'", q({"type": "object", "type": "string"}))' &
    schemas 'a file that nobody knows' 1 'schemas/theme.json: this tool does not know what it is' 'write_file("schemas/theme.json", "{}")' &
    wait

    # The examples say the same as the schemas.
    schemas 'a good example that its schema does not allow' 1 'smallest-source.jsonl: expected that schemas/content-source-1/answer.json allows it: line 1' 'write_file("schemas/content-source-1/answer/valid/smallest-source.jsonl", qq({"page": {}}\n))' &
    schemas 'a good example without a line' 1 'smallest-source.jsonl: expected at least one line' 'write_file("schemas/content-source-1/answer/valid/smallest-source.jsonl", "")' &
    schemas 'a line break at the end of a date' 1 '`page.date` does not fit the pattern' 'write_file("schemas/content-source-1/answer/valid/smallest-source.jsonl", q({"page": {"path": "a.md", "date": "2026-12-31\n"}}))' &
    schemas 'a bad example that its schema allows' 1 'unknown-field.answer.jsonl: expected that schemas/content-source-1/answer.json does not allow it' 'write_file("schemas/content-source-1/answer/invalid/unknown-field.answer.jsonl", qq({"done": true}\n))' &
    wait
  }
} > "$work/sources.out" &
runs build && {
  mistake check 'type_mismatch' "echo 'pub const WRONG: str = 1' >> src/main.blood"
  mistake check 'type_mismatch' "echo 'pub const WRONG: str = 1' >> packages/highlight/src/highlight.blood"
  mistake test 'assert failed' "sed -i 's/== \"bloodbinder/== \"other/' src/main_tests.blood"
  mistake test 'assert failed' "sed -i 's/== \"/== \"9/' packages/highlight/src/highlight_tests.blood"
  # One byte after the end of a block of memory is read. Without the address checks, this test passes.
  # shellcheck disable=SC2016 # the text is for the shell that makes the mistake
  mistake addresses 'heap-buffer-overflow' 'sed -i "s/^    ffi: Ffi { }/    ffi: Ffi { symbols: [\"malloc\"] }/" package.blood
    printf "%s\n" "extern service Memory { fn malloc(size: u64) -> u64 = \"malloc\" }" "test \"reads too far\" { provide { std.Unsafe, Memory } { assert std.ffi.Ptr.read<u8>(std.ffi.Ptr.from_raw<u8>(Memory.malloc(8) + 8)) < 255 || true } }" >> src/main_tests.blood'
  mistake lint 'needless_clone' "printf 'fn f(a: str) -> str { let b = a.clone()\n b.clone() }\n' >> src/main.blood"
} > "$work/build.out" &
runs highlight && {
  mistake openspec 'FAIL  openspec' "sed -i 's/SHALL/will/g' openspec/specs/blood-tracking/spec.md"
  mistake chroma 'expected the table above' "sed -i 's/ n -= 1/ n = 0/' packages/highlight/src/engine.blood"
  mistake chroma 'expected this line with the languages to ship' "sed -i 's/^1C Enterprise, //' packages/grammars/README.md"
  mistake chroma 'http.short:1: Chroma has NameTag' "sed -i 's/NameFunction/NameTag/' packages/grammars/tests/http.short.expected"
  mistake chroma 'XML: expected at least one test file' "rm packages/grammars/tests/xml.*"
  mistake chroma 'tests/htlm.page: expected a name' "for f in actual expected; do mv packages/grammars/tests/html.page.\$f packages/grammars/tests/htlm.page.\$f; done"
  mistake chroma 'expected the unchanged file' "sed -i 's/Keyword/Name/' packages/grammars/chroma/go.xml"
  mistake commonmark 'expected exactly the examples that differ' "sed -i '/^| 611 /d' docs/commonmark.md"
  mistake commonmark 'expected one or more reasons' "sed -i '/^| 611 /s/links |$/Typo-1 |/' docs/commonmark.md"
  mistake commonmark 'expected an explanation' "sed -i '/^| 611 /s/links |$/typo |/' docs/commonmark.md"
  mistake commonmark 'expected exactly the examples that differ' "sed -i 's/<blockquote/<quote/' src/markdown/render.blood"
} > "$work/highlight.out" &
runs text && {
  # A rule that takes text and gives no token for it, and an engine that ends lines in other places.
  mistake random 'does not keep the text' "perl -0pi -e 's/(<rule pattern=\"\\\\n\">)\\s*<token type=\"Text\"\\/>/\\1/g' packages/grammars/own/http.xml"
  mistake random 'texts are plain text' "sed -i 's/STEPS_PER_BLOCK: u64 = [0-9_]*/STEPS_PER_BLOCK: u64 = 5/; s/STEPS_PER_BYTE: u64 = [0-9_]*/STEPS_PER_BYTE: u64 = 0/' packages/highlight/src/*.blood"
  mistake random 'lines, got' "sed -i \"s/ || (bytes\\[i\\] == '.r' \&\& !half)//\" packages/highlight/src/highlight.blood"
  mistake example 'expected that its example prints' "sed -i 's/^Keyword /Text /' packages/highlight/README.md"
  mistake example 'expected that its example builds' "sed -i 's/pub fn Theme.css/priv fn Theme.css/' packages/highlight/src/theme.blood"
  mistake random 'the HTML has another text' "sed -i 's/.replace(\"<\", \"&lt;\")//' packages/highlight/src/html.blood"
} > "$work/text.out" &
runs built_in && {
  mistake grammars 'its origin and licence are unknown' "cp packages/grammars/chroma/go.xml packages/grammars/chroma/new.xml"
  mistake grammars 'expected the notice' "rm packages/grammars/notices/pygments.txt"
  mistake grammars "needs the notice 'pygments'" "sed -i 's/chroma pygments/chroma/' packages/grammars/origins.tsv"
  mistake grammars 'there is no file' "rm packages/grammars/chroma/go.xml"
  mistake built_in 'src/built_in/grammars.blood: is not what' "sed -i 's/Keyword/Name/' packages/grammars/chroma/go.xml"
  mistake built_in 'src/built_in/notices.blood: is not what' "sed -i 's/2017/2018/' packages/grammars/notices/chroma.txt"
  mistake built_in 'src/built_in/look.blood: is not what' "mkdir -p built-in/templates && echo x > built-in/templates/new.html"
  mistake built_in 'src/built_in/licences.blood: is not what' "echo x >> licences/musl.txt"
  mistake licences 'licences/musl.txt: is not the file' "echo x >> licences/musl.txt"
  mistake licences 'UNICODE-LICENSE.txt, which is not on the list' "sed -i '/unicode/d' licences/list.tsv"
  mistake command 'FAIL  a wrong command' "sed -i 's/; 2 },\$/; 1 },/' src/main.blood"
  mistake built_in 'src/built_in/look.blood: is not what' "echo '// more' >> src/built_in/look.blood"
  mistake built_in 'does not make this file' "echo 'fn f() { md.parse() }' > src/built_in/more.blood"
  mistake built_in 'expected a file in templates or style' "echo x > built-in/new.html"
  mistake built_in 'expected text in UTF-8' "mkdir -p built-in/style && printf '\\355\\240\\200' > built-in/style/new.css"
  mistake built_in "Can't stat" "rm -r built-in"
} > "$work/built_in.out" &
runs release && {
  # One release, and copies of its files with one mistake each. The checksums are made again, so that they are not what fails.
  copy="$work/release"; fresh "$copy"
  files() { rm -rf "$copy/changed"; cp -r "$copy/out/release" "$copy/changed"; }
  tried() { (cd "$copy/changed" && sha256sum bloodbinder* > SHA256SUMS); BLOODBINDER_ROOT="$copy" "$root/tools/check-release.sh" "$copy/changed"; }
  program="$copy/changed/bloodbinder-linux-x86_64"
  # As a Blood release that is tried could leave the copy: with a link to another folder, and with a program that Git would run.
  mkdir "$work/elsewhere"; ln -s "$work/elsewhere" "$copy/out"
  expect 'a release is not made through a link' 1 'expected a folder with files, without links' env BLOODBINDER_ROOT="$copy" "$root/tools/release.sh"
  rm "$copy/out"; git init -q "$copy"; git -C "$copy" config core.fsmonitor "touch $work/git-ran"
  expect 'the files of a release are made' 0 'bloodbinder-linux-x86_64-image.tar' env BLOODBINDER_ROOT="$copy" "$root/tools/release.sh"
  if [ -e "$work/git-ran" ]; then bad 'a release runs no program that the copy names' /dev/null; else ok 'a release runs no program that the copy names'; fi
  files; expect 'the files of a release pass' 0 'ok    container image with podman: all files belong to the user who started it' tried
  files; echo >> "$program"
  expect 'release notices a changed file' 1 'FAIL  checksum of bloodbinder-linux-x86_64' env BLOODBINDER_ROOT="$copy" "$root/tools/check-release.sh" "$copy/changed"
  expect 'release notices an image with another program' 1 'FAIL  container image: expected the released program and nothing else' tried
  expect 'release notices a list for another program' 1 'the checksum is another one' tried
  files; sed -i '/relatedSpdxElement/s/"SPDXRef-musl"/"SPDXRef-other"/' "$program.spdx.json"
  expect 'release notices a part that is not on the list' 1 "contains 'musl', which is not on the list" tried
  files; sed -i "/\"versionInfo\"/s/\"$pin\"/\"0.0.1\"/" "$program.spdx.json"
  expect 'release notices a part with another version' 1 'is not what tools/parts.pl makes' tried
  image="$work/image"; mkdir "$image"
  files; tar -xf "$program-image.tar" -C "$image"; chmod u+w "$image"/*.tar
  for layer in "$image"/*.tar; do tar -rf "$layer" -C "$copy" README.md; done
  (cd "$image" && tar -cf "$program-image.tar" -- *)
  expect 'release notices another file in the image' 1 'FAIL  container image: expected the released program and nothing else' tried
  files; sed -i 's,"localhost/bloodbinder:[^"]*",&\,"localhost/other:1",' "$image/manifest.json"; (cd "$image" && tar -cf "$program-image.tar" -- *)
  expect 'release does not load an image with another name' 1 'FAIL  container image: expected one image with the name' tried
  files; tar -xf "$program-image.tar" -C "$image" manifest.json; mkdir "$image/x"; cp "$image/manifest.json" "$image/x"
  (cd "$image/x" && tar -rf "$program-image.tar" ./manifest.json)
  expect 'release does not load an image with two descriptions' 1 'FAIL  container image: expected one image with the name' tried
  files; mv "$program" "$work/program"; ln -s "$work/program" "$program"
  expect 'release does not read through a link' 1 'expected a file and not a link' env BLOODBINDER_ROOT="$copy" "$root/tools/check-release.sh" "$copy/changed"
  files; sed -i.before 's/^\( *version: *\)"[^"]*"/\1"9.9.9"/' "$copy/package.blood"
  expect 'release notices a program with another version' 1 "expected 'bloodbinder 9.9.9' as in package.blood" tried
  mv "$copy/package.blood.before" "$copy/package.blood"
  files; printf '<config>\n    <name>New</name>' >> "$program"
  expect 'release notices a grammar that is not on the list' 1 "contains 'grammar New', which is not on the list" tried
  files; printf 'bloodbinder serve ' >> "$program"
  expect 'release notices a command that it does not try' 1 'add it to commands' tried
  # The program no longer asks whether the processor has SSSE3 and SSE4.1.
  files; perl -0777 -pi -e 's/\xF7\xC1\x00\x02\x08\x00/\xF7\xC1\x00\x00\x00\x00/ == 1 or die "expected one place that asks\n"' "$program"
  expect 'release notices SHA-256 for newer processors that does not ask' 1 'FAIL  expected a program for generic x86-64' tried
  files
  expect 'a program for newer processors is built' 0 'ok: built' env BLOODBINDER_ROOT="$copy" "$root/dev" blood build --release --target x86_64-unknown-linux-musl -o changed/bloodbinder-linux-x86_64
  expect 'release notices a program for newer processors' 1 'FAIL  expected a program for generic x86-64' tried
} > "$work/release.out" &
runs spikes && {
  mistake spikes 'FAIL  theme does not build' "echo 'nonsense' >> spikes/theme/main.blood"
  mistake spikes 'FAIL  a table goes through its hook' "sed -i 's/scroll/other/' spikes/markdown/hooks/table.html"
} > "$work/spikes.out" &
runs look && {
  # As a Blood release that is tried could leave the copy.
  copy="$work/look-links"; fresh "$copy"
  mkdir "$work/elsewhere-look"; echo x > "$work/elsewhere-look/mine"
  mv "$copy/tools/look" "$copy/tools/look-before"; ln -s "$work/elsewhere-look" "$copy/tools/look"
  expect 'the example site is not made through a link' 1 'expected folders and files, without links' env BLOODBINDER_ROOT="$copy" "$root/tools/look.sh" --site
  rm "$copy/tools/look"; mv "$copy/tools/look-before" "$copy/tools/look"
  mkdir -p "$copy/tools/look/out"; ln -s "$work/elsewhere-look" "$copy/tools/look/out/site"
  expect 'the browser is not given a folder through a link' 1 'expected folders and files, without links' env BLOODBINDER_ROOT="$copy" "$root/tools/look.sh" --site
  rm "$copy/tools/look/out/site"
  mistake look 'color-contrast: ' "sed -i 's/--quiet: #59636e/--quiet: #9aa4b2/' built-in/style/style.css && tools/built-in.pl"
  mistake look 'the page scrolls sideways' "sed -i 's/^pre { overflow-x: auto }/pre { overflow: visible }/' built-in/style/style.css && tools/built-in.pl"
  mistake look '#page:text leads nowhere' "sed -i 's/<main id=\"page:text\">/<main>/' built-in/templates/base.html && tools/built-in.pl"
  mistake look 'expected a bar beside each marked line' "sed -i 's/border-inline-start: .3125rem solid; font/font/' built-in/style/style.css && tools/built-in.pl"
  mistake look 'own.css: --link is' "sed -i 's/href=\"{{ site.base_path }}own.css\"/href=\"{{ site.style }}\"/' docs/site/look.md"
  mistake look 'a request for the script http://other.example/x.js' "sed -i 's|^|<script src=\"http://other.example/x.js\"></script>|' built-in/templates/head.html && tools/built-in.pl"
} > "$work/look.out" &
runs links && {
  # Raw HTML keeps an address that the build does not check. One is a missing file, the other a missing fragment.
  mistake links '/bloodbinder/: the link to /bloodbinder/nosuch/ leads nowhere' "printf '\nraw_html = true\n' >> docs/site/bloodbinder.toml && printf '\n<a href=\"/bloodbinder/nosuch/\">broken</a>\n' >> docs/site/index.md"
  mistake links '/bloodbinder/: the link to /bloodbinder/#nosuch leads nowhere: no element has the identifier "nosuch"' "printf '\nraw_html = true\n' >> docs/site/bloodbinder.toml && printf '\n<a href=\"#nosuch\">broken</a>\n' >> docs/site/index.md"
} > "$work/links.out" &
runs trial && {
  sum=$(printf '%064d' 0)
  passed="version=9.9.9\nstatus=passed\nsha256=$sum\nstep=\nerror=\n"
  failed="version=9.9.9\nstatus=failed\nsha256=$sum\nstep=lint\nerror=@all \`x\` \$(touch $work/ran) </a>\n"
  issue() { printf "$1" | "$root/tools/blood-issue.sh"; }
  expect 'a passed trial is recorded with its checksum' 0 "\`$sum\`" issue "$passed"
  expect 'a failed trial names its step' 0 'Title: Blood 9.9.9: the trial failed at "lint"' issue "$failed"
  # shellcheck disable=SC2016 # the text must appear as it is
  every_step() { for part in container rewrite site $("$root/tools/check.sh" --list); do issue "version=9.9.9\nstatus=failed\nsha256=$sum\nstep=$part\nerror=x\n" > /dev/null || return 1; done; echo "all named"; }
  expect 'every part of the checks can be the step that failed' 0 'all named' every_step
  expect "a release's text stays in a code block" 0 '    @all `x` $(touch' issue "$failed"
  if [ -e "$work/ran" ]; then bad "a release's text is not run" /dev/null; else ok "a release's text is not run"; fi
  expect 'a version that is none is refused' 2 'no valid version' issue "version=9.9.9;id\nstatus=passed\n"
  expect 'a step that is none is refused' 2 'no valid step' issue "version=9.9.9\nstatus=failed\nsha256=$sum\nstep=a b\n"
  expect 'a status that is none is refused' 2 'no valid status' issue "version=9.9.9\nstatus=\nsha256=$sum\n"
  expect 'the trial refuses a version that is none' 2 'expected a version' "$root/tools/try-blood.sh" '0.0.1;id'
  expect 'the trial refuses to go back' 2 'is older than' "$root/tools/try-blood.sh" 0.0.1
  differs="version=9.9.9\nstatus=differs\nsha256=$sum\nstep=\nerror=\ncount=21\nfiles="
  expect 'a site that differs is a result of its own' 0 'Title: Blood 9.9.9: the documentation site differs' issue "${differs}changed:a/index.html added:b?.css \n"
  expect 'the files that differ stand in a block of code' 0 '    changed a/index.html' issue "${differs}changed:a/index.html added:b?.css \n"
  expect 'a name of a file that is none is refused' 2 'no valid list of files' issue "${differs}changed:a/\`id\`.html\n"
  expect 'a site that differs without files is refused' 2 'no valid list of files' issue "$differs\n"
  expect 'a failed release needs no checksum' 0 'step "release"' issue "version=9.9.9\nstatus=failed\nsha256=\nstep=release\nerror=x\n"
  expect 'a passed one does' 2 'no valid checksum' issue "version=9.9.9\nstatus=passed\nsha256=\n"

  try="$root/tools/try-blood.sh"
  # Two sites, and the second with one difference each time.
  mkdir -p "$work/before/guide"; echo a > "$work/before/index.html"; echo b > "$work/before/guide/index.html"
  sites() { rm -rf "$work/after"; cp -r "$work/before" "$work/after"; (cd "$work/after" && eval "$1"); "$root/tools/compare-sites.pl" "$work/before" "$work/after"; }
  same_sites() { sites : && echo 'no difference'; }
  expect 'the same sites are the same' 0 'no difference' same_sites
  expect 'a file with other bytes of the same length is noticed' 1 'changed:guide/index.html' sites 'echo c > guide/index.html'
  expect 'a file that is gone is noticed' 1 'missing:guide/index.html' sites 'rm guide/index.html'
  expect 'a file that is new is noticed' 1 'added:new.css' sites 'echo > new.css'
  # shellcheck disable=SC2016 # the name of the file is to hold these characters
  expect 'a name is printed with plain characters only' 1 'added:?id?/a?b' sites 'mkdir "\`id\`"; echo > "\`id\`/a
b"'
  expect 'a file that is a link is not read' 2 'expected a file or a folder' sites 'rm index.html; ln -s /etc/hostname index.html'
  expect 'a folder that is a link is not read' 2 'expected a file or a folder' sites 'rm -r guide; ln -s /etc guide'
  expect 'a pipe is not read' 2 'expected a file or a folder' sites 'rm index.html; mkfifo index.html'
  expect 'a site that is a link is not read' 2 'without links' sites 'rm -r ../after; ln -s /etc ../after'

  expect 'the trial ends early without a newer release' 0 'no Blood release is newer' faked LATEST="v$pin" "$try"
  expect 'the trial finds a newer release' 0 '999.1.1' faked LATEST=v999.1.1 "$try" --newest
  expect 'an unknown form of version is not a result' 2 'no version number' faked LATEST=v999.0.0-beta.1 "$try"
  expect 'no network is not a result' 2 'cannot reach' faked LATEST= "$try"
  expect 'a version that was never released is not a result' 2 'cannot find a release' faked ANSWER=404 NO_RELEASE=1 "$try" 999.1.1
  expect 'a server error is not a result' 2 'answered 503' faked ANSWER=503 "$try" 999.1.1
  expect 'a release without checksums fails' 1 'step=release' faked ANSWER=404 "$try" 999.1.1
  expect 'a release without our archive fails' 1 'lists no checksum for' faked ANSWER=200 SUMS='0 other.tar.gz' "$try" 999.1.1

  post() { printf "$1" | faked GH_REPO=o/r ISSUES="$2" "$root/tools/blood-issue.sh" --post; }
  expect 'a new version gets an issue' 0 'gh issue create' post "$passed" ''
  expect 'a known version keeps its first issue' 0 'gh issue edit 7' post "$passed" '12 7'
  expect 'a closed issue is opened again' 0 'gh issue reopen 7' post "$failed" 7
} > "$work/trial.out" &
runs versions && {
  # Complete trials with the pinned version. In one, the step that changes the copy also changes a template, so that one page comes out in another way, as
  # a new version of Blood could do. Most parts of the checks are left out: the other groups run them.
  sum=$(sed -n 's/^ARG BLOOD_SHA256=//p' "$root/container/Containerfile")
  for name in same other pipe; do
    copy="$work/$name"; fresh "$copy"; git init -q "$copy"
    sed -i "s/^parts=.*/parts='pins schemas'/" "$copy/tools/check.sh"
    printf '# Only this page\n' > "$copy/docs/site/only-this-page.md"
  done
  cat >> "$work/other/tools/licences.sh.new" <<'END'
#!/bin/sh
sh tools/licences.sh.before "$@"
sed -i 's/{{ page.content }}/&{% if page.title == "Only this page" %}<p>other<\/p>{% endif %}/' built-in/templates/page.html
END
  mv "$work/other/tools/licences.sh" "$work/other/tools/licences.sh.before"; mv "$work/other/tools/licences.sh.new" "$work/other/tools/licences.sh"
  echo 'rm container/Containerfile && mkfifo container/Containerfile' >> "$work/pipe/tools/licences.sh"
  sed -i 's/^exit "$bad"$//' "$work/pipe/tools/licences.sh"
  tried() { env PATH="$work/bin:$PATH" XDG_CACHE_HOME="$work/cache-$1" ANSWER=200 SUMS="$sum  blood-$pin-linux-x86_64.tar.gz" "$work/$1/tools/try-blood.sh" "$pin"; }
  said() { code=0; tried same > "$work/same.said" 2>&1 || code=$?; cat "$work/same.said"; return "$code"; }
  expect 'a trial with the same site passes' 0 'status=passed' said &
  expect 'a trial in which one page changes says which' 3 'files=changed:only-this-page/index.html ' tried other &
  expect 'a trial in which the release leaves a pipe fails' 1 'the copy holds 1 things that are no file' tried pipe &
  mkdir "$work/elsewhere-site"; copy="$work/site"; fresh "$copy"; ln -s "$work/elsewhere-site" "$copy/out"
  expect 'an archive with another checksum gives no environment' 1 '/tmp/blood.tar.gz: FAILED' podman build --memory 6g --cpu-period 100000 --cpu-quota 600000 --build-arg "BLOOD_SHA256=$(printf '%064d' 0)" "$root/container"
  expect 'the documentation site is not made through a link' 1 'expected folders and files, without links' env BLOODBINDER_ROOT="$copy" "$root/tools/site.sh" "$root/docs/site"
  wait
  expect 'the trial says which part it leaves out' 0 '== schemas: left out' cat "$work/same.said"
} > "$work/versions.out" &
runs docs && {
  mistake docs 'FAIL  the quick start' "sed -i 's/\"--out\"/\"--into\"/g' src/main.blood"
  mistake docs 'build has no option --output' "sed -i 's/ --out site/ --output site/' docs/site/quick-start.md"
  mistake docs 'the release has no file bloodbinder-linux' "sed -i '/^curl /s/bloodbinder-linux-x86_64/bloodbinder-linux/' docs/site/quick-start.md"
  mistake docs 'expected from the page:' "sed -i 's/^3 pages in/4 pages in/' docs/site/quick-start.md"
  mistake docs 'FAIL  its server' "sed -i '/^python3 /s/ site$/ notes/' docs/site/quick-start.md"
  mistake docs 'FAIL  the commands to publish' "sed -i 's/--orphan -b pages/--orphan -b page/' docs/site/publish.md"
  mistake docs 'expected 4 blocks of commands' "printf '\n\140\140\140sh\nbloodbinder build --nosuch\n\140\140\140\n' >> docs/site/publish.md"
  # docs/threats.md names these two cases.
  mistake docs 'expected folders and files, without links' "sed -i '/^.\/bloodbinder build notes --out site$/s/$/ \&\& ln -s \/etc\/hostname site\/name.txt/' docs/site/quick-start.md"
  copy="$work/docs-link"; fresh "$copy"; mkdir -p "$copy/out"; cp -r "$work/docs/out/release" "$copy/out"; ln -s /etc/hostname "$copy/docs/site/name.txt"
  expect 'the documentation is not read through a link' 1 'docs/site: expected folders and files, without links' env BLOODBINDER_ROOT="$copy" "$root/tools/docs.sh"
  mistake docs 'leads nowhere' "echo '[x](nosuch.md)' >> docs/site/status.md"
  mistake docs 'expected an escaped label' "sed -i '/label:gsub/s/<>/>/' docs/site/functions.md"
  mistake docs 'FAIL  the examples of functions, Markdown elements, shortcodes and content sources' "sed -i 's/label=\"Metric\"/label=\"Other\"/' docs/site/shortcodes.md"
  mistake docs 'expected the old fingerprint to fail' "sed -i '/^bloodbinder build --allow-run/s/--allow-run .*/--allow-run books/' docs/site/content-sources.md"
} > "$work/docs.out" &
runs extensions && {
  # Each mistake is in the program, and the part builds it.
  mistake extensions "FAIL  a stranger's site: build stranger: a program ran" "sed -i 's/permission_for(e.name, p.allowed))?/agreement.Permission.Once)?/' src/gather.blood"
  mistake extensions 'FAIL  an answer before the question does not count' "sed -i '/if !drops_earlier(fd, w)?/d' src/terminal.blood"
  # Dropping once leaves the rest of a long paste.
  mistake extensions 'FAIL  a long paste before the question does not count' "sed -i 's/if !drops_earlier(fd, w)? { return .None }/std.sys.Tty.restore(fd, std.sys.Tty.raw_mode(fd)?)?/' src/terminal.blood"
  # Where only whole lines can be read, one that arrives slowly looks like no input.
  mistake extensions 'FAIL  a slow paste into the question does not count' "sed -i 's/restore(fd, with_signal_keys(mode))/restore(fd, mode)/' src/terminal.blood"
  mistake extensions 'FAIL  the administrator is not asked' "sed -i 's/current_euid() is .Some(id) \&\& id == 0/current_euid() is .Some(id) \&\& id == 99999/' src/agreement.blood"
  # The rights alone do not show whose a folder is.
  mistake extensions 'FAIL  the administrator with the home folder of somebody else (755): a program ran' "sed -i 's/if id != me \&\& (is_last || id != 0)/if false/' src/agreement.blood"
  # The program itself ends, and its child does not.
  mistake extensions "FAIL  the failure 'timeout': 1 processes and 0 copies remain" "sed -i 's/if has_ended { (move child).abort() }/if false { (move child).abort() }/; s/let left = processes_of(.*/let left: Vec<u64> = []/' src/programs.blood"
  mistake extensions 'FAIL  an answer before the question does not count: 0 processes and 1 copies remain' "sed -i 's/let is_ours = c.open.is_empty() .*/let is_ours = false/' src/agreement.blood"
  # Report the failure only after writing the pages that could be made without the source.
  mistake extensions "FAIL  the failure 'failed': the output has changed (new/index.html)" "sed -i '
    /for f in g.failures { messages.push/d
    s/if !g.failures.is_empty() || g.interrupted/if g.interrupted/
    /if extra.interrupted is .*extra.failed.is_empty()/ { h; d; }
    /let report = output.write/ {
      s/$/\\n    for f in extra.failed { messages.push(f.message()) }/
      G
    }
  ' src/build.blood"
  copy="$work/extensions-link"; fresh "$copy"; mkdir -p "$copy/out/release"; ln -s /etc/hostname "$copy/out/release/bloodbinder-linux-x86_64"
  expect 'the program for the part extensions is not read through a link' 1 'expected a file and not a link' env BLOODBINDER_ROOT="$copy" "$root/tools/check-extensions.sh"
} > "$work/extensions.out" &
wait
failed=0
for group in $groups; do
  runs "${group%:*}" || continue
  cat "$work/${group%:*}.out"
  count=$(grep -c '^ok ' "$work/${group%:*}.out" || :)
  echo "${group%:*}: $count of ${group#*:} are as expected"
  [ "$count" -eq "${group#*:}" ] || failed=1
done
[ ! -f "$work/failed" ] && [ "$failed" -eq 0 ]
