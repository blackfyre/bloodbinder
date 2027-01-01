## MODIFIED Requirements

### Requirement: One command builds a site
`bloodbinder build FOLDER` SHALL write a complete site from a folder that holds at least one Markdown file, without a configuration file, templates or any other tool. A folder without a Markdown file SHALL be a site as well when a content source that its settings name gives a page.

#### Scenario: Folder with only Markdown
- **WHEN** a folder holds `index.md` and `guide/start.md` and nothing else, and the user runs `bloodbinder build FOLDER`
- **THEN** the output folder contains `index.html`, `guide/start/index.html`, `guide/index.html`, `404.html` and every style sheet they refer to, and the exit code is 0

#### Scenario: Nothing to build
- **WHEN** the folder has no Markdown file and no extension gave a page
- **THEN** the command writes no output, says that it found no content, which folder it read and how to name another one, and the exit code is 1

#### Scenario: Page that is not there
- **WHEN** the user runs `bloodbinder explain` with a file that is no page of the source folder
- **THEN** the message has the path of the folder that was read and says that `--source` names another one

### Requirement: Settings
The configuration SHALL accept `title`, `description`, `language`, `base_url`, `output`, `raw_html`, `theme`, `extensions` and `params`. `theme` names a theme file inside the source folder. Each table below `extensions` names an extension and SHALL accept `run`, `env`, `folder`, `raw_html` and `settings`, as far as its kind has a use for them. `--out` and `--base-url` SHALL take precedence over the file.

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

### Requirement: Repeatable output
Two builds of the same source with the same program, settings and `--clock` value SHALL give identical files, as long as each content source gives the same pages. Nothing that Bloodbinder adds SHALL depend on the order or the time in which these arrive.

#### Scenario: Built twice
- **WHEN** a site is built twice into two folders with the same `--clock`
- **THEN** both folders hold the same paths with the same bytes

#### Scenario: Source with other answers
- **WHEN** a content source gives another page than in the build before
- **THEN** the build uses the new page and succeeds, and `bloodbinder test-extension` shows whether two runs with the same request differ
