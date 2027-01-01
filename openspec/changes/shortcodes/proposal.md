# Proposal

## Why

A multilingual personal site needs reusable blocks in Markdown and its own presentation of tables.
Its blocks can look different in a feed. This completes the planned scope of phase 2 after the OpenSpec change `extensions`, before Blog.

## What Changes

- Give each shortcode a site template, named text arguments and an optional body of Markdown.
- Select an optional second template for feed entries. Blog will supply the feeds.
- Let a site replace the HTML of a Markdown table while keeping the checks on its cells.
- **BREAKING** Reserve particular paragraphs for shortcodes and report Hugo calls in prose. An existing `templates/markdown/table.html` takes effect.

## Capabilities

### New Capabilities

- `shortcodes` covers calls, site templates, trust, limits, diagnostics and the choice of output.

### Modified Capabilities

- `page-templates` adds tables to the elements that a site can render.

## Impact

The implementation affects Markdown, page parts, templates, tests, threats and documentation. No new dependency, command, setting or extension protocol.
The [design](design.md) marks one decision for the maintainer. This proposal changes no running program.
