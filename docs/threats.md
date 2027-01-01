# Threats

What can go wrong in Bloodbinder, what prevents it, and which test shows that. A change that adds a new way in or out updates this page. How to
report a fault privately is in [SECURITY.md](../SECURITY.md).

The page describes the state of 1 January 2027. It is that of version 0.1.2, except for [extensions](#extensions-phase-2), which are in no release yet.

| State | Meaning |
|---|---|
| **Covered** | The named test or check passes and would fail without the protection. It covers the cases in it, not every case |
| **Open** | No test shows the protection, even if the code looks right, or there is no protection |
| **Accepted** | We know it and leave it so, for the reason given |

Tests are named by their file and their text. `./dev blood test -k "TEXT"` runs one. Checks are parts of [`tools/check.sh`](../tools/check.sh), and
[`tools/test-tools.sh`](../tools/test-tools.sh) shows that they can fail. Each pull request has to pass both.

## What is trusted

- **The person who builds a site**, who starts the program with their own account and can choose any output folder with `--out`.
- **The author of a site**, for what its pages show and do in a browser. **That author's templates** belong to this. A template can write any script into a page. What pages put into a template is not trusted.
- **What builds the program:** the pinned Blood compiler with its packages, Debian's packages, Podman, and GitHub with its runners.

Who builds a site need not be its author: a site that somebody downloaded is a stranger's. So nothing that comes with a site, neither its settings nor its links nor the lists in
`.bloodbinder`, is trusted to choose a place outside its source folder.

Not trusted either are the text and the front matter of a page, because an author may publish what others wrote. Grammars and themes from others are not
trusted either: they are data and must not be able to run something, but they can make a page ugly.

Nobody else has a way in: the program opens no network connection and is no server.

## Front matter and settings

| What happens, and who could cause it | What prevents it | Test or check | State |
|---|---|---|---|
| A page's YAML repeats itself until the memory is full | Limits for depth, number of values and repetition | `src/content/front_matter_tests.blood`: "YAML that repeats itself does not fill the memory" | Covered |
| Values nested very deep in YAML or TOML exhaust the stack | YAML and TOML are refused beyond 64 levels, TOML by Blood's package | `src/content/front_matter_tests.blood`: "values nested very deep are an error with the line", with 100,000 levels | Covered |
| Front matter, settings or attributes in page text with very many names take very long | Names that are there twice are found by sorting or in a set, not by a search through all earlier ones | `src/content/front_matter_tests.blood`: "front matter in YAML with very many keys", "front matter in TOML with very many keys", "settings with very many keys in a long text"; `src/template/language_tests.blood`: "maps are the same when they have the same entries in any order, also very many"; `src/markdown/safety_tests.blood`: "very many attributes", "very many lines of attributes" | Covered |
| A template looks up a name in a very large map for each turn of a loop. The time grows with both sizes | A limit for the steps of a template covers copied values and not each lookup | None | Accepted: templates are trusted, and only the size of the map comes from page text |
| A mistake is taken for something else, and a page is published wrongly | Errors with file and line; warnings for unknown keys; an unknown setting is an error. A misspelt `draft` is only a warning, and the page is published | `src/content/front_matter_tests.blood`: "front matter that cannot be read names its line", "a value of the wrong kind names its line and what is expected", "an unknown key is a warning with its line, and a parameter"; `src/content/settings_tests.blood`: "a misspelt key is an error with its line and the nearest known key", "settings that cannot be read or used" | Covered |
| A draft is published | Drafts are left out and counted, also below a section that is a draft | `src/content_tests.blood`: "drafts are left out and counted" | Covered |
| A draft is published because its front matter is taken for text: it stands behind an empty line, is in JSON, or has other lines around it than `---` or `+++` | White space before it is skipped. Other forms are an error when a line that makes a draft, such as `draft: true`, stands in what the page begins with. Behind other text it is an error too, between two lines such as `---`. A form that nobody thought of is still text, and so are an example of code, a second front matter on a page that has one, a line with other words beside `draft: yes`, and a line `draft: true` that stands alone in the text. `draft` below `params` is only a warning, and the page is published | `src/content/front_matter_tests.blood`: "white space before front matter is skipped, and lines stay those of the file", "front matter in JSON is an error", "no form of front matter publishes a draft in silence", "a draft behind other text is not published in silence", "a draft below `params` in YAML is a warning"; `src/build_tests.blood`: "a draft behind an empty line, or in a form that is not read, is not published" | Covered |
| `slug` or `url` leads out of the site, for example with `..` | Such addresses are refused | `src/content_tests.blood`: "slug and url" | Covered |
| A control character from front matter, the settings or a file name makes a page one that HTML does not allow, or a tool takes the page for a binary file | U+FFFD takes its place in the finished page, wherever it came from. Characters that Unicode calls noncharacters, such as U+FFFE, stay | `src/build_tests.blood`: "control characters that HTML does not allow never reach a page" | Covered |
| Two files get one address, and one page hides the other | An error that names both | `src/content_tests.blood`: "two sources with one address" | Covered |
| The base address in the settings is none | It is refused | `src/content_tests.blood`: "base address"; `src/content/settings_tests.blood`: "base addresses" | Covered |

## Markdown, raw HTML, links and addresses

| What happens, and who could cause it | What prevents it | Test or check | State |
|---|---|---|---|
| The text of a page runs a script in the reader's browser through HTML | Raw HTML is off unless the settings allow it | `src/markdown/render_tests.blood`: "raw HTML", "a script that starts or ends inside a link or emphasis"; `src/markdown/links_tests.blood`: "raw HTML follows the setting of the site"; `src/markdown/safety_tests.blood`: "random pages stay safe, keep their words and always end" | Covered |
| The same through an address such as `javascript:`, also written in unusual ways | Only known kinds of addresses are written | `src/markdown/safety_tests.blood`: "addresses that a browser would run" | Covered |
| The same through attributes such as `onclick` or `style` | Only known attributes are written, and those whose names begin with `aria-` | `src/markdown/safety_tests.blood`: "attributes that could run a script or change the page" | Covered |
| Page text sets a `data-` attribute that a browser library runs as code. [htmx](https://htmx.org/docs/) is one such library: it reads its attributes also with `data-` before them | Without `raw_html = true` it is not written to the page, and a warning names it. A template for code that writes `code.attributes` itself is trusted | `src/markdown/safety_tests.blood`: "attributes that could run a script or change the page" | Covered |
| With `raw_html = true`, a page's author runs scripts | Nothing: the setting says that all authors of the site are trusted | `src/markdown/render_tests.blood`: "raw HTML" shows that it is off without the setting | Accepted: somebody who needs HTML in pages asks for it with one setting |
| Text disappears without notice, for example after an unfinished `<script>` | What is left out is named with its line; code keeps its text | `src/markdown/safety_tests.blood`: "words are never lost", "code keeps its text"; `src/markdown/render_tests.blood`: "what is left out is named", "raw HTML" for the unfinished `<script>`; check `random` for code in all shipped languages | Covered |
| A link leads to a file outside the site or to nothing | An error with file, line and target | `src/markdown/links_tests.blood`: "broken links name the file, the line and the target" | Covered |
| Two elements of a page have one identifier, so a link or a screen reader comes to the wrong one | What is made from headings gives way to what an author wrote, also in raw HTML; an identifier that an author uses twice gives a warning. Identifiers that a site's own templates write are not known | `src/markdown/render_tests.blood`: "no identifier is there twice" | Covered |
| A page links to a harmful site, or loads a picture from one that counts readers | Nothing | None | Accepted: whether an address on the web is good cannot be decided here |
| A very large or very deep page takes all time or memory | Blood's parser keeps deep nesting off the stack. There is no limit for the size of a page or for the time | `src/markdown/render_tests.blood`: "code with a bar in a cell takes no more time than other code"; `src/markdown/links_tests.blood`: "very many links to headings, also to missing ones"; `src/content/front_matter_tests.blood`: "a line that holds the word draft very often"; `packages/highlight/src/engine_tests.blood`: "a long text without the end that a rule looks for". Each is one case. By hand, 40,000 levels of quotes, 160,000 open brackets and 17 other patterns with 10,000 to 160,000 repetitions each took less than a second | Open |

## Templates

| What happens, and who could cause it | What prevents it | Test or check | State |
|---|---|---|---|
| A title or another value of a page runs a script | Values are escaped for the place where they stand, or refused there | `src/template/escaping_tests.blood`: "hostile values as text", "value in a script", "places that refuse a value", "the filter json in scripts, styles and attributes for events", "the filter json inside quotation marks and regular expressions is refused", "the place is known across conditions, includes and blocks" | Covered |
| The same through an address in a value | The kind of address is checked where an attribute holds one | `src/template/escaping_tests.blood`: "address with a script", "addresses that run something, written in unusual ways", "an address in a style", "an address of several values" | Covered |
| A value stands in an attribute that a browser library runs as code, such as `x-on:click` | Nothing: such attributes are not known to the program | None | Accepted: the names belong to libraries that a template chooses, and templates are trusted |
| The filter `raw` lets a script of a page through | Nothing: this is what it is for | `src/template/escaping_tests.blood`: "raw writes anything anywhere, and what it writes is followed" | Accepted: templates are trusted |
| A template never ends or takes all memory, by mistake | Limits for steps, nesting, memory and the size of a page | `src/template/language_tests.blood`: "loop of includes", "loop of base templates", "loops inside loops stop at the limit of steps", "very deep and very large templates end with an error", "the deepest templates that are allowed do not run out of stack", "large values count as memory and as steps", "a page that is too large" | Covered for each page |
| Many pages that each stay just below the limits | Nothing: the limits hold for one page, not for a site | None | Accepted: templates are trusted |
| A template reads a file of the computer | The language has no function for it; `include`, `extends` and `template` in front matter find only templates by name | `src/own_templates_tests.blood`: "a template cannot name a file outside the folder for templates" | Covered |

## Grammars and themes from others

| What happens, and who could cause it | What prevents it | Test or check | State |
|---|---|---|---|
| A grammar never ends | A limit of steps for each block, also for grammars that use each other; then the block is plain text with a warning | `packages/highlight/src/engine_tests.blood`: "a rule that never moves forward ends, keeps the text and gives a warning", "a block has a limit of steps", "grammars that use each other for ever are plain text"; `src/markdown/colours_tests.blood`: "a grammar that never moves forward ends, keeps the text and gives a warning" | Covered |
| One expression takes very long on certain text | Blood's `regex` limits the work of each search, and the engine notices it | `packages/highlight/src/engine_tests.blood`: "an expression that uses up its budget is not taken for one that does not fit"; `src/markdown/colours_tests.blood`: "an expression that uses up its limit gives plain text and a warning" | Covered |
| Many searches that each stay just below their limit make a build slow | Only the limit of steps. There is none in seconds | None | Accepted: a limit in seconds would give other pages on another computer. The author can remove the grammar |
| A grammar takes all memory while it is loaded | States are resolved once; nesting of XML is limited to 64. Neither the size of the file nor the number of rules has a limit | `packages/highlight/src/library_tests.blood`: "states that include each other many times over load at once" and "elements nested very deep are a fault with the line" cover two ways | Open |
| A faulty grammar gives wrong pages without notice | An error with file, line and reason | `packages/highlight/src/library_tests.blood`: "a faulty grammar names the file, the line and the reason", "a file that is no grammar is a fault"; `src/markdown/colours_tests.blood`: "a faulty grammar is an error with file, line and reason" | Covered |
| A grammar or the code in a block writes HTML into the page | The text of code is escaped; the names of classes come from our list, not from the grammar | `packages/highlight/src/html_tests.blood`: "the text cannot become a tag, and carriage returns survive"; check `random` | Covered |
| A grammar changes or loses the text of code | The text of the tokens has to be the source, or the block is plain | `packages/highlight/src/engine_tests.blood`: "a text that a group leaves out makes the block plain"; check `random` | Covered |
| A theme writes other CSS than colours, or colours that nobody can read | Only known classes and colours such as `#1f2328` are taken, and the contrast is checked | `packages/highlight/src/theme_tests.blood`: "every other fault names its line and what was expected", "a pale colour is refused with class, scheme and contrast" | Covered |

## Files and links in the source folder

| What happens, and who could cause it | What prevents it | Test or check | State |
|---|---|---|---|
| A link in the folder publishes a file from outside, such as a private key. Whoever adds files to the site could place it | A link that leads out of the source folder is an error, for every kind of file | `src/content_tests.blood`: "a link to the outside is an error, wherever it stands", "on a real disk: links, names that are not UTF-8, and a folder that cannot be opened" | Covered |
| The theme file in the settings lies outside | It is refused | `src/content_tests.blood`: "templates, grammars, extensions and the theme file are used and not copied", with files that exist outside | Covered |
| A link inside the folder leads to a file that is not published, such as `notes.txt` to `.env` or `g` to `.git`, and is published under the name of the link | The target is judged by its names too, and such a link is an error | `src/content_tests.blood`: "a link does not publish what is left out because of its name", "links to what is published, and links among templates, stay possible", "links from the settings and templates to what is never read are errors that ask for a copy" | Covered |
| A link leads to the Markdown file of a draft, or to a file beside it, and has a name that is no Markdown file, such as `notes.txt`. The text of the draft is published | Nothing: a draft is left out because of its front matter, and the target is judged by its names only | None | Open |
| Two names lead to one file without a link in the file system (a hard link), and one of them is hidden | Nothing: both names are equal, and no name says which file was meant to be hidden. Git does not store such names | None | Accepted: the file is an ordinary file of the site under its visible name |
| A file becomes a link between the check and the reading | Nothing for pages, templates and grammars. Whoever can do it can write to the source folder while a build runs | None | Open |
| Links in a circle, or folders without end | Circles are errors, and so are more than 100 folders in each other | `src/content_tests.blood`: "links that lead nowhere, in a circle or into the output", "folders that are too deep are an error and not a crash" | Covered |
| Links that double: in each of 30 folders two links lead to the next one, and there are a thousand million ways through them | An error after 250,000 files and folders behind links | `src/content_tests.blood`: "links that lead to the same folders again and again end with an error"; check `command` with 30 such folders on a real disk | Covered |
| A pipe or a device in the folder makes the program wait for ever | It is refused as neither file nor folder | `src/content_tests.blood`: "on a real disk: a pipe is refused and not waited for" | Covered for pipes |
| Output is read as content | The present output folder is never content | `src/content_tests.blood`: "the output folder is never content", "links and the output folder" | Covered |
| The settings name another output folder than before, and the old one, with pages removed since, is published as content | The lists of own files name the folders that earlier builds wrote to. They are never content, and a warning names other files in them | `src/content_tests.blood`: "a folder that an earlier build wrote to is never content", "a folder that an earlier build wrote to stays out when a folder above it becomes a link", "other files in a folder that an earlier build wrote to are named, with the way to use it for content", "a list of written files that cannot be used is an error" | Covered |
| The same with an old output folder that is behind a link now, and in which another tool changed every file | Nothing: such a folder is known by a file that is still as a build wrote it | None | Open |
| The same with an old output folder that was renamed, or that came to this computer without `.bloodbinder/` | Nothing: such a folder is not known. The documentation says to remove it | None | Open |
| A file that was not meant for readers is published | Files and folders whose names begin with a dot are left out, except `.well-known` and `.nojekyll` directly in the source folder, and so are templates, grammars and extensions | `src/content_tests.blood`: "other files are copied to the same path, and names with a dot are ignored", "of the names with a dot, .well-known and .nojekyll in the source folder itself are published", "links from and to the published names with a dot", "templates, grammars, extensions and the theme file are used and not copied" | Covered for these |
| A Markdown file in `.well-known` is published as it is, also with `draft: true` | Nothing: what is in this folder is public by its standard, and no page is made of it | The same test shows that it is copied | Accepted: the documentation says so |
| Any other file in the source folder is published, also an HTML or SVG file with scripts | Nothing | The same test shows that they are copied | Accepted: everything in the source folder is published, as the documentation says |

## Pictures

The program reads the size of each picture file of a site from the file's head. It decodes no pixel. Readers' browsers decode the pictures; that is not covered here.

| What happens, and who could cause it | What prevents it | Test or check | State |
|---|---|---|---|
| A picture file states lengths, places or numbers that make the program crash or read elsewhere | Each place is compared with the length of the file before it is read; numbers have 64 bits and come from at most 4 bytes | `src/picture_tests.blood`: "files that are clearly broken say why", "hostile files end soon, and Exif data that lead elsewhere turn nothing", "random damage never ends the program, and a size is one that HTML can hold" | Covered |
| A picture file makes the program read for ever or fill the memory | At most 256 KB of each file are read, and no length in a file is the size of memory. The number of files has no limit | `src/picture_tests.blood`: "hostile files end soon, and Exif data that lead elsewhere turn nothing", "SVG with a size of its own" | Covered |
| An SVG file reads other files or repeats itself through entities | Only the attributes of the first element are read. No entity is replaced and no address is followed | `src/picture_tests.blood`: "SVG with a size of its own" | Covered |
| A picture file writes something else than a number into the page | Only numbers from 1 to 2147483647 are written | `src/picture_tests.blood`: "random damage never ends the program, and a size is one that HTML can hold" | Covered |
| A sound picture is called broken, and a strict build fails | Only files that no browser could show are called so | `src/picture_tests.blood`: "files that a browser may still show are not called broken", "a GIF file whose first picture is larger than the file says has no known size" | Covered for these |
| A file states a false size, and the page has a hole or a picture with another shape until it arrives | Nothing: the pixels are not read | None | Accepted: only the look of the page suffers |

## Writing and removing files in the output folder

`build` writes into the output folder and into `.bloodbinder` in the source folder, nowhere else. The disk faults, and the disks other than an ordinary one on Linux, are
simulated in these tests.

| What happens, and who could cause it | What prevents it | Test or check | State |
|---|---|---|---|
| A build overwrites or removes a file that it did not write | A list of own files with their SHA-256; a foreign file stays or stops the build | `src/output_tests.blood`: "foreign files stay as they are and are named", "a foreign file at the place of a page stops the build before it changes anything", "our file that somebody changed is theirs", "a repository in the output folder is left alone without a warning"; `src/build_tests.blood`: "an error on one page changes nothing in the output" | Covered |
| The source folder itself is in a repository `.git`, and the build writes `.bloodbinder` there | No page and no copied file is written there, and the user names the folder. The notes stay in a folder of their own | None | Accepted |
| The lists are committed with the source folder. They can hold the path of the output folder, often with the name of an account, and in a copy they make a build take the files of the original's site for its own | The build writes a `.gitignore` with `*` into `.bloodbinder`. Lists that were committed before stay in the repository | `src/output_tests.blood`: "the folder with the lists tells Git to leave it out"; check `command` with real Git | Covered for Git, unless a `.gitignore` there says something else |
| The file `.gitignore` in `.bloodbinder` replaces one of the user, or is written through a link | It is written under another name and gets its own only when nothing has that name | `src/output_tests.blood`: "what has the name .gitignore in the folder with the lists stays as it is"; `src/output/steps_tests.blood`: "the file for Git on a disk without second names, and one that somebody makes in the last moment" | Covered. On a disk without second names, a file made between the last look and the move is replaced |
| The settings of a downloaded site, or a link in it, choose where the build writes, for example a folder from which another program of the person who builds starts something. Versions 0.1.0 and 0.1.1 had this fault | A folder that the site chooses is used only when its real path is below the source folder. With `--out`, a link of the site that leads outside is refused too | `src/build_tests.blood`: "a site chooses no output folder outside its source folder", "the folder public as a link that leads out of the site", "a forged list with an outside folder in the settings changes nothing there"; `src/content_tests.blood`: "the path of the output folder, relative and through links, on a real disk" | Covered |
| The same with a folder in the source folder from which a tool takes settings or programs, such as `.github` or `.vscode` | No name on the way to a folder that the site chooses begins with a dot | `src/build_tests.blood`: "a site chooses no output folder outside its source folder" | Covered for names with a dot. Other folders are files of the same site already |
| Between the look at the settings and the writing, a folder on the way becomes a link that leads elsewhere | The path is followed again before the first step, and another place than the accepted one is an error | `src/output_tests.blood`: "a link that came into the way to the accepted output folder stops the build". None for a moment after that, see the last row | Covered for the time before the first step |
| A damaged list makes the build remove other files | A list with a wrong form stops the build. So does one that names a path which is refused as an address, such as one in `.git` | `src/output_tests.blood`: "without a list nothing is ours, and a list that cannot be trusted stops the build", "a list that names a file in a repository stops the build, however the name is spelt" | Covered |
| A downloaded site brings a forged list with the right form. With `--out` to a folder that already holds other files, the build takes files there for its own, and replaces or removes them | Nothing: a list that an earlier build wrote looks the same. The stranger has to know the path of the folder as well as the path and the content of each file. Empty folders are removed too when the list names a path in them. For such a site, use a new, empty folder, or remove `.bloodbinder` from the site first | None | Open |
| The home folder, the root or the source is given as output folder | They are refused, the home folder when `HOME` is set | `src/output_tests.blood`: "folders that are refused as output"; `src/output/steps_tests.blood`: "an output folder that holds the source or home folder under another name" | Covered |
| A folder `.git`, or one in it, is given as output folder, and the site stands among the files of the repository | It is refused by its name, as written and with links followed | `src/output_tests.blood`: "a repository is refused as output folder"; `src/build_tests.blood`: "a repository cannot be the output folder, in an option or in the settings" | Covered |
| The same with a repository that has another name, such as a bare one `site.git`, or one behind a `.git` that is itself a link, when neither the path as written nor the real one has the name, as with `--out zz` started inside it | Nothing: a repository is known by its name only | None | Open |
| An address or a link leads the writing out of the output folder, or into a repository `.git` at any depth in it | Such addresses are refused, also in other spellings that a disk takes for `.git`, and links are not followed | `src/output_tests.blood`: "no files, and addresses that lead out of the output folder", "links in the output folder are never followed"; `src/build_tests.blood`: "no address leads into the repository in the output folder", "no page and no copied file gets an address in a repository deeper in the site"; `src/output_tests.blood`: "no address leads into a repository at any depth, however a disk spells its name", with the names only and not on such disks | Covered |
| A link outside is copied into the output | The path is resolved again before a file is copied | `src/output_tests.blood`: "files are copied, and only from the source folder" | Covered |
| A full disk, an ended program or a power failure leaves half a site | Files are written beside the pages first; the next build completes the work. Until then old and new pages can be mixed | `src/output/steps_tests.blood`: "a full disk", "after a power failure at any step, the next build works and keeps foreign files, part 1 of 3" and the two other parts (simulated) | Covered |
| Two builds write at once | The second one is refused | `src/output_tests.blood`: "two builds at the same time" | Covered |
| Two first builds of a site both make `.bloodbinder`, and something else can stand there by then | What is there is looked at once more, with the same checks as a folder from before | `src/output/steps_tests.blood`: "two first builds make the folder for the lists at the same time" | Covered |
| Somebody turns a folder into a link in the instant between check and step, or fills a file that only reserves a place | Partly nothing; decision 6 in the [design](../openspec/changes/archive/2027-01-01-folder-to-site/design.md) lists these cases under "What remains" | `src/output/steps_tests.blood`: "a file, a link or a folder that somebody puts in the place of a page while the build runs" covers others | Open |

## Messages in the terminal

| What happens, and who could cause it | What prevents it | Test or check | State |
|---|---|---|---|
| A name or a text of a page has control characters, or characters that change the direction of text. They change what the terminal shows, or one message looks like two | All output goes through `src/terminal.blood`, which shows them as codes. `tools/check-imports.pl` refuses the known other ways to the terminal in the program, also a file such as `/dev/stderr` that is opened by name | `src/main_tests.blood`: "no sign that could change the terminal is written to it"; `tools/test-tools.sh`: "imports notices" with `Stdio.eprintln` | Covered |
| A line of the output is a command to GitHub Actions, because the name of a file in a site begins with `::` or holds `##[`. It could switch off later messages or hide text in the log of a job | `src/terminal.blood` shows the first sign of both as a code | `src/terminal_tests.blood`: "no line is a command to a service that runs builds" | Covered for these two forms. Other services can have others |
| An error is lost, or names the wrong place | Messages are sorted and have file and line | `src/markdown/render_tests.blood`: "messages name the line, whatever stands before it"; `src/template/language_tests.blood`: "the error is in the file and line that has it"; `src/content_tests.blood`: "unknown key in front matter, and broken front matter" | Covered |

## The build container

| What happens, and who could cause it | What prevents it | Test or check | State |
|---|---|---|---|
| Another compiler than the reviewed one builds the program | Blood is pinned by version and SHA-256 | Check `pins` compares the versions in `workspace.blood`, the spikes and the Containerfile, not in `package.lock`. No test shows that a wrong checksum stops the build of the container | Open |
| The base image or a Debian package changes | The image is pinned by digest. The packages come from one dated snapshot, over HTTP, and `apt` checks Debian's signature | None | Open |
| The compiler, or a test that it runs, writes to files outside the project | Only the project folder and a cache volume are visible in the container | None | Open |
| It changes the project folder itself, with the folder `.git` when that lies in it, so that something runs later on the computer | Nothing: the container has to write there, and it has the network | None | Open |
| Code from one checkout changes the cache that another one uses later | Each checkout has a folder of its own in the volume, but every container sees the whole volume | None | Open |
| A build takes all memory or processors of the computer | Limits of 6 GB and 6 processors | None | Open |

## Dependencies and Chroma's files

| What happens, and who could cause it | What prevents it | Test or check | State |
|---|---|---|---|
| A Blood package is replaced | `package.lock` holds the commit and a BLAKE3 hash of each | None of ours: we rely on Blood to compare them | Open |
| A direct dependency with a new name comes in unnoticed | A list says which part of the program may use which package | Check `imports`; in `tools/test-tools.sh`: "package 'http' is not on the list", "package 'md' may not be used" | Covered |
| A package gets access to files or the network, comes from another source under a known name, or brings further packages | `caps: []` in `package.blood`, which the compiler enforces; `package.lock` shows sources and further packages | None: check `imports` reads neither | Open |
| Grammars of Chroma are changed, by mistake or on purpose | Each file is compared with Chroma's archive, whose SHA-256 is pinned in `tools/chroma.sh` and compared at the download | Check `chroma`; in `tools/test-tools.sh`: "expected the unchanged file" | Covered |
| A grammar without known origin or licence is shipped | A table with origin, licence and notices | Check `grammars`; in `tools/test-tools.sh`: "its origin and licence are unknown", "expected the notice" | Covered |
| A package of OpenSpec, which runs in the checks, is replaced or harmful | `package-lock.json` with hashes; scripts of packages are not run at installation. OpenSpec itself runs: on GitHub with a token that can only read, on a developer's computer with all rights of the user | None | Open |
| We keep an old version with a known fault | Dependabot proposes updates of actions, OpenSpec and the base image once a month; Blood has its own daily trial | None. Blood's packages and Debian's snapshot are in none of the lists of known faults that we read | Open |

## Workflows on GitHub

| What happens, and who could cause it | What prevents it | Test or check | State |
|---|---|---|---|
| A pull request from a stranger runs its own code in `check` | It runs on GitHub's computer with a token that can only read, and no secret is used. No cache is kept, so it leaves nothing for a later run | Check `workflow`; `tools/test-tools.sh` gives more rights in two ways | Covered for a mistake. A pull request that changes the check too is noticed only by who reads it |
| A pull request can be merged although a check failed or did not run: GitHub takes a skipped job for one that passed | The job `check` runs always, waits for all others and fails unless each of them passed | Check `workflow` compares the whole file with an expected text, and the lists in it with the parts and groups that there are; `tools/test-tools.sh` makes ten such mistakes | Covered for a mistake, as above |
| Somebody runs the checks on a stranger's branch on their own computer: `./dev` and `tools/` of that branch run there, outside the container | Nothing | None | Accepted: this is so for the scripts of any project. Read the branch first, or let GitHub run it |
| The build of the documentation changes the repository, or publishes something else in its place | The job that runs our code can only read. The one that can publish runs only GitHub's action. It starts for a published release that is no pre-release, and by hand on main | None: a property of the file `.github/workflows/pages.yml` | Open |
| An action that we use is replaced | It is pinned by its commit | None: nothing fails when somebody adds one without a commit | Open |
| Somebody changes main without the checks | GitHub asks for a pull request and a passed `check`, and refuses to rewrite or delete main | None: a setting of the repository, read on 31 December 2026 | Open |
| Text of a page of the documentation runs as a command: the check `docs` runs the commands of two pages | They run only in containers without a network, which can write only to folders made for the check. File names on a page cannot lead out of them, and links are refused | `tools/test-tools.sh`: "the documentation is not read through a link", and the case of the part `docs` whose quick start leaves a link in the finished site. None for the rest | Open |

## The daily trial of an unreviewed compiler

The workflow `blood-newest` downloads the newest Blood release and runs it before anybody has read it.

| What happens, and who could cause it | What prevents it | Test or check | State |
|---|---|---|---|
| The release changes something in the repository | It runs in a job that can only read. Another job writes the issue and runs nothing of the release | None: a property of the file `.github/workflows/blood-newest.yml` | Open |
| Text from the release runs as a command, or becomes a mention or link in the issue | Each field is checked, and the error stands in a block of code | `tools/test-tools.sh`: "a release's text stays in a code block", "a release's text is not run", "a version that is none is refused", "a step that is none is refused", "a status that is none is refused", "a name of a file that is none is refused" | Covered |
| Text from the release is taken by GitHub for a command of the workflow | Such commands are switched off while the trial runs, with a random word | None | Open |
| The release changes a script in the copy, and the script then runs outside the container | Only scripts of the original run outside | None | Open |
| The release leaves links, pipes or odd names in the site that is compared, to reach files of the user or to stop the trial | Nothing is deleted, written or read through a link, only files and folders are read, and names are printed with plain characters | `tools/test-tools.sh`: "the documentation site is not made through a link", "a file that is a link is not read", "a folder that is a link is not read", "a site that is a link is not read", "a pipe is not read", "a name is printed with plain characters only" | Covered |
| The release leaves a pipe in its copy, and a command outside the container waits for it for ever | The trial fails when the copy holds a pipe after the migration, and each step ends after eleven minutes | `tools/test-tools.sh`: "a trial in which the release leaves a pipe fails" for the pipe. None for the time | Covered, except the time |
| The release changes the site of the pinned version, so that no difference shows | That site is made first, in a folder and with a compiler cache that the release never gets | None | Open. A release can also hide a difference in what it writes itself: the comparison finds changes, not intentions |
| The release is a forged one | Nothing: the checksum comes from the release itself | None | Accepted: the trial shows that a release works, not where it comes from. Nothing of it is published, and the pin moves only by a reviewed commit |
| A trial goes back to an old version with known faults | Older versions are refused | `tools/test-tools.sh`: "the trial refuses to go back" | Covered |

## The files of a release

The specification
[`release-package`](../openspec/specs/release-package/spec.md) asks for a SHA-256 checksum and for trials in bare images;
`tools/release.sh` makes these files, `tools/check-release.sh` tries them, and `tools/docs.sh` follows the quick start with them.

| What happens, and who could cause it | What prevents it | Test or check | State |
|---|---|---|---|
| A download is damaged | A checksum, which the quick start compares | Check `docs` runs that command with the files of the release. None with a damaged download | Open |
| Somebody replaces the program and the checksum beside it | Nothing: a checksum in the same place does not show where a file comes from | None | Open |
| The program differs from what its source gives | Nothing planned: the specification asks for equal bytes of sites, not of the program | None | Open |
| Licences of what the program contains are missing | The command `licences` prints them, from copies in the repository | `src/build_tests.blood`: "help, version and licences"; checks `grammars` and `licences` for the copies, `release` for the list of parts | Covered, except that the text for the start files of GCC is only named |

## Gaps in Blood's memory safety

Bloodbinder is written in safe Blood, but Blood is early pre-alpha. [Its security
policy](https://github.com/anomalyco/blood/blob/v0.0.29/.github/SECURITY.md)
for version 0.0.29 says:

- "the ownership checker is early pre-alpha and still accepts some unsafe programs"
- safety "also depends on the compiler, the runtime, `std`, LLVM and any native code you link"
- "`std.Map` has a predictable hash", and `std.SecureMap` is for keys that are not trusted

| What happens, and who could cause it | What prevents it | Test or check | State |
|---|---|---|---|
| A page or grammar meets such a gap: the program crashes, writes a wrong page or, at worst, runs something | Nothing certain. The pinned compiler checks ownership, and the parts that read foreign text have tests with random text | `src/markdown/safety_tests.blood`: "random pages stay safe, keep their words and always end" and the check `random` show no such fault. The check `addresses` runs all tests with Blood's address checks (`blood test --asan`), and `tools/test-tools.sh` shows that it reports a read after the end of a block from C's `malloc`. It does not see a read past the length of a vector that stays inside the memory reserved for it: with 40 bytes, only the read at 64 was reported. On 31 December 2026 it found no fault. The check `random` runs without them | Open |
| Chosen names or keys make maps slow | Nothing: we use `std.Map` also for names from pages | None, and not tried | Open |
| A fault in Blood's cryptography or TLS | The program uses no network and no TLS. The list of files that a build wrote uses SHA-256 to recognise files, not to keep somebody out | None: check `imports` refuses packages that are not on our list, but does not look at what Blood's `std` offers | Open |

## Extensions, phase 2

Extensions are in no release yet. With them, a command can start a program that came with a site. A program can then do whatever the account of the
person can do, and Bloodbinder does not limit it. What it guards is the way there: the person has agreed outside the site, to exactly what runs.
The tests are in `src/extension_commands_tests.blood` unless another file is named.

| What happens, and who could cause it | What prevents it | Test or check | State |
|---|---|---|---|
| Somebody builds a folder that they downloaded, and its settings start a program | Each program needs an agreement, kept outside the site by `bloodbinder allow`, or `--allow-run` on the command line | "no command starts the program of a stranger's site"; `src/agreement_tests.blood`: "an agreement holds for the next build, and nothing of a copy stays". Check `imports` keeps every other file from making an agreement or starting a process | Covered |
| `yes` is typed or pasted before the question is there, or comes from a file | What was typed before the question is dropped, and the command asks only when its input and its output are terminals | "the question is asked in a terminal, and only an answer to it counts", "no command starts the program of a stranger's site" | Covered |
| A program starts although the site cannot be built, so it does its work for nothing | What can be known to be wrong without the programs is looked at before the first one starts, and all need their agreement before then. Some things show only afterwards: what pages of a source can change, a file of somebody else at the place of a page, a file in `templates` that nothing uses, and a folder that cannot be written to | "no program starts when anything before it is wrong" | Covered for these cases |
| A program fails, or gives a wrong page, and half a site is published | The output folder is changed only after all pages are made | "a failure of a program leaves the site as it was" | Covered |
| A program, its child or its copy stays after the command | Both are ended and the copy is removed before the command ends, also after Ctrl+C and Ctrl+\\ | "Ctrl+C or Ctrl+\\ while a program runs ends it and its child, and leaves no copy"; `src/programs_tests.blood` has the other signals. SIGKILL, a crash and a process that left its group on purpose are not covered | Covered, except for those three |
| A program leaves a file in the source folder, and it is published | The build fails and names it. The next build cannot tell where it came from | "a failure of a program leaves the site as it was", which has such files | Covered for the build in which the file came |
| Another account exchanges the private copy between the comparison and the start, or while the program loads its files, and its code runs as the person or as the administrator. It can do that when it owns a folder above, such as the home folder that `sudo` left in `HOME`, or a folder in `/tmp`; the sticky bit does not keep the owner of a folder from it | Each folder from the root down to the copy has to belong to the account or to the administrator, and others may write to it only where the sticky bit is set. So has each link on the way, and the folder that holds it. Otherwise nothing starts and nothing is made there | `src/owners_tests.blood`: "only the same account and the administrator may be able to exchange what is in a folder", "no copy and no record is used below a folder of another account", "a link of another account leads to no record and to no copy", "a link that appears after the look is not followed"; check `extensions` with two real accounts | Covered. In a user namespace that knows one account only, as some sandboxes make it, every build that starts a program is refused, because `/` belongs to nobody there |
| The same with the records of agreements, so that an agreement appears that nobody gave | The same check, for the way to the records | The same tests | Covered |
| A group can write to a folder above the copy or the records | It is refused, with `chmod g-w` as the way out | `src/owners_tests.blood`: "a folder above that a group can write to is refused, with the way out" | Covered |
| A later change of this project starts a program, opens a connection or writes to the terminal past the one file that may | Check `imports` has a list of everything that each file may use of the parts of Blood's library that reach the system, and refuses functions of the system that we would declare or link | `tools/test-tools.sh`, group `sources`: a start, a connection, a device of the terminal and a declared function in several forms | Covered for a mistake. Who wants to get past the check can, for example with a path that the program puts together |
| A program's message shows a granted value in the name of a folder that it made in its copy | The values are replaced before the path is shown | `src/owners_tests.blood`: "a secret in the name of a folder that stays is not shown" | Covered |
| A granted value ends with a space, a tab or a line break, the program removes that, and the value is published or shown | The value is also looked for without the white space at its ends | `src/secrets_tests.blood`: "a value is also found without the white space at its ends" | Covered. A value in another form, such as Base64, and one under 8 characters are not found |
| The command names a tool, and a link of that name in `PATH` leads to a file of the site, which can change without a new agreement | A part of `run` whose name is found in `PATH` is refused when its real path is in the project folder | `src/secrets_tests.blood`: "a part of the command that a tool would look up is not a program of the project", "a tool that this account may not execute hides none behind it" | Covered for the parts of `run` |
| The same with a name that the program looks up itself, in a shell text, a script or a longer part of `run` | Nothing: Bloodbinder cannot see it. `bloodbinder allow` and the documentation say that it is not covered | `src/allow_tests.blood`: "the warning is the last thing before the question" shows that the question says so | Accepted |
| The system shows the project folder at a second place, and code of the site is taken for a program from outside | The folder is known by its identity in the file system too | `src/secrets_tests.blood`: "the project folder is known by its second name" | Covered |
| The same with a second name of a folder inside the project folder | Nothing: each folder of the project would have to be read | None | Open |

Each of these questions of the design gets its row here, with the test that answers it, before a release:

- **Access:** a separate program can do whatever the user's account can do. How does an author learn that before the first run, and can the
  system limit it?
- **Somebody else's site:** what happens when a person builds a folder that they downloaded, and its settings start a program?
- **The sandbox of Lua:** which test shows that a function cannot reach files, the network, the environment or the program's memory?
- **No end:** which limits of time, steps and memory hold for each call and for a whole build, and what remains of a program that was ended?
- **Answers:** an answer is foreign input. Is HTML in it trusted, and who escapes the rest? What happens to an answer that is too large,
  incomplete or in the wrong order?
- **Files:** may an extension name files to read, write or remove, and do the rules for links and for the output folder hold there too?
- **Names:** what happens when two extensions, or an extension and a part of ours, have the same name?
- **Messages:** can the text of an extension change the terminal or look like a message of ours?
- **Secrets:** what does an extension see of the environment and the settings, and can it reach a published page or a log?
- **Origin:** how does an author know that an extension is the one they reviewed, and what tells them about an update?
- **Same result:** how is a page noticed that differs from build to build because of an extension?
