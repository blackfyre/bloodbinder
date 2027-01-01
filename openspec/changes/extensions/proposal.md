# Proposal

## Why

A site today can be changed with templates, grammars and a theme. It cannot calculate something that the template language does not know, take pages from
anywhere but Markdown files, or change how a single image or link is written. Authors of Hugo sites know the first two limits: template functions are compiled in, and there
is no general way to run a program. Phase 2 opens these three places without a rebuild of Bloodbinder.

Code by others is also the largest new risk of the project. A site that somebody downloaded can bring a program, and its own settings can ask for it to run. The change therefore
begins with who agrees to what, and offers few extension points that work completely.

## What Changes

- **Template functions in Lua.** A file with a function, four lines of description and one line in the settings. The function is used like a filter and reaches nothing but its arguments.
- **Content sources in any language.** A program writes one JSON object for each page. Its pages are treated as Markdown files in one folder of the site.
- **A template for a Markdown element:** image, link, heading and quote.
- **No program starts before the person at the computer has agreed.** `bloodbinder allow NAME` shows what would run and keeps the agreement outside the site. It holds for exactly this content at
  this place. `--allow-run NAME` agrees for one build, and `--allow-run NAME=FINGERPRINT` only for a known content. A line in the site's own settings is needed as well and is never enough.
- **`bloodbinder test-extension NAME`** runs the shared tests of a kind of extension with the released program.
- **Schemas of all messages**, examples that run as tests, and a check that compares the schemas with the last release.
- An example of each of the three in the documentation, built and tested by the checks.

Everything here is marked as experimental until phase 4 uses it for a real task. Sites of version 0.1.0 are built as before.

**In the next change, directly after this one and before phase 3:** shortcodes and a template for tables. The first user, a multilingual personal site, needs both for its move in phase 7: it has shortcodes of its own with a second form for feeds, and its own look
for tables.

**Left for later**, each until a real site needs it: checks and build steps as extensions, functions and highlighting by separate programs, content sources in Lua, files such as pictures from content sources, limiting a program with the
means of the system. `design.md` has the reasons and says what each needs.

## Capabilities

### New Capabilities

- `extensions`: how an extension is described, named, agreed to, run, limited and tested, and how it fails
- `template-functions`: functions in Lua, their values, their limits and what they cannot reach
- `content-sources`: pages from a program, the conversation with it, and what such pages may do

### Modified Capabilities

- `page-templates`: templates for Markdown elements and their data
- `site-build`: the settings of extensions, a site whose pages all come from a content source, and what repeatable means when a source changes its answers
- `markdown-rendering`: raw HTML in pages of a content source

## Impact

- **Code:** new modules for descriptions, agreements, programs, content sources and functions; small edits in `template`, `markdown`, `content`, `build` and `main`. `tasks.md` says which task owns which file.
- **Dependencies:** Blood's own package `lua`, which declares that it uses no system function and no foreign code. Nothing else.
- **Commands:** `allow` and `test-extension` are new, and `build` gets `--allow-run`.
- **Files outside the site:** records of agreements, and a private copy of a program's folder while it runs.
- **Threats:** each question in `docs/threats.md` under "Extensions, phase 2" gets a requirement or a stated limit, and a test. `design.md` has the table.
- **Phase 2:** it consists of this change and then the one for shortcodes and tables. Checks and build steps leave it and wait for a real need. `docs/roadmap.md` says the same.
