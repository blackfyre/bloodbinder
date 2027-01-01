# site-build Specification

## Purpose

Turn a folder of content into a folder of finished files with one command, so that the result is complete, repeatable and never silently wrong.

## Requirements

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

### Requirement: Output folder
The output SHALL go to `public` inside the source folder unless `--out` or the configuration names another folder.

#### Scenario: Another folder
- **WHEN** the user passes `--out /srv/site`
- **THEN** all files are written there and none to `public`

#### Scenario: Output is not input
- **WHEN** the output folder lies inside the source folder
- **THEN** its files are never read as content or copied into the output

#### Scenario: Folder that holds more than a site
- **WHEN** the output folder is the root of the file system, the home folder, the source folder, or a folder that holds one of the last two, also under a second name, or `.bloodbinder` in the source folder,
  or when the source or home folder is mounted from inside the output folder and the build would write into it
- **THEN** the build changes nothing, names the folder and says why it is refused, and the exit code is 1

#### Scenario: Repository as output folder
- **WHEN** `--out` or the setting `output` names a folder `.git` or a folder in one, in capitals or not, also through a link, or `.git` is itself a link to another folder
- **THEN** the build changes nothing, names the folder and says why it is refused, and the exit code is 1

### Requirement: Folder that a site can choose
The folder of the setting `output`, or `public` without it, SHALL be used only when its real path is below that of the source folder and no name on the way
begins with a dot. `--out` SHALL keep its free choice, except for a path that leads through a link in the source folder to a place outside. A refusal SHALL come
before anything is written and before a program of the site starts.

#### Scenario: Setting that leads outside
- **WHEN** line 2 of `bloodbinder.toml` has `output = "../x"`, an absolute path outside the source folder, or the path of a link that leads outside, whether the folder exists or not
- **THEN** nothing is written anywhere, the message has `bloodbinder.toml:2`, the real place and `--out FOLDER`, and the exit code is 1

#### Scenario: Setting that stays inside
- **WHEN** `output` is `sites/new`, or an absolute path or a link that leads to a folder below the source folder, and no name on the way begins with a dot
- **THEN** the site is written there

#### Scenario: Folder of a tool
- **WHEN** `output` is `.github/workflows`, or a link whose target is below `.github` in the source folder
- **THEN** nothing is written, the message has the line and the name `.github`, and the exit code is 1

#### Scenario: Link with the name public
- **WHEN** no setting names a folder, and `public` in the source folder is a link that leads outside
- **THEN** nothing is written, the message names `public`, the real place and `--out FOLDER`, and the exit code is 1

#### Scenario: Site that is built elsewhere
- **WHEN** a site is refused for one of these reasons and is built again with `--out` and a folder outside the source folder
- **THEN** it is written there, and no file of the site has to be changed for it

#### Scenario: Option that leads through a link of the site
- **WHEN** `--out` names a path that leads through a link in the source folder to a place outside it, also when a link of the user leads to that link
- **THEN** nothing is written, the message names the link and the real place and says to write the real path, and the exit code is 1

#### Scenario: Command that writes no site
- **WHEN** `output` names a folder outside the source folder, and the user runs `bloodbinder explain` for a page of the site
- **THEN** it answers as for any other site

### Requirement: Only own files are changed
The command SHALL overwrite or remove an output file only when an earlier build of the same source folder wrote it, it still has the content that this build
gave it, and the present build has other content for it or none. Every other file in the output folder is foreign and SHALL keep its place and its content. The
command SHALL write no file through a link inside the output folder.

#### Scenario: Page removed
- **WHEN** a page is deleted from the source and the site is built again
- **THEN** the page's output file is gone, and so is its folder if nothing else is in it

#### Scenario: Foreign file
- **WHEN** the output folder holds a file that no build wrote
- **THEN** the file is unchanged and a warning names it. A folder in which no build wrote anything is named once

#### Scenario: Output folder is a repository
- **WHEN** the output folder directly holds an entry with the name `.git`, a file or a folder, that no build wrote
- **THEN** it is unchanged and gives no warning, also with `--strict`. An entry of this name deeper in the output folder gives one, as every foreign file does

