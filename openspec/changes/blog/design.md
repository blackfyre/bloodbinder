# Design

## Context

Version 0.3.0 already orders section children, checks source links and builds the whole site before writing.
The shortcode renderer knows two outputs. Only tests currently ask for the second.
The [roadmap](../../../docs/roadmap.md#3-blog) needs a working subscription and a way to find older posts.

## Goals / Non-Goals

Ship a usable archive, tags and RSS together. Add discovery and optional formats in later merges.
Keep one collection for now. Language selection belongs to phase 5. The generator neither runs a scheduler nor submits files anywhere.

## Decisions

### What an author writes

For example, put this in `bloodbinder.toml` for posts below `news/`.

```toml
title = "Field notes"
description = "Notes from the orchard"
base_url = "https://example.org/garden/"

[blog]
section = "news"
archive = "/reading/"
page_size = 8

[blog.taxonomies.tags]
path = "/subjects/"

[blog.feed]
path = "/updates.xml"
```

A post can start like this.

```yaml
---
title: Winter pruning
date: 2026-02-14
params:
  blog:
    id: "urn:uuid:4b398d35-4f69-4c36-ab67-f2b4301fc87a"
    summary: "Which branches to keep"
    terms:
      tags: ["Apple trees"]
---
```

The archive links to the post. Its term links to `/garden/subjects/apple-trees/`.
Another taxonomy needs another table and a list under the same name. An empty table without a path fails.
Use the archive alongside the section so nested posts can appear together without changing section order or replacing an author's introduction.

### Compatibility and migration

Without `[blog]`, preserve file bytes, messages, template name checks and copying, including `data/`.
Do not warn about `params.blog` as a misplaced setting. Reserve the new built-in names only when the feature uses them.
Keep all optional switches off, with no menu, pattern, taxonomy or feed until requested.
Reject settings for parts that the installed version does not yet support.

On opting in, check dates and move any unrelated page parameters out of `params.blog`.
Quote expiry as text in both front matter forms. Keep `updated` independent of publication.
A normal build now changes visibility at date boundaries. A fixed clock gives a repeatable snapshot with the same source answers.
A preview can publish private text, including in raw Markdown. Build previews separately.

For a new post, mint an identifier once, for example a UUID URN, and keep it with the post.
For a move, save the old feed and match each item to its source before changing any links.
Copy the decoded guid or Atom id verbatim, including an old address. Retrieve older identifiers from saved feeds or the old generator.
Compare parsed identifiers before switching. A missing historical identifier cannot be recovered from a new URL.
Unsupported identifiers need an explicit migration decision. Removing a post also removes the build's ability to detect reuse of its identifier.

### One set of posts

1. In `src/build.blood`, choose the instant once before `content.read`. Pass it to local selection and `gather`.
   Compare `pages.Date.seconds` directly. Keep the existing clock range check for content sources, which receive a nanosecond timestamp.
2. In `src/content/`, match the section by exact source components before slug or URL changes.
   Validate metadata before filtering, including dates on drafts. Use the same path for `content.with_pages`.
   Preserve the source name and line, or extension and page path. Extend `Site.left_out` with reasons for link checks.
3. Build the ordinary tree from visible pages. Keep the archive even when the last post disappears.
   An ordinary section without visible children follows existing rules. A section with its own file keeps that file.
   Maintain a second selection excluding drafts and their descendants for RSS and sitemap membership, even in preview.
4. Sort post indices once with a total comparison. Append each index once per distinct term, in that order.
   Use ranges over indices for pagers. Never make a copy of every post for every term.
   For related posts, accumulate scores only for members of shared terms. Count visits before looping. Keep the best requested candidates.
5. Give generated pages addresses before `src/markdown/links.blood` indexes targets. Add them by address only.
   Pass generated files through `known_of_output` and the same final `output.write` call as ordinary pages.
   Check local faults before starting authorised programs. Defer only results that depend on their answers, such as final feed membership.
   Recheck after merging. Do not start a program twice.

Use `src/pages.blood` for shared values. Keep parsing in content and rendering in templates.
Add generated kinds to exhaustive matches. Give them home as ancestor and term pages their overview when present.
Use the archive word, taxonomy name or term label as title. Add the page number after page one.
Link the archive to enabled overviews. Give all new built-in words entries under `params.words`.
Keep post references lazy so a related post can link back without recursive expansion.
Make the pager available only to archive and term pages. Use empty lists for missing terms and related posts on blog pages.
Keep the existing extension schemas. Never turn a source parameter into a file read, alias, raw copy or free page address.

### Feed rendering

Choose [RSS 2.0](https://www.rssboard.org/rss-specification) for the first release because the inventory calls for RSS and opaque identifiers fit existing feeds.
A second format would double the migration cases. Use `description` for the whole HTML fragment so a reader needs no content extension.
Set the self link namespace to `http://www.w3.org/2005/Atom`, relation to `self` and type to `application/rss+xml`.

Keep resolved destinations as data until the output form is known. In feed form, join the origin to paths that already include the base prefix.
Use the post's absolute URL for query-only links, footnotes and fragments. Give element templates absolute URLs before interpolation.
Preserve existing unsafe-scheme checks. Use the usual code and element templates and select `NAME.feed.html` recursively for shortcodes.
Reset Lua and budgets per output form. Never charge unused variants. A page outside the feed window cannot fail on its unused variant.

For custom HTML, validate the resulting fragment without rewriting it. Allow absolute `href`, `src`, `poster` and `cite` under existing scheme rules.
Reject ambiguous markup, protocol-relative URLs, base elements, inline CSS URLs and unsupported forms such as `srcset`, forms and embedded documents.
Track template spans for errors. Use a bounded token reader with quoted attributes and entity decoding, never a regular expression over HTML.
Keep raw HTML permissions per source. This check covers addresses and cannot make trusted templates safe for untrusted authors.
Test the supported subset against a browser before enabling it. An unsupported construct must fail clearly.

Use the pinned pure Blood `xml` package already in the highlighter's dependency tree.
Declare it directly for the writer, restrict imports and check licences. Reject invalid scalars first because its escape functions drop some.
Escape HTML values during rendering, then XML text around the complete fragment. Escape XML attributes separately.
Use the existing date parser, `std.time.weekday`, short English names and explicit padding. Test offsets across midnight.
Use `Vec.sort_by` with the full comparison so correctness never depends on sort stability.

### Later merges

- Generate the [sitemap](https://www.sitemaps.org/protocol.html) from official addresses across the site. Reject a missing public base for sitemap or articles.
  Use the feed base restrictions. Keep a single file until splitting is needed. Leave crawler policy to the site.
- For aliases, apply normal HTML attribute escaping after address validation. Reject refresh separators such as semicolons in redirect targets.
  Count aliases towards the file limit before constructing them. No redirect may select another redirect.
- Use the existing JSON encoder for article fields, then protect the HTML script boundary. Do not insert template values into JSON by concatenation.
  For Markdown, capture the original body before parsing. This can reveal comments, raw HTML and shortcode arguments even if HTML omits them.
  Document serving it as `text/markdown` with content sniffing disabled. No generator setting controls a host's response headers.
- Keep local data under an already unpublished folder. Reject links in the path too. Use the existing TOML reader and parameter types.
  Show a flat menu alongside the folder tree. Both choices keep normal navigation and copied downloads intact.

### Outside this change

The [inventory](../../../docs/hugo-inventory.md) describes a wider phase. These items need separate decisions before implementation.

- Keep manual summaries and descriptions. Automatic excerpts, reading time and word counts need rules for code, languages and shortcode output.
- Defer arbitrary list templates for pagination, taxonomy weights, custom ranking, per-element feed variants, inline colours and additional output extensions.
  The fixed forms first establish what the template and extension interfaces need.
- Defer other data formats, nested menus, environment overrides, cascades, ignore patterns, alternative date sources and URL styles.
  Those can change which files a build reads or publishes. Git dates also require history outside a source snapshot.
- Defer general helper functions, typography, table of contents options, line anchors, warning controls and parallel rendering.
  None determines blog membership or the published files required for the first release. Measure before adding concurrency.

## Risks / Trade-offs

All new limits are proposed bounds, not measurements. Count label occurrences before deduplication and additional bytes after encoding.
Include generated HTML, aliases, XML and Markdown in the additional file totals. Check arithmetic before reserving space.
Use existing per-page limits as well. Test dense terms and a large archive separately.
A hostile label can become a path, HTML text and XML text. Validate each use independently.
Keep errors in the existing diagnostic path, including redaction and terminal escaping.
Record every new input and output in `docs/threats.md` with its regression test in the merge that introduces it.
