# Grammars

This folder holds the 241 grammars that Bloodbinder ships, as data. `tools/built-in.pl` makes Blood source of them and their notices, which `src/built_in.blood` gives to the program; run it after an edit here. No command uses them yet, so the compiler leaves them out of the program until task 6.4. This page says
which of [Chroma](https://github.com/alecthomas/chroma)'s grammars we take, which languages needed work of our own, and why the others are left out.

| Path | Content |
|---|---|
| `chroma/` | 240 grammar files of Chroma 3.1.1, unchanged |
| `own/` | Our own grammar for HTTP |
| [`origins.tsv`](origins.tsv) | For each grammar its language, licences, notices and origin |
| `notices/` | The notices of Chroma, Pygments and the other sources. From Chroma's, the licence of a font is left out, which we do not have |
| `tests/` | Our own test files, in the form of Chroma's: a source and the expected tokens |

## Origin and licence

Chroma is under the MIT licence, and more than half of its grammars come from [Pygments](https://pygments.org) (BSD-2-Clause). Some name another
source: an editor's grammar or a language's own project, under MIT, ISC, 0BSD, CC0 or Apache-2.0. We read the commit that brought each file
into Chroma, and compared its expressions with those of Pygments 2.19.1 and of the grammars that Chroma converted from Pygments. Where the history
names no source, `origins.tsv` says exactly that. If even one expression of 14 characters or more, without a group around it, is the same, it says how many are, and the notice
of Pygments is listed too. Lists of words were not compared. "Converted from Pygments" means that the commit says so, or that at least three in ten
expressions are the same. No grammar had to be left out because of its origin.

Whoever passes on a grammar has to pass on the notices that `origins.tsv` names for it. `tools/check.sh grammars` refuses a file that is not on
the list, and a notice that is missing.

## Which grammars, and how we know

[`chroma-3.1.1.tsv`](chroma-3.1.1.tsv) is the evidence: `packages/highlight` ran the test files of Chroma 3.1.1 with Chroma's own grammar
files, and kind and text of every token were compared. `./dev sh tools/chroma.sh` prints the table again, and `tools/check.sh chroma`
fails when it changes. Measured with Blood 0.0.28 on Linux x86-64:

| State | Languages | Test files | Files with the same tokens |
|---|---:|---:|---:|
| Same tokens | 234 | 669 | 669 |
| Other tokens | 6 | 11 | 4 |
| Not readable | 9 | 27 | 0 |
| No test in Chroma | 73 | 0 | 0 |
| **Together** | **322** | **707** | **673** |

The 322 are Chroma's 320 grammar files, and HTTP and Raku, which Chroma writes in Go. A fourth language in Go, Haxe, has neither a grammar file
nor a test and is not in the table. Chroma's folder has 22 more files, in `analysis`. They hold a score for guessing the language of a text, not tokens, so they are not run.

Neighbouring tokens of the same kind count as one, as in Chroma's own tests. Chroma adds a line break at the end of a text for some
grammars; the comparison leaves it out, because our result is always the source.

## The 25 minimum languages

| Languages | State |
|---|---|
| Bash, Blade, C, CSS, DBML, Diff, Dockerfile, G-code, Go, INI, Java, JavaScript, JSON, Markdown, PHP, Python, Rust, SCSS, SQL, TOML, TypeScript, Vue, YAML | 23 languages: Chroma's grammar gives the same tokens for each of its test files |
| HTML | Chroma's grammar with test files of our own, because Chroma has none for HTML alone |
| HTTP | A grammar of our own, because Chroma's is Go code. It gives the same tokens as Chroma in all six of its files, and has test files of our own for what it does beyond that: any method, a request without a version, headers alone |

## Shipped from Chroma

These give the same tokens in every test file. `tools/check.sh chroma` compares this line with the table.

1C Enterprise, ABAP, ActionScript, ActionScript 3, Ada, Agda, AL, Alloy, AMPL, ArangoDB AQL, Arduino, ArmAsm, Arturo, Astro, ATL, AutoHotkey, AutoIt, Awk, Bash, Bash Session, Beef, BibTeX, Bicep, Blade, BlitzBasic, BQN, C, C#, C++, C3, Caddyfile, Caddyfile Directives, Cassandra CQL, Cedar, Ceylon, CFEngine3, cfstatement, ChaiScript, Chapel, CoffeeScript, Common Lisp, Core, Crystal, CSS, CSV, CUE, D, Dart, DBML, Desktop file, Devicetree, Diff, dns, Docker, docopt, Dylan, Elixir, Elm, EmacsLisp, ERB, Erlang, Fennel, Fortran, G-code, Garden, GAS, GDScript, GDScript3, Gemfile.lock, Gemtext, Genshi, Genshi HTML, Genshi Text, Gettext, Gherkin, Git Config, Gleam, Go, Go HTML Template, Gooo, GraphQL, Groovy, Hare, Haskell, Hemlock, HLB, HLSL, Hurl, Hyprlang, Igor, InfluxDB Line Protocol, INI, Io, Isabelle, ISCdhcpd, J, Janet, Java, JavaScript, JQ, JSON, JSONata, Jsonnet, Julia, Jungle, Kakoune, KDL, Kotlin, Lateralus, Lean4, Lighttpd configuration file, LilyPond, Lispex, LLVM, lox, Luau, Makefile, markdown, Markless, Materialize SQL dialect, Matlab, MCFunction, Meson, Metal, MiniZinc, MLIR, Modelica, Mojo, MonkeyC, MoonBit, MoonScript, MorrowindScript, MySQL, Natural, NDISASM, Nginx configuration file, Nim, Nix, NSIS, Nu, Objective-C, ObjectPascal, OCaml, Octave, OnesEnterprise, OpenSCAD, Org Mode, PHP, PHTML, PkgConfig, Pkl, PL/pgSQL, Plutus Core, Pony, PostgreSQL SQL dialect, POVRay, PowerQuery, PowerShell, Prolog, Promela, PromQL, properties, Protocol Buffer, Protocol Buffer Text Format, PSL, Puppet, Python, Python 2, QML, Quint, R, react, reStructuredText, RGBDS Assembly, Ring, RPGLE, Ruby, Rust, SAS, Sass, Scala, scdoc, Scheme, Scilab, SCSS, Slim, Smali, SNBT, Solidity, SourcePawn, Spade, SQL, SSH config, Standard ML, stas, Stylus, Swift, SYSTEMD, systemverilog, TableGen, Tal, Templ, Terraform, TeX, Thrift, TLA+, TOML, Topaz, TradingView, TSRX, Turing, TypeScript, TypeSpec, TypoScript, Typst, ucode, Vala, VB.net, Verse, VHDL, VHS, VimL, vue, WDTE, WebAssembly Text Format, WebGPU Shading Language, WebVTT, Whiley, YAML, YAML+Jinja, YANG, Z80 Assembly, Zed, Zig

These are used by the languages above or by HTTP. Each has a test file of our own:

- HTML, Django/Jinja, TypoScriptCssData, TypoScriptHtmlData and XML have no test in Chroma.
- Go Template, which Go uses, gives other tokens than Chroma because of an error in Chroma (see below).

## Our own test files

They are in `tests/`. The sources are made up for the test, and the expected tokens were written by hand from the rules of each language: its delimiters,
names, strings and comments. The names of the kinds follow Chroma's habits, such as `NameTag` for the name of an element, so the grammars were read
before. Only after that did the engine run. In one place the grammar is less exact than the language, and the test accepts it: the `-` of Jinja's
`{%-` is part of the mark, but has the kind `Text`. The files cover the parts that they show, not a whole language.

`html.nested` and `blade.nested` show that the outer language goes on after a style sheet, a script and a Blade echo.

## Random text

`./dev sh tools/chroma.sh --random [SEED [ROUNDS]]` gives each shipped language, an unknown one and none 6,000 texts, made of parts of its test
files, marks and any characters. For each it compares the lines with the source, and the HTML with tags removed and entities decoded. It prints
the seed; the same seed gives the same texts. A language also fails when more than one text in 20, and more than five, is shown as plain text. `tools/check.sh random` uses a new seed each time.

What it found in Chroma's files, which we leave as they are. The block is plain text with a warning, and nothing is lost:

| Grammar | Rule | What happens |
|---|---|---|
| Caddyfile | line 13 | a `{` alone in its line, with blank lines around it, loses these blanks |
| Devicetree | line 142 | a `;` where a value of `status` is expected is lost |
| RGBDS Assembly | line 176 | of three or more options after `opt` or `pusho`, those in the middle are lost |
| Caddyfile, Templ | lines 459; 18, 87, 203 | an expression takes too long on some texts |

JSONata, Jungle and Standard ML also give a warning in broken text, because their rules do not move forward. These blocks keep their colours.

## Size

Measured on Linux x86-64 with Blood 0.0.28, in the container, on a computer under high load. The program is Bloodbinder with a trial command that loads the grammars:

| | With all 241 grammars | Without |
|---|---:|---:|
| Release build from nothing, two runs | 10.1 and 10.3 s | 10.6 and 10.0 s |
| Program | 4.0 MB | 2.1 MB |
| Start until all grammars are loaded, median of 25 runs | 290 ms | – |

Copying the texts out of the program takes less than 2 ms of the start; the rest is reading the XML and preparing the expressions. Loading only eight of them (Bash, CSS,
HTML, JavaScript, JSON, Python, TypeScript, YAML) takes 22 ms.

## Left out

**Other tokens because of an error in the engine that Chroma uses:** Ballerina, F#, Go Template, Odin, ReasonML. (Go Template is shipped with a test file of our own.) Their grammars have `[^\W\d]`, "a word
character but no digit". In regexp2 2.10.1 this also fits a digit, so Chroma calls the number `9090` a name. Blood's `regex` reads the
expression as written. With the error copied on trial, all ten files of these languages gave the same tokens. We do not copy it.

**Other tokens because Chroma uses Go code:** Plan 9 rc. The grammar file exists, but Chroma runs a lexer written in Go in its place.

**Not readable because of a limit in Blood's `regex`:**

- CMake, Fish, MDX, Svelte, V, V shell: a look-behind without an end to its width, over text of any kind.
- OpenEdge ABL: one expression is larger than the engine allows.

**Not readable because there is no grammar file:** Raku.

**No test in Chroma** (68 besides those named above). They load, but nothing shows that they are right. A test file of our own would admit each of them:

ABNF, Angular2, ANTLR, ApacheConf, APL, AppleScript, Batchfile, BNF, Brainfuck, Cap'n Proto, Cheetah, Clojure, COBOL, Coq, Cython, Dax, DTD, EBNF, Factor, Forth, FortranFixed, GLSL, Gnuplot, Groff, Handlebars, Hexdump, HolyC, Hy, Idris, Lua, Mako, Mason, Mathematica, microcad, Modula-2, Myghty, NASM, Newspeak, PacmanConf, Perl, Pig, plaintext, PostScript, PRQL, QBasic, Racket, Ragel, reg, Rego, Rexx, RPMSpec, Sed, Sieve, Smalltalk, Smarty, Snobol, SPARQL, SquidConf, TASM, Tcl, Tcsh, Termcap, Terminfo, Transact-SQL, Turtle, Twig, verilog, Xorg

## What differs from Chroma

- A look-behind such as `(?<=:\s*)` has no end to its width, which Blood refuses. For blanks, digits and word characters the engine takes up to
  50 of them. SCSS, G-code, Swift and, through SCSS, Astro load only because of this. After more than 50 such characters in a row the rule can decide differently.
- `\w` and `\b` differ for a few characters outside ASCII, such as `²`. This comes from reading both engines; no test file shows it.
- Where the states of a grammar take turns without moving forward, Chroma skips a character after 1,000 rounds. We skip it when the first round is
  complete, and give a warning. No test file reaches this.
- In HTTP messages the body has the colours of JSON, XML or HTML when the header `Content-Type` says so. Chroma does this for every type that it knows.
- A block that reaches a limit, or whose grammar would lose text, is plain text with a warning. Chroma has no such limits.
