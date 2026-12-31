# Tasks

Each task says how it is verified. "The checks" are `tools/check.sh`, created in 1.2: it runs
Blood through `./dev` and OpenSpec from the developer's machine or the workflow. Group 2 comes before everything that
depends on highlighting because it decides whether the plan holds (design, decision 1).

## 1. Workspace, checks and Blood's releases

- [x] 1.1 Turn the repository into a workspace with the program and an empty `packages/highlight`; pin the version in `workspace.blood`; verify that `./dev blood test` runs tests of both members
- [x] 1.2 Add `tools/check.sh` with check, test, lint, OpenSpec validation, equal pins, the list of allowed imports and `spikes/run.sh`; verify that each part fails on a deliberate mistake
- [x] 1.3 Add `tools/try-blood.sh [VERSION]` as decision 9 describes, without the documentation site; verify with 0.0.28 (passes) and with a copy of the source that the version refuses (fails, names the step, leaves the working tree unchanged)
- [x] 1.4 Add the workflows `check` (every push) and `blood-newest` (daily and by hand); verify locally that the scripts end early when there is no new release, record a successful version with its checksum as ready, and prepare one issue text per failed version; verify the workflow files with a linter, and see `check` pass on GitHub; note in `docs/roadmap.md` that `blood-newest` first runs after it is merged, because GitHub starts scheduled and manual workflows from the main branch only
- [x] 1.5 Describe in `docs/blood-releases.md` what to do when a trial fails or succeeds; verify by following it once for a trial made to fail
- [x] 1.6 Add `musl-dev` to the container, pinned like the other packages; verify that the version program builds for `x86_64-unknown-linux-musl` and runs in a bare image

## 2. Highlighter: engine and grammars

- [x] 2.1 Read Chroma's grammar format and run rules, groups, states, includes and nested grammars; verify with unit tests for each part, for the step limit and for an expression that uses up its budget
- [x] 2.2 Add a test that runs Chroma's test files and prints a table of languages: same tokens, other tokens, not readable; verify that the table covers all 707 files with expected tokens, counts the 22 files for guessing a language separately, and marks the grammars without one
- [x] 2.3 Decide with that table: list the languages to ship and those that need an own grammar, in `packages/grammars/README.md`; verify that all 25 minimum languages have a way, or stop and surface it
- [x] 2.4 Write the missing minimum grammars, starting from `spikes/highlight/grammars`; verify that each has its own test file and that the outer language continues after a nested part
- [x] 2.5 Add property tests for "text is never lost" and "one element per line" over random text in all shipped languages; verify that a deliberately broken grammar is caught
- [x] 2.6 Read themes, write CSS for both schemes, refuse contrast below 4.5 to 1; verify with the cases of `spikes/theme`
- [x] 2.7 Record origin and licence of each grammar and add the notices; verify that every file in `packages/grammars` is on the list
- [x] 2.8 Write the package's README with a complete example; verify by building that example as a separate package that takes the highlighter through Git

## 3. Content

- [x] 3.1 Read the folder into pages, sections, page folders and other files; verify the scenarios of `content-tree` with folders in memory, including links to the outside
- [x] 3.2 Read front matter in YAML and TOML, and `bloodbinder.toml`, with known keys and lines in messages; verify the scenarios for settings, unknown keys, broken front matter and dates
- [x] 3.3 Compute addresses, titles, order and drafts; report collisions; apply the base address; verify those scenarios
- [x] 3.4 Document the folder rules in `docs/site/content.md`; verify that its example folder is a test

## 4. Markdown

- [x] 4.1 Render `md` events to HTML with heading identifiers and table of contents; verify with the CommonMark examples and record each intended difference
- [x] 4.2 Add attributes and footnotes in full; verify the scenarios and that attributes cannot carry scripts
- [x] 4.3 Add alerts, images without a paragraph and the raw HTML setting with its warning; verify the scenarios
- [x] 4.4 Resolve and check links, images and headings between pages; verify the scenarios with broken and correct links
- [x] 4.5 Connect code blocks to the highlighter with warnings and marked lines, and load grammars and the theme from the site; verify the scenarios that need a page, including a new, a replaced and a faulty grammar
- [x] 4.6 Document the supported Markdown in `docs/site/markdown.md`; verify that each example is rendered by a test

## 5. Templates

- [x] 5.1 Write the interpreter with base templates, blocks, local names and filters with arguments; verify the scenarios of `page-templates`
- [x] 5.2 Add escaping rules for scripts and unquoted attributes; verify with a table of hostile values
- [x] 5.3 Define the data for site, page and code block, and choose templates; add `bloodbinder explain`; verify its scenario
- [x] 5.4 Document language, data and filters in `docs/site/templates.md`; verify that every filter in the program is on the page

## 6. Built-in look and output

- [ ] 6.1 Write the built-in templates and style, with a sign for marked lines of code that also shows on an empty line; verify in a browser at 320 and 1280 pixels, in both schemes, without scripts, and with an accessibility checker that becomes part of the checks
- [x] 6.2 Turn built-in files into Blood source with a script; verify that the checks fail when the result is out of date
- [x] 6.3 Write output in one step with the list of own files; verify the scenarios for failed builds, foreign files and removed pages
- [ ] 6.4 Connect the commands `build`, `explain`, `licences` and `version`; verify exit codes, `--strict`, `--clock` and two builds with the same bytes; remove `blood-lint.json`, which allows functions that no command uses yet

## 7. Try it

- [ ] 7.1 Write the documentation site in `docs/site`: quick start, content, Markdown, highlighting with an own grammar, templates, configuration, what works and what does not yet; verify with a strict build in the checks
- [ ] 7.2 Build the static program and the container image with one script that also writes checksums; verify both in bare Debian 13 and Alpine images, and that files written by the container image belong to the user who started it
  - Done: `tools/release.sh`, a list of parts, and checks of program and image with `version` and `explain`. Missing until 6.4: `build` in both, and who owns the files
    that the image writes. The check is written; `docs/releases.md` says which word to add
- [ ] 7.3 Run the quick start from the text of its page in a bare image; verify that a changed option makes it fail
- [ ] 7.4 Measure build time and memory for the documentation site and for 1,000 generated pages; verify by recording the numbers and the machine in `docs/measurements.md`
- [ ] 7.5 Extend `tools/try-blood.sh` to build the documentation site with both versions and compare; verify with a change that alters one page
- [ ] 7.6 Update README and `docs/roadmap.md` to the state reached; verify each statement about a feature against a scenario

## Workflow follow-up

- An independent review of the change before the first tag, with attention to file writing and escaping.
- Publishing the repository, the first release, the documentation site and the announcement are done by the maintainer or with their word.
