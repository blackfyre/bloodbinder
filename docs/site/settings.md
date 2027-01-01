---
description: The file bloodbinder.toml, all commands and options, and what the messages mean.
weight: 8
---
# Settings and commands

## Settings

Settings are in the file `bloodbinder.toml` in the source folder. The file is optional, and so is every key in it:

```toml {file="bloodbinder.toml"}
title = "Workshop notes"
description = "What I learn about wood"
language = "en"
base_url = "https://example.org/docs/"

[params]
author = "Ann"
```

The form is [TOML](https://toml.io): a text always stands in quotation marks.

| Key | Value | Without it |
|---|---|---|
| `title` | text | the home page takes its title from its heading or the name of the folder |
| `description` | text | empty |
| `language` | code such as `"en"` or `"pt-BR"` | `"en"` |
| `base_url` | address such as `"https://example.org/docs/"` | addresses start at `/` |
| `output` | path of a [folder in the source folder](#which-folder-a-site-can-choose), seen from there | `"public"` |
| `raw_html` | `true` or `false` | `false` |
| `theme` | path of a theme file in the source folder | the built-in colours |
| `extensions` | a table `[extensions.NAME]` for each extension in the folder `extensions/NAME` that the site uses | no extensions |
| `params` | table with your own keys, for your [templates](templates.md) | empty |

- **An unknown top-level key is an error.** Put your own keys below `[params]`. Write the site's keys before the first table.
  A `title` under `[params]` belongs to that table. Bloodbinder warns if the site has no title above it.
- **`raw_html`** allows [HTML in pages](markdown.md#html) from files. Each content source has its own setting.
- **`theme`** changes the [colours of code](highlighting.md#other-colours-for-code).

## Extensions

For each [experimental extension](status.md#extensions), add a table such as `[extensions.books]`.
Its name must match the folder under `extensions/`. Use 1 to 64 characters from `a` to `z`, digits and hyphens, with a letter first.
The build ignores an extension whose table you leave out.

Put `extension.toml` in that folder. Use an ordinary folder and file, without links. The file can take up to 1 MiB.
Set `interface = 1` and choose the `kind`. Unknown keys stop the build.

- For [`functions`](functions.md), name the script in `file` and list its filters in `functions`. Leave the table in `bloodbinder.toml` empty.
- For a [`content-source`](content-sources.md), give the command in `run` and request any environment variables in `env`.
  The table in `bloodbinder.toml` takes the following keys.

| Key | What the site asks for |
|---|---|
| `run` | Set this to `true`. The person who builds must [agree separately](content-sources.md#what-you-agree-to) |
| `env` | List the names of variables to grant, for example `["BOOKS_TOKEN"]`. The default list is empty |
| `folder` | A folder for the pages, such as `"library/books"`. The default is the extension name. It cannot be the site itself |
| `raw_html` | Allow HTML and the attributes that need it for this source only. The default is `false` |
| `settings` | The program's own keys under `[extensions.books.settings]` for `books`. The default table is empty |

## Build

```sh
bloodbinder build FOLDER
```

This makes the site of the source folder `FOLDER`. Without `FOLDER`, the present folder is the source folder. The site is then in the folder `public` inside
it, unless you choose another one.

| Option | Meaning |
|---|---|
| `--out FOLDER` | Writes the site into this folder, seen from the present one. It takes precedence over the setting `output` |
| `--base-url URL` | The address at which the site will be. It takes precedence over the setting `base_url` |
| `--drafts` | Builds drafts too |
| `--strict` | Takes each warning as an error, and then writes nothing. Two warnings can show only after the site is written, and the last line then says so: about what an interrupted build left behind, and about an empty folder that cannot be removed |
| `--clock TIME` | Builds as if it were this time, a date as in front matter. Only the programs of extensions are told the time; nothing else in a site depends on it |
| `--allow-run NAME` | Runs the named program as it stands, once, without asking. Use [`NAME=FINGERPRINT` in an automatic job](content-sources.md#an-automatic-job) |

For identical output, use the same source, program, settings and `--clock` value. Each content source must give the same pages too.

## Messages

A message names the file, the line, what was found and what was expected. This page links to a file that does not exist:

```markdown {file="index.md"}
# Notes

See [my plan](plan.md).
```

```text
index.md:3: error: the link to "plan.md" leads nowhere: the site publishes nothing from plan.md; expected the path of a Markdown file, another file or the folder of a page, seen from the folder of this page
nothing was written: 1 error
```

- **An error** stops the build, and the site stays as it was before.
- **A warning** does not, except with `--strict`.
- **You may need more than one run** to see every error: the program looks for errors in links only when settings, front matter, grammars and the theme have none.

The exit code is 0 when all is well, 1 when something is wrong with the site, and 2 when the command itself is.

## Extension errors

Bloodbinder gives the extension name and a category. It stops before writing the site.

| Category | What happened | What to do |
|---|---|---|
| `settings` | A key, path, grant or function name is wrong | Check the named line in both the description and the settings |
| `version` | Bloodbinder does not support this interface | Use a compatible extension or build of Bloodbinder |
| `not-allowed` | The program lacks a matching agreement | Check the files, paths and settings before you agree again |
| `start` | The script could not load or the program could not start | Check syntax, the interpreter, permissions and required variables |
| `failed` | Lua raised an error or the program reported one | Read its message and check the input |
| `ended` | The program stopped early or returned an error code | Check the error output. Finish with `done` and exit with code 0 on success |
| `timeout` | The program took too long | Flush each line promptly and check for waits |
| `limit` | A limit on work or size stopped the extension | Reduce the work or data. Check the [function](functions.md#limits) or [source](content-sources.md#limits) limits |
| `answer` | A result does not fit the interface | Check the value, field names and JSON lines |
| `secret` | An answer contains a granted value | Remove it from the answer. Check the [limits of detection](content-sources.md#what-the-program-gets) |
| `files` | A file for publication appeared or changed while a program ran | Inspect the named files. Move private data outside the site before the next build |

## The output folder

- **Only the files of earlier builds are changed or removed.** Every other file in the output folder stays as it is, and a warning names it. When such a
  file is at a place that the build needs, that is an error.
- **A file such as `CNAME` or `.nojekyll` belongs in the source folder.** From there it is copied, and no warning names it.
- **`.git` in the output folder** stays as it is too, without a warning, so that the folder can be a copy of the [branch that you publish](publish.md#into-a-branch-of-git).
  No page or file can have an address in a folder `.git`, and such a folder cannot be the output folder.
- **The folder `.bloodbinder`** in the source folder has the list of the files that were written. Keep it, and do not publish it: without it, the next build takes
  the files of the last one for yours.
- **If you use Git, put the output folder into `.gitignore`** when it is inside the source folder. `.bloodbinder` needs no entry: the build writes a `.gitignore` of its own into it,
  unless there is one already, and Git then leaves out the whole folder.
  If you committed `.bloodbinder` before, `git rm -r --cached .bloodbinder` takes it out of the repository and keeps your files.
- **If you copy a source folder, remove `.bloodbinder` from the copy.** Otherwise a build of the copy into the same output folder takes the files of the original's site for its own, and
  changes or removes them.

### Which folder a site can choose

The setting `output` names a folder inside the source folder, and so does `public` without it. The build stops before it writes anything when that folder is

- outside the source folder, also when a link leads there;
- behind a name that begins with a dot, such as `.github`, because tools keep their own files there.

Somebody else may have written the site that you build, so only you can choose another place. Name it on the command line:

```sh
bloodbinder build notes --out FOLDER
```

`--out` takes folders outside the source folder too. Only a path that leads outside through a link *in* the source folder is refused, because that link belongs to the site. Then write
the real path, which the message names.

> [!WARNING]
> Build a site that you do not trust into a new, empty folder. It can bring a list in `.bloodbinder` that calls files in your folder its own, and the build would replace or remove
> those whose content the author of the list knows. It would also remove empty folders that the list names.

### If you change the output folder

The output folder is never read, even when it holds pages of yours. A warning names the folder when there are Markdown files in it.

If you build into another folder than before, an old output folder inside the source folder is still not read. The program knows it from the lists in
`.bloodbinder/`. A warning names it when it holds other files than those that the build wrote. To use such a folder for content, delete what the build
wrote in it, and then the list that the warning names. An old output folder that you renamed or that came from another computer without
`.bloodbinder/` is not known: its files are copied like any others, so remove it. If you make a
folder for content where an old output folder was, remove the list too: until then, a file that is the same as one that the build wrote there is left out
without a warning.

## Other commands

| Command | What it does |
|---|---|
| `bloodbinder explain FILE` | Explains the [address and template](templates.md#which-template-a-page-gets) of a page on disk. It starts no content source. Use `--source FOLDER` to name another source folder |
| `bloodbinder allow NAME` | Shows what would run and asks for your [agreement](content-sources.md#what-you-agree-to). Use `--remove` to take it back. `--source FOLDER` works as above |
| `bloodbinder test-extension NAME` | Tests an extension of the site and writes no site: that it works, that it gives the same answers twice, and that the pages of a program fit into the site. A program needs the agreement as in a build, or `--allow-run NAME`. `--source FOLDER` is as above |
| `bloodbinder licences` | Prints the licences of the program and of everything in it |
| `bloodbinder version` | Prints the version |
| `bloodbinder help` | Prints all commands and options |
