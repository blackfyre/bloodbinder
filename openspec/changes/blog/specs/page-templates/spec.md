## ADDED Requirements

### Requirement: Local data
With top-level `data = true` the build SHALL read direct regular files named `NAME.toml` in `templates/data/` as `site.data.NAME`.
Use names matching `[a-z][a-z0-9_]{0,31}`. Reject links, other entries, invalid TOML, more than 64 files, 1 MiB per file, 8 MiB total or nesting beyond 32.
Default `data` to false. Treat values as ordinary template parameters. Never copy the files.

#### Scenario: Plain text
- **WHEN** a template prints a data string containing a tag
- **THEN** the output escapes the tag

#### Scenario: Unsafe file
- **WHEN** a data file is a symbolic link
- **THEN** the build fails before starting content sources

### Requirement: Menu
An optional top-level `menu` array SHALL contain at most 100 tables with non-empty text `label` and official directory path `path`.
Expose `site.menu` with label, url and active flag for exact current page. Show it in written order alongside normal navigation.
Default to an empty menu. Fail on missing targets.

#### Scenario: Data and navigation
- **WHEN** a site without a blog prints a data value containing markup and the second menu link targets the current page
- **THEN** the markup appears as text and only that link is active

#### Scenario: Unsafe input
- **WHEN** a menu entry names an absent page
- **THEN** the build fails before writing

## MODIFIED Requirements

### Requirement: Choice of template
A page SHALL use the template that its front matter names, or else `home.html`, `section.html` or `page.html` by its kind.
Use `blog.html` instead of `section.html` for the chosen section only. Apply its explicit template override to every slice.
Use `taxonomy.html` and `term.html` for the respective generated kinds. A template in the site's `templates` folder SHALL come before the built-in one of the same name.

#### Scenario: Reason is visible
- **WHEN** the user runs `bloodbinder explain guide/start.md`
- **THEN** the command prints the page's address, its template and every place it looked for one, in order

#### Scenario: Template that does not exist
- **WHEN** line 3 of `guide/start.md` names a template with the ending `.html` that is neither in the site's `templates` folder nor built in
- **THEN** the build fails and the message has `guide/start.md:3` and the nearest known name

#### Scenario: Name without its ending
- **WHEN** a page has `template: wide`
- **THEN** the build fails, and the message says that the name of a template ends with `.html`. It names `wide.html` when that template exists

#### Scenario: Blog template
- **WHEN** a site replaces `blog.html` and `section.html` and sets no explicit override
- **THEN** only the selected section and its later slices use `blog.html` and nested sections use `section.html`
