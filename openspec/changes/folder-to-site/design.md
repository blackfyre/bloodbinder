# Design

## Context

See `proposal.md` for the reasons. Facts that shape the design, all measured or read on 30 and 31 December 2026:

- **Blood is pre-alpha.** Its README promises no compatibility before 1.0 and names known gaps in the ownership checker. Ten
  releases appeared between 22 and 30 December. A site generator written for 0.0.25 is refused by 0.0.28, three days later
  (`docs/existing-work.md`).
- **The trials in `spikes/` work** with Blood 0.0.28, with one exception that this change does not need: lossy WebP.
- **Blood's `syntax` package** has a fixed set of languages. **Its `md` package** has no footnotes and no attributes.
- **Chroma's grammars** are data: 320 XML files, 707 test files with expected tokens (22 more hold scores for guessing a language).
  10,177 of 10,219 patterns compile with Blood's `regex`. Our engine gives the same tokens for 673 of the 707 files; `packages/grammars/README.md`
  has the languages and the reasons for the rest.
- **Blood documents no way to embed a file.** A test compiled all 320 grammars as text constants: 2.3 MB of data, 0.8 s to
  build, 2.4 MB of program.
- **A static program works.** The highlighting trial, linked with musl for generic x86-64, ran in a bare Debian image. Linked
  normally in our container, the program needs glibc 2.34 or newer.

Words used below: a *grammar* describes a language for highlighting; a *token* is a piece of text with a class; a *theme* gives
classes their colours; a *template* turns data into HTML; an *extension* is code by somebody else that runs during a build.

## Goals / Non-Goals

**Goals:**

- A data model for sites, pages and code blocks that phase 2 can offer to extensions without changing it.
- Few places that know Blood's packages, so that a new Blood release touches few files.
- Every promise about code blocks is a test that runs on each change.

**Non-Goals:**

- Running Hugo's templates or reading Hugo's configuration.
- Speed records. A build is measured, and a slow build is a bug, but no target is set before there is a real site to measure.
- macOS and Windows programs. Blood supports macOS on Apple Silicon; we have not tried it.

## Structure

```mermaid
flowchart LR
  folder[(Source folder)] --> content[content: files, front matter, addresses]
  content --> markdown[markdown: parse, attributes, footnotes, links]
  markdown --> pages[pages: site, page and code block as data]
  markdown --> hl[[packages/highlight]]
  hl --> pages
  pages --> template[template: interpreter]
  look[(built-in templates, grammars, theme)] --> template
  look --> hl
  template --> output[output: compare, write, remove]
  output --> public[(Output folder)]
```

- `content` reads the source folder and hands pages to `markdown`. Its helper `picture` reads the sizes of pictures.
- `markdown` sends each code block to `packages/highlight`; both give their results to `pages`.
- `template` turns `pages` into HTML, with the built-in templates or the site's own.
- The built-in files supply templates to `template`, and grammars and the theme to `packages/highlight`.
- `look` gives the style sheet; its colours of code come from the site's theme or the built-in one.
- `output` alone writes files. A missing arrow means that the part does not use the other one: the highlighter knows nothing of
  sites, and templates cannot read files.

`content`, `markdown`, `pages`, `template` and `output` are modules in `src/`. Each Blood package is imported in one module only:
`md` in `markdown`, `yaml` and `toml` in `content`, `regex` and `xml` in `packages/highlight`. A check enforces this list.

`src/terminal.blood` alone writes to the terminal. It replaces characters that could change what the terminal shows, for every line and not where a message
is made, so that a new message cannot forget it. The same check enforces this.

## Decisions

### 1. Highlighting: our own engine that reads Chroma's grammar format

The engine is a state machine: in each state it tries rules in order; a rule has a regular expression, token classes, and may
enter or leave a state or hand text to another grammar. The trial used such an engine with a small format of its own.

We read **Chroma's XML format** in place of the trial's format. There are 320 examples of it, most of them with
expected results, and authors get one format for many languages. We support the parts that the shipped grammars use: rules with patterns or word
lists, groups, include, push and pop, combined states, and use of the same or another grammar.

- *Blood's `syntax` package:* its languages are fixed in code, and eleven that the first site needs are missing.
- *Tree-sitter:* Blood's package needs grammars converted into tables of its own, and it ships no converter. Languages that need extra C code are mostly unsupported.
- *The trial's own format:* smaller, but every language would have to be written and tested by us. It is the way back if the first task fails.

