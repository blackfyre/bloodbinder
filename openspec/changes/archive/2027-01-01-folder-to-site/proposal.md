# Proposal

## Why

Bloodbinder has a plan and measured trials but no generator. The first release proves the two things the project exists for on
real pages: a folder of Markdown becomes a good-looking site with one command, and code blocks are highlighted reliably.
Its own documentation site is the first user, so the claims can be checked by anybody.

## What Changes

- `bloodbinder build FOLDER` writes a complete site from a folder of Markdown. No configuration file and no template are needed.
- Front matter, sections, page folders with their files, and an optional configuration file with unknown keys refused.
- Markdown with tables, footnotes, attributes, alerts and checked links.
- Highlighting from grammar files, in every page, in a light and a dark scheme, without a script in the browser. A site adds a
  language by adding a file.
- A built-in look, which a site replaces template by template. Templates are read when the site is built.
- The highlighter is a separate package, `packages/highlight`, that other Blood programs can use.
- A one-file program for Linux x86-64, a container image, and a quick start that is tested from nothing.
- The documentation in `docs/site` is built with Bloodbinder by the same check that tests the code.
- Every new Blood release is tried automatically; the pinned version changes only by a reviewed commit.

Not in this change, and planned in `docs/roadmap.md`: extensions as Lua or as separate programs, templates per Markdown element,
shortcodes, taxonomies, feeds, pagination, image processing, several languages, a preview server.

**Why extensions come directly after and not in this release:** an extension receives pages, code blocks and settings as data,
so its interface fixes the shape of that data. This change creates that data model, and the documentation site is its first test.
An interface published before that would break its users in the next release. Two parts of extension without a rebuild are already
here: grammar files and templates.

## Capabilities

### New Capabilities

- `site-build`: the command, its input and output folders, settings, messages, exit codes and repeatable output
- `content-tree`: how files and front matter become pages, sections, addresses and copied files
- `markdown-rendering`: which Markdown is understood and how links, headings, footnotes and raw HTML behave
- `code-highlighting`: line structure, tokens, grammar files, themes, contrast and unknown languages
- `page-templates`: the template language, how a template is chosen, escaping and errors
- `default-look`: what the built-in templates and style guarantee to readers
- `release-package`: what people download, on which systems it runs, the quick start and the documentation site
- `blood-tracking`: the pinned Blood version and the automatic trial of newer releases

### Modified Capabilities

None.

## Impact

- **Code:** `src/` (the program), new `packages/highlight` (library) and `packages/grammars` (data), new `workspace.blood`.
- **Data:** grammar files from Chroma 3.1.1 under its licence, with notices for Chroma and Pygments.
- **Dependencies:** Blood packages `md`, `regex`, `toml`, `yaml` and `xml`; no others are planned.
- **Tooling:** four workflows for GitHub Actions: the checks for every pull request and for main, the daily trial of Blood releases, which GitHub starts from the main branch only,
  the draft of a release, and the documentation site.
- **Documentation site:** it goes to GitHub Pages of the project when a release is published that is no pre-release. The maintainer switches this on.
- **Not decided by this change:** when the project is announced. That needs the maintainer.
