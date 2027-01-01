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

- **A key that is not in this table is an error.** Keys of your own go below `[params]`, which has to be the last part of the
  file: every key below it counts as yours. A `title` there is not the title of the site, and a warning says so when the title is missing above. If you mean a key of
  your own, give it another name.
- **`raw_html`** allows [HTML in pages](markdown.md#html).
- **`theme`** changes the [colours of code](highlighting.md#other-colours-for-code).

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
| `--allow-run NAME` | Lets the program of the extension `NAME` run in this build without the agreement that `bloodbinder allow` keeps. `NAME=FINGERPRINT` does so only when the extension is still the one that had this fingerprint |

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
| `bloodbinder explain FILE` | Says which address and which template a page gets, and why. There is an [example](templates.md#which-template-a-page-gets). With `--source FOLDER`, the page is in this source folder and not in the present one |
| `bloodbinder allow NAME` | Shows what the program of an extension is and what it can do, and asks whether builds may run it. Without this agreement, no build starts it. With `--remove`, it takes the agreement back. `--source FOLDER` is as above |
| `bloodbinder test-extension NAME` | Tests an extension of the site and writes no site: that it works, that it gives the same answers twice, and that the pages of a program fit into the site. A program needs the agreement as in a build, or `--allow-run NAME`. `--source FOLDER` is as above |
| `bloodbinder licences` | Prints the licences of the program and of everything in it |
| `bloodbinder version` | Prints the version |
| `bloodbinder help` | Prints all commands and options |
