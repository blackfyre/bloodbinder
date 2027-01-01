# Design

## Context

Version 0.3.0 already orders section children, checks source links and builds the whole site before writing.
The shortcode renderer knows two outputs. Only tests currently ask for the second.
The [roadmap](../../../docs/roadmap.md#3-blog) needs a working subscription and a way to find older posts.

## Goals / Non-Goals

Ship a paged section, tags and RSS together. Add discovery and optional formats in later merges.
Keep one collection for now. Language selection belongs to phase 5. The generator neither runs a scheduler nor submits files anywhere.

## Decisions

### What an author writes

For posts below `news/`, these two lines in `bloodbinder.toml` suffice.

```toml
[blog]
section = "news"
```

The section at `/news/` lists posts from every depth. Its second page is `/news/page/2/`.
Tags appear at `/tags/` when a visible post has tags. A site with one blog needs only one tag index.
The default keeps it independent of section moves and leaves `news/tags.md` available for a post.
An unused taxonomy claims no path. If a tag page conflicts with an existing file, change `path` under `[blog.taxonomies.tags]`.
Use `[blog.taxonomies.NAME]` with a path for another taxonomy. The built-in tags count towards the limit of 16.

For RSS, add `feed = true` under `[blog]`. Set the site's `base_url` above the table or use `--base-url`.
The feed uses `/feed.xml` so that moving or renaming the section leaves subscriptions intact.
For RSS the site title falls back to the home title. An absent description uses that title to keep the channel complete.

A post can start like this. It can keep its `id` with RSS off. With RSS on, every non-draft post needs an `id` as described below.

```yaml
---
title: Winter pruning
date: 2026-02-14
summary: "Which branches to keep"
tags: ["Apple trees", tools]
---
```

The section links to the post. Its first term links to `/tags/apple-trees/` before adding the base path.
For another taxonomy, set `path = "/series/"` under `[blog.taxonomies.series]` and write `series: [Orchard]` beside `tags`.

### One list on the section page

Resolve the section address before paging. A section with `url: /journal/` has its second page at `/journal/page/2/`.
Reserve only the files that the build actually needs. A post at `/news/page/` can coexist with `/news/page/2/`.
A folder called `page` follows the same rule. A page at `/news/page/2/` clashes when a second slice appears.
Name both origins and suggest a different slug for the conflicting content. Never silently renumber a list.

Use `blog.html` for the whole paged section because a replacement `section.html` can assume direct children and ignore a pager.
Keep the section kind, title and explicit template choice. The built-in template renders the introduction and links to direct subsections only on page one.
Later slices have empty content and headings. This avoids repeating text and keeps fragment links on the original page.
Use `page.pager.posts` for the current slice. Keep ordinary child collections intact for other templates.
The side navigation links to the blog and follows the current branch as far as the current post.
Its size then depends on nesting depth rather than the number of posts. The list supplies links to siblings.

### Site settings independent of posts

A documentation site can use the following settings without a blog. Each is optional.

```toml
base_url = "https://example.org/manual/"
sitemap = true
aliases = true
markdown = true
data = true
menu = [{ label = "Guide", path = "/guide/" }]
```

Read the site switches before matching posts. For any visible local page, including home and section files, read
top-level `aliases: ["/old-guide/"]` only with `aliases` enabled and `markdown: true` only with `markdown` enabled.
These page fields do not activate blog behaviour. The site switch permits an output. The page selects its old paths or consents to exposing its body.
A menu targets the whole site. Expose it as `site.menu` and data as `site.data`.
The sitemap uses the published tree even when there are no posts. Apply the shared output limits once across the site.

### One spelling for each setting

- Keep site options at the top level only. Reject `blog.sitemap`, `blog.aliases`, `blog.markdown`, `blog.menu` and `blog.data`.
- Use `blog.feed` as a boolean only. A `[blog.feed]` table would give a second way to enable RSS.
  Only `feed_path` and `feed_limit` under `[blog]` change the address and count. Neither enables the feed.
- Use only `[blog.taxonomies.tags]` to override the built-in taxonomy. A separate `blog.tags` switch or `blog.tags_path` would duplicate that configuration.
  Use each taxonomy name directly as its field. Reject names reserved by front matter or source messages before reading posts.
- Keep `date` as the publication date and `--clock` as the time for previews. A second publication field or future switch would need precedence rules.

### Compatibility and migration

Without any new settings, preserve file bytes, messages, template name checks and copying, including `data/`.
Keep the old list of misplaced settings for warnings below `[params]`. Reserve the new built-in names only when the feature uses them.
Default all new site switches to off. A site without `[blog]` keeps ordinary date and section rules.
Reject settings for parts that the installed version does not yet support.

Determine the active fields from the source path, page kind and enabled settings before parsing front matter.
Keep version 0.3.0 warnings, parameter fallback and misplaced field detection for inactive names.
An active field becomes typed data. For example, templates that used `page.params.tags` for a former unknown field should use `page.terms`.
Keys explicitly below `params` stay ordinary parameters and never activate a feature.
Quote expiry as text in both front matter forms. Keep `updated` independent of publication.
A normal build now changes visibility at date boundaries. A fixed clock gives a repeatable snapshot with the same source answers.
A preview can publish private text, including in raw Markdown. Build previews separately.

### Missing feed identifiers

When RSS is enabled, check all non-draft posts before filtering by date or count. Gather all omissions from local files before starting programs.
When local checks pass, gather omissions from all returned pages before reporting them under the usual per-source limits.
A build cannot diagnose pages from a program it must not start. Keep one terminal line per diagnostic.

Example diagnostic for a new post with YAML front matter

```text
news/oak.md:1: error: For the missing feed identifier, add `id: "urn:uuid:4b398d35-4f69-4c36-ab67-f2b4301fc87a"` for a new post or use the previous feed identifier for a move.
```

Generate each suggestion from 16 fresh bytes using the existing `std.sys.Random.bytes` in the command layer.
Set the UUID version 4 and variant bits. Format lower-case hexadecimal and avoid supplied values and earlier suggestions.
Use `id = "..."` before any table for TOML, and `"id": "..."` for a source answer. The suggested value is complete in every case.
If randomness fails, report that failure alongside the missing field. Never substitute a constant.
Only the author saves a value. Suggestions can change between failed runs and cannot affect successful output.
For a move, save the old feed and match each item to its source before changing any links.
Copy the decoded guid or Atom id verbatim, including an old address. Retrieve older identifiers from saved feeds or the old generator.
Compare parsed identifiers before switching. A missing historical identifier cannot be recovered from a new URL.
Unsupported identifiers need an explicit migration decision. Removing a post also removes the build's ability to detect reuse of its identifier.

### One set of posts

1. In `src/build.blood`, choose the instant once before `content.read`. Pass it to local selection and `gather`.
   Compare `pages.Date.seconds` directly. Keep the existing clock range check for content sources, which receive a nanosecond timestamp.
2. In `src/content/`, match the section by exact source components before slug or URL changes.
   Validate metadata before filtering. Require dates only on posts without their own draft flag. Use the same path for `content.with_pages`.
   Preserve the source name and line, or extension and page path. Extend `Site.left_out` with reasons for link checks.
3. Build the ordinary tree from visible pages. Keep the chosen section even when all posts are hidden, unless a draft hides the section itself.
   An ordinary section without visible children follows existing rules. A section with its own file keeps that file.
   Exclude drafts and their descendants from RSS and the sitemap even in preview. Reuse the same publication decision.
4. Sort post indices once. Put undated drafts last in preview, in official path order. Append each index once per distinct term, in that order.
   Use ranges over indices for pagers. Leave the date empty on an undated draft. Never make a copy of every post for every term.
   For related posts, accumulate scores only for members of shared terms. Count visits before looping. Keep the best requested candidates.
5. Give generated pages addresses before `src/markdown/links.blood` indexes targets. Add them by address only.
   Pass generated files through `known_of_output` and the same final `output.write` call as ordinary pages.
   Check local faults before starting authorised programs. Defer only results that depend on their answers, such as final feed membership.
   Recheck after merging. Do not start a program twice.

Use `src/pages.blood` for shared values. Keep parsing in content and rendering in templates.
When a preview pattern needs a missing date, keep the ordinary address so it stays independent of the clock.
Add taxonomy and term kinds to exhaustive matches. Give them home as ancestor and term pages their overview when present.
Use the section title, taxonomy name or term label. Add the page number after page one.
Link the blog section to non-empty enabled overviews. Give all new built-in words entries under `params.words`.
Keep post references lazy so a related post can link back without recursive expansion.
Make the pager available only to the chosen section and term pages. Use empty lists for missing terms and related posts on blog pages.

### Content source answers

Extend interface 1 in `schemas/content-source-1/answer.json`. Keep `path` as the only required message field.
Allow optional strings for `summary`, `expires` and `id`, and an array of strings for `tags`.
For further names allow only arrays of strings through `additionalProperties` on the page object.
Explicitly forbid `url`, `aliases` and `markdown` there. Keep the outer answer closed.
The static schema cannot know site settings. In the reader, validate the exact active names per path before accepting a page.
Reject undeclared names even for empty arrays. Keep all existing limits, duplicate checks, redaction and comparisons of repeated answers.
Never turn a source field into a file read, alias, raw copy or free page address.
A program supplying posts must provide dates and, when RSS is on, identifiers for non-drafts.
A program supporting older builds must omit new fields for those builds.
Run valid conversation fixtures with their matching site settings. Test unknown taxonomy names separately as site validation errors.
In group 1A, add `summary`, `expires` and `id` to the schema and check them on posts. Group 2 opens the schema to taxonomy lists. Group 3 requires `id` on non-drafts with RSS on.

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

The [inventory](../../../docs/hugo-inventory.md) describes a wider phase. The following items fall outside this change.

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
Use existing per-page limits as well. Test dense terms and a large section separately.
A hostile label can become a path, HTML text and XML text. Validate each use independently.
Keep errors in the existing diagnostic path, including redaction and terminal escaping.
Record every new input and output in `docs/threats.md` with its regression test in the merge that introduces it.
