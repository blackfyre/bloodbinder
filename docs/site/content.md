# Content

A site is a folder. The place of a file in it decides what the file becomes and at which address it is found.

`bloodbinder build FOLDER` makes the site of a folder. The example below is one of the program's tests.

## An example

This folder holds pages, a section, a page with its own picture, and other files:

| In the folder | Becomes | Address |
|---|---|---|
| `index.md` | the home page | `/` |
| `about.md` | a page | `/about/` |
| `bloodbinder.toml` | the settings | not published |
| `files/data.csv` | a copy | `/files/data.csv` |
| `guide/_index.md` | the page of the section `guide` | `/guide/` |
| `guide/Első Lépés.md` | a page in that section | `/guide/első-lépés/` |
| `guide/install.md` | a page in that section, with an address part of its own | `/guide/setup/` |
| `guide/plan.md` | a draft | not published |
| `notes/` | a section without a file of its own | `/notes/` |
| `notes/monday.md` | a page in that section | `/notes/monday/` |
| `templates/footer.html` | a part of the look | not published |
| `trip/index.md` | a page in a folder of its own | `/trip/` |
| `trip/map.png` | a copy beside that page | `/trip/map.png` |

Four of these files need more than plain text:

```toml {file="bloodbinder.toml"}
title = "Notes"
```

```markdown {file="guide/_index.md"}
---
title: The guide
weight: 1
---
Start with the first page.
```

```markdown {file="guide/install.md"}
---
slug: setup
---
# Install it
```

```markdown {file="guide/plan.md"}
+++
draft = true
+++
```

## Files and folders

- **A Markdown file is a page.** Its name ends with `.md` or `.markdown`. Its address is its path without the extension and with a slash at the end.
- **In an address**, letters are small and white space is a hyphen. Accents stay. Links to it are percent-encoded.
- **The home page** is `index.md` or `_index.md` in the source folder. Without one, the program makes a home page.
- **A folder with `index.md`** is one page that owns every file in the folder and below it. They are published beside the page under their
  own names. A second Markdown file in it is an error.
- **Any other folder that contains pages** is a section, also when the pages are deeper inside. `_index.md` gives its page a title and text.
  Without it, the title comes from the folder's name.
- **Any other file** is copied to the same path, byte for byte. Its name keeps its capitals and spaces.
- **Not published:** names that start with a dot, with the two exceptions below, the output folder, and in the source folder itself `bloodbinder.toml` and the folders
  `templates`, `grammars` and `extensions`. The theme file that the settings name is not published either.
- **`.well-known` and `.nojekyll`**, directly in the source folder, are published. The folder `.well-known` is where other programs look for files such as
  `security.txt`. Everything in it is copied byte for byte, also Markdown files and drafts; only names in it that start with a dot are left out.
- **Links in the file system** are followed when they lead to a file or folder inside the source folder that is published under its own name too. Any
  other link is an error, for example one from `notes.txt` to `.env`. The settings, the theme file, templates,
  grammars and extensions can be links to each other, because they are not published. They cannot be links to a name with a dot that is not published, or into an output folder.
- **Folders** can be 100 levels deep.
- **Two sources with one address are an error.** This includes `guide.md` beside a folder `guide` with pages: move the text into
  `guide/_index.md`. Markdown files whose names differ only in capitals, or in how the system stores accents, also give one address.

## Building

```sh
bloodbinder build FOLDER
```

The site is then in the folder `public` inside `FOLDER`. Without `FOLDER`, the present folder is built.

| Option | Meaning |
|---|---|
| `--out FOLDER` | Writes the site into this folder, seen from the present one. It takes precedence over the setting `output` |
| `--base-url URL` | The address at which the site will be. It takes precedence over the setting `base_url` |
| `--drafts` | Builds drafts too |
| `--strict` | Takes each warning as an error, and then writes nothing. Two warnings can show only after the site is written, and the last line then says so: about what an interrupted build left behind, and about an empty folder that cannot be removed |
| `--clock TIME` | Builds as if it were this time, a date as in front matter. Nothing in a site depends on the time yet, so it changes nothing |

When a page, a template, a grammar or a setting has an error, the output folder stays as it was. The exit code is 0 when all is well, 1 when something is
wrong with the site, and 2 when the command itself is.

- **Only the files of earlier builds are changed or removed.** Every other file in the output folder stays as it is, and a warning names it. A file that has to be
  published with the site, such as `CNAME` or `.nojekyll`, belongs in the source folder: from there it is copied.
- **`.git` in the output folder** stays as it is too, without a warning, so that the folder can be a copy of the branch that you publish.
  A page cannot have an address in `.git`.
- **The folder `.bloodbinder`** in the source folder has the list of the files that were written. Keep it, and do not publish it: without it, the next build takes
  the files of the last one for yours. If you use Git, `.bloodbinder` belongs in `.gitignore` together with the output folder.

The output folder is never read, even when it holds pages of yours. A warning names the folder when there are Markdown files in it.

