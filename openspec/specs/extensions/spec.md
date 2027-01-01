# extensions Specification

## Purpose

Let a site use code by its author or by others during a build, so that no program runs that the person at the computer has not agreed to, functions in Lua reach nothing, and every failure says which extension failed and how.

## Requirements

### Requirement: An extension is a folder that the settings name
An extension SHALL be a folder `extensions/NAME/` with a file `extension.toml`. It SHALL be used only when `bloodbinder.toml` has a table `[extensions.NAME]`. A name SHALL consist of 1 to 64 small letters from a to z, digits and hyphens, and begin with a letter.

#### Scenario: Folder that nothing names
- **WHEN** a site has `extensions/shout/` and no table `[extensions.shout]`
- **THEN** the build is the same as without the folder, and nothing in it is read as an extension

#### Scenario: Table without a folder
- **WHEN** line 4 of `bloodbinder.toml` is `[extensions.shuot]` and only `extensions/shout/` exists
- **THEN** the build fails, and the message has `bloodbinder.toml:4`, the unknown name and `shout`

#### Scenario: Name that leads elsewhere
- **WHEN** a table has the name `../shout`, `Shout` or `.shout`
- **THEN** the build fails with the file and the line, says which names are possible, and reads no other folder

### Requirement: Description of an extension
`extension.toml` SHALL have `interface` and `kind`. The kind `functions` SHALL also have `file` and `functions`, and takes nothing else. The kind `content-source` SHALL also have `run`, and takes `env`. An unknown key, kind or value SHALL fail the build with file and line before any extension runs.

#### Scenario: Misspelt key
- **WHEN** line 3 of `extensions/books/extension.toml` has `rnu = ["python3", "books.py"]`
- **THEN** the build fails, and the message has that file and line and the nearest known key

#### Scenario: Program that is not in the folder
- **WHEN** `run` begins with a path that has `..` in it, or with a relative path that leads to no file of the extension
- **THEN** the build fails with the file and the line and starts nothing

### Requirement: Files of an extension are ordinary files
`extensions/NAME` SHALL be a folder and `extension.toml` an ordinary file, neither of them a link. `file`, and the first part of `run` when it holds `/` and is not absolute, SHALL name an ordinary file in the extension's folder. Anything else, such as a link, a pipe, a path with `..` or an absolute path in `file`, SHALL fail the command with file and line before it is opened. This holds for `build`, `allow` and `test-extension`.

#### Scenario: Script that lies elsewhere
- **WHEN** `file` is `../../../.config/x`, or names a link or a pipe
- **THEN** the build fails, does not wait, and shows nothing of the content

### Requirement: Versions of an interface
Each kind SHALL have its own interface with a whole number as its version. An extension whose `interface` this program does not serve SHALL fail the build before any extension runs. Within one version, an interface SHALL only gain fields that an extension may ignore or leave out.

#### Scenario: Extension for a newer interface
- **WHEN** `extension.toml` has `interface = 2` and this program serves only version 1 of its kind
- **THEN** the build fails with the category `version`, names the versions that this program serves, and starts nothing

#### Scenario: Field that a newer program added
- **WHEN** a newer Bloodbinder sends a field that an older extension does not know
- **THEN** the extension works as before when it ignores fields that it does not know, as the documentation tells its author

### Requirement: Access is asked for and granted
A program SHALL run only when its table in `bloodbinder.toml` has `run = true`. It SHALL get a variable of the environment only when `env` in `extension.toml` asks for its name and `env` in the table grants it. `PATH` SHALL NOT be a name in `env`. An extension that asks for more than was granted SHALL fail the build. These lines say what the site needs. They SHALL NOT count as the agreement of the person who builds it.

#### Scenario: Variable that was not granted
- **WHEN** an extension asks for `BOOKS_TOKEN` and the table does not grant it
- **THEN** the build fails, names the variable and the line to write, and starts nothing

#### Scenario: Variable that is not set
- **WHEN** `BOOKS_TOKEN` is asked for and granted, and it is not set or its value is not UTF-8
- **THEN** the build fails, names the variable, says which of the two it is, and starts nothing

#### Scenario: Whole PATH
- **WHEN** an extension asks for `PATH` in `env`
- **THEN** the build fails with the category `settings` and says that every program gets a `PATH` without the folders of the site

### Requirement: No program starts before the person has agreed
A build SHALL start a program of an extension only when the person has agreed to it, outside the site: with `bloodbinder allow NAME`, or with `--allow-run NAME` for one build. Nothing in the project folder SHALL be able to give or replace an agreement. The project folder is the outermost folder from the source folder upwards that holds `.git`, where the home folder itself does not count; without one it is the source folder.

