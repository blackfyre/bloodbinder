# Tasks

Each task names the files that it owns and the check that shows it is done. Two tasks that run at the same time own no file together. "The checks" are `tools/check.sh`. Blood guides and the source of its packages come first: nothing about its library
is taken from memory. Group 1 is done by one worker, because everything else builds on its types. Then the tasks of group 2 can all be done at the same time, and so can those of group 3. Groups 4 and 5 follow.

```mermaid
flowchart LR
  a[1 Shared shape] --> b1[2.1 Elements] & b2[2.2 Functions in Lua] & b3[2.3 Programs] & b4[2.4 Agreement] & b5[2.5 Schema check]
  b2 --> c1[3.1 Filters in templates]
  b1 --> c1
  b3 --> c2[3.2 Content sources]
  b4 --> c3[3.3 The command allow]
  c1 & c2 & c3 --> d[4 Put together]
  b5 --> d
  d --> e[5 Show it]
```

An arrow means "is needed by".

## 1. Shared shape (one worker)

- [ ] 1.1 Compare the specifications with the decisions of `design.md` and with the version of Blood that is pinned then, and surface what no longer fits; verify with `openspec validate --all --strict`
- [ ] 1.2 Write `schemas/extension.json`, `schemas/content-source-1/` and `schemas/functions-1/` with valid and invalid examples for each scenario that is about a message; verify that each example is named after its scenario and its category. Owns `schemas/`
- [ ] 1.3 Add the types that the modules share: a described extension, a failure with its category, and the parts of a page as a tree; verify with `./dev blood check` and that two builds of `docs/site`, before and after, are the same. Owns `src/pages.blood`, `src/extension.blood` and, until this task ends, each file that uses `Part`
- [ ] 1.4 Read the tables `[extensions.NAME]` and each `extension.toml` with known keys and lines, and keep the list of their files apart from what is published; verify the scenarios "Folder that nothing names", "Table without a folder", "Name that leads elsewhere", "Misspelt key", "Script that lies elsewhere", "Folder that is the site", and those of `site-build` on settings. Owns `src/content/settings.blood`, `src/content/extensions.blood` and their tests

## 2. Parts that do not need each other

- [ ] 2.1 Templates for image, link, heading and quote; verify all scenarios of `page-templates`, that the CommonMark examples give the same result with and without templates that repeat the built-in form, and that a site without them has the same bytes as before. Owns `src/markdown/`, `src/template/site.blood`, `src/template/data.blood`, `src/template/elements.blood` and their tests
- [ ] 2.2 The module for Lua: load, call, values in both directions, limits, a fresh state; verify the scenarios of `template-functions` that need no template, and a table of hostile scripts: loops in `pcall`, memory, depth, patterns, sorting, `string.rep`, source with 100,000 brackets. Add `lua` to `package.blood` and to the list of imports. Owns `src/functions.blood`, its tests, `package.blood`, `package.lock`, and the line for `lua` in `tools/check-imports.pl`
- [ ] 2.3 The module for programs: find outside the project folder, start with an environment and in a session of its own, lines with limits, error output with secrets replaced before it is cut, end of the group; read both outputs in short turns, write the request without waiting, take SIGINT, SIGTERM and SIGHUP; verify with programs of the tests that are silent, endless, loud, crash, have a child, ask at the terminal, or read nothing, that none of them runs afterwards, also after each of these signals, and that 200 MB of error output stay within the limit of memory. Try first whether `std.sys.Signals` works with the threads that the build uses, and surface it if not. Owns `src/programs.blood`, its tests and `tools/extension-programs/`. The rule that only this module may start a process goes into `tools/check-imports.pl` in task 4.1
- [ ] 2.4 The module for agreements: project folder, private copy, hash, fingerprint, record, comparison, what changed with old and new values; verify with a table of single changes (byte, name, mode, link, setting, granted variable, `base_url`, `language`, place of the site, place of the program, empty folder) that each ends the agreement, that all but the two places change the fingerprint, and that records in the project folder or in a folder of another account are not used, and that a copy with folders without rights is removed. Owns `src/agreement.blood` and its tests
- [ ] 2.5 `tools/check-schemas.pl`: examples against schemas, and schemas against those of the last release, read from its tag; verify with a pair of schemas for each row of the table in decision 4, and that an unreadable tag fails. The tool is written in Perl with its core modules only. Owns this file and its cases in `tools/test-tools.sh`

## 3. Parts on top of them

- [ ] 3.1 Use functions as filters, with names that are there once, and charge their work to the page; verify the remaining scenarios of `template-functions` and "Diagrams from code blocks". Needs 2.1 and 2.2. Owns `src/template/filters.blood`, `src/template/parse.blood`, `src/template/render.blood`, `src/template/functions_tests.blood`
- [ ] 3.2 The conversation of a content source: request, answers, limits, secrets, pages with checked fields; verify that every example in `schemas/content-source-1/` ends with the category in its name, and the scenarios of `content-sources`. Needs 2.3. Owns `src/sources.blood`, its tests, `src/content.blood` and `src/content/names.blood`
- [ ] 3.3 What `allow` shows and asks, as functions that return lines; verify the scenarios of "The agreement shows what would run", "The warning stands last" and "The answer is given to the question", with names and values that hold control characters, and with letters that look like others. Needs 2.4. Owns `src/allow.blood` and its tests

## 4. Put together (one worker)

- [ ] 4.1 Connect everything in the order of the specification: settings, site, templates, agreement, sources, pages; add `--allow-run` in both forms, `allow`, `test-extension` and the error about files that a program left in the site; verify exit codes, and that no program starts when anything before it has an error. Owns `src/build.blood`, `src/main.blood`, `src/explain.blood` and `tools/check-imports.pl`
- [ ] 4.2 Add the part `extensions` to `tools/check.sh` with the finished program: a site from a stranger starts nothing with any command; each of the three examples builds; each kind of failure leaves the output as it was; no process and no copy of a folder remains. Show in `tools/test-tools.sh` that the part can fail. Add `check-schemas.pl` to the parts and to the workflow, with the tag of the last release. Owns `tools/check.sh`, `tools/check-extensions.sh`, `tools/test-tools.sh`, `tools/check-workflow.pl` and `.github/workflows/check.yml`
- [ ] 4.3 An independent review with the question of how a stranger's program could run or a secret be published; verify that each valid finding has a test. Owns no file

## 5. Show it

These three can be done at the same time.

- [ ] 5.1 Documentation in `docs/site`: one page each for functions, content sources and templates of elements, with the smallest example in full, all limits and categories, what a program can do, where its cache and data belong, why a function escapes before `raw`, and how to use one in an automatic job with a fingerprint; bring `templates.md`, `settings.md`, `content.md`, `status.md` up to date; verify that tests build each example and that `tools/check.sh docs` runs the commands. Owns `docs/site/` and the tests for it
- [ ] 5.2 Move the questions in `docs/threats.md` into a table with the tests that now exist, each with the state that its test shows; verify that each named test exists. Owns `docs/threats.md`
- [ ] 5.3 Measure as decision 9 says, with the finished program of this change and of the release before it; verify that a site without extensions takes no more than 5 % more of the processor's time. Write the numbers, also for a call, a page with functions and a source with 1,000 pages. Owns `docs/measurements.md`
- [ ] 5.4 Bring `README.md` and `docs/roadmap.md` to the state reached; verify each statement against a scenario. Needs 5.1 to 5.3

## Workflow follow-up

- The release that contains this change, its announcement and the end of the mark "experimental" need the maintainer's word.
