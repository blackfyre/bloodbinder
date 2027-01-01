# Tasks

Each task names the files that it owns and the check that shows it is done. Two tasks that run at the same time own no file together. "The checks" are `tools/check.sh`. Blood guides and the source of its packages come first: nothing about its library
is taken from memory. Group 1 is done by one worker, because everything else builds on its types. Then the tasks of group 2 can all be done at the same time, and so can those of group 3. Groups 4 and 5 follow.

```mermaid
flowchart LR
  a[1 Shared shape] --> b1[2.1 Elements] & b2[2.2 Functions in Lua] & b3[2.3 Programs] & b4[2.4 Agreement] & b5[2.5 Schema check]
  b2 --> c1[3.1 Filters in templates]
  b1 --> c1
  b1 & b3 --> c2[3.2 Content sources]
  b4 --> c3[3.3 The command allow]
  c1 & c2 & c3 --> d[4 Put together]
  b5 --> d
  d --> e[5 Show it]
```

An arrow means "is needed by".

## 1. Shared shape (one worker)

- [x] 1.1 Compare the specifications with the decisions of `design.md` and with the version of Blood that is pinned then, and surface what no longer fits; verify with `openspec validate --all --strict`
- [x] 1.2 Write `schemas/extension.json`, `schemas/content-source-1/` and `schemas/functions-1/` with valid and invalid examples for each scenario that is about a message; verify that each example is named after its scenario and its category. Owns `schemas/`
- [x] 1.3 Add the types that the modules share: a described extension, a failure with its category, and the parts of a page as a tree; verify with `./dev blood check` and that two builds of `docs/site`, before and after, are the same. Owns `src/pages.blood`, `src/extension.blood` and, until this task ends, each file that uses `Part`
- [x] 1.4 Read the tables `[extensions.NAME]` and each `extension.toml` with known keys and lines, and keep the list of their files apart from what is published; verify the scenarios "Folder that nothing names", "Table without a folder", "Name that leads elsewhere", "Misspelt key", "Script that lies elsewhere", "Folder that is the site", and those of `site-build` on settings. Owns `src/content/settings.blood`, `src/content/extensions.blood` and their tests

## 2. Parts that do not need each other

What they share is in `src/extension.blood`, `src/pages.blood` and `schemas/`, which no task of groups 2 and 3 owns. Who needs a change there says so first, and it is made for all. Each task writes its failures as `extension.Failure`, and cuts a text
by an extension with `extension.shortened`. The last lines of an error output go into `Failure.output`, and `Failure.lines` shows all of it.

- [x] 2.1 Templates for image, link, heading and quote; verify all scenarios of `page-templates`, that the CommonMark examples give the same result with and without templates that repeat the built-in form, and that a site without them has the same bytes as before. The site's own templates are in `Site.parts`, so `markdown` can see there which elements have one. Owns `src/markdown.blood`, `src/markdown/`, `src/template/site.blood`, `src/template/data.blood`, `src/template/choice.blood` for the names in the folder `markdown`, `src/template/names.blood` for the data of an element, `src/template/elements.blood`, `tools/commonmark/` and their tests, and the mark of a checked address in `src/template.blood`, `src/template/place.blood`, `src/template/filters.blood` and, for the name of an entry in `[ ]`, `src/template/render.blood`
- [x] 2.2 The module for Lua: load, call, values in both directions, limits, a fresh state; verify the scenarios of `template-functions` that need no template, and a table of hostile scripts: loops in `pcall`, memory, depth, patterns, sorting, `string.rep`, source with 100,000 brackets. Add `lua` to `package.blood` and to the list of imports. Owns `src/functions.blood`, its tests, `package.blood`, `package.lock`, and the line for `lua` in `tools/check-imports.pl`
- [x] 2.3 The module for programs: find outside the project folder, which it is given and does not look for (2.4 finds it), start with an environment and in a session of its own, lines with limits, error output with secrets replaced before it is cut, end of the group; read both outputs in short turns, write the request without waiting, take SIGINT, SIGTERM and SIGHUP; verify with programs of the tests that are silent, endless, loud, crash, have a child, ask at the terminal, or read nothing, that none of them runs afterwards, also after each of these signals, and that 200 MB of error output stay within the limit of memory. The signals are watched before the first parallel work of a build and not while the site is written, see `design.md`; a test holds this order. A signal that was ignored when Bloodbinder started, as with `nohup`, stays ignored. Owns `src/programs.blood`, its tests and `tools/extension-programs/`. The rule that only this module may start a process goes into `tools/check-imports.pl` in task 4.1
- [x] 2.4 The module for agreements: project folder (a public function, for 2.3 too), private copy, the description read again with `content.describe`, hash, fingerprint, record, comparison, what changed with old and new values; verify with a table of single changes (byte, name, mode, link, setting, granted variable, `base_url`, `language`, place of the site, place of the program, empty folder) that each ends the agreement (`Settings.written_base_url` is the address without `--base-url`), that all but the two places change the fingerprint, and that records in the project folder or in a folder of another account are not used, and that a copy with folders without rights is removed. Owns `src/agreement.blood` and its tests
- [x] 2.5 `tools/check-schemas.pl`: examples against schemas, and schemas against those of the last release, read from its tag; verify with a pair of schemas for each row of the table in decision 4, and that an unreadable tag fails. `schemas/README.md` says which examples a schema allows. In Perl, `$` in a pattern also stands before a line break at the end, and in JSON Schema it does not. The tool is written in Perl with its core modules only. Owns this file and its cases in `tools/test-tools.sh`