If you build into another folder than before, an old output folder inside the source folder is still not read. The program knows it from the lists in
`.bloodbinder/`. A warning names it when it holds other files than those that the build wrote. To use such a folder for content, delete what the build
wrote in it, and then the list that the warning names. An old output folder that you renamed or that came from another computer without
`.bloodbinder/` is not known: its files are copied like any others, so remove it. If you make a
folder for content where an old output folder was, remove the list too: until then, a file that is the same as one that the build wrote there is left out
without a warning.

## Front matter

A page can start with settings of its own: YAML between two lines `---`, or TOML between two lines `+++`.

| Key | Value | Meaning |
|---|---|---|
| `title` | text | Without it, the first level-one heading that is not in a quote or a list is the title, or else the name of the file |
| `description` | text | A summary |
| `date` | date | When the page was written. Lists show the newest first |
| `updated` | date | When it was last changed |
| `draft` | `true` or `false` | A draft is left out unless you ask for drafts |
| `weight` | whole number | Pages with a weight come first in lists, the smallest number at the top. 0 is a weight |
| `slug` | text | Replaces the page's own part of the address |
| `url` | text | Replaces the whole address, for example `/about/` or `/old/page.html`. It does not include the path of the base address |
| `template` | text | The template for this page |
| `params` | map | Your own keys, for your templates |

- **An unknown key** gives a warning. Templates find it among the page's `params`.
- **A date** is `2026-12-31`, `2026-12-31T18:30` or `2026-12-31T18:30:00+01:00`. Without an offset it is UTC on every machine. Parts of a second are
  left out.
- **Dates among your own keys** are dates in TOML and text in YAML, because YAML has no dates.
- **`slug` and `url` of a section** also change the addresses of the pages in it. Its other files stay at their paths. The `url` of a
  section cannot end with `.html`.
- **A draft section** leaves out everything in its folder. The home page cannot be a draft.
- **Lists** order pages by `weight`, then by `date`, then by title. Capitals and accents do not count in that order; the alphabet of a single
  language is not followed.

A page whose first line is `---` needs a second such line. For a horizontal line at the top of a page, write `***`.

## Settings

`bloodbinder.toml` in the source folder is optional. A key that is not in this table is an error.

| Key | Value | Without it |
|---|---|---|
| `title` | text | the home page takes its title from its heading or the name of the folder |
| `description` | text | empty |
| `language` | code such as `"en"` or `"pt-BR"` | `"en"` |
| `base_url` | address such as `"https://example.org/docs/"` | addresses start at `/` |
| `output` | path of a folder, seen from the source folder | `"public"` |
| `raw_html` | `true` or `false` | `false` |
| `theme` | path of a theme file in the source folder | the built-in colours |
| `params` | table with your own keys | empty |

What `raw_html` allows is described in [Markdown](markdown.md#html). `theme` is described [below](#theme).

## Grammars

A grammar describes a language, so that code in it gets colours. Each file in the folder `grammars` whose name ends with `.xml` is one, in the
[XML format of Chroma](https://github.com/alecthomas/chroma/tree/v3.1.1/lexers/embedded). This one is for recipes:

```xml {file="grammars/recipe.xml"}
<lexer>
  <config>
    <name>Recipe</name>
    <alias>rcp</alias>
  </config>
  <rules>
    <state name="root">
      <rule pattern="#[^\n]*"><token type="CommentSingle"/></rule>
      <rule pattern="\d+"><token type="LiteralNumber"/></rule>
      <rule words="mix bake" suffix="\b"><token type="Keyword"/></rule>
      <rule pattern="\w+|\s+|."><token type="Text"/></rule>
    </state>
  </rules>
</lexer>
```

- **A code block** uses it with `recipe` or `rcp` behind the fence.
- **A grammar with the `<name>` of one that comes with the program** replaces it, also where other languages use it. Capitals do not count.
  Its aliases replace the old ones too, so list all that your pages use. If another language needs a state of the old grammar that the new one does not
  have, the build has an error that names the grammar of that language and the state.
- **A name or alias that leads to another grammar** gives a warning.
- **A faulty grammar is an error** with file, line and reason, also when no page uses it.
- **Other files** in the folder are not read, so a licence can stand beside a grammar.

## Theme

`theme` names a text file with the colours of code. Each line has a class, its colour in the light scheme and its colour in the dark one:

```text {file="colours.txt"}
# class     light    dark
background  #ffffff  #16181d
text        #1f2328  #e6e6e6
comment     #59636e  #9aa4b2
keyword     #a0111f  #ff8a80
```

- **`background` and `text`** are needed. The other classes are `comment`, `keyword`, `string`, `number`, `type`, `function`, `property`, `variable`,
  `operator`, `inserted` and `deleted`. Without a line they look like `text`.
- **`marked`** is the background of marked lines. Without it, only the bar beside them shows that they are marked.
- **A line that starts with `#`** is a remark.
- **A colour that is hard to read is an error:** each needs a contrast of at least 4.5 to 1 against `background` and `marked`, in both schemes.

The theme is for code. The colours of the page around it change only with a [style sheet of your own](templates.md#a-style-of-your-own).
