# Grammars

This folder will hold the grammars that Bloodbinder ships. **It holds none yet.** This page says which of
[Chroma](https://github.com/alecthomas/chroma)'s grammars we take, which languages need work of our own, and why the others are left out.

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
| HTML | Chroma's grammar loads, but Chroma has no test file for HTML alone. It takes part in the passing files of Astro, Blade, ERB, Go HTML Template and PHTML. Needs a test file of our own |
| HTTP | Needs a grammar of our own, because Chroma's is Go code. A draft in our format gave the same tokens for all six of Chroma's files; it is not in the repository yet |

## To ship from Chroma

These give the same tokens in every test file. `tools/check.sh chroma` compares this line with the table.

1C Enterprise, ABAP, ActionScript, ActionScript 3, Ada, Agda, AL, Alloy, AMPL, ArangoDB AQL, Arduino, ArmAsm, Arturo, Astro, ATL, AutoHotkey, AutoIt, Awk, Bash, Bash Session, Beef, BibTeX, Bicep, Blade, BlitzBasic, BQN, C, C#, C++, C3, Caddyfile, Caddyfile Directives, Cassandra CQL, Cedar, Ceylon, CFEngine3, cfstatement, ChaiScript, Chapel, CoffeeScript, Common Lisp, Core, Crystal, CSS, CSV, CUE, D, Dart, DBML, Desktop file, Devicetree, Diff, dns, Docker, docopt, Dylan, Elixir, Elm, EmacsLisp, ERB, Erlang, Fennel, Fortran, G-code, Garden, GAS, GDScript, GDScript3, Gemfile.lock, Gemtext, Genshi, Genshi HTML, Genshi Text, Gettext, Gherkin, Git Config, Gleam, Go, Go HTML Template, Gooo, GraphQL, Groovy, Hare, Haskell, Hemlock, HLB, HLSL, Hurl, Hyprlang, Igor, InfluxDB Line Protocol, INI, Io, Isabelle, ISCdhcpd, J, Janet, Java, JavaScript, JQ, JSON, JSONata, Jsonnet, Julia, Jungle, Kakoune, KDL, Kotlin, Lateralus, Lean4, Lighttpd configuration file, LilyPond, Lispex, LLVM, lox, Luau, Makefile, markdown, Markless, Materialize SQL dialect, Matlab, MCFunction, Meson, Metal, MiniZinc, MLIR, Modelica, Mojo, MonkeyC, MoonBit, MoonScript, MorrowindScript, MySQL, Natural, NDISASM, Nginx configuration file, Nim, Nix, NSIS, Nu, Objective-C, ObjectPascal, OCaml, Octave, OnesEnterprise, OpenSCAD, Org Mode, PHP, PHTML, PkgConfig, Pkl, PL/pgSQL, Plutus Core, Pony, PostgreSQL SQL dialect, POVRay, PowerQuery, PowerShell, Prolog, Promela, PromQL, properties, Protocol Buffer, Protocol Buffer Text Format, PSL, Puppet, Python, Python 2, QML, Quint, R, react, reStructuredText, RGBDS Assembly, Ring, RPGLE, Ruby, Rust, SAS, Sass, Scala, scdoc, Scheme, Scilab, SCSS, Slim, Smali, SNBT, Solidity, SourcePawn, Spade, SQL, SSH config, Standard ML, stas, Stylus, Swift, SYSTEMD, systemverilog, TableGen, Tal, Templ, Terraform, TeX, Thrift, TLA+, TOML, Topaz, TradingView, TSRX, Turing, TypeScript, TypeSpec, TypoScript, Typst, ucode, Vala, VB.net, Verse, VHDL, VHS, VimL, vue, WDTE, WebAssembly Text Format, WebGPU Shading Language, WebVTT, Whiley, YAML, YAML+Jinja, YANG, Z80 Assembly, Zed, Zig

These are used by the languages above, so they have to come along. Each needs a test file of our own before that:

- HTML, Django/Jinja, TypoScriptCssData and TypoScriptHtmlData have no test in Chroma.
- Go Template, which Go uses, gives other tokens because of an error in Chroma (see below).

## To write

- HTTP: a grammar of our own.

## Left out

**Other tokens because of an error in the engine that Chroma uses:** Ballerina, F#, Go Template, Odin, ReasonML. Their grammars have `[^\W\d]`, "a word
character but no digit". In regexp2 2.10.1 this also fits a digit, so Chroma calls the number `9090` a name. Blood's `regex` reads the
expression as written. With the error copied on trial, all ten files of these languages gave the same tokens. We do not copy it.

**Other tokens because Chroma uses Go code:** Plan 9 rc. The grammar file exists, but Chroma runs a lexer written in Go in its place.

**Not readable because of a limit in Blood's `regex`:**

- CMake, Fish, MDX, Svelte, V, V shell: a look-behind without an end to its width, over text of any kind.
- OpenEdge ABL: one expression is larger than the engine allows.

**Not readable because there is no grammar file:** HTTP (see above) and Raku.

**No test in Chroma** (69 besides those named above). They load, but nothing shows that they are right. A test file of our own would admit each of them:

ABNF, Angular2, ANTLR, ApacheConf, APL, AppleScript, Batchfile, BNF, Brainfuck, Cap'n Proto, Cheetah, Clojure, COBOL, Coq, Cython, Dax, DTD, EBNF, Factor, Forth, FortranFixed, GLSL, Gnuplot, Groff, Handlebars, Hexdump, HolyC, Hy, Idris, Lua, Mako, Mason, Mathematica, microcad, Modula-2, Myghty, NASM, Newspeak, PacmanConf, Perl, Pig, plaintext, PostScript, PRQL, QBasic, Racket, Ragel, reg, Rego, Rexx, RPMSpec, Sed, Sieve, Smalltalk, Smarty, Snobol, SPARQL, SquidConf, TASM, Tcl, Tcsh, Termcap, Terminfo, Transact-SQL, Turtle, Twig, verilog, XML, Xorg

## What differs from Chroma

- A look-behind such as `(?<=:\s*)` has no end to its width, which Blood refuses. For blanks, digits and word characters the engine takes up to
  50 of them. SCSS, G-code, Swift and, through SCSS, Astro load only because of this. After more than 50 such characters in a row the rule can decide differently.
- `\w` and `\b` differ for a few characters outside ASCII, such as `²`. This comes from reading both engines; no test file shows it.
- Where the states of a grammar take turns without moving forward, Chroma skips a character after 1,000 rounds. We skip it when the first round is
  complete, and give a warning. No test file reaches this.
- A block that reaches a limit, or whose grammar would lose text, is plain text with a warning. Chroma has no such limits.