#### Scenario: Downloaded site
- **WHEN** a person builds a folder that they downloaded, whose settings have `[extensions.books]` with `run = true`
- **THEN** no program has started and no file in the output folder has changed. The message names the extension and its folder, says that the program could do whatever the account can do, and names the command `bloodbinder allow books`. The exit code is 1

#### Scenario: Record that came with the site
- **WHEN** the project folder holds files that look like records of an agreement, or the folder for records lies in the project folder, is named by a relative path, or cannot be kept for the account alone
- **THEN** they are not used, and the message says why

#### Scenario: Part of a download that looks like a project
- **WHEN** a download holds `.git` and also `docs/.git`, and the site is `docs`
- **THEN** the project folder is the whole download

### Requirement: Folders of Bloodbinder belong to the account
The folder for records and the folder for copies SHALL belong to the account, and nobody else SHALL have a right to them. When it is not so or cannot be seen, no program SHALL start, and the message SHALL name the folder.

#### Scenario: Folder of another account
- **WHEN** the folder for records belongs to another account, whatever its rights are
- **THEN** no record in it is used, and no program starts

#### Scenario: Administrator
- **WHEN** the command runs as the administrator
- **THEN** no agreement is kept or used, and each build needs `--allow-run`. What every program does as the administrator changes the whole computer, so each start is named on the command line

#### Scenario: Other commands
- **WHEN** the user runs `bloodbinder explain`
- **THEN** no program of an extension starts, whether there is an agreement or not

### Requirement: Nobody else can exchange the copy or a record
Each folder above the two folders SHALL belong to the account or to the administrator. One that every account or a group can write to SHALL be refused, unless only the owner of a file can remove it there, as in `/tmp`. The owner and the rights of each folder SHALL show this, also to the administrator. Otherwise no program SHALL start and nothing SHALL be made there, and the message SHALL name the folder and the variable that leads elsewhere.

#### Scenario: Folder above that belongs to another account
- **WHEN** `XDG_CACHE_HOME` or `XDG_STATE_HOME` leads through a folder of another account, also one in which only the owner of a file can remove it, as in `/tmp`
- **THEN** no program starts, also with `--allow-run`, because the owner of that folder could exchange what is in it. The message names the folder and the variable

#### Scenario: Link of another account
- **WHEN** the way to one of the two folders leads through a link of another account, or through a link in a folder of another account, also to a folder that belongs to the person
- **THEN** no program starts, and the message names the link or the folder

#### Scenario: Folder above that a group can write to
- **WHEN** a group can write to the home folder or to `~/.cache`
- **THEN** no program starts, and the message names the folder and `chmod g-w`

#### Scenario: Administrator with the home folder of somebody else
- **WHEN** the administrator runs a build with `--allow-run` and `HOME` is the home folder of another account, as some systems leave it after `sudo`
- **THEN** no program starts, and the message names the folder and says to set `HOME` to the administrator's own home folder or `XDG_CACHE_HOME` to a folder of their own

### Requirement: What an agreement is bound to
An agreement SHALL hold for one source folder, by its real path, for the exact content of the extension's folder, for its table and for `base_url` and `language` as `bloodbinder.toml` has them, and for the program: the path at which it was found and its real path, or its path in the extension. A new agreement SHALL replace the earlier one for the same extension and folder.

#### Scenario: Changed program
- **WHEN** a person agreed to an extension, and then one byte in a file of its folder, the name of a file or an empty folder, whether a file can be executed, or a value in its table changed
- **THEN** the build starts nothing and says that the extension has changed since the agreement

#### Scenario: Changed address of the site
- **WHEN** a person agreed to an extension, and an update changes only `base_url` in `bloodbinder.toml`
- **THEN** the build starts nothing and names `base_url`, because the program receives it and may send something there

#### Scenario: Same site at another place
- **WHEN** a person agreed to an extension, and the site is copied to another folder and built there
- **THEN** the build starts nothing and asks for an agreement

#### Scenario: Older version comes back
- **WHEN** a person agreed to one content of an extension, then to a newer one, and the folder is set back to the first
- **THEN** the build starts nothing and asks for an agreement

### Requirement: Agreement for one build
`--allow-run NAME` SHALL allow the program of that extension for one run of `build` or `test-extension` and keep nothing. `--allow-run NAME=FINGERPRINT` SHALL do so only when the fingerprint is that of the extension now. A fingerprint SHALL cover what an agreement is bound to except the two places. Each such run SHALL print the command line and the names of the variables that the program gets.

