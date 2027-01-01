# Proposal

## Why

Authors need to reuse blocks in Markdown and control how tables look without repeating HTML on every page.
A block can look different in a feed. This completes the planned scope of phase 2 after the OpenSpec change `extensions`, before Blog.

## What Changes

- Open a Markdown block with `:::note title="Before cutting"`. Close the innermost block with `:::` alone in its paragraph.
- Write `:::badge label="Metric" /` for a block without a body. The site supplies every shortcode template. Bloodbinder provides no built-in shortcodes.
- Select an optional second template for feed entries. Blog will supply the feeds.
- Let a site replace the HTML of a Markdown table while keeping the checks on its cells.
- **BREAKING** Reserve `:::` at column one of a top-level paragraph for shortcodes and report Hugo calls in prose. An existing `templates/markdown/table.html` takes effect.

## Capabilities

### New Capabilities

- `shortcodes` covers calls, site templates, trust, limits, diagnostics and the choice of output.

### Modified Capabilities

- `page-templates` adds tables to the elements that a site can render.

## Impact

The implementation affects Markdown, page parts, templates, tests, threats and documentation. No new dependency, command, setting or extension protocol.
The [design](design.md) explains how to migrate existing pages. This proposal changes no running program.