**This is the change's largest unknown, so it comes first.** Task group 2 runs Chroma's test files before anything else is built.
A language that does not give the expected tokens is not shipped, or is written by us. If fewer than the 25 minimum languages can
be reached by both ways together, the order of the roadmap no longer holds and the plan is discussed again.

About 70 of the 320 grammars have no test file of their own, HTML among them; for those we ship, we write one. Some of Chroma's
languages are partly Go code (HTTP, for example). The trial has own grammars for HTTP and Markdown to start from.

Licence: Chroma is MIT, and its README says that many lexers were translated from Pygments (BSD). The program and the package
carry both notices. Some grammars name a third source. `packages/grammars/origins.tsv` has origin, licence and notices of each.

### 2. The structure of a code block does not depend on the language

The engine returns lines of tokens. The line structure is made from the source text before any grammar runs, so a missing or
faulty grammar can change colours only. The renderer checks for each block that the joined tokens equal the source, and falls back
to plain text with a warning if they do not. That check stays in release builds.

Limits: 16 nested states of other grammars, a number of steps in proportion to the length of the block, and the budget that Blood's `regex`
puts on each search. All give plain text and a warning. The simple search functions of `regex` answer "no match" when the budget is used
up; only the `try_` variants report it. The engine must use those. The trial does not.

The budget counts for one search and cannot be read or set. A grammar whose searches all stay just below it can therefore still take long, in
proportion to the steps. We set no limit in seconds, because the same source has to give the same result on every machine.

### 3. The highlighter is a separate package in the same repository

`packages/highlight` is a workspace member with its own `package.blood`, version, README and tests. Its interface is small: load
a grammar from text, highlight a text into lines of tokens, read a theme from text, write CSS, write HTML.

What it costs, tried with a small package on 31 December 2026:

- **Works today:** a workspace member is used by the program beside it, and by another package through Git with
  `Dep { name, source: .Git { url, tag, path } }`. There is no central registry, so a Git tag is the release.
- **A rule for the interface:** a function that lets a dependency's error type through forces every user to declare that dependency.
  The package therefore has only its own types in its interface.
- **No access:** `caps: []`. It takes text, not file names; the caller reads files.
- **Data:** grammars are a second member, `packages/grammars`, so that a program can use the engine without 2.3 MB of data.
- **Lasting cost:** Blood's own packages are always taken at the version of the user's compiler. The package can therefore
  support exactly one Blood version per tag, and each change of the pin needs a new tag. This is the real price, and it is
  the same work as for the program.

The Markdown additions, the template interpreter and the link checker stay modules. They become packages when somebody outside needs
them; the import rule above keeps that possible.

### 4. Templates: a language of our own

The interpreter follows the trial: `{{ value | filter }}`, `{% if %}`, `{% for %}`, `{% include %}`, extended by `{% extends %}`,
`{% block %}`, `{% set %}` and filters with arguments. Anybody who knows Jinja or Twig can read it.

- *Running Hugo's templates unchanged* needs Go's template language with its variables, scopes and context-dependent escaping, plus
  284 documented functions and 256 methods with Hugo's meaning. That is a second project of the size of this one, and each Hugo
  release changes it.
- *Templates compiled as Blood code* would make every site author install a compiler.

**Escaping is weaker than Go's.** Go's `html/template` escapes by the place in the page (text, attribute, address, script). We escape
for HTML always, provide the filters `url` and `json` for addresses and script data, and refuse values in unquoted attributes and
inside `<script>` without `json`. Template authors are trusted; page content is not.

To know the place of a value, the interpreter follows the HTML that it writes, as a browser reads it, and not the template. Includes, blocks and
conditions therefore cannot hide a place. In scripts it only knows whether the place is inside quotation marks, a comment or a regular
expression. It does not know attributes that a library in the browser runs as code, such as `x-on:click`.

**Pages are references.** Pages lead to their parents, children and the site, so they cannot be values inside values. The data of the site and of
each page is there once, and a value says which one it means. Nothing that belongs to the whole site is copied for a page.
A question about a value, such as the length of a list, looks at it in its place. Only what a template keeps is copied: a value for `set` or `with`,
and the turns of a loop.

**The content comes in two steps.** Every code block is written by `code.html` first; then each page gets its finished content, and the page
templates run. A template for code therefore cannot use the content of a page.

### 5. Markdown through `md`, with our own renderer