#### Scenario: One build without a record
- **WHEN** a build runs with `--allow-run books`
- **THEN** the program of `books` runs as it is now, no agreement is kept, and no other program runs

#### Scenario: Automatic job after a change
- **WHEN** a job runs with `--allow-run books=` and a fingerprint, and a change to the repository edited `books.py` or granted one more variable
- **THEN** the build starts nothing, names what does not fit, and the exit code is 1

#### Scenario: Option for something that does not run
- **WHEN** `--allow-run` names something that is no extension of this site with a program
- **THEN** the command starts nothing and the exit code is 2

### Requirement: The agreement shows what would run
`bloodbinder allow NAME [--source FOLDER]` SHALL show every file of the extension with its size, every key of its table, `base_url` and `language`, the variables by name, and the whole command line with both paths of the program. What it shows and what it records SHALL be the same private copy. After a change it SHALL show every file that is new, changed or gone, without a limit.

#### Scenario: Agreement
- **WHEN** the user runs `bloodbinder allow books` and types `yes`
- **THEN** the next build of this folder runs the program without a question

#### Scenario: Update
- **WHEN** the user agreed before, and then `books.py` changed and `helper.py` was added
- **THEN** the command shows `changed: books.py` and `new: helper.py`

#### Scenario: One change among many
- **WHEN** an update changed 900 files and removed one
- **THEN** each of the 901 is named

#### Scenario: Update of the settings
- **WHEN** the user agreed before, and then `README.md` of the extension changed, and its table got `raw_html = true`, another `folder` and another value in `settings`
- **THEN** the command shows each of these with the old and the new value, and also a changed variable, mode or place of the program

#### Scenario: File changed while the person reads
- **WHEN** a file of the extension changes between the display and `yes`
- **THEN** the agreement is for the content that was shown, and the next build asks again

#### Scenario: Hidden parts
- **WHEN** the folder holds a file whose name begins with a dot, or a name, a value of the table or a command line with characters outside ASCII
- **THEN** the number of all files and the names that begin with a dot are shown, those characters are shown as codes, and nothing is left out of the command line or the table. A name that is not UTF-8 is an error of the site, which every command that reads the extension reports before it shows or starts anything

#### Scenario: Agreement taken back
- **WHEN** the user runs `bloodbinder allow books --remove`
- **THEN** the next build starts nothing and asks for an agreement

### Requirement: The warning stands last
Directly before the question, `bloodbinder allow` SHALL show the command line and say that the program can do whatever the user's account can do, and that the agreement covers the listed files and settings but not the program found, what that looks up by its name, what it downloads or files of the site. Each part of `run` after the first that names no file of the extension SHALL be marked there. All parts of `run` together SHALL have at most 1,000 characters.

#### Scenario: Long settings
- **WHEN** the table of an extension has 500 lines of settings
- **THEN** the command line and these sentences are the last lines before the question

### Requirement: The answer is given to the question
`bloodbinder allow` SHALL keep the agreement only after the person typed `yes` as the answer to the question, and then print the fingerprint. Its input and its output SHALL both be terminals. What was typed or pasted before the question appeared SHALL NOT count. What comes right after the question SHALL be dropped too, until nothing has come for a tenth of a second.

#### Scenario: No terminal
- **WHEN** the input or the output of the command is no terminal
- **THEN** nothing is kept, and the message names `--allow-run`

#### Scenario: Two lines that were pasted together
- **WHEN** a person pastes `bloodbinder allow books` and `yes` as two lines
- **THEN** the second line is dropped, and the command waits for an answer

#### Scenario: Long paste
- **WHEN** a paste with many lines `yes` is in the terminal before the command starts, more than the terminal hands over at once
- **THEN** all of it is dropped, and the command waits for an answer

#### Scenario: Paste that pauses
- **WHEN** a paste stops for longer than a tenth of a second after the question appeared, and then goes on
- **THEN** what comes after the pause is read as the answer

#### Scenario: Input that does not stop
- **WHEN** the input goes on for about ten seconds after the question without such a pause
- **THEN** the command ends, and nothing is kept

### Requirement: The files that were agreed to are those that run
A program SHALL run in a private copy of the extension's folder, and the content that is compared with the agreement SHALL be that of the copy. `extension.toml` SHALL be read again from the copy, and `run`, `env` and `interface` SHALL be taken from there. The copy SHALL be outside the project folder and SHALL be removed after the build, also when the program took away rights to folders in it.

