# Proposal

## Why

Readers need a way to browse older posts and subscribe to new ones. Phase 2 already lets shortcodes produce a second form for feeds.

## What Changes

- List all posts on the chosen section page, newest first. Read tags directly from front matter. Preview undated drafts after dated posts.
- Set `feed = true` under `[blog]` for full RSS with permanent identifiers. This is the first release boundary.
- Let any site request a sitemap, old addresses, a menu, local data and Markdown copies.
- Offer related posts, post address patterns and article metadata.

## Capabilities

### New Capabilities

- `blog` covers publication, lists, taxonomies, related posts, post addresses and article metadata.
- `site-outputs` covers shared output limits, the sitemap, aliases and Markdown copies.
- `post-feeds` covers RSS, identifiers and full text.

### Modified Capabilities

- `site-build` accepts independent site and blog settings.
- `page-templates` selects the post list template and adds local data and a menu for any site.
- `content-tree` recognises fields only where enabled and orders the chosen section by date.
- `default-look` keeps the blog branch of side navigation short.
- `content-sources` accepts optional post fields in page answers.
- `shortcodes` selects feed templates in a build that requests a feed.

## Impact

Keep version 0.3.0 behaviour without the new settings. Extend the existing page answer without adding a message kind or native dependency.
Implementation touches content, Markdown, templates, the build, the built-in look, offline checks and documentation.
The [design](design.md) gives examples and migration rules. The [OpenSpec tasks](tasks.md) separate the merges.