**Sizes of pictures** are read by a module of our own, `picture`, for `content`. Blood's own package `image` would add no foreign code, but it works on a file that is
in memory, and for WebP on the whole of it; it does not read the orientation of a JPEG picture, and it does not know SVG. The numbers stand in the first bytes of a file, at places that the
formats fix, so that a few functions are enough and no pixel is ever decoded. `picture` reads at most 256 KB of each file, in small pieces at the places it needs, and gives a size,
"unknown" or "broken". The price is that a new format needs code here.

As in the trial: `md` gives events, `markdown` adds attributes and footnotes and writes HTML. Limits of the trial that this change
removes: footnotes with several paragraphs, attributes on lists, tables, quotes and images, and images without a paragraph around.

### 6. Files written in one step

The site is built in memory, compared with the output folder, and only what differs is written. Errors in content are therefore found before the first file is
written.

**What is ours.** A list in `.bloodbinder/` in the source folder has the path and the SHA-256 of each file that was written. A file is ours when both agree. The hash
is what makes the list safe: a file that somebody changed or put in the place of ours is recognised, and so is one that appears after an interrupted build at a path
that this build only planned. The price is that a tool that changes files of the output in place makes them foreign; it has to work on a copy.

The lists also say which folders were output folders before. `content` asks `output` for them and leaves them out, because the settings name only the present one.
It finds a folder by its path, so one that was renamed, or that came without its list, is not known. A mark inside the output folder would go along with it, but
would be published with the site.

**The order of steps.** Each step can be the last one, and the next build finds a list that knows every content a file may have:

1. Take a lock, read the list, compare. Everything that can be refused is refused here.
2. Save the list with the name of a new folder inside the output folder, the stage, and write all new files into it. A full disk is met here, where it does no harm.
3. Save the list with the old and the new hash of each file.
4. Move old files out of their places and new ones into them. A new file takes only a free place, and an old file is exchanged with the new one and looked at
   afterwards; if it is not the one that was compared, it goes back.
5. Remove the stage and save the final list.

A file is flushed to the disk before the list relies on it. The stage is inside the output folder because a file can be moved in one step only on one disk.

A new file has the mode 0644, less what the user's mask takes away; a copy does not keep the mode of its source. An empty folder that cannot be removed is a warning.

**What remains.** Files are found by their paths, so three gaps of an instant stay open:

- When a folder of the output becomes a link between the last look and the step, one of our files can land behind the link, in a free place. The build then says that the
  folder is a link. What was moved out is looked at afterwards, and goes back if it is not our old file or its folder is a link by then. When the way back
  leads through a link that appeared only then, this is noticed as well and undone.
- These looks can be deceived by somebody who makes a link and takes it away again between two of them. A file behind it can then be exchanged with ours, or be
  taken for ours if it has the content of our old page.
- A disk that cannot link files, such as some USB and network disks, has no single step that puts a file only into a free place. An empty file takes the place first,
  which fails when something is there. What somebody writes into this empty file, or puts in its place, before the next step is lost. For the same reason an empty
  file on such a disk at the place of a planned page counts as ours after an interruption.

A failure in step 4 can leave a mix of old and new files; the command says so, and the next build repairs it when the cause is gone.

- *Removing the output folder before each build* is simpler and loses every foreign file.
- *Building a second folder and exchanging both* moves foreign files too, and does not work when the output folder is a mounted disk.

### 7. Built-in files become Blood source

`tools/built-in.pl` turns the built-in templates, theme and grammars, the notices that the grammars need, and the licences, into Blood files of text constants
in `src/built_in/`. They are part of the repository, so that `blood build` is enough to build the program, and a check fails when they are out of
date. When Blood can embed files, the script goes.

- **Exact text:** each file is a raw text with more `#` than any quote inside it, so nothing in it is escaped, and a test compares each constant with
  its file.
- **One place for each file:** templates and style are in `built-in/`, grammars and notices stay in `packages/grammars`. The generated files are never edited.
- **Grammars are read when a text needs them.** Reading all of them would be the largest part of building a small site. So the script also writes what each grammar
  is called and which others it uses, and the program finds a grammar in this list and reads its file only then. The text itself can name a language, as Markdown
  does, so the engine asks for a grammar when it reaches one that is not loaded, and the text starts again. Shipped grammars that a site's own grammar can
  break are read at once, so that every error still shows in each build. One test compares the list with the files, and the check `chroma` compares the
  tokens of all test files with those of a program that has read everything.
- *Reading the files from a folder beside the program* would end "one file to download". *Making the constants during each build* would need a
  step before `blood build`, also for those who only want to compile the program.

### 8. What people download

