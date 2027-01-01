# content-tree Specification

## Purpose

Define how a folder of files becomes pages, sections and addresses, so that an author can predict every address from the place of a file.

## Requirements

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

#### Scenario: Command in the folder above the site
- **WHEN** the source folder has no home page of its own, and `notes/` in it holds `index.md` and other Markdown files
- **THEN** the first of these messages also names the source folder and says how the command is written for another one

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

#### Scenario: Text that needs quotation marks
- **WHEN** the front matter has the line `title: Saws: a guide` in YAML, or `title = Saws` in TOML
- **THEN** the message also says that the text needs quotation marks, and shows the line with them

#### Scenario: Mistake that quotation marks do not solve
- **WHEN** a line cannot be read, and it still cannot with its value in quotation marks, or the value is a list, a map or already in quotation marks, or the key takes no text
- **THEN** the message says nothing about quotation marks

### Requirement: Front matter is never taken for text in silence
White space and empty lines before the front matter SHALL be skipped, also after a byte order mark. Front matter in a form that is not read SHALL be an error with file and line that names the forms
that are read. A line that makes a page a draft SHALL be such an error whatever stands around it in what the page begins with, because the draft would otherwise be published.

#### Scenario: Empty line before the front matter
- **WHEN** `plan.md` begins with an empty line or a space, and then has `draft: true` between two lines `---`
- **THEN** the page is a draft, and messages about it have the lines of the file

#### Scenario: Front matter in JSON
- **WHEN** a file begins with a brace and then a name in quotation marks with a colon
- **THEN** the build fails and the message says to write it in YAML or TOML

#### Scenario: Other lines around the keys
- **WHEN** a file begins with `draft: true` between two lines `----`, behind a line `---yaml`, or with no line `---` before it
- **THEN** the build fails and the message has the line of the first known key and says which lines are expected

#### Scenario: Draft among other data
- **WHEN** a file begins with a line `----` or with keys in any letters, and `draft: true` follows behind lists, comments, empty lines or keys that are not known
- **THEN** the build fails and the message has the line of `draft: true`

#### Scenario: Missing second line
- **WHEN** a file begins with `---` and has no second line `---`
- **THEN** the build fails and the message says how to write a horizontal line at the start of a page

#### Scenario: Line ends of old systems
- **WHEN** the lines of a file end with a carriage return alone
- **THEN** its front matter is read as with other line ends

#### Scenario: Key below the author's own keys
- **WHEN** front matter in TOML has `draft = true` below the line `[params]`, or front matter in YAML has `draft: true` one step below `params:`, and there is no `draft` outside `params`, and `params` is not written in braces
- **THEN** the build gives a warning with the file and the line

### Requirement: Front matter behind other text
In a page without front matter of its own, a line that makes a draft SHALL be an error with file and line also behind other text, when it stands between two lines such as `---` with nothing but data, or in the
lines directly below one such line that does not underline a heading. Other known keys directly between two lines `---`, or two lines `+++`, SHALL give a warning.

#### Scenario: Draft behind a heading or other text
- **WHEN** a file begins with `# Plan`, and `draft: true` between two lines `---` follows
- **THEN** the build fails and the message has the line of `draft: true` and says that front matter stands at the start of the file

#### Scenario: Other keys behind a heading or other text
- **WHEN** a file begins with `# Plan`, and lines `---` directly before and behind keys such as `title: Plan` follow, without one that makes a draft
- **THEN** the build gives a warning with the line of the first known key, and the lines stay text

### Requirement: Text that resembles front matter
At the start of a page, known keys other than a line that makes a draft SHALL be taken for front matter only between two lines such as `----`, or when at least two keys stand directly before a line `---`. A page
SHALL be able to begin with a horizontal line, written as `***`, and with any other text.

#### Scenario: Text with a colon
- **WHEN** a page without `draft: true` begins with one line such as `Date: 3 May 2026`, and a line `---` follows directly or later
- **THEN** it is text, and no message is given

#### Scenario: Example of front matter
- **WHEN** a code block, a quote or a comment holds `draft: true` between two lines `---`
- **THEN** it is text, and no message is given

#### Scenario: Sentence about a draft below a line
- **WHEN** a page begins with `# Plan`, and a line such as `Draft: yes, but note: the last part is short` or `Final, draft: yes` stands below a line `---`
- **THEN** it is text, and no message is given

#### Scenario: Line about a draft in the text
- **WHEN** a line `draft: true` stands in the text behind a heading, without a line such as `---` around it
- **THEN** it is text, and no message is given

#### Scenario: Text that begins with a brace
- **WHEN** a page begins with `{` and no name in quotation marks with a colon follows
- **THEN** it is text, and no message is given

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

#### Scenario: Link to a draft
- **WHEN** a page links to `plan.md`, which is a draft, or to a page or file that is left out together with a draft, and the site is built without `--drafts`
- **THEN** the build fails, and the message says that the target is a draft or names the draft that it belongs to, and that `--drafts` builds drafts

### Requirement: Order
Lists SHALL order pages by `weight` when it is set, then by date with the newest first, then by title.

#### Scenario: Mixed pages
- **WHEN** a section has one page with a weight and two dated pages
- **THEN** the weighted page comes first, followed by the newer and the older page

### Requirement: Other files are copied
Files SHALL be copied unchanged to the same path, except Markdown files, `bloodbinder.toml`, the theme file, and the folders `templates`, `grammars` and `extensions` of the source folder. Names that start with a dot SHALL be ignored,
except two directly in the source folder: the folder `.well-known`, which is public by its standard, and the file `.nojekyll`. Everything in `.well-known` SHALL be copied unchanged,
also Markdown files, except what has a name with a dot itself.

