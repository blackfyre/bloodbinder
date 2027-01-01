# Blog

## Purpose

Define which posts readers can find, how they reach them and how a site can describe its articles.

## ADDED Requirements

### Requirement: Explicit selection
Only `[blog]` SHALL enable blog behaviour. Require `section`, a non-empty relative source folder path to one section.
Select all ordinary pages below it, including page folders, nested posts and pages from content sources.
Exclude home and section pages. Reject a missing section after gathering sources. Count a section even if all its posts are hidden.
Read post fields at the top level. Refuse unknown blog options, wrong types and out-of-range values.

#### Scenario: Existing notes
- **WHEN** a site without any new settings has future dates, a `tags` parameter, a file in `data/` and an unused feed template
- **THEN** its files, warnings and strict result match version 0.3.0

#### Scenario: Mixed site
- **WHEN** the section is `news` and only `news/local/a.md` and `about.md` have dates
- **THEN** only the former is a post, regardless of its output address

### Requirement: One publication decision
Each post without `draft: true` SHALL have a valid `date`, even under a draft section. Optional `expires` takes date text later than publication when a date exists.
Use front matter date rules. Compare whole UTC seconds with one build instant, from `--clock` or the time at build start.
Publish from the date inclusive until expiry exclusive. Apply draft rules independently, including ancestor drafts.

#### Scenario: Bad interval
- **WHEN** expiry equals publication
- **THEN** the error names the post and expected later date

### Requirement: Undated drafts
With `--drafts` a post with `draft: true` and no date SHALL appear without a date after all dated posts in the section and term lists.
Break ties by official path as for dated posts. Include its files and terms. Omit article metadata.
Use its normal address if the pattern needs a date. An expiry still hides it at that instant.
Never invent a date or include a draft in RSS or the sitemap.

#### Scenario: Date written last
- **WHEN** a dated post and an undated draft share a tag and the user builds with `--drafts`
- **THEN** the draft follows the dated post in both lists and shows no date

#### Scenario: Missing date
- **WHEN** the author removes the draft flag without adding a date
- **THEN** the build fails with the file and expected publication date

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

### Requirement: Section as the post list
The selected section SHALL list all visible posts below it, including nested posts, once each regardless of weight.
Use its official directory including changes from `url`, `slug` and parent sections. Keep its title and show its own body above the list on page one only.
Link direct subsections on page one. Later pages keep the title with the page number, list and pager, with no introduction, introductory headings or subsection links.

#### Scenario: Section with an introduction
- **WHEN** `news/_index.md` sets `url: /journal/`, page size is 1 and `news/local/oak.md` is newer than `news/tools.md`
- **THEN** `/journal/` shows the introduction and Oak and `/journal/page/2/` shows Tools without the introduction

#### Scenario: Section slug
- **WHEN** the section slug changes from `news` to `reports`
- **THEN** the list, pager and section links use `/reports/` and the feed channel links there when enabled

### Requirement: Taxonomies
Tags SHALL use `/tags/` by default.
A `[blog.taxonomies.NAME]` table overrides `tags` or adds a taxonomy. Use names matching `[a-z][a-z0-9_]{0,31}`.
Require a directory `path` for additional taxonomies. Default `overview` to true.
Read each taxonomy by its own name as a list of non-empty text labels.

#### Scenario: Minimal settings
- **WHEN** `section` is the only blog setting and a visible post has the tag `Oak`
- **THEN** the section lists the post and the build adds `/tags/` and `/tags/oak/` without a feed

#### Scenario: Different address
- **WHEN** `blog.taxonomies.tags.path` is `/subjects/` and a visible post has the tag `Oak`
- **THEN** its only term page is `/subjects/oak/`

### Requirement: Taxonomy names
The build SHALL reject a taxonomy name that matches a fixed field in front matter or a content source page, even if its feature is off.
The `tags` table configures the existing taxonomy. It never creates a second one.

#### Scenario: Reserved name
- **WHEN** a site declares a taxonomy called `date`, `id`, `aliases`, `path` or `body`
- **THEN** the error names the settings line and the conflicting field before any program starts

#### Scenario: Further taxonomy
- **WHEN** a site declares `series` at `/series/` and a post has `series: [Orchard]`
- **THEN** the post appears at `/series/orchard/` even when it has no tags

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
The selected section and each term SHALL list dated posts by descending publication instant, then ascending official site path in UTF-8 bytes.
Split each into `page_size` posts (default 10, range 1 to 100). Page one uses the directory itself.
Append `page/N/` for later pages using decimal numbers from 2 without leading zeroes.
Give each page its own official address. Show only existing previous and next links.

