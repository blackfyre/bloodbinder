# content-sources Specification

## Purpose

Let a program in any language give pages to a site, which are then treated as if Markdown files with the same content lay in one folder of the site, with no more rights than those files.

## Requirements

### Requirement: Pages from a program
An extension of the kind `content-source` SHALL give pages. Each page SHALL have a `path` and SHALL be treated as a Markdown file of that path in the folder of the source, for its address, sections, order, drafts, links, headings, code blocks and templates. The folder SHALL be the name of the extension, or `folder` in its table, which SHALL follow the rules for the path of a page without its ending and SHALL NOT be empty.

#### Scenario: Smallest source
- **WHEN** the program of the extension `books` writes `{"page": {"path": "dune.md", "title": "Dune", "body": "A *desert*."}}` and `{"done": true}`
- **THEN** the site has the page `/books/dune/` with this title and text, and the section `/books/` lists it

#### Scenario: Section with a file of its own
- **WHEN** the source folder also holds `books/_index.md`
- **THEN** its title and text are those of the section that lists the pages of the program

#### Scenario: Folder that is the site
- **WHEN** the table has `folder = ""`, `folder = "."` or `folder = "../x"`
- **THEN** the build fails with the file and the line, and starts nothing

#### Scenario: Link to such a page
- **WHEN** a page of the site has the link `[Dune](books/dune.md)`
- **THEN** it leads to `/books/dune/`, and the build fails when the program no longer gives that page

#### Scenario: Same path or address twice
- **WHEN** a program gives one path twice, or a page of the site or of another extension has the same address
- **THEN** the build fails and names both sources and the path or address

### Requirement: Fields of a page
A page SHALL accept `path`, `title`, `description`, `date`, `updated`, `draft`, `weight`, `slug`, `template`, `params` and `body`, with the meaning and the checks of front matter. Only `path` SHALL be needed. Any other field SHALL be an error. There SHALL be no field for a free address, for finished HTML or for a file.

#### Scenario: Unknown field
- **WHEN** an answer has the field `titel` in a page
- **THEN** the build fails with the category `answer`, the extension, the number of the line of its output, the path of the page and the nearest known field

#### Scenario: Draft
- **WHEN** a page has `"draft": true` and the build runs without `--drafts`
- **THEN** it is left out and counted as other drafts are

### Requirement: Pages stay in their folder
A path SHALL be relative, use `/`, end with `.md` or `.markdown` and have no part that is empty or begins with a dot, no backslash and no control character. A page SHALL NOT get an address outside the folder of its source.

#### Scenario: Path that leads out
- **WHEN** a page has the path `../index.md`, `/etc/x.md`, `.git/x.md` or `a\..\x.md`, or the slug `../../about`
- **THEN** the build fails, names the page and the path or slug, and no file has changed

### Requirement: The text of a source is not trusted more than a page
Raw HTML and attributes that need `raw_html` SHALL be left out of pages of a source unless its own table has `raw_html = true`, also when the site allows them for its own pages.

#### Scenario: Script from elsewhere
- **WHEN** the site has `raw_html = true`, the table of `books` does not, and a page of `books` holds `<script>`
- **THEN** the page has no script, and a warning names the extension, the page and the line in its text

### Requirement: One conversation
Bloodbinder SHALL start the program once for each build, write one line with the request and then close the input. The request SHALL be a JSON object with `interface`, `bloodbinder`, `name`, `settings`, `site_folder`, `language`, `base_url`, `drafts` and `time`. The program MAY ignore it. The program SHALL answer with one JSON object in UTF-8 on each line: any number of `page` and `warning`, and then either `done` or `error`. After that it SHALL end with code 0 within 5 seconds.

#### Scenario: Program that reads nothing
- **WHEN** a program writes its answers and ends without having read the request
- **THEN** the build succeeds

#### Scenario: End without `done`
- **WHEN** a program ends with code 0 after three pages and without `done`
- **THEN** the build fails with the category `ended` and says that the last line was missing, because the pages may not be all

#### Scenario: Something behind the end
- **WHEN** a line follows `done`, or the program ends with another code than 0 after `done`
- **THEN** the build fails with the category `answer` or `ended`

#### Scenario: Line that is no message
- **WHEN** a program writes a line such as `Loading...` to its output
- **THEN** the build fails with the category `answer`, shows the beginning of the line and says that other output belongs in the error output

#### Scenario: Reported error
- **WHEN** a program writes `{"error": "the server answered 503"}`
- **THEN** the build fails with the category `failed` and this text

#### Scenario: Order of the pages
- **WHEN** a program gives the same pages in another order
- **THEN** the output has the same bytes

