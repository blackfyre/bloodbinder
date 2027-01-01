# Design

## Context

`proposal.md` has the reasons. Phase 1 released version 0.1.0 with templates, grammars and a theme that a site can change without a rebuild. The design of phase 1 had a section on
extensions for the whole project and left its details to this change. [What this change corrects](#corrections-to-the-earlier-design) is listed below.

Facts that shape the design. The trials ran on 1 January 2027 outside this repository, with Blood 0.0.29, on one machine with Fedora Linux 44 and Linux 7.3.11:

- **Blood's package `lua`** is Lua 5.1 without `io`, `os`, `debug`, `package`, `require`, `load`, `loadstring`, `loadfile`, `dofile` and coroutines. It declares no capability and no foreign code. It has
  limits for steps, depth, tables and memory, and a script cannot catch them. Work inside its library counts as steps too: with 1,000,000 steps allowed, `string.rep` for a text of 4 MB was refused. Endless loops, also inside `pcall`,
  ended after 0.05 s to 0.06 s at 10,000,000 steps; endless recursion and a text of 1 GB within 0.1 ms. A pattern that is too complex and a sorting function that contradicts itself ended as ordinary errors. After the limit of memory each later call in the same
  state failed, until its memory was collected.
- **A separate program** in Python gave 1,000 pages of 3 KB in 36 to 45 ms, its start included; the first page was there after 20 to 28 ms. Silent and endless programs were ended by limits of time and size, and 5 MB of error output
  blocked nothing. A child of the program ended with the group. A child that had made a session of its own went on running.
- **Blood can start a program** in a group of its own with a given environment, read with a time limit, and end the group. Its compiler refuses code that can lose sight of a running child.
- **A program loads more than its folder.** In a trial, a script in `extensions/b/` loaded a module from `node_modules/` of the site, two folders above. After it was copied to a folder outside the site it did
  not. Python left a folder `__pycache__` beside a script with a module, so the folder changes when it is used.
- **Limiting a program with the system** depends on the version of Linux, see [decision 5](#5-a-program-is-not-fenced-in-and-we-say-so).

Words: an *extension* is a folder with code that a site's settings name; its *kind* says what it is for; an *interface* is what one kind receives and returns; a *source* is an extension that gives pages;
the *person* is whoever starts the build, and need not be the author of the site.

## Goals / Non-Goals

**Goals:**

- The smallest useful extension fits on one screen, and its author needs no library of ours.
- Nothing by somebody else runs with the rights of the account before the person has agreed to exactly that.
- Few kinds, each with an interface that says no more than it has to, so that it can stay stable.
- A site without extensions is built as fast as before.

**Non-Goals:**

- A fence around a program, or any claim that a program which the person agreed to is safe.
- Installing extensions, a list of them, or updates from the network.
- Compatibility with extensions of other generators.

## The author's side

These two were written first; the interfaces follow from them.

### The smallest function

```text
bloodbinder.toml
extensions/reading/extension.toml
extensions/reading/reading.lua
templates/page.html
```

```toml
# extensions/reading/extension.toml
interface = 1
kind = "functions"
file = "reading.lua"
functions = ["reading_minutes"]
```

```lua
-- extensions/reading/reading.lua
function reading_minutes(text)
  local words = select(2, string.gsub(text, "%S+", ""))
  return math.max(1, math.ceil(words / 200))
end
```

```toml
# bloodbinder.toml
[extensions.reading]
```

```jinja
{# templates/page.html #}
<p>{{ page.content | reading_minutes }} min</p>
```

### The smallest content source

```toml
# extensions/books/extension.toml
interface = 1
kind = "content-source"
run = ["python3", "books.py"]
```

```python
# extensions/books/books.py
import json

for book in json.load(open("books.json")):
    print(json.dumps({"page": {"path": book["id"] + ".md", "title": book["title"], "body": book["text"]}}))
print(json.dumps({"done": True}))
```

```json
[{"id": "dune", "title": "Dune", "text": "A *desert* and its people."}]
```

```toml
# bloodbinder.toml
[extensions.books]
run = true
```

```sh
bloodbinder allow books   # once, and again after each change to the extension
bloodbinder build
```

The page is at `/books/dune/`. `books.json` lies beside the program. A program that needs a file of the site or a setting reads the request:

```python
import json, os, sys
request = json.loads(sys.stdin.readline())
site = os.path.realpath(request["site_folder"])
path = os.path.realpath(os.path.join(site, request["settings"]["file"]))
if not path.startswith(site + os.sep):
    sys.exit("the file is not in the site")
```

The last two lines matter: an update of the site can put a link to a private file where the data was. The agreement does not cover files of the site.

### The smallest template of an element

```jinja
{# templates/markdown/image.html #}
<figure><img src="{{ element.url }}" alt="{{ element.text }}"{{ element.html_attributes }}><figcaption>{{ element.title }}</figcaption></figure>
```

### What authors know from elsewhere

| Program | Function | Pages from data | Agreement before code runs |
|---|---|---|---|
| Hugo | Compiled in. A partial template can return a value | A [content adapter](https://gohugo.io/content-management/content-adapters/), a template that "dynamically creates pages when building a site". Only `path` is needed | It runs outside programs only from a [list](https://gohugo.io/configuration/security/), which the site's own configuration can replace |
| Eleventy | [`addFilter`](https://www.11ty.dev/docs/filters/) in the configuration, which is JavaScript | A [data file in JavaScript](https://www.11ty.dev/docs/data-js/), which "allows you to execute arbitrary code to fetch data at build time" | The two pages name none |
| Zola | The page on [templates](https://www.getzola.org/documentation/templates/overview/) names built-in functions and filters, and none of a site's own | `load_data` in a template reads data; the page names no way to make pages of them | Not needed for what the page names |
| mdBook | – | A [preprocessor](https://rust-lang.github.io/mdBook/for_developers/preprocessors.html) gets the whole book as JSON and returns it | A [table in `book.toml`](https://rust-lang.github.io/mdBook/format/configuration/preprocessors.html) names the command. The two pages do not speak of trust |

- **Taken:** the function as a filter (Eleventy), `path` as the only field that is needed (Hugo), JSON over input and output (mdBook).
- **Not taken:** the whole site as one message (mdBook). A program that has to return everything can also damage everything, and the message changes with each new field of a page.
- **Different from all:** the agreement. The model is [direnv](https://github.com/direnv/direnv/blob/master/internal/cmd/rc.go), whose permission is a hash of the path and the content of a file, kept outside the
  folder. [Visual Studio Code](https://code.visualstudio.com/docs/editor/workspace-trust) trusts a folder whatever it holds later. [pnpm](https://pnpm.io/cli/approve-builds) writes the decision into the project itself,
  where it protects from packages but not from whoever made the project.

## Structure

```mermaid
flowchart LR
  person([Person]) -->|allow| agreement[agreement]:::new
  agreement <--> records[(Records outside the site)]:::new
  subgraph site [Source folder, not trusted before the agreement]
    toml[(bloodbinder.toml)]
    folder[(extensions/NAME)]
  end
  toml --> content[content]
  folder --> content
  content --> agreement
  agreement -->|copy that was agreed to| programs[programs]:::new
  programs <-->|JSON lines| outside[[Program]]:::ext
  programs --> sources[sources]:::new
  sources -->|pages| content
  content --> markdown[markdown]
  markdown --> template[template]
  functions[functions]:::new --> template
  folder -->|Lua file| functions
  template --> output[output]
  classDef new fill:#ffe8a3,stroke:#9a6700,color:#1a1a1a,stroke-width:3px
  classDef ext fill:#ddf4ff,stroke:#0969da,color:#0a2540
```

- `content` reads `bloodbinder.toml` and each `extension.toml`, and puts the pages of sources into the tree with those of the folder.
- `agreement` compares the copy of an extension's folder with the record, and alone reads and writes records.
- `programs` alone starts, reads and ends processes. It gets a folder only from `agreement`, so no other way leads to a start.
- `sources` knows the messages of content sources and turns answers into pages.
- `functions` alone uses the package `lua`. `template` calls it for a filter that is not built in.
- `markdown` and `template` work as before. A missing arrow means that a part does not use the other: `template` starts nothing, and `functions` sees no site.

The list in `tools/check-imports.pl` gets `lua` for `functions`, and the use of the service `Process` for `programs`.

## Decisions

### 1. Two kinds of extension and one kind of template, and nothing more yet

| Point | In this change | Why, or what it waits for |
|---|---|---|
| Template functions in Lua | **yes** | Part of the result of phase 2 |
| Content source as a program | **yes** | Part of the result |
| Template per element: image, link, heading, quote | **yes** | Part of the result. Once one element can go through a template, each further one costs its data and a test |
| Template for tables | in the next change, before phase 3 | The first user, a multilingual personal site, has its own look for tables and needs this for its move in phase 7. The data are rows, cells and their alignment, which is a larger shape than that of the other four |
| Elements and code blocks in Lua | no need | A template gives `element.url` or `code.source` to a function. One way less to learn and to keep stable |
| Shortcodes | in the next change, before phase 3 | The same user has shortcodes of its own, with a second form for feeds. They are new syntax in page text and no foreign code, so none of the questions of this change is about them. Phase 3 brings the feeds |
| Functions by a program | later | A call costs more: 1,000 small ones took 52 ms with the start of Python, and 0.5 ms in Lua. A site with such a need can prepare the values in a source |
| Content source in Lua | later | Without files and network a script has only what its settings hold |
| Checks | later | A program that reads the output folder after the build does this today without an interface. What is missing is the line of the page |
| Build steps | later | They change output files, which needs rules for own and foreign files. Phase 4 has the first real use |
| Highlighting by a program | later | Grammar files cover it. No request |
| Files from a source, such as pictures | later | Needs a way to hand over files that is not a path. Until then a picture is linked at its web address |

**Decided:** this change stays with two kinds and the templates for four elements. Shortcodes and the template for tables follow directly after it in a change of their own, before phase 3, because the feeds of phase 3 need the second form of
shortcodes. Checks and build steps wait for a real need: each is an interface that has to be kept stable, and there is no real use yet to try it on.

**Diagrams** need no point of their own. Blood's package `mermaid` turns text into SVG and would be a built-in filter; until then a function can do it. In both cases `code.html` decides, because it already gets
language and source as data and writes what it wants. "Text is never lost" stays a rule of the built-in template.

### 2. Who agrees, and where that is kept

The settings come with the site, so `run = true` was written by whoever made the site. For a site that a person downloaded, that is somebody else. The agreement has to come from outside the folder.

| Way | What it costs | What it does not do |
|---|---|---|
| A. An option for each build, `--allow-run NAME` | Typing it each time. People put it into a script and forget it | Notices no change of the program |
| **B. A record outside the site, `bloodbinder allow NAME`** | One command for each extension, again after each change and for each copy of the site. A folder in the home folder | An automatic job has no such folder: it needs A |
| C. A question during the build | Nothing to learn. But a build in a script stops, and a person who wants the site answers yes without reading | Works only at a terminal |
| D. Trust in places, such as everything below `~/sites` | One line for all sites | A downloaded site lands there too, and a change of the program is not noticed |
| E. No question, but a fence around the program | Nothing for the person | Holds only on some systems, see decision 5 |

**Decided: B, and A with a fingerprint for automatic jobs.** The record is the only way that comes from outside the site, notices a changed program and is given at a moment when the person looks at the extension. A job has no place for a record, and
the fingerprint gives it the same protection against a change. C teaches people to answer yes, D trusts whatever lands in a folder, and E does not hold on most systems.

The record has the real path of the source folder, the path of the program as found and its real path, and SHA-256 of: each file and folder of the extension with its path, and for files whether they can be executed; the table in `bloodbinder.toml`, with the settings
and the granted variables; `base_url` and `language`. It keeps the table and the list of files as well, so that the next `allow` can show what is different. Reasons:

- **The table counts**, because an honest program can be turned against the person by its settings: `file = "../../.ssh/id_ed25519"` makes a program that publishes a file publish that one.
- **`base_url` and `language` count**, because the program receives them. One that calls `base_url + "/api"` with a token would send it wherever an update of the site says.
- **The path counts**, because the same honest program in a hostile site reads other data.
- **The content counts**, so that an update from the network asks again and names the changed files. This is also how an author knows that an extension is the one they looked at.
- **Files of the site that a program reads do not count.** They are content and change with every page. A program that runs what it reads there can be misused, and `allow` says so.
- **What the program loads from elsewhere does not count:** the interpreter, or what `npx` downloads. `allow` says this too, so that nobody takes the agreement for more than it is.

**Way A for an automatic job has a form with a fingerprint,** `--allow-run books=4f1c…`, which `allow` prints. It covers everything above except the two places, which differ on another machine. The form without one runs whatever is in the
repository at that moment: everybody who can change the repository can then run code in the job and read its secrets. That is right while an author works on an extension at their own computer, and wrong for a job with secrets. The fingerprint helps only when
those who can change the extension cannot change the description of the job as well.

Records are in `$XDG_STATE_HOME/bloodbinder/allowed/`, or `~/.local/state/...`, in a folder that only the account can read. A folder that belongs to another account, or that lies in the project folder, is not used. The *project folder* is the outermost
folder from the source folder upwards that holds `.git`, because a site is often only the part `docs/` of what was downloaded, and a download can hold a second `.git` in that part. A `.git` in the home folder itself does not count: some people keep their own settings that way,
and everything would be inside.

**The question is asked of a person who can see it.** `allow` needs a terminal for its input and for its output, drops what was typed before the question, and shows the command and the warning last. Otherwise two pasted lines, `bloodbinder allow books` and `yes`, would answer
a question that nobody had read.

**What is checked is what runs.** The folder is copied to a new private folder outside the site, in `$XDG_CACHE_HOME/bloodbinder/` or `~/.cache/...`, `extension.toml` is read again from the copy, the copy is compared with the record, and the program starts in
the copy. Nobody can change a file between the comparison and the start, a program finds no module of the site by searching upwards, and what it writes beside itself does not end the agreement. Copying and hashing
1,000 files of 50 KB took 0.09 s with `cp` and `sha256sum`; three files of 3 KB could not be measured. A program with a large `node_modules` has to be put into one file first.

**Nobody else can exchange the copy or a record.** Who owns a folder can replace what is in it, whatever its rights are and also with the sticky bit, which protects files from everybody except their owner and that of the folder. The copy is at a path, and a program opens its files by that
path whenever it likes, so a folder that we keep open would protect the start and not what the program loads later. Therefore each folder from the root of the file system down to the copy and to the records has to belong to the account or to the administrator, and may be open to
others only with the sticky bit, as `/tmp` is. The path is followed link by link, and each folder on the way is looked at before the next. A link on it has to belong to the account or the administrator as well: somebody else's could lead to a folder of the person in which a record came with a download. After that, nobody else can change any part of it. Otherwise nothing starts, also with `--allow-run`, and the message names the folder and the variable to set. Two
situations that worked before are refused now, and a third one follows from the same rule:

- **The administrator with the home folder of somebody else,** as `sudo` leaves it on some systems. The message says to set `HOME`, or `XDG_CACHE_HOME`.
- **A folder above that a group can write to.** Some systems give each account a group of its own and let it write to new folders, and there this is harmless. But who is in a group can change, and rights for single accounts (ACL) show as those of the group, so the program cannot tell a harmless
  group from another one. The message names `chmod g-w`.
- **A user namespace that knows one account only,** as `unshare --user` and some sandboxes make it. The folders of the administrator show as those of nobody there, like the folders of every other account, so the program cannot tell them apart.

Keeping no agreements for the administrator is a choice and no longer a lack of knowledge: what runs there can change the whole computer, so each start is named on the command line.

**What this does not cover:**

- a person who agrees without looking;
- a `Makefile` or a job description that came with the site and says `--allow-run`, because starting those already ran a stranger's program;
- other programs of the same account, which can write the records;
- another site at the same path with the same extension and settings, such as in a container where every site is at `/site`. Records do not belong in such a container;
- a download without `.git` of which the site is a part, or a home folder that is itself the download: what lies beside the site then counts as outside;
- code of the project whose path is hidden in the settings or inside a longer part of `run`, such as `--plugin=/work/site/x.js`. A part that is such a path by itself is refused, and `allow` marks every part that names no file of the extension;
- what another program looks up by its name. A part of `run` that is found in `PATH` as a link into the project, as in `["env", "tool"]`, is refused. What a shell text such as `["sh", "-c", "tool"]`, a script or a longer part starts cannot be seen, and `allow` says so;
- a second name of a folder inside the project folder. The project folder itself is known by its identity in the file system as well, for example when a container shows it at two places. Looking for each folder in it would mean reading the whole project;
- a link to a private file below a name with a dot, such as `.data/books.json`. Visible links that lead out of the site stop a build before any program starts. Hidden ones are not looked at, because folders such as `.venv` are full of them.

### 3. A function is a filter

`{{ page.title | shout }}` is what templates already have, also with arguments: `| shout("!")`. The parser stays as it is, and there is one way to write it. People who know Twig may expect `shout(page.title)` as well; the
message for that form shows the right one. Filters are the only form, because a second one would have to be explained and kept stable as well.

- **Values, not HTML.** A result is escaped as any text. Only the template can say `raw`, and whoever writes the template is trusted. No extension can hand over finished HTML by itself.
- **No pages.** `page` and `site` are references to everything. Passing one would copy the site for each call and make its whole shape part of the interface.
- **A fresh state for each page.** A new state, the trial script of 2 KB run in it and one call took 0.03 ms. Without it, a result could depend on which page was written before.
- **The text of a page and its template each start with a fresh state.** The texts of all pages are written first, because a page can show the text of another one. To keep what each script has until the template of the
  page is written would take its memory once for every page of the site.
- **At most 8 extensions with functions,** because the 64 MiB count for each extension on a page: a shared state would let one script change the functions of another. Without a limit for their number, a site from a stranger would choose how much memory a build takes. One extension can hold many functions.
  Pages are written one after the other, so these are the states of one page. Measured on 1 January 2027 on the machine named under
  Context, with Blood 0.0.29 and a program that connects the parts for this trial only: eight scripts that each kept 60 MB of texts took 466 MiB in all. With 55 MB each, and results of 1,152,000 small maps that the template
  kept, just below the limit for the results of a page, the largest amount in use was 694 MiB. A call that did nothing took about 5.5 ms while its script kept 350,000 functions, because the state is cleaned after each call.
- **Limits:** 10,000,000 steps, a depth of 200 and 64 MiB for each call, which are the package's own values. They were enough to count the words of a text of 4 MB, while 1,000,000 were not enough to go through such a text once with other functions. The state is cleaned between calls, because the package only counts memory up:
  without that, a call with a new text of 7 KB met the limit after 3,166 calls.
- **Limit that we state:** each call counts as 1,000 of the 10,000,000 steps of a page, because the package does not tell how many a call used. The calls of all parts of a page count together. Functions written to waste time can therefore keep one page busy for many minutes before it fails.
- **Limits for a page as a whole,** because its code blocks and elements are templates of their own, and each would otherwise start to count again: the steps, and 100,000,000 bytes for all results of functions. The value and the arguments of one call count as one value, at most 32,000,000 bytes,
  because each is copied for the call. A map from a function can have very many names, so each search in one counts as one step for 100 names once a page has called a function. Pages that only searched in maps of 10 to 100,000 names then met the limit of steps
  after 0.5 s to 1.3 s of the processor's time, and pages with loops alone after 0.7 s to 1.0 s. With one step for 1,000 names it was up to 11.2 s. A page can still search once for each of about 30,000 names in a map of that size.
- **No limit for a whole site:** many pages can each stay just below theirs. The same holds for templates without functions.
- **No line for an error in Lua.** The package gives none for errors while a script runs. The message names the function and the line of the template.

### 4. The conversation with a program

One request line, then answer lines, then the end. There is no back and forth, so the smallest program needs no loop and cannot wait for us while we wait for it.

```mermaid
sequenceDiagram
  participant B as Bloodbinder
  participant P as Program
  B->>P: start in the private copy
  B->>P: {"interface": 1, "name": "books", "settings": {}, ...} and end of input
  loop for each page
    P->>B: {"page": {"path": "dune.md", ...}}
  end
  P->>B: {"done": true}
  P->>B: end with code 0
  B->>P: end the group, whatever is left of it
```

| Field of the request | Meaning |
|---|---|
| `interface` | 1 |
| `bloodbinder` | the version of the program, for messages |
| `name`, `settings` | the extension's name and its table `settings` |
| `site_folder` | the absolute path of the source folder |
| `language`, `base_url`, `drafts` | as in the settings and options of the build |
| `time` | the value of `--clock`, or the time at which the build began. A program that uses it in place of its own clock can be repeated |

| Answer | Meaning |
|---|---|
| `page` | one page, with the names of front matter and `body` |
| `warning` | a text, with `path` when it is about a page. It counts with `--strict` |
| `error` | a text; the build stops |
| `done` | `true`: that was all. Without it, a program that ended early would give a site with missing pages |

**Versions meet before anything starts.** `extension.toml` says which version the program was written for. We compare it with those that we serve and start nothing when it is none of them. The version is in the request
as well, for a program that serves several. Fields that a program does not know are to be ignored by it. Fields that we do not know are an error with the nearest name, because a misspelt field would otherwise
be lost in silence; a program that uses a newer optional field therefore needs a newer Bloodbinder, and the message says that this may be the reason.

**Failure** has one of eleven categories: `settings`, `version`, `not-allowed`, `start`, `failed` (the extension says so), `ended` (too early or with a code), `timeout`, `limit`, `answer` (not what the interface says),
`secret`, `files` (a program left files in the site that would be published). A message looks like this:

```text
error: extension books: timeout: no line for 60 seconds, after 112 pages; expected a line at least every 60 seconds
error: extension books: answer: line 3, page dune.md: unknown field `titel`; the nearest known field is `title`
```

**The schemas** are in `schemas/content-source-1/` (`request.json`, `answer.json`), `schemas/functions-1/` and `schemas/extension.json`, each with examples of valid and invalid conversations. The tests run every example
through the program, and `tools/check-schemas.pl` runs the same examples through the schemas, so that both say the same. The tool reads the schemas of the last release from its tag in Git and compares:

| Change | Request | Answer |
|---|---|---|
| Field added | allowed | allowed when it is optional |
| Field removed or renamed | needs a new version | needs a new version |
| Type or limits | needs a new version | allowed when everything that was valid stays valid |
| Optional field becomes needed | allowed | needs a new version |

For the first release with an interface there is nothing to compare, and the tool says so.

### 5. A program is not fenced in, and we say so

Linux lets an account limit its own programs without special rights. A trial started a program under the rules of Landlock and tried what it could still do:

| Tried by the program | Without rules | Rules of Landlock 6 (Linux 6.12) | Rules of Landlock 11 (Linux 7.3) |
|---|---|---|---|
| Read a file in the home folder | possible | refused | refused |
| Write in the home folder | possible | refused | refused |
| Open a TCP connection | possible | refused | refused |
| Send UDP | possible | possible | refused |
| Read the environment of another process | possible | refused | refused |
| Connect to the account's service manager | possible | **possible** | refused |

The middle column used the newer system with the older rules. The last row decides: there, the program asked the service manager to start `head` for it, and read a file in the home folder that it could not read itself. Rules for such
sockets came with [Landlock 9](https://man7.org/linux/man-pages/man7/landlock.7.html) in Linux 7.1. Many systems in use are older, and macOS has nothing of the kind. A namespace of its own closed this way too in the trial, but needs a tool
such as `bwrap` or more code, and some systems forbid it to normal accounts. Rules also refuse what authors need: a Node.js that a version manager had put into the home folder did not start.

| Way | Consequence |
|---|---|
| **a. No fence in this change** | One clear statement: a program can do what the account can do. The agreement is the only protection |
| b. A fence where the system has all rules | Works on new systems only. The same extension behaves differently on two machines, and authors must list what they need, such as folders and the network |
| c. A fence always, and no program without it | Programs would not work on most systems of today |

**Decided: a.** The agreement is the only protection, and the documentation says so plainly. A fence that holds on some systems only would promise more than it does, and one that is always needed would shut most systems out. Way b can follow without breaking the messages: it adds keys to `extension.toml`. A person who wants a fence today can build in a container.

What a program gets is small in any case: `PATH` without relative folders and folders of the project, the granted variables, one message, and a session of its own without the terminal. This keeps secrets from honest programs and from their error messages. It does not stop a
program from reading the same secrets elsewhere. **Limit:** a file that was already open in whatever started Bloodbinder, beyond input, output and error output, stays open in the program. The trial saw this with Blood 0.0.29, and its way to start a program has no option against it. **Limit:** such a program cannot open `/dev/tty`, but one that finds the device
of the terminal by its own name can write there.

**Ctrl-C** does not reach a program with a session of its own. Bloodbinder therefore has to take these signals itself, end the group and remove the copy. Only when Bloodbinder is ended by force or crashes does a program stay.

### 6. Pages of a source have fewer rights than files

They pass through the same code as files, so links, addresses, drafts, dates and collisions need no second set of rules. What differs:

- **They stay in one folder**, named after the extension or by `folder` in its table, which cannot be the site itself. There is no field `url`. A source cannot replace the home page.
- **Raw HTML needs its own permission** in the extension's table. The site's `raw_html` is a statement about the author's own pages; a source often brings what others wrote.
- **No finished HTML and no file paths.** An extension names nothing that we read, write or remove. The rules for links and for the output folder are therefore not touched.
- **`page.file` is empty** in templates, because there is no file, for example for a link "edit this page".

Pages are sorted before anything uses them, so the order of the answers does not matter.

### 7. When a source gives other answers

A source that reads something that changes is right to give other pages. A program that puts its own clock or a random order into a page is a mistake. The build cannot tell the two apart.

| Way | Consequence |
|---|---|
| **a. Take each answer as it is; `test-extension` runs a program twice with the same request and names what differs** | Simple. A mistake shows when the author tests, not during a build |
| b. Keep a hash of the last answers and report a difference in each build | A line in nearly every build with live data, which people stop reading |
| c. Keep the answers in a file of the site and use them until the person asks for new ones | Repeatable and works without the network. But a second copy of all content, and a command more |

**Chosen: a.** A mistake is found where it can be corrected, and live data cause no line in each build. The promise of repeatable output is limited in the specification to sources that give the same pages. Lua functions cannot differ: they have no clock, a fixed start for random numbers, and
a fresh state for each page.

### 8. Templates for elements

The renderer keeps each image, link, heading and quote as data only when the site has a template for it. Otherwise it writes HTML as today, so a site without these templates has the same bytes and does the same work. Elements can be inside
each other, so the parts of a page become a tree, and the inner ones are written first.

The names are in a folder, `markdown/image.html`, because a site of version 0.1.0 can already have a template of its own called `image.html` that it includes. A site that already has `templates/markdown/image.html` for something
else would change. We accept this and name it in the notes of the release.

### 9. Speed

Measured on 1 January 2027 with the machine and the version of Blood named under Context, while other work ran on it, so the times are rather too high:

| What | Time |
|---|---|
| A new, empty state of Lua | 0.015 ms |
| Reading the trial script of 2 KB | 0.045 ms |
| A new state, running the script that was read before, one small call | 0.03 ms |
| A small call in a state that is there | 0.0005 ms, and 0.007 ms with cleaning after it |
| Counting the words of 7 KB, as `reading_minutes` does | 0.10 ms |
| A source in Python with 1,000 pages of 3 KB, start included | 36 to 45 ms |

With `lua` and a command that uses it, the program grew from 5,242,152 to 5,562,408 bytes. `build` for `docs/site` took 32.2 ms of the processor's time with it and 33.1 ms without (median of 40 builds each, in turns), and the output had the same bytes. The feature itself
is not written, so what the finished program costs is not known yet.

What follows for the speed of a build, and how it is checked:

- Nothing is prepared for a site whose settings name no extension: no script language, no search for records, no process.
- With functions, a page costs one fresh state, and each call its own work.
- With a source, a build costs the start of the program and what the program does. One program runs after the other. Running them at the same time would change nothing in the interface and can follow.
- The checks of the finished feature repeat `tools/measure.pl` with the program before and after, on `docs/site` and on 1,000 made pages. A difference of more than 5 % of the processor's time in both turns is a fault.

## Threats

Each question of `docs/threats.md`, "Extensions, phase 2". Test names are those that the tasks write. The table there gets one row for each when it is built, with the state that the test shows.

| Question | Answer | Test |
|---|---|---|
| **Access:** how does an author learn what a program can do, and can the system limit it? | `allow` and the message before it say it in words. It is not limited (decision 5) | `src/agreement_tests.blood`: "what is shown before the agreement says that the program can do what the account can" |
| **Somebody else's site** | No start without an agreement from outside the folder (decision 2) | Check `extensions` with the finished program: a site whose program would leave a file; none is there after `build`, `explain`, `build --strict` and with records in the site |
| **The sandbox of Lua** | The names that exist are compared with a fixed list, so that a new Blood release cannot add one unseen. `functions` needs no service for files, network, environment or processes, which the compiler checks. **Limit:** an error in Blood's `lua` or compiler is not covered | `src/functions_tests.blood`: "a script has exactly the names on this list", "ways out are nil"; the check `imports` |
| **No end** | Limits for each call, line, wait and the whole conversation. The group is ended and waited for. **Limit:** a process that leaves the group stays | `src/functions_tests.blood`: "endless loops, also in pcall, end with limit", "memory has an end"; `src/programs_tests.blood`: "a program that is silent, endless or has a child is gone afterwards" |
| **Answers** | Data only; escaped by the template or read as Markdown without raw HTML. Too large, incomplete, unknown or after the end is an error | `src/sources_tests.blood`: "every bad conversation of schemas/ is refused with its category", "a script in a page of a source is left out"; `src/template/functions_tests.blood`: "a result is escaped" |
| **Files** | An extension names no file. Paths of pages are names in one folder | `src/sources_tests.blood`: "a path or slug cannot leave the folder" |
| **Names** | Twice is an error, among extensions and with ours. **Limit:** a filter that a later version adds can meet a function of a site, and the build then stops with both names | `src/functions_tests.blood`: "a name that is there twice names both"; `src/content_tests.blood`: "two sources of one address" |
| **Messages** | One line, codes for unsafe characters, always behind the name of the extension, cut | `src/programs_tests.blood`: "a text with line breaks and escape characters stays one line of its extension" |
| **Secrets** | Only granted variables, only its own settings. A granted value in an answer stops the build, and in a message it is replaced. The search looks at decoded texts, and replaces before it cuts. **Limit:** this finds the value as it is and without the white space at its ends, not in another form, and no value under 8 characters | `src/sources_tests.blood`: "a token in a page stops the build and is not shown"; `src/programs_tests.blood`: "the environment holds PATH and what was granted" |
| **Origin** | The agreement is bound to the content, and the next `allow` names what changed. **Limit:** nothing says who wrote an extension | `src/agreement_tests.blood`: "each change of a byte, name, mode, setting or place ends the agreement" |
| **Same result** | Functions cannot differ. For programs, `test-extension` compares two runs (decision 7) | Check `extensions`: a source with a clock fails `test-extension`; a script that counts gives 1 on each page |

Questions that the trials and a reading of this design from the side of an attacker added:

| What happens | Answer | Test |
|---|---|---|
| Another account owns a folder above the copy or the records, and exchanges what was compared | Each folder on the way has to belong to the account or the administrator, also with the sticky bit, or nothing starts | `src/owners_tests.blood`: "no copy and no record is used below a folder of another account"; the check `extensions` with two accounts |
| A program finds code of the site beside its own folder | It runs in a copy outside the site | `src/agreement_tests.blood`: "the copy has nothing above it that belongs to the site" |
| The files change between the comparison and the start | The copy is compared and started | The same file: "the copy is what is compared" |
| `PATH`, a link or an absolute path leads into the site or the project around it | Such folders are left out, also of the `PATH` that the program gets, and such a program is refused, also when only a part of `run` names it. The project folder is known by its identity too | `src/programs_tests.blood`: "a program of the site is not taken for a tool"; `src/secrets_tests.blood`: "a part of the command that a tool would look up is not a program of the project", "the project folder is known by its second name" |
| An honest program gets hostile settings, or another `base_url` to send its token to | Both are part of the agreement | `src/agreement_tests.blood`: "a changed address of the site ends the agreement" |
| A change to the repository brings its own code into an automatic job | The fingerprint. **Limit:** the form without one trusts everybody who can change the repository | Check `extensions`: a job with the fingerprint of before starts nothing |
| An update hides a dangerous setting behind a harmless change | `allow` shows each value old and new, and the warning last | `src/allow_tests.blood`: "a changed value of the table is shown old and new", "the warning is the last thing before the question" |
| The files change while the person reads | What was shown is what is recorded | `src/agreement_tests.blood`: "what was shown is what is recorded" |
| A script in Lua lies outside its folder, or is a pipe | Refused before it is opened | `src/content_tests.blood`: "the file of an extension is an ordinary file in its folder" |
| A program writes a cache or private data into the site, where it would be published | The build fails before it writes and names the file. The documentation names better places: beside the program for data, a folder outside the site for a cache. **Limit:** a later build cannot tell where the file came from, and publishes it if it was left there | `src/sources_tests.blood`: "a file that a program left or changed in the site stops the build" |
| `yes` is typed or pasted before the question appears, or the output goes to a file | Earlier input is dropped, and both have to be terminals | Check `extensions` in a terminal made by the check: "an answer before the question does not count" |
| The command names a script of the repository, which can change without a new agreement | Such a path is refused | `src/programs_tests.blood`: "a part of the command that leads into the project is refused" |
| The person presses Ctrl-C | The group is ended and the copy removed | Check `extensions`: "nothing is left after SIGINT, SIGTERM and SIGHUP" |
| A program asks for a password at the terminal | It has a session of its own | `src/programs_tests.blood`: "a program cannot open the terminal" |
| Text from elsewhere goes through a function and `raw` | The example escapes, and the documentation says why. **Limit:** `raw` on `params` or on the text of a block trusts the pages of sources too | The tests of `docs/site`: "a label with a script is text" |

### What Blood 0.0.29 offers for this

Read in its source, and tried where the table says so. Nothing here needs native code of our own. The owner of a folder needs the capability for foreign functions, `ffi: Ffi { }` in `package.blood`, with which the library calls its own ones. It declares and links none, and `tools/check-imports.pl` refuses any that is.

| Need | How | Tried |
|---|---|---|
| Show to which account a folder belongs | `std.os.lstat` and `std.sys.stat_uid`. The library gives them only to code that holds the service `std.os.Libc`. One service of ours, `agreement.Owners`, holds it and answers this one question, so no other module has the right | yes, in the container of the project: folders of the administrator, of the account and of a third one |
| Drop what was typed before the question | `std.sys.Tty.raw_mode` and then `restore` on `/dev/tty` | yes: an earlier `yes` was gone, a later line was read |
| Copy, and tell links and pipes apart | `Fs.copy_file_with`, `Fs.stat`, `Fs.read_regular_bounded_nofollow`, `Fs.create_dir_mode`. `Fs.list` leaves out names that are not UTF-8, `Fs.list_lossless` gives them | yes, except the lists |
| Remove the copy | `Fs.remove_tree` failed on a folder without the right to write, so the rights have to be set again first | yes |
| A session of its own, and the end of the group | `std.sys.spawn_io` with `detached`, `IoChild.abort` | yes |
| Ctrl-C | `std.sys.Signals`, opened before any other thread starts | yes, also together with the threads that Bloodbinder uses, see below |
| Write the request | `write_all` waits for a program that reads nothing. `write_some` has to be used, and a closed input is no error | the first only |
| Read both outputs | `read_stdout_within` and `read_stderr_within`. A read of one keeps up to 128 MiB of the other in memory, so both have to be emptied in short turns, or the limits of this design do not hold | yes |
| Hash, variables, real path, terminal | `std.crypto.sha256`, `Env.var_bytes`, `Fs.resolve`, `Stdio.is_tty` | yes, except the variables |

**Signals and threads.** The threads of `std.tasks.PoolTasks` start with the first parallel work, which is in `src/output/steps.blood`, after all programs have ended. A trial with Blood 0.0.29 on the machine named above, as a normal and as a static program, kept this order: open the
watcher, run a program with a child, close the watcher, work in parallel. SIGINT, SIGTERM and SIGHUP reached the watcher each of 12 times, and the program and its child were gone before the command ended. After the watcher was closed, each signal ended the command as in
version 0.1.0. Two rules follow. The watcher has to be opened before any parallel work: with threads from before, each signal ended the command at once and left the program and its child running. And a signal that was ignored when the command started, such as SIGHUP
with `nohup`, still reached the watcher, so the module must not watch such a signal. How Blood tells which signals are ignored was not tried.

## Corrections to the earlier design

The section "Extensibility" of the change `folder-to-site` stays as it was archived. This change differs from it:

| Before | Now | Why |
|---|---|---|
| "The configuration says so in words (`run = true`)" as the statement of trust | The line is still needed and is no agreement | Whoever made the site wrote the line |
| An extension lists the points it uses, its name and its form | One kind for each extension; the folder is the name; the form follows from the kind | One small interface for each kind, and each fact in one place |
| Markdown elements and shortcodes in Lua or as programs | Elements are templates, which can call functions. Shortcodes come in the next change | One way fewer to keep stable |
| Ten points, seven of them for phase 2 | Two kinds and the templates for elements. Shortcodes and a template for tables come in the next change | Shortcodes need no foreign code. No real site has asked for the rest |
| A content source gets its "last state" and gives files | It gets neither and gives pages | A cache and files need rules of their own. A program that needs a cache can use a folder outside the site |
| A separate program for calls, "started once per build", one answer for each message | One request, many answers | Fits a source, and the smallest program needs no loop. A later kind can have another form |
| An empty environment | `PATH` and granted variables | A program that starts another one, such as `git`, needs `PATH` |
| An error of a Lua function | As planned, but without the line in the script | The package does not give it |

Kept as it was: Lua inside and programs outside, the folder and `extension.toml`, that the settings name and grant, limits, JSON-like values, a version, schemas with examples as tests, and the mark "experimental" until phase 4.
Nothing that version 0.1.0 does changes: it refuses a table `extensions` as an unknown key and never read the folder.

## Risks / Trade-offs

- **[People agree without reading]** → `allow` shows the command, the files and one plain sentence, asks for `yes`, and never appears during a build. It cannot do more.
- **[Asking again after each change is tiresome for the author of an extension]** → `--allow-run NAME` in their own terminal while they work. It is not meant for a job with secrets, see decision 2.
- **[The interface is fixed too early]** → Experimental until phase 4, two kinds only, and a check that notices each breaking change.
- **[Blood's `lua` calls itself early]** → It sits behind one module, and the tests hold its names, limits and results. `tools/try-blood.sh` runs them against each new release.
- **[Copying the folder makes some programs fail]**, such as those that look for files of the site beside them → `site_folder` in the request; the documentation has an example.
- **[The container image has no Python]** → A source in the image has to be a program that needs nothing else. The documentation says so.
- **[The limits are guesses]** → They are far above the largest site that was measured (2,000 pages) and are in one place. A real site that meets one is a reason to move it.

## Migration Plan

Nothing has to be changed in a site of version 0.1.0. Going back means removing the tables `[extensions.…]`, because version 0.1.0 does not know them.

## Open Questions

Not known:

- how any of this behaves on macOS, on a kernel other than the one named, and with an interpreter other than those in the trials;
- what the finished feature costs in a build. Task 5.3 measures it.