A static program for `x86_64-unknown-linux-musl`, built with `BLOOD_CPU=generic`, and a container image that holds only this program.
The image is the way for Podman and Docker users on Linux; on macOS and Windows it runs in their Linux machine, which we have not
tried. Building from source stays possible with `./dev`.

`tools/release.sh` builds the program once; the image, the list of parts and the checks take that file, so what is released is what was tested. The image
names no user: Podman without root maps root in the container to the user who started it, and Docker gets `--user`. A user in the image would own the output
under a number that is nobody's. The list of parts (SPDX) is made from the lock file and the list of grammars, and a check compares it with what the program itself
shows. `docs/releases.md` has the details.

The documentation goes to GitHub Pages when a release is published, so what readers see belongs to a program that they can download. The workflow `pages` builds
it from the commit of the release in a job that can only read; a second job, which runs none of our code, has the rights to publish. A pre-release does not
start it: the address in the quick start leads to the newest release that is not a pre-release, and the pages have to fit the program there.

### 9. How Blood's releases are followed

- **One pin** in `workspace.blood`, and in the container file with a checksum. Every check, release and developer uses it.
- **Daily trial:** `tools/try-blood.sh [VERSION]` copies the repository, builds the container with the newest release, runs
  `blood rewrite --to`, then all checks, then builds the documentation site and compares it with the pinned version's result, file by file. A difference is a result of its own, because it can be an
  error in Blood, or a correct change that somebody has to see.
  A workflow runs it once a day and on demand. The checksum for a trial comes from the release itself, so a trial proves
  compatibility, not origin, and nothing it builds is published.
- **When it fails:** one issue per Blood version, with the failed step and the first error. Main stays green because it uses the pin.
  Whoever directs the project then decides: migrate in the next change; wait for the release after it; or, for an error in Blood,
  report it there. Blood accepts issues and no pull requests from outside.
- **When it succeeds:** version and checksum are recorded as ready, in the same one issue per version. The pin moves in a reviewed commit, at the latest before each
  release of ours. If a release has to use an older Blood version, its notes say why.
- **Never** a second supported version at the same time, and no compatibility layer inside our code.

### 10. The look works without a script and stays easy to replace

- **Navigation and contents are `<details>` elements.** On a narrow screen both are closed above the text. On a wide one the style opens them with
  `::details-content`. A browser without that keeps both closed, and they open with a click. *Two copies of each list*, one per layout, would make
  every page larger and read twice without the style. *A hidden checkbox* is not announced as what it does.
- **Only the sections above the page are open, and a section with more than 100 pages shows the present page alone.** Otherwise the size of all pages together
  grows with the square of their number. The page of the section lists everything.
- **One style sheet with a part of its hash in its name.** Copies in each page would grow with the site. A question mark with a version behind a fixed name can
  meet a file of the site with that name, and some caches ignore it. The price is that an old page kept by a browser can refer to a style sheet that is gone.
- **Words are parameters of the site** with English defaults, in `params.words`. This is no support for several languages; phase 5 can read the same place.
- **Everything that can scroll can have the focus**, so wide code and tables are stops of the Tab key even when they are narrow: without a script the
  page cannot know which ones need it.

## Extensibility

This section covers the whole project. This change delivers the first two rows of the table; phase 2 delivers the interface.

### Where Hugo can and cannot be extended

Hugo v0.173.2 lets a site replace much through templates: shortcodes, seven kinds of render hooks, output formats with their own
templates, content adapters that create pages, and themes and modules that bring all of these. Outside templates it is closed:

