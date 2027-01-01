## MODIFIED Requirements

### Requirement: Settings
The configuration SHALL accept `title`, `description`, `language`, `base_url`, `output`, `raw_html`, `theme`, `extensions`, `blog` and `params`. `theme` names a theme file inside the source folder. Each table below `extensions` names an extension and SHALL accept `run`, `env`, `folder`, `raw_html` and `settings`, as far as its kind has a use for them. `--out` and `--base-url` SHALL take precedence over the file.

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

#### Scenario: Blog settings
- **WHEN** the site sets `blog.section = "news"`
- **THEN** the blog rules apply to that source section
