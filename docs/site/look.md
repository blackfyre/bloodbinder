---
description: Other colours, words, a footer of your own, and what the head of a page says.
weight: 6
---
# Change the look

The built-in look needs no settings. Change one part of it, and the rest stays.

## Colours

Two files change the colours of the page. The first one loads a style sheet of yours after the built-in one:

```html {file="templates/head.html"}
<link rel="stylesheet" href="{{ site.style }}">
<link rel="stylesheet" href="{{ site.base_path }}own.css">
```

The second one is that style sheet. It lies beside your pages and gives new values to the names of the colours, once for the light scheme and once for
the dark one:

```css {file="own.css"}
:root { --link: #8a2c0d; --soft: #f7f0e6; --tip: #1a5f5a }
@media screen and (prefers-color-scheme: dark) {
  :root { --link: #ffb59a; --soft: #2e2722; --tip: #7fd6cf }
}
```

Each colour has a name that says its job. A name that you leave out keeps its built-in colour:

| Name | Colour of |
|---|---|
| `--page` | the background of the page |
| `--soft` | the background of alerts, of the first row of tables, and of code inside a sentence |
| `--line` | lines: around tables and code, beside quotes, and between the parts of a page |
| `--text` | the text |
| `--quiet` | what is less important: the place of the page, dates, quotes, the footer |
| `--link` | links, the bar beside the present page in the navigation, and the frame around what the keyboard has reached |
| `--note`, `--tip`, `--important`, `--warning`, `--caution` | the title and the bar of an [alert](markdown.md#alerts) of this kind |

- **The colours of code** are not among these names. They come from the [theme](highlighting.md#other-colours-for-code).
- **Check that your colours can be read.** The program does not check the contrast of a style sheet of yours.
- **After a change,** a browser may keep the old `own.css` for some time. The built-in style sheet does not have this problem, because its address,
  `site.style`, changes with its text.
- **To use nothing of the built-in style,** leave out the first line of `templates/head.html`.

## Footer

The footer shows the title of the site. This file puts something else there:

```html {file="templates/footer.html"}
<footer class="footer">Written by Ann</footer>
```

Every other part of the page can be replaced in the same way. The [list of built-in templates](templates.md#the-built-in-templates) has their names.
Check the name of your file when nothing changes: a file with another name is a template that no page uses. When its name is nearly that of a built-in
template, as in `foter.html`, a warning says so.

## One page that looks different

Write a template with a name of your own. This one is like the template for pages, with a line above the text:

```html {file="templates/old.html"}
{% extends "page.html" %}
{% block main %}<p>This page is no longer up to date.</p>
{{ super() }}{% endblock %}
```

A page asks for it in its front matter, with the whole name of the file:

```markdown {file="files.md"}
---
template: old.html
---
# Sharpen a file
```

[Templates](templates.md) describes the language.

## Words

The look has a few words of its own. Change them in `bloodbinder.toml`, for example for a site in Hungarian. A word that you leave out is English:

```toml {file="bloodbinder.toml"}
language = "hu"

[params.words]
navigation = "Navigáció"
contents = "Tartalom"
skip = "Ugrás a szövegre"
updated = "Frissítve"
not_found = "Az oldal nem található"
```

| Word | Without it | Where |
|---|---|---|
| `navigation` | `Navigation` | opens the list of sections on a narrow screen, and is its name for screen readers |
| `contents` | `Contents` | the title of the table of contents |
| `skip` | `Skip to the text` | a link that appears when somebody uses the Tab key |
| `updated` | `Updated` | before the date of the last change |
| `not_found` | `Page not found` | the page for unknown addresses |

With a misspelt name in the left column, the word stays English, and a warning names the words that there are. Words that your own templates use can be there too.
The titles of [alerts](markdown.md#alerts), such as "Note", are always English.

## What the head says about a page

The block `meta` of `base.html` writes, each only when its value is there:

| What | From |
|---|---|
| description | `page.description`, or `site.description` on the home page |
| official address (`canonical`) | `page.absolute_url`, which needs `base_url` |
| Open Graph for previews of links: `og:title`, `og:description`, `og:url`, `og:type`, `og:site_name`, `og:locale` | the page's title, the two above, `article` for a page and `website` for the home page and sections, `site.title`, `site.locale` |

The page `404.html` has none of them. There is no picture for previews yet. To add something, fill the block in a template of yours and keep the rest with
`super()`. This file does it for pages that name an author:

```html {file="templates/page.html"}
{% extends "base.html" %}
{% block meta %}{{ super() }}{% if page.params.author is defined %}<meta name="author" content="{{ page.params.author }}">
{% endif %}{% endblock %}
{% block main %}{% if not page.title_in_content %}<h1>{{ page.title }}</h1>
{% endif %}{{ page.content }}{% endblock %}
```

A page names its author in its front matter:

```markdown {file="saw.md"}
---
params:
  author: Ann
---
# Sharpen a saw
```