#### Scenario: Address in the repository
- **WHEN** a page has the address `/.git/hooks/`, or one in a folder `.git` anywhere else, in capitals or not
- **THEN** the build fails and names the address, and no file has changed

#### Scenario: Copied file in a repository
- **WHEN** a page folder `sub/p` has `slug: .git` and holds the file `pre-commit`
- **THEN** the build fails and names the address `/sub/.git/`, and no file has changed

#### Scenario: Other spellings of the repository
- **WHEN** a part of an address is one that some disk takes for `.git`: with dots or spaces at its end, with a colon and more after it, with characters that Unicode calls
  default ignorable, such as U+200C, between backslashes, or a short name such as `git~1`
- **THEN** the build fails on every disk and names the address and that part, and no file has changed

#### Scenario: Foreign file where a page belongs
- **WHEN** a foreign file with other content, a link or a foreign folder is where the build has to write a file
- **THEN** no file in the output folder has changed, an error names what is in the way, and the exit code is 1

#### Scenario: Own file changed by hand
- **WHEN** somebody changed a file after the build that wrote it
- **THEN** it counts as foreign

#### Scenario: Folder replaced by a link
- **WHEN** a folder in the output folder was replaced by a link to another folder
- **THEN** nothing in that other folder is changed or removed

#### Scenario: Folder mounted inside the output folder
- **WHEN** another disk or folder is mounted inside the output folder and a file in it has to change
- **THEN** no file in the output folder has changed, an error names the mounted folder, and the exit code is 1

#### Scenario: Foreign file with the right content
- **WHEN** a foreign file already has the content that the build would write there
- **THEN** the build succeeds, and the file stays foreign

#### Scenario: No file to write
- **WHEN** the site has no file at all
- **THEN** nothing is removed, and the build fails with an error

### Requirement: List of own files
The command SHALL keep the paths and the hashes of the files that it wrote in `.bloodbinder/` in the source folder, one list for each output folder. Without a
list, every file in the output folder is foreign. A list that is damaged, or that names a path that is refused as an address, such as one outside the output
folder or in a repository `.git`, SHALL stop the build before it changes anything. So SHALL a source folder in which the list cannot be saved.

#### Scenario: List names a file outside
- **WHEN** the list was edited and names `../thesis.txt`
- **THEN** no file has changed, the error names the list and says what to do, and the exit code is 1

#### Scenario: List names a file in a repository
- **WHEN** a list names `.git/HEAD` or `a/.git/HEAD`, also in another spelling that some disk takes for it, and the file there has the content that the list says
- **THEN** no file has changed, the error names the list and says what to do, and the exit code is 1

#### Scenario: Nothing to save in a folder that cannot be written to
- **WHEN** `.bloodbinder/` is there without a `.gitignore`, nothing can be written into it, and the build has nothing to change
- **THEN** the build succeeds without a message

#### Scenario: Two builds at the same time
- **WHEN** a build starts while another build of the same source folder is writing
- **THEN** it changes nothing and says so, and the exit code is 1

#### Scenario: Two first builds at the same time
- **WHEN** another build makes `.bloodbinder/` just before this one would
- **THEN** it counts like one that was there before: this build goes on, or says that the other one is running

### Requirement: Git leaves out the lists
When a build takes up its lists and `.bloodbinder/` has no `.gitignore`, it SHALL write one with the line `*`, complete or not at all, so that Git leaves out the
whole folder. Whatever has this name already SHALL stay as it is. No message SHALL be given about the file, which is neither content nor a file of the site. When it
cannot be written, the build SHALL go on without it, and the next one tries again.

#### Scenario: First build in a repository
- **WHEN** a source folder in a Git repository is built for the first time
- **THEN** `git status` lists nothing of `.bloodbinder/`, and no file outside it was changed for this

#### Scenario: Folder from an earlier version
- **WHEN** `.bloodbinder/` has lists and no `.gitignore`, and the site is built again without a change
- **THEN** the file is there, and the build reports all files of the site as unchanged