#### Scenario: Download
- **WHEN** the source holds `files/data.csv` and `.git/config`
- **THEN** the output holds `files/data.csv` with the same bytes and nothing from `.git`

#### Scenario: Public names with a dot
- **WHEN** the source holds `.well-known/security.txt` and `.nojekyll`, and is built twice with `--strict`
- **THEN** both files are in the output with the same bytes and belong to the build like any other file, and neither build gives a warning

#### Scenario: The same names at another place
- **WHEN** the source holds `guide/.nojekyll`, `guide/.well-known/a.txt`, `.well-known/.env`, a file `.well-known` or a folder `.nojekyll`
- **THEN** none of them is published

#### Scenario: Pages in the output folder
- **WHEN** the output folder is inside the source folder and holds a Markdown file, which Bloodbinder never writes
- **THEN** nothing in it is read as content and a warning names the folder

#### Scenario: Grammar of the site
- **WHEN** the source holds `grammars/recipe.xml`
- **THEN** the grammar is used and is not in the output

### Requirement: Folders of earlier builds are not content
Nothing in a folder that an earlier build of the same source folder wrote to SHALL be read as content or published, also when the settings name another output folder now. The command knows these folders from its lists of own files in `.bloodbinder/`. A list that cannot be read SHALL stop the build.

#### Scenario: Another output folder
- **WHEN** a site was built into `public` and is then built into `dist`
- **THEN** the output holds nothing from `public`, and no message is given for the files that the earlier build wrote

#### Scenario: A link above such a folder
- **WHEN** a site was built into `web/one`, and then `web` was renamed to `other` and replaced by a link to it
- **THEN** nothing from the old output is published below either name

#### Scenario: Content at the place of such a folder
- **WHEN** the folder `public` of an earlier build was replaced by a link to the folder `docs`, and `docs` holds nothing that a build wrote
- **THEN** `docs` is read as content

#### Scenario: A build that wrote nothing
- **WHEN** a build into the folder `posts` failed before it began to put files in their places
- **THEN** `posts` is still read as content

#### Scenario: Other files in such a folder
- **WHEN** a folder that an earlier build wrote to also holds a file that no build wrote, or one that was changed after the build, and its name does not begin with a dot
- **THEN** the file is not published, and a warning names the folder and the first such file and says how to use the folder for content

#### Scenario: Folder used for content on purpose
- **WHEN** the user deletes what the build wrote in that folder and the list that the warning names
- **THEN** the files in the folder are content

### Requirement: Dates without an offset
A date in front matter without a time zone SHALL be read as UTC, on every machine.

#### Scenario: Two machines
- **WHEN** the same site is built on machines with different time zones
- **THEN** both show and sort the same dates

### Requirement: Links stay inside the source folder
The build SHALL NOT read or publish a file outside the source folder, including through a symbolic link. A link by which the site chooses an output folder that
is refused SHALL be left out like an output folder, so that `--out` is enough to build the site.

#### Scenario: Link to the outside
- **WHEN** the source holds a symbolic link to a file outside the folder
- **THEN** the build fails and names the link

#### Scenario: Link on the way to a refused output folder
- **WHEN** `output` is `x/y`, `x` is a link that leads outside or to `.github`, and the site is built with `--out` and another folder
- **THEN** the build succeeds, and nothing behind `x` is read or published

### Requirement: Links do not multiply without end
The build SHALL fail when more than 250,000 files and folders are read behind symbolic links to folders. Each of them counts once for each way of links that leads to it, also when its name begins with a dot. Files and folders that are not behind a link have no such limit.

#### Scenario: Links that double
- **WHEN** each of the folders `d0` to `d29` holds two links to the next folder
- **THEN** the build ends with an error that names the link at which the limit was reached, the limit and the folder that was read most often, and no file has changed

#### Scenario: One folder for many pages
- **WHEN** 200 page folders each hold a link to one folder with 20 files
- **THEN** each page has these files, and no message is given

### Requirement: Links do not publish what is left out
A symbolic link SHALL be judged by its target as well as by its own name. A link to a file or folder that is left out because of a name in its path SHALL be an error that names the link and the target. So SHALL a link into the output folder or into a folder that an earlier build wrote to. Links from the settings, the theme file and the folders `templates`, `grammars` and `extensions` to each other SHALL be possible, because nothing in them is published.

#### Scenario: Link to a hidden file
- **WHEN** the source holds `.env` and a link `notes.txt` that leads to it
- **THEN** the build fails and names `notes.txt` and `.env`

#### Scenario: Link to a hidden folder
- **WHEN** the source holds a link `g` that leads to `.git`
- **THEN** the build fails and names `g` and `.git`

#### Scenario: Link from a public name with a dot
- **WHEN** `.nojekyll` or a file in `.well-known` is a link that leads to `.env`
- **THEN** the build fails and names both

#### Scenario: Link to a file that the program uses
- **WHEN** a link outside `templates`, `grammars` and `extensions` leads into one of them, to `bloodbinder.toml` or to the theme file
- **THEN** the build fails and names the link and the target

#### Scenario: Link from the templates to a hidden file
- **WHEN** `templates/page.html` is a link to `.env`
- **THEN** the build fails and names both

#### Scenario: Settings in the output folder
- **WHEN** `bloodbinder.toml` is a link to a file in the output folder
- **THEN** the build fails and names both

#### Scenario: Theme file of an extension
- **WHEN** the theme file is a link to a file in `extensions`
- **THEN** its colours are used and it is not published

#### Scenario: Link between templates
- **WHEN** `templates/home.html` is a link to `templates/page.html`
- **THEN** both are used as templates and nothing is published

#### Scenario: Theme file in a linked folder
- **WHEN** the theme file is `look/colours.txt` and a link `more` leads to `look`
- **THEN** the other files are published below both names, and the theme file below neither