### Requirement: What the request tells
The request SHALL hold nothing of the site beyond the fields above. `settings` SHALL be the table `settings` below the extension's own table and nothing else of `bloodbinder.toml`.

#### Scenario: Settings of others
- **WHEN** the settings have `[params]` and two extensions
- **THEN** each request has only the settings of its own extension, and nothing of `[params]`

### Requirement: Limits of a conversation
The build SHALL fail with the category `timeout` when no whole line arrives for 60 seconds or when the program is not done after 10 minutes. It SHALL fail with the category `limit` when a line has more than 8 MiB, all answers together more than 256 MiB, or there are more than 50,000 pages, 1,000 warnings, or 64 levels in one message. Reading SHALL stop at a limit and not after it.

#### Scenario: Line without an end
- **WHEN** a program writes without a line break and without end
- **THEN** the build fails with the category `limit`, and the memory of the build stayed below 64 MiB more than without the extension

#### Scenario: Much error output
- **WHEN** a program writes 5 MB to its error output and then answers
- **THEN** the build succeeds, and only the end of that output was kept

### Requirement: Limits of what a source gives
The build SHALL fail with the category `limit` when one of these numbers is passed. All pages of a source: 1,000,000 values and 50,000 folders. One page: 100,000 values. A path: 500 characters and 100 folders. A part of an address: 255 bytes. The start of a line of `body`: 1,000 signs of quotes and lists.

#### Scenario: Small answers that need much memory
- **WHEN** a program gives a page whose `params` have 100,001 values, or a page whose text has a line of 1,001 times `>`
- **THEN** the build fails with the category `limit`, and names the page and the limit

### Requirement: Limits of messages about pages of a source
Of one source, at most 1,000 errors and 1,000 warnings about its pages SHALL be shown, and about the text of one page at most 10 of each kind. One line SHALL say that there are more.

#### Scenario: Many pages with the same mistake
- **WHEN** a program gives 2,000 pages that each name a template that is not there
- **THEN** the build shows 1,000 of these errors and one line that says that there are more

### Requirement: Nothing of a program remains
After success, a failure, a limit, or when the person ends the build, Bloodbinder SHALL end the program and every process of its group, wait for its end and remove the copy. Ctrl-C, Ctrl-\, SIGTERM and SIGHUP count as ending the build. The documentation SHALL say that a process that left the group on purpose goes on, and that SIGKILL or a crash of Bloodbinder can leave the program and the copy behind.

#### Scenario: Program with a child
- **WHEN** a program starts another one, reports `done` and does not end
- **THEN** after the build neither of the two runs

#### Scenario: Ctrl-C
- **WHEN** a person presses Ctrl-C or Ctrl-\, or the build gets SIGTERM or SIGHUP, while a program runs
- **THEN** the program and its child have ended and the copy is gone before the command ends, and no file of the output has changed

### Requirement: Sources run after the site is read
Programs SHALL start only when the settings, all descriptions of extensions, the templates and the files of the source folder were read without an error, one after the other in the order of their names. A file that a program writes into the source folder SHALL NOT become a page or a published file of this build when it was not there before.

#### Scenario: Error in a page
- **WHEN** a page of the site has broken front matter
- **THEN** the build fails and no program has started

#### Scenario: Program that writes a page
- **WHEN** a program writes `new.md` into the source folder
- **THEN** this build does not publish it

### Requirement: What is wrong without the programs is found before they start
A build SHALL find each error that can be known without the pages of a source before the first program starts. What these pages can change, and whether a folder can be written to, cannot be known then.

#### Scenario: Output folder that cannot be used
- **WHEN** the output folder is an ordinary file, or a file that no build wrote stands where the site needs a folder or a file that is copied
- **THEN** the build fails and no program has started

### Requirement: Files that a program leaves in the site are named
When a file that a build publishes appeared or changed in the source folder while programs ran, the build SHALL fail with the category `files` before it writes anything, and name each such file. When the build fails for another reason, the message SHALL name these files too. A later build cannot tell where a file came from, and the documentation SHALL say so.

#### Scenario: Cache in the site
- **WHEN** a program writes `cache/response.json` into the source folder
- **THEN** the build fails, names this file, and says that it would be published unless it is removed. The documentation says where a cache and data belong that nobody should read

#### Scenario: Cache that was there before
- **WHEN** `cache/response.json` was there before the build, and a program changes it
- **THEN** the build fails and no file of the output has changed

#### Scenario: Page saved meanwhile
- **WHEN** the person saves a page in an editor while a program runs
- **THEN** the build fails, names the page, and says to build again if the person made the change