#### Scenario: Change during a build
- **WHEN** `run` in the site's `extension.toml` changes after the build has read it and before the copy is made
- **THEN** the command line of the copy counts, and without an agreement to it nothing starts

#### Scenario: Code beside the extension
- **WHEN** the site holds `node_modules/left/index.js` or `json.py` outside the extension's folder, and a program looks for such a module in its own folder, in the folders above and in the folder it was started in
- **THEN** it does not find them

#### Scenario: Program that writes beside itself
- **WHEN** a program writes a file into the folder it was started in
- **THEN** the extension's folder is as before, and the next build needs no new agreement

### Requirement: Every part of the folder counts
The agreement SHALL cover every entry of the extension's folder, also one whose name begins with a dot. A link, a pipe or a device in it, more than 1,000 files and folders together or more than 50 MB SHALL fail the build. The input of the hash SHALL have one fixed form that holds the length of every name and content.

#### Scenario: Link in the folder
- **WHEN** the extension's folder holds a link to a file outside it
- **THEN** the build fails, names the link and starts nothing

#### Scenario: Contents that look alike when put together
- **WHEN** one folder has the file `a` with the text `bc`, and another has the file `ab` with the text `c`
- **THEN** their fingerprints differ

### Requirement: The program is not taken from the site by chance
A program that `run` names without a path SHALL be looked for only in absolute folders of `PATH` whose real path is outside the project folder. The real path of any program that is not in the extension's own copy SHALL be outside the project folder too. The program SHALL get a `PATH` without the folders that are left out here. It SHALL be started by the path at which it was found.

#### Scenario: Program of the site with the name of a tool
- **WHEN** `PATH` has `.` or a folder in the project folder, and a file `python3` is there
- **THEN** that file is not used, and a program that looks for `python3` itself does not find it there either

#### Scenario: Link into the site
- **WHEN** `run` names a program by an absolute path in the project folder, or `PATH` leads to a link whose target is there
- **THEN** the build fails, names the real path and starts nothing

### Requirement: Code of the site is not named in the command
A part of `run` that is an absolute path whose real path lies in the project folder SHALL fail the build. So SHALL a part without `/` when a program of this name is anywhere in `PATH` and its real path lies there. The project folder SHALL also be known by a second name that the system gives it. The documentation SHALL say that a path hidden inside a longer part or in the settings is not noticed, and that what another program looks up by its name is not covered.

#### Scenario: Script of the repository
- **WHEN** `run` is `["python3", "/work/site/tool.py"]` and `/work/site` is the project folder
- **THEN** the build fails with file and line, and says that the file belongs in the extension's folder

#### Scenario: Tool that is a link into the site
- **WHEN** `run` is `["env", "tool"]`, and a `tool` in `PATH` is a link to a program in the project folder, as after `npm link`
- **THEN** the build fails, names the link and the real path, and starts nothing

#### Scenario: Second name of the project folder
- **WHEN** the system shows the project folder at a second place, and `run` or `PATH` names that place
- **THEN** it counts as the project folder

### Requirement: What a program gets
A program SHALL get `PATH` and the granted variables as its environment, the folder of the private copy as its working folder, one message at its input, and no file that Bloodbinder opened. It SHALL run in a session of its own, without the terminal. The documentation SHALL say that this is no fence: the program can read, change and send whatever the user's account can.

#### Scenario: Secret in the environment
- **WHEN** a build runs with `DEPLOY_KEY` set and an extension that did not ask for it
- **THEN** the environment of the program has only `PATH`

#### Scenario: Question at the terminal
- **WHEN** a program opens `/dev/tty` to ask for a password
- **THEN** it cannot open it. The documentation says that a program which looks for the device of the terminal by its own name can still write there

### Requirement: Secrets are kept out of pages and messages
When an answer of a program holds the value of a variable that was granted to it, the build SHALL fail and name the variable but not its value. Each line of a value counts as well. White space at the ends counts for nothing, and what is under 8 characters is not looked for. The check SHALL look at every text of an answer after it was decoded, and at every number as it was written, also in names and in `params`. This finds mistakes and no intent, and the documentation SHALL say so.

#### Scenario: Token in a page
- **WHEN** the body of a page from an extension holds the value of `BOOKS_TOKEN`
- **THEN** the build fails with the category `secret`, names the page and the variable, and no file has changed

#### Scenario: Token with characters that JSON may write differently
- **WHEN** the value has `/` or a letter outside ASCII, and the program writes it as `\/` or `\u00e9`
- **THEN** the build fails in the same way