#### Scenario: Exactly full
- **WHEN** the post count equals the page size
- **THEN** the section has no second page

#### Scenario: Last page
- **WHEN** the section is at `/news/` and three posts share a date, have paths `/b/`, `/a/`, `/c/` and the page size is 2
- **THEN** the section lists `/a/` and `/b/` and `/news/page/2/` lists `/c/` with only a link back to `/news/` for paging

### Requirement: Pagination collisions
A post or folder named `page` SHALL remain valid unless an actual output conflicts. Check files, directories and equivalent addresses before writing.

#### Scenario: Post called page
- **WHEN** a post owns `/news/page/` and the section has two pages
- **THEN** both `/news/page/index.html` and `/news/page/2/index.html` exist

#### Scenario: Numbered child
- **WHEN** a source page already owns `/news/page/2/` and the list needs that address
- **THEN** the build names both origins and stops without writing

### Requirement: Empty lists and summaries
A visible blog section without posts SHALL keep page one with an empty list. Omit empty terms and overviews and their links.
Use the escaped plain text `summary`, otherwise the description, otherwise no summary.

#### Scenario: Hidden section
- **WHEN** the blog section itself is a draft and the build excludes drafts
- **THEN** no blog section, term pages, feed or discovery links appear

#### Scenario: Last tag gone
- **WHEN** the last tagged post expires
- **THEN** the build removes the unchanged tag pages and their links, leaving the section page

#### Scenario: Fewer posts
- **WHEN** the only post on page two expires
- **THEN** the build removes the unchanged old page and its previous neighbour loses the next link

#### Scenario: Description
- **WHEN** the post has a description and no summary
- **THEN** the list shows its description as text

### Requirement: Templates and discovery
The built-in look SHALL link to the section through the folder tree, posts to their terms, and lists to their entries.
Show title, date when present and available summary for each post in a list. Follow the existing navigation, accessibility and word settings.
Use replaceable `blog.html` for the selected section and `taxonomy.html` and `term.html` for taxonomy and term pages.
Keep later pages and taxonomy output out of the folder tree.

#### Scenario: Built-in links
- **WHEN** a post has a term with no overview
- **THEN** its link goes straight to the term page

### Requirement: Blog fields
Templates SHALL expose `site.blog.section_url`, `page.terms` (label, url, count, taxonomy), `page.summary` and
`page.pager` (number, total, first_url, previous_url, next_url, posts). Use empty text for absent links.
Give overviews their terms and posts their own terms, ordered by taxonomy then label. Use page references for posts.

#### Scenario: Custom list
- **WHEN** a site replaces `term.html` and prints the pager number and each post title
- **THEN** it sees only that slice and can link back to the first slice without constructing an address

### Requirement: Limits on growth
The build SHALL limit a blog to 50,000 selected posts, 16 taxonomies including tags, 64 labels per post before deduplication,
100,000 label occurrences, and 10,000 distinct taxonomy and label pairs.

#### Scenario: Many terms
- **WHEN** the blog has 10,001 different terms
- **THEN** the build stops before rendering their pages

### Requirement: Related posts
With `related` from 1 to 10 the build SHALL show up to that many other visible posts in `page.related` and the built-in post template.
Rank by descending count of distinct shared taxonomy and label pairs, then post list order. Require at least one match.
Default 0 disables this. Stop above 5,000,000 visits to term members across the build, counting self and repeats across terms.

#### Scenario: Newer match
- **WHEN** two candidates each share one term and another shares two
- **THEN** the double match comes first, then the newer single match

### Requirement: Address patterns
An optional `pattern` SHALL set the directory address of local posts. Replace whole segments `{year}` and `{month}` from the written date
and a required final `{slug}` from the slug or default page segment. Use four and two digits respectively. Reject other braces.
An explicit `url` wins. Keep owned files beside their page and resolve source links to the new address.

#### Scenario: Explicit address
- **WHEN** a patterned post has its own URL
- **THEN** its files and source links follow that URL

### Requirement: Article metadata
With `articles = true` (default false) the built-in head of each dated post SHALL include JSON-LD of type `BlogPosting`
with `@context` set to `https://schema.org`, headline from title, absolute official url, datePublished from date and optional dateModified from updated. Use ISO dates.
Use JSON strings and escape less-than, greater-than and ampersand as Unicode escapes inside the script data.

#### Scenario: Optional update
- **WHEN** a post has no update date
- **THEN** the JSON has no dateModified field

#### Scenario: Script end
- **WHEN** the title contains `</script>` and a quote
- **THEN** one inert JSON block parses to the original title and no extra element appears
