# Blog

## Purpose

Define which posts readers can find, how they reach them and which extra files a site may publish.

## ADDED Requirements

### Requirement: Explicit selection
Only a top-level `[blog]` table SHALL enable blog behaviour. Require `section`, a non-empty relative source folder path to one section.
Select all ordinary pages below it, including page folders, nested posts and pages from content sources.
Exclude home and section pages. Reject a missing section after gathering sources. Count a section even if all its posts are hidden.
Read post options only from `params.blog` on selected pages. Refuse unknown blog options, wrong types and out-of-range values.

#### Scenario: Existing notes
- **WHEN** a site without the table has future dates, its own `params.blog`, a file in `data/` and an unused feed template
- **THEN** its files, warnings and strict result match version 0.3.0

#### Scenario: Mixed site
- **WHEN** the section is `news` and only `news/local/a.md` and `about.md` have dates
- **THEN** only the former is a post, regardless of its output address

### Requirement: One publication decision
Each post SHALL have a valid `date` for publication. Optional `params.blog.expires` takes date text later than publication.
Use front matter date rules. Compare whole UTC seconds with one build instant, from `--clock` or the time at build start.
Publish from the date inclusive until expiry exclusive. Apply draft rules independently, including ancestor drafts.

#### Scenario: Bad interval
- **WHEN** expiry equals publication
- **THEN** the error names the post and expected later date

### Requirement: Exclusions
Only `--drafts` lifts draft exclusion. To preview another date use `--clock`.
Omit excluded posts and their owned files everywhere. Count exclusions by draft, future, then expiry, once each.
A checked link to excluded content SHALL fail with the reason and the relevant option.

#### Scenario: Crossing midnight
- **WHEN** a post dated `2030-05-02T01:00+01:00` expires on `2030-05-03`
- **THEN** it first appears at `2030-05-02T00:00:00Z` and disappears at `2030-05-03T00:00:00Z`

#### Scenario: Preview
- **WHEN** a future draft owns a picture and the build uses only `--drafts` before publication
- **THEN** neither appears, and advancing the clock into its publication interval includes both with that option

#### Scenario: Repeat build
- **WHEN** the day changes without crossing a publication boundary and the settings, inputs and source answers stay the same
- **THEN** no output bytes change, even without a fixed clock

### Requirement: Archive and taxonomies
The build SHALL add an archive at the address in `archive` (default `/archive/`). Each table `[blog.taxonomies.NAME]` declares one taxonomy.
Use names matching `[a-z][a-z0-9_]{0,31}`. Require its directory address `path`. Default `overview` to true.
Read `params.blog.terms.NAME` as a list of non-empty text labels. Reject undeclared names.

#### Scenario: No taxonomy
- **WHEN** the blog has no taxonomy settings
- **THEN** only the archive appears beside the usual pages

### Requirement: Term identity
The build SHALL remove exact repeats per post and taxonomy. Keep the written label. Append its normal page segment and a slash to the taxonomy path.
Reject two different labels at one address. Give both labels, origins and address.
Only visible posts contribute terms. The overview SHALL list each term once with its link and post count in UTF-8 byte order of labels.
Switching off the overview SHALL keep the term pages and omit all links to the overview.

#### Scenario: One term
- **WHEN** two visible posts share `Red Oak`, one repeats it and the path is `/topics/`
- **THEN** `/topics/red-oak/` lists each once, and the overview shows a count of 2

#### Scenario: Same segment
- **WHEN** one taxonomy contains both `Red Oak` and `red-oak`
- **THEN** the build fails before writing, independently of source order

### Requirement: Pages of posts
The archive and each term SHALL list posts by descending publication instant, then ascending official site path in UTF-8 bytes.
Split each into `page_size` posts (default 10, range 1 to 100). Page one uses the directory itself.
Append `page/N/` for later pages using decimal numbers from 2 without leading zeroes.
Give each page its own official address. Show only existing previous and next links.

#### Scenario: Exactly full
- **WHEN** the post count equals the page size
- **THEN** the archive has no second page