#### Scenario: Own file
- **WHEN** `.bloodbinder/.gitignore` is a file with other content, an empty file, a link or a folder
- **THEN** it is the same after the build, and no message names it

#### Scenario: Commands that write nothing
- **WHEN** `explain` runs in a source folder without `.bloodbinder/`, or a build of it fails because of an error in a page
- **THEN** there is still no `.bloodbinder/`

### Requirement: A failed build leaves the old output
When a build fails because of its content, templates, grammars or settings, the output folder SHALL keep the content it had before the build. When writing itself fails, the command SHALL say that the output is incomplete.

#### Scenario: Error in the last page
- **WHEN** one of many pages has an error
- **THEN** no file in the output folder has changed and the exit code is 1

#### Scenario: Disk is full
- **WHEN** a file cannot be written
- **THEN** the command names the file and the reason, says that the output is incomplete and whether anything in it has changed, and the exit code is 1

#### Scenario: Interrupted build
- **WHEN** a build is ended or the power fails at any moment, and the site is built again
- **THEN** the output is that of the second build, nothing of the first is left, and foreign files are unchanged

#### Scenario: Names that a disk takes for one
- **WHEN** two output paths differ only in capitals, or in how an accent is stored, and the disk of the output folder keeps only one of them
- **THEN** no file in the output folder has changed, an error names both, and the exit code is 1

### Requirement: Messages name the place
Every error and warning about a source file SHALL name the file, the line where a line is known, what was found and what was expected.

#### Scenario: Several errors
- **WHEN** three pages each have an error
- **THEN** all three are reported in one run, in the order of their paths

### Requirement: Messages do not change the terminal
In everything that the command writes to the terminal, a control character, also one from U+0080 to U+009F, a line or paragraph separator and a character that changes the direction of text SHALL be shown as a code. Each message SHALL stay one line.
So SHALL what GitHub Actions would take for a command in the output of a job: `::` at the beginning of a line, also after white space, and `##[` anywhere.

#### Scenario: Name with an escape character
- **WHEN** a file's name holds U+001B and a message or `explain` names the file
- **THEN** the terminal shows `\x1b` in its place

#### Scenario: Text that turns around
- **WHEN** a page holds U+202E in the language of a code block that has no grammar
- **THEN** the warning shows `\u{202e}` in its place

#### Scenario: Name that looks like a command to a service
- **WHEN** a file is called `::stop-commands::x.md` and a message begins with its name
- **THEN** the line begins with `\x3a:stop-commands::x.md`

### Requirement: Strict mode
With `--strict` every warning SHALL count as an error.

#### Scenario: Warning in strict mode
- **WHEN** a build that gives one warning runs with `--strict`
- **THEN** the output folder is not changed and the exit code is 1

### Requirement: Configuration is optional and checked
The command SHALL read `bloodbinder.toml` from the source folder when it exists, and SHALL refuse a key that it does not know.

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

### Requirement: Base address
With a base address that contains a path, every address that the build writes SHALL begin with that path. Without one, addresses SHALL begin at `/`.

#### Scenario: Site below a folder
- **WHEN** a site is built with `--base-url https://example.org/docs/`
- **THEN** links, pictures and style sheets begin with `/docs/`, and the site works when the output is served below `/docs/`

### Requirement: Repeatable output
Two builds of the same source with the same program, settings and `--clock` value SHALL give identical files, as long as each content source gives the same pages. Nothing that Bloodbinder adds SHALL depend on the order or the time in which these arrive.

#### Scenario: Built twice
- **WHEN** a site is built twice into two folders with the same `--clock`
- **THEN** both folders hold the same paths with the same bytes

#### Scenario: Source with other answers
- **WHEN** a content source gives another page than in the build before
- **THEN** the build uses the new page and succeeds, and `bloodbinder test-extension` shows whether two runs with the same request differ

### Requirement: One address, one file
The build SHALL fail when two sources lead to the same output path.

#### Scenario: Collision
- **WHEN** `about.md` and `about/index.md` both exist
- **THEN** the build fails and names both files and the address
