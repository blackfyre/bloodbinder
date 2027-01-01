---
description: Make pages with a program, decide whether to run it and use a fingerprint in an automatic job.
weight: 12
---
# Content sources

You can make pages with a program in any language. This content source makes a book page and a section that lists it.
You need a [build with extensions](status.md#extensions) and a shell called `sh`.

## One book

Save these three files in an empty folder. You need no Markdown file.

```toml {file="bloodbinder.toml"}
[extensions.books]
run = true
```

```toml {file="extensions/books/extension.toml"}
interface = 1
kind = "content-source"
run = ["sh", "books.sh"]
```

```sh {file="extensions/books/books.sh"}
echo '{"page":{"path":"dune.md","title":"Dune","body":"A *desert*."}}'
echo '{"done":true}'
```

> [!WARNING]
> **The program can do whatever your account can do.** It can read, change and send your files.
> Bloodbinder does not limit it. Check the code and the command before you agree.

Run this command in the folder, in a terminal.

```sh
bloodbinder allow books
```

Read the list of files, settings and paths. Check the command at the end.
Type `yes` after the question only if you trust the program. Then run these commands.

```sh
bloodbinder test-extension books
bloodbinder build
```

Start the [local server](quick-start.md#5-look-at-it) with `--directory public`. Open `/books/`.
Follow **Dune** to `/books/dune/`. The page says “A *desert*.”

`test-extension` runs the program twice with the same request. It compares the answers and checks whether the pages fit into the site.
It writes no site. A build runs each source once, in name order. It uses the new answers even if they differ from an earlier build.

## What you agree to

`run = true` says that the site needs the program. Anyone who wrote the site could put that there.
Bloodbinder needs your agreement as well. Both input and output of `allow` must be terminals.
Use a terminal at least 20 columns wide. Pasting `yes` ahead of the question does not count.
Wait a moment after the question appears before you answer. Bloodbinder drops what arrives until nothing has come for a tenth of a second.

The agreement covers the files, paths and settings that `allow` shows you.

- The real path of the site, the path where Bloodbinder found the program and its real path.
- Every file and folder in the extension, including hidden names, empty folders, file contents and whether each file can run.
- The extension table, including the names of granted variables, and `base_url` and `language` in `bloodbinder.toml`.

A change to any of these needs a new agreement. Run `bloodbinder allow books` again to see the differences.
A new agreement replaces the old one. Bloodbinder keeps it outside the project in `$XDG_STATE_HOME/bloodbinder/allowed/` or `~/.local/state/bloodbinder/allowed/`.
No other account may be able to change that folder, or the copy of the extension in `$XDG_CACHE_HOME/bloodbinder/` or `~/.cache/bloodbinder/`.
Each folder above must belong to you or to the administrator. Others may write to one only if it has the sticky bit, as `/tmp` does.
Otherwise nothing starts, and the message names the folder and what to set. For a folder that a group can write to, use `chmod g-w`.
The administrator cannot save an agreement and needs `--allow-run` for each build.

To take an agreement back, run this command.

```sh
bloodbinder allow books --remove
```

**What can still change?** The agreement does not cover the contents of an outside interpreter such as `sh`.
It excludes what a program such as `env` looks up itself. It also excludes downloads and other files of the site that the program reads.
It does not check the target of a path inside a longer argument or a setting.
A change to a file there can change what runs. Check those files separately.

For one build of your own code, `bloodbinder build --allow-run books` runs whatever is there now.
It shows the command and variable names, asks nothing and saves no agreement. The same option works with `test-extension`.

## An automatic job

After you agree, `allow` prints a fingerprint. Set the environment variable `BOOKS_FINGERPRINT` in the job to that value.
**Keep both the fingerprint and the command where the author of a pull request cannot change them.**
Otherwise that author can run code with the rights and secrets of the job.

```sh
bloodbinder build --allow-run "books=$BOOKS_FINGERPRINT"
```

The fingerprint covers the same files and settings as the agreement. It leaves out the locations of the site and the program on the machine.
Check the interpreter on that machine too. If the fingerprint differs, the build stops before the program runs.
Review the changes before you replace the fingerprint. Never take it from the pull request.

## Where files belong

Put data that belongs with the program beside it in `extensions/books/`. Bloodbinder does not publish that folder.
It checks and runs a private copy outside the project. The program starts in that copy.
Bloodbinder removes the copy after the build. If removal fails, a warning names the copy.

Keep a lasting cache and private data outside the site. A file such as `cache/response.json` inside the site can become public.
If a file for publication appears or changes while programs run, Bloodbinder stops the build and names the file.
Remove unintended files before you build again. **A later build cannot tell who put them there.**
If you saved a page yourself, check the change before you build again.

To read a file of the site, start from `site_folder` in the request, for example to find `index.md`.
Check the real path before reading. A link could lead to a private file outside the site.
Never run code from a file you find this way.

## What the program gets

`run` lists the program first, then each argument separately.
Use an installed tool, an absolute path outside the project or a file such as `./books` in the extension.
The program path cannot contain a `..` part.
Keep scripts in the extension. The release image contains only Bloodbinder. It has no shell or Python for your script.

Bloodbinder sends one line of JSON on standard input and closes it. You can ignore the request, as the example does.
Ignore any fields you do not know.

| Field | Value |
|---|---|
| `interface`, `bloodbinder` | The interface number, currently `1`, and the Bloodbinder version |
| `name`, `settings` | Here, `books` and the contents of `[extensions.books.settings]`, or an empty object |
| `site_folder` | Absolute path of the source folder |
| `language`, `base_url`, `drafts` | Language, base address and whether the build includes drafts |
| `time` | Start of the build, or the time from `--clock`. Use this for repeatable builds |

The program gets a filtered `PATH` and the variables you grant. To pass `BOOKS_TOKEN`, put `env = ["BOOKS_TOKEN"]` in `extension.toml`
and under `[extensions.books]` in `bloodbinder.toml`. Set its value in the environment. Keep secrets out of the settings that `allow` shows.
Use each name once, with ASCII letters, digits and `_`, and no digit first. Do not list `PATH`.
A missing grant, an unset variable or a value outside UTF-8 stops the build.

Bloodbinder checks decoded text, including keys, and numbers as written in answers. A granted value in a page or warning stops the build.
In messages Bloodbinder replaces the value with the variable name before it cuts the text. Each line of a multiline value counts too.
It skips values and lines shorter than 8 characters and warns about short values.
White space at the ends of a value or line makes no difference. **Any other changed form does not match** and can still reach the published site.
This check catches mistakes. It cannot stop a program from sending secrets elsewhere.

## What to write

Write one UTF-8 JSON object per line on standard output. End each line with a line break.
Send any number of pages and warnings. Finish with `done` or `error`, then exit with code 0.

- `{"page":{"path":"dune.md"}}` gives one page. Only `path` is compulsory.
- `{"warning":"Missing price","path":"dune.md"}` gives a warning. You can leave out `path`. With `--strict` the build fails.
- `{"done":true}` tells Bloodbinder that all pages have arrived.
- `{"error":"No catalogue"}` stops the build.

Send other messages to standard error. Bloodbinder shows at most the last 20 lines, only after failure.
It names the extension on each line and cuts its text after 500 characters.

- Write Markdown in `body`. The other optional fields follow [front matter](content.md#front-matter) rules.
  They are `title`, `description`, `date`, `updated`, `draft`, `weight`, `slug`, `template` and `params`.
  Unknown fields fail, including `url`. Check the spelling and the [interface examples](https://github.com/blackfyre/bloodbinder/tree/main/schemas/content-source-1).
  A newer field may need a newer Bloodbinder.
- Use a relative `path` ending in `.md` or `.markdown`. Separate parts with `/`. No part may be empty or start with a dot.
  Backslashes and control characters are errors. The same rules without the ending apply to `folder` in the [settings](settings.md#extensions).
- The pages stay under `books/` unless you set `folder`. Link to the example from `index.md` with `[Dune](books/dune.md)`.
  Two pages with the same path or address stop the build. In templates, `page.file` is empty for a page from a program.
- Only `raw_html = true` under `[extensions.books]` allows raw HTML and the attributes that need it for these pages.
  The setting for the site does not apply to them.

## Limits

| What counts | Limit per source |
|---|---|
| All parts of `run` together | 1,000 characters |
| Extension folder, including hidden entries | 1,000 files and folders together, 50,000,000 bytes. Use ordinary files and folders with UTF-8 names, without links, pipes or devices |
| Time | 60 seconds for each complete line, 10 minutes to finish answering, 5 seconds to exit afterwards |
| Answers | 8 MiB per line, 256 MiB in total, 64 levels in one object |
| Pages, folders and warnings from the program | 50,000 pages, 50,000 folders and 1,000 warnings |
| Values | 100,000 per page, 1,000,000 across all pages |
| Path | 500 characters and 100 folders. Each part of an address can take 255 bytes |
| Start of a line in `body` | 1,000 markers for quotes and lists |
| Messages about pages | 1,000 errors and 1,000 warnings per source. For the text of one page, 10 of each |

The program has its own session without a controlling terminal. It can still write to a terminal device it finds by name.
It can inherit files that the caller of Bloodbinder already had open.

Bloodbinder ends the process group on success, failure and interruption, including `Ctrl-C`, `Ctrl-\`, `SIGTERM` and `SIGHUP`.
A process that leaves the group and starts its own session can keep running. SIGKILL or a crash can leave the program and copy behind.
See [what each failure means](settings.md#extension-errors).