#### Scenario: Last page
- **WHEN** three posts share a date, have paths `/b/`, `/a/`, `/c/` and the page size is 2
- **THEN** the archive lists `/a/` and `/b/` and `/archive/page/2/` lists `/c/` with only a link back to `/archive/` for paging

### Requirement: Empty lists and summaries
An empty archive or enabled overview SHALL have one empty page. Never produce an empty term.
Use the escaped plain text `params.blog.summary`, otherwise the description, otherwise no summary.

#### Scenario: Fewer posts
- **WHEN** the only post on page two expires
- **THEN** the build removes the unchanged old page and its previous neighbour loses the next link

#### Scenario: Description
- **WHEN** the post has a description and no summary
- **THEN** the list shows its description as text

### Requirement: Templates and discovery
The built-in look SHALL link home to the archive, posts to their terms, and lists to their entries.
Show title, date and available summary for each post in a list. Follow the existing navigation, accessibility and word settings.
Use replaceable `archive.html`, `taxonomy.html` and `term.html` with the corresponding page kind.
Keep generated lists out of the source tree and section navigation.

#### Scenario: Built-in links
- **WHEN** a post has a term with no overview
- **THEN** its link goes straight to the term page

### Requirement: Blog fields
Templates SHALL expose `site.blog.archive_url`, `page.terms` (label, url, count, taxonomy), `page.summary` and
`page.pager` (number, total, first_url, previous_url, next_url, posts). Use empty text for absent links.
Give overviews their terms and posts their own terms, ordered by taxonomy then label. Use page references for posts.

#### Scenario: Custom list
- **WHEN** a site replaces `term.html` and prints the pager number and each post title
- **THEN** it sees only that slice and can link back to the first slice without constructing an address

### Requirement: Safe and bounded output
Generated directories SHALL use site paths starting and ending with one slash, excluding the base path.
Reject empty interior parts, dot prefixes, backslashes, controls, percent escapes, query strings, fragments, colons and repository names.
Apply these checks to each term segment too. Refuse separators within a label.
Encode links as usual. Check all outputs for file and directory conflicts.
Identify both origins on collision. Use existing ownership, warning, link and failure rules.

#### Scenario: Path overlap
- **WHEN** a generated file would be a directory for another output
- **THEN** the build reports both owners

#### Scenario: Hostile term
- **WHEN** an input supplies `../out`, `%2e%2e` or a backslash in a label
- **THEN** the build fails without creating a path or changing the old site

#### Scenario: Existing file
- **WHEN** a copied file claims `archive/page/2/index.html` and the archive needs a second page
- **THEN** the error names the copy and the generated page before writing

### Requirement: Limits on growth
The build SHALL limit a blog to 50,000 selected posts, 16 taxonomies, 64 labels per post before deduplication,
100,000 label occurrences, 10,000 distinct taxonomy and label pairs and 25,000 additional files.

#### Scenario: Many terms
- **WHEN** the blog has 10,001 different terms
- **THEN** the build stops before rendering their pages

### Requirement: Limits on files
The build SHALL limit generated paths to 100 parts of at most 255 UTF-8 bytes each and 2,048 bytes overall.
Limit all additional files together to 256 MiB. Count before expansion and stop at first excess with limit and origin.

#### Scenario: Excess
- **WHEN** each limit is reached independently and then exceeded by one
- **THEN** the boundary succeeds and the excess fails without replacing the site

### Requirement: Optional outputs
All blog switches SHALL default to false unless specified otherwise. A missing menu or taxonomy collection means an empty list.
Feed, sitemap and article output SHALL require an absolute HTTP or HTTPS base without credentials, query or fragment.

#### Scenario: No public base
- **WHEN** a site requests a sitemap with no base address
- **THEN** the error names the setting and explains how to supply the address

### Requirement: Sitemap
With `sitemap = true` the build SHALL write `/sitemap.xml` in the sitemap namespace.
List each published official HTML page once, including home, sections and generated lists, by ascending absolute URL bytes.
Exclude aliases, error pages, alternate files, drafts even in preview and any list that exists only due to preview.