## 3. Parts on top of them

- [x] 3.1 Use functions as filters, with names that are there once, and charge their work to the page; verify the remaining scenarios of `template-functions` and "Diagrams from code blocks". `names.blood` looks at branches that no page runs, and has to know the functions as well. `load` and `write_site` get the functions as an argument. Needs 2.1 and 2.2. Owns `src/build.blood` for the call, `src/own_templates_tests.blood`, `src/template.blood`, `src/template/site.blood`, `src/template/names.blood`, `src/template/filters.blood`, `src/template/parse.blood`, `src/template/render.blood`, `src/template/functions_tests.blood`, and the limit of 8 extensions in `src/functions.blood` and its tests
- [x] 3.2 The conversation of a content source: request, answers, limits, secrets, pages with checked fields; verify that every example in `schemas/content-source-1/` ends with the category in its name, and the scenarios of `content-sources`. A page of a source has its name in `Page.extension`, by which `markdown` finds the right `raw_html` and the words for its messages; when it names a `template` that is not there, the message names the extension and the category. Such a page has no file, and `built-in/templates/base.html` takes a page without one for the page for unknown addresses: it has to know that page in another way, so that pages of a source get their description and address in the head. Needs 2.1 and 2.3. Owns `src/sources.blood`, `src/content.blood`, `src/content/names.blood`, `src/content/front_matter.blood`, `src/markdown.blood`, `src/markdown/`, `src/template/choice.blood`, `src/template/data.blood`, `built-in/templates/base.html` with `src/built_in/look.blood`, which `tools/built-in.pl` makes from it, and their tests
- [x] 3.3 What `allow` shows and asks, as functions that return lines; verify the scenarios of "The agreement shows what would run", "The warning stands last" and "The answer is given to the question", with names and values that hold control characters, and with letters that look like others. Needs 2.4. Owns `src/allow.blood` and its tests

## 4. Put together (one worker)

- [x] 4.1 Connect everything in the order of the specification: settings, site, templates, agreement, sources, pages; add `--allow-run` in both forms, `allow`, `test-extension` and the error about files that a program left in the site; verify exit codes, and that no program starts when anything before it has an error. Until then `content.read` refuses each site that names an extension; `Options.runs_extensions` goes away together with `refuse_extensions` and its test. So does `blood-lint.json`, which allows functions that nothing calls yet. `tools/check-imports.pl` then refuses `namespace agreement` in any file but `src/agreement.blood` and tests, because only that namespace can make the `Agreed` without which no program starts. Owns `blood-lint.json`, `src/build.blood`, `src/main.blood`, `src/explain.blood`, `src/content.blood`, `src/content/extensions_tests.blood`, `src/documentation_tests.blood`, the rows for the new option and commands in `docs/site/settings.md`, without which the tests fail, and `tools/check-imports.pl`
- [x] 4.2 Add the part `extensions` to `tools/check.sh` with the finished program: a site from a stranger starts nothing with any command; each of the three examples builds; each kind of failure leaves the output as it was; no process and no copy of a folder remains. Show in `tools/test-tools.sh` that the part can fail. Add `check-schemas.pl` to the parts and to the workflow, with the tag of the last release. Owns `tools/check.sh`, `tools/check-extensions.sh`, `tools/test-tools.sh`, `tools/check-workflow.pl` and `.github/workflows/check.yml`
- [x] 4.3 An independent review with the question of how a stranger's program could run or a secret be published; verify that each valid finding has a test. Owns no file

## 5. Show it

These three can be done at the same time.

- [x] 5.1 Documentation in `docs/site`: one page each for functions, content sources and templates of elements, with the smallest example in full, all limits and categories, what a program can do, where its cache and data belong, why a function escapes before `raw`, how to use one in an automatic job with a fingerprint, that an agreement does not cover what another program looks up by its name, as `env tool` does, and which folders must not belong to another account or be open to a group; bring `templates.md`, `settings.md`, `content.md`, `status.md` up to date; verify that tests build each example and that `tools/check.sh docs` runs the commands. Owns `docs/site/` and the tests for it
- [x] 5.2 Move the questions in `docs/threats.md` into a table with the tests that now exist, each with the state that its test shows; verify that each named test exists. Owns `docs/threats.md`
- [x] 5.3 Measure as decision 9 says, with the finished program of this change and of the release before it; verify that a site without extensions takes no more than 5 % more of the processor's time. Write the numbers, also for a call, a page with functions and a source with 1,000 pages. Owns `docs/measurements.md`
- [x] 5.4 Bring `README.md` and `docs/roadmap.md` to the state reached; verify each statement against a scenario. Needs 5.1 to 5.3

## Workflow follow-up

- The release that contains this change, its announcement and the end of the mark "experimental" need the maintainer's word.
