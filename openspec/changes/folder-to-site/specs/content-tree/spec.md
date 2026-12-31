## Purpose

Define how a folder of files becomes pages, sections and addresses, so that an author can predict every address from the place of a file.

## ADDED Requirements

### Requirement: Place gives the address
A Markdown file SHALL be published at the address given by its path, without its extension and with a slash at the end.

#### Scenario: Plain file
- **WHEN** the source holds `guide/first-steps.md`
- **THEN** the page is at `/guide/first-steps/`

#### Scenario: Name with spaces, capitals and accents
- **WHEN** the source holds `Guide/Első Lépés.md`
- **THEN** the page is at `/guide/első-lépés/`, and links to it are percent-encoded

### Requirement: Page folders
A folder with `index.md`, other than the source folder itself, SHALL be one page that owns every file in it and below it. Those files are published beside the page unchanged, and none of them SHALL be Markdown.

#### Scenario: Picture beside the page
- **WHEN** `trip/index.md` contains `![Map](map.png)` and `trip/map.png` exists
- **THEN** the page is at `/trip/`, the picture is at `/trip/map.png` and the page shows it

#### Scenario: Second Markdown file
- **WHEN** `trip/` holds `index.md` and `notes.md`
- **THEN** the build fails, names `trip/notes.md` and says that `_index.md` makes a folder with several pages

#### Scenario: Source folder
- **WHEN** the source folder holds `index.md`, `about.md` and `guide/start.md`
- **THEN** `index.md` is the home page and the other two are pages of their own

### Requirement: Sections
Every other folder that contains pages SHALL become a section with a page that lists its pages and sections. `_index.md` supplies its title and text.

#### Scenario: Section without its own file
- **WHEN** `guide/` holds two pages and no `_index.md`
- **THEN** `/guide/` exists, takes its title from the folder name and lists both pages

### Requirement: Front matter
A page SHALL accept YAML front matter between `---` lines or TOML front matter between `+++` lines, with `title`, `description`, `date`, `updated`, `draft`, `weight`, `slug`, `url`, `template` and `params`.

#### Scenario: Unknown key
- **WHEN** the front matter has a key outside this list
- **THEN** the build gives a warning with file and line that suggests `params`, and the page can read the value as a parameter

#### Scenario: Broken front matter
- **WHEN** the front matter cannot be parsed
- **THEN** the build fails with the file and the line inside that file

### Requirement: Title without front matter
A page without `title` SHALL take its title from its first level-one heading, or else from its file name.

#### Scenario: Heading as title
- **WHEN** a file starts with `# First steps` and has no front matter
- **THEN** the title is "First steps" and the page shows that heading once

### Requirement: Drafts
A page with `draft: true` SHALL be left out unless the user passes `--drafts`, and the build SHALL say how many were left out.

#### Scenario: Draft left out
- **WHEN** a site has one draft and is built without `--drafts`
- **THEN** no output file, list or navigation entry mentions the draft

### Requirement: Order
Lists SHALL order pages by `weight` when it is set, then by date with the newest first, then by title.

#### Scenario: Mixed pages
- **WHEN** a section has one page with a weight and two dated pages
- **THEN** the weighted page comes first, followed by the newer and the older page

### Requirement: Other files are copied
Files SHALL be copied unchanged to the same path, except Markdown files, `bloodbinder.toml`, the theme file, and the folders `templates`, `grammars` and `extensions` of the source folder. Names that start with a dot SHALL be ignored.

#### Scenario: Download
- **WHEN** the source holds `files/data.csv` and `.git/config`
- **THEN** the output holds `files/data.csv` with the same bytes and nothing from `.git`

#### Scenario: Pages in the output folder
- **WHEN** the output folder is inside the source folder and holds a Markdown file, which Bloodbinder never writes
- **THEN** nothing in it is read as content and a warning names the folder

#### Scenario: Grammar of the site
- **WHEN** the source holds `grammars/recipe.xml`
- **THEN** the grammar is used and is not in the output

### Requirement: Dates without an offset
A date in front matter without a time zone SHALL be read as UTC, on every machine.

#### Scenario: Two machines
- **WHEN** the same site is built on machines with different time zones
- **THEN** both show and sort the same dates

### Requirement: Links stay inside the source folder
The build SHALL NOT read or publish a file outside the source folder, including through a symbolic link.

#### Scenario: Link to the outside
- **WHEN** the source holds a symbolic link to a file outside the folder
- **THEN** the build fails and names the link