#### Scenario: Line of a key, or a number
- **WHEN** a page holds one line of a granted key with several lines, or `params` holds the granted value `1234567890` as a number
- **THEN** the build fails in the same way

#### Scenario: Value that is too short
- **WHEN** a granted variable has a value of 1 to 7 characters
- **THEN** a warning names the variable and says that its value is not looked for

#### Scenario: Value with a line break at its end
- **WHEN** the value ends with a space, a tab or `\r`, as after reading it from a file, and the program removes that before it writes the value into a page or a message
- **THEN** the build fails, or the message shows the name of the variable, as for the value itself

### Requirement: Secrets are replaced before a message is cut
In every message, the value of a granted variable, and each line of at least 8 characters of it, SHALL be replaced by the name of the variable, also without the white space at the ends. This SHALL happen before the text is split, cut or shown as codes. All places SHALL be looked for in the original text, and where values overlap, everything they cover SHALL be replaced. A text that was cut while it was read SHALL NOT show a part of such a value at the cut.

#### Scenario: Token in the error output
- **WHEN** a program writes its token to its error output and fails
- **THEN** the message shows `[BOOKS_TOKEN]` in its place

#### Scenario: Value inside another
- **WHEN** `A` is `abcdefgh`, `B` is `abcdefghSECRET99`, and a program writes the second to its error output and fails
- **THEN** no part of `SECRET99` is shown

#### Scenario: Token at a cut
- **WHEN** the token begins before the 500th character of a line and ends after it, or stands where the kept end of a long error output begins
- **THEN** no part of it is shown

#### Scenario: Token in the name of a folder
- **WHEN** a program makes a folder in its private copy whose name holds its token, and the copy cannot be removed
- **THEN** the message shows `[BOOKS_TOKEN]` in its place

### Requirement: Failures have a category
A failure of an extension SHALL stop the build without a change to the output folder. Its message SHALL name the extension and one category: `settings`, `version`, `not-allowed`, `start`, `failed`, `ended`, `timeout`, `limit`, `answer`, `secret` or `files`. The documentation SHALL list what each means and what to do.

#### Scenario: Program that crashes
- **WHEN** a program ends with code 3 before it said that it is done
- **THEN** the message is an error of the extension with the category `ended` and the code 3, followed by the last lines of its error output

### Requirement: Text of an extension cannot pass for ours
Every text that comes from an extension SHALL be shown in one line that names the extension before it, with the rules for characters that change the terminal, and cut after 500 characters. Of the error output, at most the last 20 lines SHALL be shown, and only after a failure. Bloodbinder SHALL NOT pass on anything else that an extension prints.

#### Scenario: False message
- **WHEN** a program reports the text `ok`, a line break and `error: visit example.org`
- **THEN** the terminal shows one line that begins with the message about this extension, with `\n` in place of the line break

### Requirement: A site without extensions pays nothing
A build of a site whose settings name no extension SHALL NOT read `extensions/` for more than the list of its files, start a program, prepare the script language or look for agreements.

#### Scenario: Site of version 0.1.0
- **WHEN** a site that names no extension is built with this version and with the one before
- **THEN** both outputs have the same bytes where the built-in look did not change, and the measured time is in `docs/measurements.md`

### Requirement: Tests for authors
`bloodbinder test-extension NAME` SHALL run the shared tests of the extension's kind with the released program, name each one that fails, and write no site. A program SHALL need the same agreement as for a build. An extension that is used twice with the same input SHALL give the same answer to pass. Every example extension of this project SHALL pass these tests in its checks.

#### Scenario: Answer that changes
- **WHEN** a content source puts the present time of its own clock into a page
- **THEN** the command names the page and the field that differ between two runs, and the exit code is 1

### Requirement: Changes to an interface are compared with the last release
The messages of each interface SHALL be described by schemas and by example conversations in the repository. A check SHALL compare the schemas with those of the last release and fail when a field of the request was removed, renamed or changed its type, or when an answer that was valid no longer is, unless the interface has a new version. It SHALL also fail when it cannot read the schemas of the last release.

#### Scenario: Field removed
- **WHEN** a change removes the field `language` from the request and keeps version 1
- **THEN** the check fails and names the field

#### Scenario: Optional field added
- **WHEN** a change adds an optional field to a page in an answer
- **THEN** the check passes

#### Scenario: Schema and program disagree
- **WHEN** an example conversation is valid for the schema and refused by the program, or the other way round
- **THEN** a test fails and names the example
