# Feasibility trials

Five small programs that ask whether Blood 0.0.28 can carry a static site generator today. They are evidence, not a base
to build on: nothing in `src/` uses them. Repeat all of them with:

```sh
./dev sh spikes/run.sh
```

Measured on 31 December 2026 in the project's container (Blood 0.0.28, Clang 19.1.7, Linux x86-64, six CPU cores). Some
results come from the content of a multilingual personal site whose repository is not public: 63 Markdown files, 71 code blocks and 28
images. `run.sh` repeats every trial on the public samples in this folder only.

| Trial | Works | Result |
|---|---|---|
| 1. Markdown | yes, with our own renderer | 63 of 63 files give the same HTML as the `md` package's renderer after normalisation |
| 2. Highlighting | yes, with our own grammars | 71 of 71 blocks keep their text and lines; 59 are coloured, the other 12 are plain text |
| 3. Images | resizing yes, **lossy WebP no** | lossless WebP is 9.0 times the size of lossy WebP at quality 75 |
| 4. Templates | yes, with our own interpreter | 10,000 renders of a 150-byte page in about 35 ms |
| 5. Extension | yes, two ways | Lua inside the program, and a separate process |

## 1. Markdown (`markdown/`)

The `md` package parses CommonMark and GitHub's extensions and hands over events. The trial renders those events itself, so
that each heading, image, link, code block, table and blockquote can go through a template file read at run time. Tables,
raw HTML, nested lists and task lists work.

- **Missing in Blood:** footnotes and attributes (`{#id .class key="value"}`). The trial adds both in its own code.
- **Limits of the trial:** attributes only on headings, paragraphs and code fences; footnotes of one line only; an image that
  stands alone is still wrapped in `<p>`.
- **Normalisation** in the comparison ignores white space, `id`, `style` and `align` attributes, and how quotes are written.
- **Not tested:** the difference from Goldmark, the parser Hugo uses; heading identifiers, tables of contents, summaries,
  shortcodes, definition lists and mathematics.

## 2. Syntax highlighting (`highlight/`, `theme/`)

Blood's `syntax` package has a fixed set of languages. Of the first site's languages it lacks Go, PHP, Vue, HTML, SCSS,
Blade, DBML, G-code, INI, HTTP and Markdown. The trial therefore reads grammars from text files at run time: regular
expressions with states, and one grammar can use another. `syntax` is the fallback.

- Every line is in its own element for every language, including a language nobody knows. An unknown language gives a
  warning and plain text.
- 71 program starts, one per block, took 0.11 s together.
- `theme/` turns one text file into CSS for a light and a dark scheme, without a script. It computes the contrast of every
  colour (lowest: 6.11 to 1) and refuses a theme below 4.5 to 1. A separate calculation gave the same lowest value.
- One mistake during the trial shows the main risk: the Blade grammar entered a state and did not leave it, so the rest of
  the block had the wrong colours. The text stayed intact.
- Chroma, the highlighter in Hugo, keeps its 320 languages in XML files under the MIT licence. Of their 10,219 patterns,
  10,177 compile with Blood's `regex` package. This was a single measurement outside this folder; see
  [docs/existing-work.md](../docs/existing-work.md).
- The trial does not notice when a regular expression uses up its budget; it would treat that as "no match".
- **Not tested:** whether colours match those of any other highlighter, and large files.

## 3. Images (`images/`)

Decoding, Lanczos resizing and encoding work. For 28 images resized to 800 pixels wide, decoding took 3 to 24 ms and
resizing 2 to 14 ms. The mean difference per channel from Pillow's Lanczos filter rounds to 0.000.

| Output of the 28 images | Bytes |
|---|---:|
| Blood, WebP (lossless, the only kind it writes) | 14,500,122 |
| Blood, JPEG quality 80 | 2,557,154 |
| Pillow, lossy WebP quality 75, for reference | 1,613,072 |

**Missing in Blood:** lossy WebP, AVIF output, EXIF rotation and colour profiles.

## 4. Templates (`template/`)

An interpreter for values, filters, conditions, loops and includes. Templates are read at run time, values are escaped
unless marked `raw`, and an unknown name is an error: `typo.html:2: "page.titel" has no value`.

**Not tested:** base templates with blocks, functions with several arguments, and a site with thousands of pages.

## 5. Extension without a rebuild (`extension/`)

| | Lua 5.1 in the program (`lua` package) | Separate process, one JSON message per line |
|---|---|---|
| Start and first answer | 0.14 to 0.16 ms for loading | 1 to 6 ms |
| 1,000 further calls | 0.6 ms | 10 to 13 ms |
| Files, network, environment | none: `io`, `os`, `require` and `loadfile` do not exist | whatever the user's account may do; the environment is empty |
| Endless loop | stopped by a step limit | given up after a time limit; that the process then ends was not checked |
| Crash | an error value | noticed, reported |
| Language | Lua only | any |

A separate process is **not a sandbox**. A WebAssembly extension was not tested: Blood compiles to WebAssembly, but the
packages at v0.0.28 include no runtime that loads a module.

## Distribution and packages

Tried once, outside this folder:

- **Static program:** the highlighting trial, linked for `x86_64-unknown-linux-musl` with `BLOOD_CPU=generic` after adding Debian's
  `musl-dev`, is one file of 731,168 bytes. It coloured a sample in a bare Debian image.
- **Built-in data:** Blood documents no way to embed files. All 320 Chroma grammars as text constants (2.3 MB) compile in 0.8 s and give a
  program of 2.4 MB; two of the grammars were compared with their files and are the same.
- **Library in a workspace:** a program beside it can use it, and so can another package through Git with a tag and a path. A function
  whose error type comes from a dependency forces its users to declare that dependency too.

## Other things we met in Blood

- `blood fmt` answers "formatting is not implemented yet".
- A site generator written for Blood 0.0.25 three days earlier does not build with 0.0.28, and `blood rewrite --to 0.0.28`
  did not migrate it. See [docs/existing-work.md](../docs/existing-work.md).
