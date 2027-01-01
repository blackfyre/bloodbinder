# OpenSpec tasks

## 1. Shared types and boundaries

- [x] 1.1 Confirm the OpenSpec change `extensions` as the baseline. Run `openspec validate --all --strict`.
- [x] 1.2 Read the pinned Blood guides. Capture baseline output for the example, documentation and tables with attributes. Add shared types in `src/pages.blood` for shortcode parts, arguments, opening lines and table cells with child parts. Update exhaustive matches and shared interfaces together. Verify `./dev blood check` and unchanged baseline output.
- [x] 1.3 Agree the exact part fixtures, valid name index and output choice. Expose the common types before group 2. Keep changes to shared files and progress in this file with one worker.

## 2. Two workers in parallel

Each worker owns only the paths in its OpenSpec task. Both use the shared types from group 1.
Use `pages.SHORTCODE_BODY`, `pages.SHORTCODE_FILES` and `pages.shortcode_content()` in `src/pages_tests.blood` as the input, site paths and expected tree.
- 2.1 calls `template.shortcodes_of(site.parts)` once per pass. Use `lookup(name, .Page)`, sorted `names`, `pages.is_shortcode_name` and `template.elements_of(site.parts).table`. Keep each `pages.Cell` range within `element.parts`.
- 2.2 replaces the temporary errors in `content_html` and adds tables to the known elements and name checks. Render each cell range once. Pass `pages.Output` through children and use `lookup` for each call. Normal builds use `.Page`. Test `.Feed` directly.

Run heavy checks separately. Group 3 starts when both sets of tests pass.

- [ ] 2.1 Own `src/markdown.blood` and `src/markdown/`, including tests. Parse `:::note`, `:::` and `:::badge label="Metric" /`. Test literal prefixes, invalid forms, unmatched closers and all remaining names and lines at the page boundary. Recognise Hugo calls, check names and limits, and build nested parts and table cells. Keep links, highlighting, attributes, notes and source lines through preparation and finishing. Test the part fixtures, escaped quotes, malformed calls, code, nesting, every boundary, tie breaking, source permissions and uneven tables. Check with `./dev blood test` and `tools/check.sh commonmark`.
- [ ] 2.2 Own `src/template.blood` and `src/template/`, including tests. Use the shared index and add names, data, rendering and feed selection. Use the same part fixtures directly. Test all cell fields, block newlines, missing arguments, nested variants, escaping, Lua order, shared limits and template errors. Check with `./dev blood test`.

## 3. Integration and evidence

- [ ] 3.1 Connect both paths in the build and preflight. Test local errors before an authorised source starts. Test hostile source pages, redaction, unchanged output on failure and no process from a call. Cover `--strict`, omitted bodies, table links, large padded rows and unchanged fallback bytes. Compare two builds with fixed inputs and clock. Exercise the finished program in `tools/check-extensions.sh` and run `tools/test-tools.sh` after tool edits.
- [ ] 3.2 Add tested examples and migration guidance in `docs/site/`. During implementation, correct the “take” entries for `details`, `figure` and the other embedded shortcodes in `docs/hugo-inventory.md`. Record that the site supplies all shortcodes. Update the status, roadmap and `docs/threats.md` with concrete tests. Verify the table by keyboard and at narrow widths. Run `./dev blood test`, `tools/check.sh docs` and `tools/look.sh`.
- [ ] 3.3 Run `tools/check.sh`. Obtain independent review of untrusted input, work limits, rendering order and compatibility. Add regression tests for confirmed findings and repeat affected checks. Verify every scenario against a test.
