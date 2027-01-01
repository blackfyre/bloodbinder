---
description: Which file becomes which page, at which address, and what front matter can say.
weight: 2
---
# Content

A site is a folder. The place of a file in it decides what the file becomes and at which address it is found.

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
  `templates`, `grammars` and `extensions`. The theme file that the [settings](settings.md) name is not published either.
- **`.well-known` and `.nojekyll`**, directly in the source folder, are published. The folder `.well-known` is where other programs look for files such as
  `security.txt`. Everything in it is copied byte for byte, also Markdown files and drafts; only names in it that start with a dot are left out.
- **A file that has to be published under a fixed name,** such as `CNAME` or `robots.txt`, belongs in the source folder and is copied like any other.
- **Links in the file system** are followed when they lead to a file or folder inside the source folder that is published under its own name too. Any
  other link is an error, for example one from `notes.txt` to `.env`. The settings, the theme file, templates,
  grammars and extensions can link to each other, with [stricter rules for extensions](settings.md#extensions) that the site uses.
  They cannot link to a hidden name that the build skips or into an output folder.
- **Folders** can be 100 levels deep.
- **Two sources with one address are an error.** This includes `guide.md` beside a folder `guide` with pages: move the text into
  `guide/_index.md`. Markdown files whose names differ only in capitals, or in how the system stores accents, also give one address.

## Pages from a program

A [content source](content-sources.md) can supply some or all of your pages. Each source puts its pages in one folder.
For example, the program can supply `books/dune.md` while you write `books/_index.md` for the section.
Links, drafts, headings, lists and templates work as for Markdown files.
Only the source's own `raw_html` setting applies to its pages.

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

- **Front matter comes first in the file.** Only empty lines and spaces can stand before it.
- **A page whose first line is `---`** needs a second such line. For a horizontal line at the top of a page, write `***`.
- **Other forms are an error,** so that no draft is published by mistake: front matter in JSON, and `draft: true` between lines such as `----` or without a line before it.
  The message names the line.
- **Front matter behind a heading or other text** is not read. With `draft: true` between two lines `---` it is an error, and with other keys a warning.
- **`draft` below `params`** is a key of your own, and does not make the page a draft. It gives a warning, unless `params` is written in braces.

### YAML and TOML

[YAML](https://yaml.org) and [TOML](https://toml.io) are two ways to write keys and values. This is the same in both:

| YAML | TOML |
|---|---|
| `title: "Saws: a guide"` | `title = "Saws: a guide"` |
| `weight: 2` | `weight = 2` |

**When in doubt, put a text into quotation marks.** TOML always needs them. YAML needs them when the text has a colon with a space behind it, and in some other
cases. When quotation marks solve a mistake, the message shows the line with them.
