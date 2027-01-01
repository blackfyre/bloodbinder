---
description: What works, what does not yet, and what was never tried.
weight: 13
---
# What works and what does not yet

Version 0.3.0 adds [shortcodes and table templates](#shortcodes-and-table-templates). See [what changed for existing sites](#changed-since-version-020).

> [!WARNING]
> Bloodbinder is written in [Blood](https://github.com/anomalyco/blood), a language in early pre-alpha. Blood promises no compatibility before its
> version 1.0, and the part of it that keeps programs from damaging their own memory has known gaps. A crash or a wrong page is possible. Keep a copy of
> your source folder, and look at the site before you publish it.

## What works

- **A site from a folder** of Markdown, with sections, page folders, drafts and your own order: [content](content.md).
- **Markdown** with tables, footnotes, alerts, attributes and checked links: [Markdown](markdown.md).
- **Code in colours** for 241 languages, in light and dark, without a script. A file adds a language or changes the colours: [highlighting](highlighting.md).
- **A built-in look** for narrow and wide screens and for the keyboard. You can [change it](look.md) or replace it with
  [templates](templates.md).
- **Builds that keep the old site** when there is an error, and that touch only their own files: [the output folder](settings.md#the-output-folder).
- **Messages** that name the file, the line where there is one, and what was expected: [messages](settings.md#messages).

## Extensions

These features appeared in version 0.2.0. Extension interfaces remain experimental and may change.

- [Give pictures captions](elements.md) or change how links, headings and quotes look. Check any files you already have in `templates/markdown/`.
- [Add a filter in Lua](functions.md) or draw a chart from a code block.
- [Make pages with a program](content-sources.md). Read the program before you agree to run it. Bloodbinder does not limit what it can do.

## Shortcodes and table templates

Version 0.3.0 can use [shortcodes](shortcodes.md) and [a template for tables](elements.md#a-table-with-a-caption).
The site supplies every shortcode template. Feeds are still planned for [phase 3](#what-does-not-work-yet).

## Changed since version 0.2.0

- **A top-level paragraph starting with unescaped `:::` reserves that prefix for a shortcode marker.** Write `\:::` for literal colons.
- **Hugo notation in prose gives an error.** Put literal examples in code. The [migration table](shortcodes.md#move-calls-from-hugo) shows how to move calls.
- **An existing `templates/markdown/table.html` now renders every Markdown table.** Move a helper from that path and update its includes.
- **Pages can call templates in `templates/shortcodes/`.** Review which files belong there and move private helpers elsewhere.
- **Local template faults can stop a build before programs start.** This includes syntax errors in selected shortcode or table templates and their literal dependencies.

## Changed since version 0.1.2

- **A template in `templates/markdown/` can now change your pages.** Check any `image.html`, `link.html`, `heading.html` or `quote.html` already there. An unknown name in that folder gives a warning, which fails a build with `--strict`.
- **An image with a footnote reference keeps its `<p>`.** Attributes on the line below go on the paragraph or list item that holds the image and reference. The footnote's link back stays in the same paragraph as the note text.
- **The build keeps `.bloodbinder/` out of Git.** It writes a `.gitignore` inside the folder if it can and leaves an existing one alone. If you already committed the folder, run `git rm -r --cached .bloodbinder`. This keeps your local files.
- **Two first builds can meet when they create `.bloodbinder/`.** The second build checks the new folder again. It can go on or report that the other build is running.
- **Messages escape signs that GitHub Actions could read as commands.** This can change the spelling of a name in a build log.

The [output folder rules from 0.1.2](#changed-since-version-011) still apply. Bloodbinder checks them before it starts a content source.

## Changed since version 0.1.1

**If you build sites that you did not write, do not use version 0.1.0 or 0.1.1 any more.** There, the settings of a site or a link in it could make the build write outside the source folder.

- **The setting `output` takes only folders inside the source folder**, and none behind a name that begins with a dot. The same holds for `public` when it is a link. If your settings name another
  folder, the build now stops and writes nothing. Remove `output` from the settings and name the folder on the command line, with `--out FOLDER`:
  [which folder a site can choose](settings.md#which-folder-a-site-can-choose).
- **`--out` works as before**, except for a path that leads through a link in the source folder to a place outside it. Write the real path instead.
- **A list of written files that names a file in a folder `.git` stops the build.** No version of Bloodbinder writes such a list.

One thing is still open: with `--out` to a folder that already holds other files, a site from a stranger can replace or remove files whose content the stranger knows. Use a new, empty folder for
such a site.

## Changed since version 0.1.0

Two things that version 0.1.0 accepted are an error now, and the site is not written until they are corrected:

| Error | Write instead |
|---|---|
| `draft: true` or `Draft: yes` behind a heading or other text, directly below a line `---` or between two of them. Version 0.1.0 published such a page | Move the front matter to the start of the file. If the line is text, write `***` in place of `---`, or put an example into a code block |
| A misspelt name in a part of a template that no page runs, such as `page.titel` in an `{% if %}` that is never true | Correct the name. For one that can be missing, ask with `is defined` or give a `default` |

These are new warnings, so they stop a build with `--strict`:

- Other keys of front matter, such as `title:`, between two lines `---` behind a heading or other text. Write the same as for a draft.
- `draft` below `params` in YAML. It does not make the page a draft: put it beside `params`.
- An identifier of yours that raw HTML on the page has too, or that is `page:text`. Write another one.

The pages can differ in two places. Of more than 100 sections beside each other, the navigation shows only the one that holds the page; if you have a copy of the built-in `base.html` and so many
sections, copy it again. A heading gives way when raw HTML on the page has its identifier, so a link to it can need the end `-1`.

## What does not work yet

The phases are those of the [plan](https://github.com/blackfyre/bloodbinder/blob/main/docs/roadmap.md). They have no dates.

| Missing | Planned for |
|---|---|
| Tags and categories; feeds; a sitemap; lists on several pages; related pages; data files; menus of your own | phase 3, Blog |
| Smaller copies of pictures and other image processing; preview pictures for links; joining and shrinking style sheets | phase 4, Assets and images |
| One site in several languages; titles of alerts, and names of months and days, in other languages than English | phase 5, Languages |
| A preview in the browser that follows your changes | phase 6, Authoring |

Search in the site, mathematics, built-in diagrams from text and themes as packages have no phase yet. Checks and build steps of your own wait until a site needs them.

## Where it runs

- **Linux on x86-64.** The program is one file and needs nothing else. It is tried in bare images of Debian 13 and Alpine.
- **Not on macOS and Windows.** The release also has a file with a container image, but nobody has tried it there.
- **Not on ARM processors.** There is no such program yet.

## What was not tried

- **Browsers other than Chromium.** The look is checked in Chromium, with an automatic check for accessibility. No person has tried it with a screen
  reader.
- **Real hosts.** The pages were served by small web servers on one computer.
- **Unusual disks.** Full disks, power failures and network disks are only simulated in tests, and so are disks that
  take capitals and small letters for the same.
- **Very large sites.** The largest that was measured had 2,000 pages of ordinary length, or 8,000 of two lines.

## How these pages are checked

Bloodbinder makes these pages itself. Every change to the project builds them with `--strict`, runs the [quick start](quick-start.md) in a bare system,
and runs the examples that show a result.

If you find a fault, [report it](https://github.com/blackfyre/bloodbinder/issues). For a fault that could harm somebody, use the
[private way](https://github.com/blackfyre/bloodbinder/blob/main/SECURITY.md).
