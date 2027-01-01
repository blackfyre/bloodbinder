# Proposal

## Why

Readers need a way to browse older posts and subscribe to new ones. Phase 2 already lets shortcodes produce a second form for feeds.

## What Changes

- Let a site choose a section of posts. Publish them when due and make a separate archive with pages of posts and named taxonomies.
- Offer full text in RSS with permanent identifiers. This is the first release boundary.
- Add a sitemap, related posts, old addresses, address patterns and optional Markdown copies.
- Give templates local data and menus. Offer article metadata in the built-in look.

## Capabilities

### New Capabilities

- `blog` covers publication, lists, discovery, optional files and template data.
- `post-feeds` covers RSS, identifiers and full text.

### Modified Capabilities

- `site-build` accepts the optional blog settings.
- `content-tree` distinguishes post addresses and chronological lists from the usual folder rules.
- `shortcodes` selects feed templates in a build that requests a feed.

## Impact

Keep version 0.3.0 behaviour without the new settings. No new extension messages or native dependencies.
Implementation touches content, Markdown, templates, the build, the built-in look, offline checks and documentation.
The [design](design.md) gives examples and migration rules. The [OpenSpec tasks](tasks.md) separate the merges.
