# OpenSpec tasks

Merge each group after the previous one. Each group includes its tests, examples and changes to `docs/threats.md`.
Accept only settings already implemented. Keep the remaining OpenSpec tasks open at the first release boundary.
For every merge run `./dev blood check`, `./dev blood test`, `./dev blood lint` and `openspec validate --all --strict`.
Regenerate built-in files with `tools/built-in.pl` when needed. Run `tools/check.sh docs` after documentation site edits,
`tools/test-tools.sh` after tool edits and `tools/check.sh` before committing. Obtain independent review of changed trust boundaries.

## 1. Publication and archive

- [ ] 1.1 Capture version 0.3.0 output and diagnostics for notes, the example and documentation. Include strict mode, future dates, existing parameter names, template helpers and copied data. Compare after each group.
- [ ] 1.2 Connect settings, section selection and one clock to local and returned pages. Test offsets, equal boundaries, expiry, dated and undated drafts, hidden files, missing dates on published posts and links to excluded targets. Compare fixed-clock builds with reversed source answers.
- [ ] 1.3 Add the shared address and budget checks, sorted archive, pager, summary and built-in links. Test undated drafts last, empty, exact and partial slices, ties, custom templates, base paths, stale output and collisions. Check the boundary and first excess of each applicable limit in every group.
- [ ] 1.4 Add the offline link check to `tools/check.sh` and its workflow. Use the existing isolated browser with requests blocked. Parse every HTML file under a sample base path. Map local URLs to files and fragments to identifiers. Break a file link and a fragment separately to prove failure.

## 2. Tags and other taxonomies

- [ ] 2.1 Build the term index and overview from archive order. Reuse paging and output checks. Test section alone with and without tags, a path override, the final tag disappearing, repeated labels, two taxonomies, Unicode composition, case collisions, disabled overviews, hostile paths and empty overviews.
- [ ] 2.2 Add templates and fields. Check escaped labels, translated words, keyboard use and narrow layouts with `tools/look.sh`. Test local errors before an authorised program runs and returned errors before writing. Verify the limits with dense and sparse inputs.

## 3. Full-text RSS and first release boundary

- [ ] 3.1 Test the single feed switch, default address, overrides and refused table. Check identifiers and public membership before limiting. Compare an imported fixture before and after a move. Test duplicate, missing and malformed identifiers outside the window. Keep source schemas unchanged.
- [ ] 3.2 Render feed parts, absolute addresses and XML. Verify the pinned XML package, import rules and licences. Test nested variants, permitted raw HTML, tables, footnotes, query strings, code text, Lua isolation and unused variants. Check invalid scalars, hostile attributes, unsupported HTML and byte limits.
- [ ] 3.3 Add an independent RSS validator to the offline browser check. Reject DTDs before XML parsing. Use DOMParser in XML mode and check namespace, version, required fields, self link, dates, distinct guids, order and item count against fixtures. Parse each description as HTML and compare body text and absolute destinations. Check local destinations against the site, including fragments.
- [ ] 3.4 Prove failure with malformed XML, a missing channel field, repeated guid, wrong date, truncated body and relative image in separate fixtures. Run with networking disabled. Verify discovery, unchanged output on failure and byte equality across repeated builds.
- [ ] 3.5 Document the supported subset, migration, preview risks and clock behaviour in tested examples and command help. Update status and inventory. The first release can stop here after all checks pass. Leave later features marked as planned.

## 4. Sitemap and related posts

- [ ] 4.1 Generate the sitemap with the XML writer for sites with and without posts. Independently parse it and compare the complete official URL set, base path and update dates. Exercise missing updates, preview, duplicate paths and size limits.
- [ ] 4.2 Rank related posts from term members. Test ties, self exclusion, newer matches, empty results and visit limits. Run the feed validator and link check on the combined example.

## 5. Patterns and aliases

- [ ] 5.1 Apply patterns before indexing links. Check fallback for undated drafts, explicit addresses, section changes, page folders, malformed tokens, source restrictions and collisions with generated or copied files.
- [ ] 5.2 Write aliases for ordinary, home and section pages with and without a blog. Apply the shared output checks. Check refresh, canonical, visible link and noindex in the browser. Confirm unchanged guids, new feed links, no aliases in the sitemap and safe removal.

## 6. Article metadata and Markdown

- [ ] 6.1 Encode article data and parse it back from the browser DOM. Test missing metadata on undated drafts, script endings, quotes, missing fields, dates, absolute URLs and requests to other hosts.
- [ ] 6.2 Check both Markdown switches on home, section and ordinary pages without a blog and on posts. Test exact body bytes, front matter removal, comments, raw HTML, page ownership, excluded posts and refused source requests. Document the hosting requirement.

## 7. Data and menus

- [ ] 7.1 Read bounded local TOML before starting sources. Test links at every path component, invalid input, limits, escaped values, unpublished data and unchanged public downloads.
- [ ] 7.2 Render menu links and active state. Test all five independent site settings alone and together without a blog. Reject duplicate forms under `[blog]`. Test ordering, missing destinations and base paths. Check the final example by keyboard and run both offline checks. Update status, roadmap and the inventory with delivered and deferred items.