#### Scenario: Alias
- **WHEN** a page moves and keeps its old address as an alias
- **THEN** only the new address occurs in the sitemap

### Requirement: Sitemap dates and size
The sitemap SHALL use only `updated` for optional `lastmod`, as ISO date or date and time with offset.
Refuse more than 50,000 entries or 50 MiB of XML. Apply the feed XML safety rules.

#### Scenario: Missing update
- **WHEN** a post has a date, an alias and no update
- **THEN** only its absolute official URL appears for that post, without a modification date

### Requirement: Related posts
With `related` from 1 to 10 the build SHALL show up to that many other visible posts in `page.related` and the built-in post template.
Rank by descending count of distinct shared taxonomy and label pairs, then archive order. Require at least one match.
Default 0 disables this. Stop above 5,000,000 visits to term members across the build, counting self and repeats across terms.

#### Scenario: Newer match
- **WHEN** two candidates each share one term and another shares two
- **THEN** the double match comes first, then the newer single match

### Requirement: Address patterns
Optional `pattern` SHALL set the directory address of local posts. Replace whole segments `{year}` and `{month}` from the written date
and a required final `{slug}` from the slug or default page segment. Use four and two digits respectively. Reject other braces.
An explicit `url` wins. Keep owned files beside their page and resolve source links to the new address.

#### Scenario: Explicit address
- **WHEN** a patterned post has its own URL
- **THEN** its files and source links follow that URL

### Requirement: Old addresses
With `aliases = true`, accept a list of directory paths in local `params.blog.aliases`.
Each SHALL give a noindex HTML page with a canonical link, immediate refresh and visible link directly to the official page.
Content sources SHALL keep their existing address restrictions and cannot supply aliases.

#### Scenario: Move
- **WHEN** a local post dated `2030-02-01` has slug `oak`, pattern `/{year}/{month}/{slug}/` and alias `/tree/`
- **THEN** the alias and source links lead to `/2030/02/oak/` and no chain forms

### Requirement: Article metadata
With `articles = true` each built-in post head SHALL include JSON-LD of type `BlogPosting`
with `@context` set to `https://schema.org`, headline from title, absolute official url, datePublished from date and optional dateModified from updated. Use ISO dates.
Use JSON strings and escape less-than, greater-than and ampersand as Unicode escapes inside the script data.

#### Scenario: Optional update
- **WHEN** a post has no update date
- **THEN** the JSON has no dateModified field

#### Scenario: Script end
- **WHEN** the title contains `</script>` and a quote
- **THEN** one inert JSON block parses to the original title and no extra element appears

### Requirement: Markdown copies
With `markdown = true` the build SHALL publish only local visible posts with `params.blog.markdown = true` at `index.md` under their directory address.
Require directory addresses. Copy body bytes after front matter without expansion. Reject requests from content sources.

#### Scenario: Copy
- **WHEN** both switches apply to a local post with a shortcode
- **THEN** the copy has the literal call and no front matter, and turning either switch off removes the unchanged copy

### Requirement: Local data
With `data = true` the build SHALL read direct regular files named `NAME.toml` in `templates/data/` as `site.data.NAME`.
Use taxonomy name syntax. Reject links, other entries, invalid TOML, more than 64 files, 1 MiB per file, 8 MiB total or nesting beyond 32.
Treat values as ordinary template parameters. Never copy the files.

#### Scenario: Plain text
- **WHEN** a template prints a data string containing a tag
- **THEN** the output escapes the tag

#### Scenario: Unsafe file
- **WHEN** a data file is a symbolic link
- **THEN** the build fails before starting content sources

### Requirement: Menu
An optional `menu` array SHALL contain at most 100 tables with non-empty text `label` and official directory path `path`.
Expose `site.blog.menu` with label, url and active flag for exact current page. Show it in written order alongside normal navigation.
Fail on missing targets.

#### Scenario: Data and navigation
- **WHEN** a template prints a data value containing markup and the second menu link targets the current page
- **THEN** the markup appears as text and only that link is active

#### Scenario: Unsafe input
- **WHEN** a menu entry names an absent post
- **THEN** the build fails before writing
