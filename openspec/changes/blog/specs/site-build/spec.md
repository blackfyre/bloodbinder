## MODIFIED Requirements

### Requirement: Settings
The configuration SHALL accept `title`, `description`, `language`, `base_url`, `output`, `raw_html`, `theme`, `extensions`, `sitemap`, `aliases`, `markdown`, `data`, `menu`, `blog` and `params`. `theme` names a theme file inside the source folder. Each table below `extensions` names an extension and SHALL accept `run`, `env`, `folder`, `raw_html` and `settings`, as far as its kind has a use for them. `--out` and `--base-url` SHALL take precedence over the file.

#### Scenario: Own theme
- **WHEN** the file has `theme = "colours.toml"` and that file defines both schemes
- **THEN** all pages use its colours

#### Scenario: Theme that cannot be used
- **WHEN** `theme` names a file that does not exist, a folder, or a place outside the source folder
- **THEN** the build fails with the file and the line, and the message says which of these it is

#### Scenario: Misspelt key of an extension
- **WHEN** line 5 of the file has `rnu = true` below `[extensions.books]`
- **THEN** the build fails with the file, the line, the unknown key and `run`

#### Scenario: Key that the kind does not use
- **WHEN** the table of an extension of the kind `functions` has `run`, `env`, `folder`, `raw_html` or `settings`
- **THEN** the build fails with the file and the line and says that functions get what they need as arguments

#### Scenario: Site settings without a blog
- **WHEN** a site sets `data = true` and a menu without a blog
- **THEN** its templates receive both and the build adds no post list, tags or feed

#### Scenario: Repeated setting under the blog
- **WHEN** a site puts `sitemap = true` under `[blog]`
- **THEN** the build fails and names the top-level setting

#### Scenario: Blog settings
- **WHEN** the site sets `blog.section = "news"`
- **THEN** the blog rules apply to that source section

### Requirement: Configuration is optional and checked
The command SHALL read `bloodbinder.toml` from the source folder when it exists, and SHALL refuse a key that it does not know.
Only the original scalar settings `title`, `description`, `language`, `base_url`, `output`, `raw_html` and `theme` SHALL trigger misplaced setting warnings below `[params]`.

#### Scenario: Misspelt key
- **WHEN** the file contains `titel = "Notes"`
- **THEN** the build fails with the file, the line, the unknown key and the nearest known key

#### Scenario: Setting below the author's own keys
- **WHEN** the file has `title = "Notes"` below the line `[params]` and no `title` above it
- **THEN** the build gives a warning with the file and the line, which says that this is a key of the author's own and where the setting belongs

#### Scenario: Own key with the name of a setting
- **WHEN** the setting `title` is there as well, or the own key is written as `params.title = "Notes"` or stands deeper, as below `[params.hero]`
- **THEN** no warning is given

#### Scenario: Text without quotation marks
- **WHEN** the file has `title = Notes`
- **THEN** the build fails with the file and the line, says that a text needs quotation marks and shows the line with them

#### Scenario: Existing parameters
- **WHEN** a site has `menu`, `blog` or `sitemap` under `[params]` only
- **THEN** these stay ordinary parameters without a new warning or output