| Area | State in v0.173.2 | Source |
|---|---|---|
| Languages for highlighting | Looked up in the registry compiled into the program; no setting for others | `markup/highlight/chromalexers/chromalexers.go`; requests [#10421](https://github.com/gohugoio/hugo/issues/10421) and [#11496](https://github.com/gohugoio/hugo/issues/11496), closed |
| Template functions | Compiled in; a partial can return a value | requests [#2148](https://github.com/gohugoio/hugo/issues/2148) (closed) and [#12285](https://github.com/gohugoio/hugo/issues/12285) (closed as not planned) |
| Plugins in general | None; proposal open since 2018 | [#5510](https://github.com/gohugoio/hugo/issues/5510) |
| Outside programs | A fixed set with fixed uses; no general way to run a command | [security model](https://gohugo.io/about/security/), `config/security/securityConfig.go` |
| Markdown syntax | Goldmark's built-in extensions, switched on or off | `markup/goldmark/goldmark_config/config.go` |
| Image formats and filters | Built in. Some codecs are WebAssembly modules inside the program; we found no setting for a site's own | `internal/warpc/` |
| Steps in the build | One build hook, for search data, written as a template | [build hooks](https://gohugo.io/build-hooks/introduction/) |

These limits are choices that keep Hugo one fast, predictable program. We make another choice and accept its cost: an interface that
must be kept stable, and extensions that can be slow or fail.

### Our extension points

| Point | Receives | Returns | Forms | Phase |
|---|---|---|---|---|
| Highlighting | a block's text and language | lines of tokens | **grammar file**; program | 1; 2 |
| Look | site and page data | HTML | **template file** | 1 |
| Markdown elements | the element as data | HTML | template file; Lua; program | 2 |
| Template functions | arguments | a value | Lua; program | 2 |
| Shortcodes | arguments and inner content | HTML | template file; Lua; program | 2 |
| Content sources | settings, last state | pages and files | program; Lua for local data | 2 |
| Checks | pages, links, output paths | messages with file and line | Lua; program | 2 |
| Build steps | list of output files | new or changed files | program | 2 |
| Output formats | site and page data | a file | template file; Lua; program | 3 |
| Image handling | a file and the wanted size and format | a file | program | 4 |

### How an extension is loaded

A folder `extensions/NAME/` in the site holds `extension.toml` with the name, the interface version, the extension points it uses,
its form, and the access it asks for. The site's `bloodbinder.toml` must name the extension and grant that access; a folder that is
merely present does nothing. An extension that asks for more than was granted stops the build.

- **Lua**, run inside the program by Blood's `lua` package. For small functions that are called often. In the trial 1,000 calls took
  about 0.6 ms.
- **A separate program** in any language, started once per build. It reads one JSON message per line and answers the same way. For
  work with other tools or libraries. In the trial 1,000 calls took 10 to 13 ms.
- **WebAssembly** would join both advantages, a sandbox and any language. The packages of Blood 0.0.28 include no runtime for it,
  and we did not try to link an existing one. The interface does not exclude it.

### What an extension may access

| | Lua | Separate program |
|---|---|---|
| Files, network, environment | Nothing. The four functions that lead outside do not exist (tested) | **Whatever the user's account can do.** We pass an empty environment and only the messages, but this is not a sandbox |
| Time and memory | Limit of steps (tested) and of memory (offered by the package, not tested) | Time limit for each answer (tested), then the program is ended |
| Failure | An error with the extension's name; the build stops | The same, also when the program crashes or hangs (tested) |

A site author must therefore trust a separate program as much as any program they start. The configuration says so in words
(`run = true`), and the documentation does not call it safe. Limiting it with the system's own means is examined in phase 2.

### How the interface stays stable while Blood changes

- **No Blood type crosses the interface.** Both forms exchange the same JSON-like values: text, numbers, lists, maps. The
  highlighter's interface for Blood programs is separate and does change with Blood.
- **It has its own version number**, sent in the first message. We add fields and points within a version; removing or changing one
  needs a new version, and the previous version is served for at least one more release of ours.
- **It is described by schemas and example conversations** in the repository. These run as tests against the program and are the test
  kit for authors of extensions.
- **It is marked experimental** until our own parts use it: the external image encoder in phase 4 is the planned proof.

Phase 2 has its own OpenSpec change. It may correct this section; it must not break what phase 1 released.

## Risks / Trade-offs

- **[Chroma's grammars give other tokens in Blood's regular expressions]** → Test first, language by language; own grammars for the rest.
- **[A Blood release breaks the source or a package we use]** → Pin, daily trial, few importing modules. A break can still cost days,
  and there is no older release line that receives corrections.
- **[Safe Blood code corrupts memory because of the known gaps]** → The program runs on the author's own files, not as a server.
  Two builds must give the same bytes, tests also run with Blood's address checks (part `addresses` of `tools/check.sh`), and foreign input is kept out of this change.
  A wrong page remains possible; the text check protects code blocks only.
- **[An expression takes very long on certain text]** → Blood's `regex` limits the work of each search. The engine must notice
  when that limit is reached (decision 2); task 2.1 tests it.
- **[Weaker escaping than Go's]** → Strict refusal in scripts and unquoted attributes; stated in the documentation.
- **[The built-in look takes over the project]** → It has six requirements and no options except title, language and theme colours.
- **[One author's taste in formats]** → YAML and TOML front matter, one configuration format, one template language. Fewer choices are deliberate.

## Migration Plan

Nothing exists to migrate. A release is a tag; going back means downloading the previous one.

## Open Questions

- Whether a macOS program is offered. Blood supports it; nobody has tried ours there.
