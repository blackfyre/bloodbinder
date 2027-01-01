# Post feeds

## Purpose

Let readers subscribe to complete posts without receiving them again after an address change.

## ADDED Requirements

### Requirement: One optional RSS feed
Only `feed = true` under `[blog]` SHALL enable RSS 2.0. Skip a hidden section. Require a public base as for the sitemap.
Use `feed_path` (default `/feed.xml`) with the shared path checks and an XML filename ending in `.xml`.
Use the site title or home title, and the site description or that title. Write UTF-8 XML with channel title, description, absolute section link and
an Atom self link to the feed. Advertise the feed on the built-in blog section and posts as `application/rss+xml`.

#### Scenario: Default address
- **WHEN** a site with a public base sets only `section` and `feed = true` under `[blog]` and its posts have identifiers
- **THEN** the section advertises `/feed.xml` below the base path

#### Scenario: Only one switch
- **WHEN** a site sets only `feed_path` and `feed_limit` beside `section`
- **THEN** no feed appears

#### Scenario: Second spelling
- **WHEN** a site uses a `[blog.feed]` table
- **THEN** the build fails and names the expected boolean

#### Scenario: No public base
- **WHEN** the site asks for a feed without an absolute base
- **THEN** the build fails with the missing setting

### Requirement: RSS entries
The feed SHALL take the first `feed_limit` posts in post list order across all slices (default 25, range 1 to 100), always excluding drafts and their descendants.
Allow an empty channel. Give each item its title, absolute official link, guid, pubDate and full body HTML in description.

#### Scenario: One item
- **WHEN** a post has a short summary and a longer body
- **THEN** the description contains the full body

#### Scenario: Below a prefix
- **WHEN** the base is `https://example.org/notes/`, `feed_path` is `/news.xml`, page size is 1 and `feed_limit` is 2
- **THEN** the feed at `https://example.org/notes/news.xml` links to itself and contains the two newest eligible posts when at least two exist

#### Scenario: Preview
- **WHEN** all posts are drafts and the user builds with `--drafts`
- **THEN** the section shows drafts and the channel has no items

### Requirement: Publication time
The date SHALL use English weekday and month abbreviations, two-digit day, four-digit year, seconds and numeric UTC offset for pubDate.
Use the written offset or +0000, and midnight for a date alone. Reject years before 1900 in feed entries.
Never add build time.

#### Scenario: Day alone
- **WHEN** the publication date is `2026-02-14`
- **THEN** pubDate is `Sat, 14 Feb 2026 00:00:00 +0000`

### Requirement: Permanent identifiers
With a feed enabled each non-draft post, even outside the limit or publication interval, SHALL supply `id`.
Whether or not the feed is enabled, require a supplied `id` to be non-empty text of at most 512 UTF-8 bytes with no whitespace or XML-invalid characters.
Reject duplicates across those posts with both origins. Write the exact value as XML text in `guid` with `isPermaLink="false"`.
Never derive it from a location. Use only a supplied value in the feed.

#### Scenario: Imported identifier
- **WHEN** a post keeps its old URL as its identifier and changes file, slug, title, date and base address
- **THEN** the parsed guid stays identical while the item link follows the new address

#### Scenario: Outside the window
- **WHEN** an expired post and the newest post have the same identifier
- **THEN** the build fails even with a limit of 1

### Requirement: Missing identifiers
A build SHALL report all missing identifiers together in source path order within existing message limits.
Name the file and opening line (line 1 without front matter), or extension and page path. Give one sentence with a pasteable top-level field and a fresh UUID URN for each new post.
Use the input syntax. Tell authors moving a site to substitute the previous identifier. Never edit inputs, publish a suggestion or write output on failure.

#### Scenario: Several omissions
- **WHEN** two local posts including a future post have no identifier
- **THEN** one failed build names both, suggests distinct lines in their respective formats and leaves both files untouched

#### Scenario: Many source pages
- **WHEN** a source returns 1,001 otherwise valid posts missing identifiers
- **THEN** the build reports 1,000 errors and one overflow message for that source

### Requirement: Full body
The feed SHALL render the complete page body in feed form with existing permissions, nested shortcode selection, checks and budgets.
Keep headings, tables, code text, images, footnotes and links. Exclude page furniture.
Resolve Markdown links and images before rendering, including those in tables and shortcode bodies.

#### Scenario: Code text
- **WHEN** the post contains code in an unknown language
- **THEN** the normal warning applies and the entry keeps every line

### Requirement: Absolute addresses
The feed SHALL use absolute site addresses including the base path once, with queries and fragments. Resolve a fragment alone against the official post.
Keep safe absolute external destinations. Reject unsafe destinations under the existing rules.
Require absolute destinations also in custom HTML (`href`, `src`, `poster`, `cite`). Fail on relative links or unsupported URL attributes instead of guessing replacements.

#### Scenario: Two forms
- **WHEN** a nested shortcode has a feed variant containing a local Markdown image in its body and a link to a heading
- **THEN** the item uses that variant, both destinations are absolute and the page still uses the ordinary variant

#### Scenario: Unresolved literal
- **WHEN** a used feed template emits a relative image source
- **THEN** the build reports the post and offending template before replacing any file

### Requirement: XML boundaries
Each XML output SHALL escape text and quoted attributes in their own contexts. Reject invalid XML 1.0 characters before escaping.
Encode rendered HTML once as XML text. Emit no DTD or external entity. Limit the finished feed to 16 MiB.

#### Scenario: Punctuation
- **WHEN** a post has a title with quotes and an ampersand, code containing `]]>` and an image URL with two query parameters
- **THEN** parsing the XML returns the title and HTML, and parsing that HTML recovers the code and image URL intact

#### Scenario: Lossy output
- **WHEN** an identifier contains U+FFFF or the encoded feed exceeds its byte limit
- **THEN** the build reports the origin and reason and keeps the previous feed
