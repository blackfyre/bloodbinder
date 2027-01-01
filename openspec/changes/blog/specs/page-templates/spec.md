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
