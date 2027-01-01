# Site outputs

## Purpose

Give any site a sitemap, redirects and optional Markdown files under the same output checks.

## ADDED Requirements

### Requirement: Optional outputs
Top-level `sitemap`, `aliases` and `markdown` SHALL default to false and work independently of `[blog]`.
Read alias and Markdown fields only with their respective switches on. Apply them to visible local Markdown files including home and section files.
Feed, sitemap and article output SHALL require an absolute HTTP or HTTPS base without credentials, query or fragment.

#### Scenario: No public base
- **WHEN** a site requests a sitemap with no base address
- **THEN** the error names the setting and explains how to supply the address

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

### Requirement: Limits on files
The build SHALL limit generated paths to 100 parts of at most 255 UTF-8 bytes each and 2,048 bytes overall.
Limit all additional outputs together, including blog outputs, to 25,000 files and 256 MiB. Count before expansion and stop at first excess with limit and origin.

#### Scenario: Excess
- **WHEN** each limit is reached independently and then exceeded by one
- **THEN** the boundary succeeds and the excess fails without replacing the site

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

### Requirement: Old addresses
With `aliases = true`, accept a list of directory paths in each local page’s `params.blog.aliases`.
Each SHALL give a noindex HTML page with a canonical link, immediate refresh and visible link directly to the official page.
Content sources SHALL keep their existing address restrictions and cannot supply aliases.

#### Scenario: Documentation without posts
- **WHEN** a site has no blog and enables aliases and a sitemap for a guide with an old address
- **THEN** the old address redirects directly to the guide and only the official address appears for it in the sitemap

#### Scenario: Move
- **WHEN** a local post dated `2030-02-01` has slug `oak`, pattern `/{year}/{month}/{slug}/` and alias `/tree/`
- **THEN** the alias and source links lead to `/2030/02/oak/` and no chain forms

### Requirement: Markdown copies
With `markdown = true` the build SHALL publish only visible local pages with `params.blog.markdown = true` at `index.md` under their directory address.
Require directory addresses. Copy body bytes after front matter without expansion. Reject requests from content sources.

#### Scenario: Copy
- **WHEN** both switches apply to a section file with a shortcode on a site without posts
- **THEN** the copy has the literal call and no front matter, and turning either switch off removes the unchanged copy
