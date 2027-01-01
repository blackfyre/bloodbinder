---
description: Change the HTML for an image, link, heading or quote without replacing the whole page.
weight: 10
---
# Templates for Markdown elements

You can give each picture a caption without changing the rest of the page.
Use a [build with extensions](status.md#extensions). You need no settings or program of your own.

## A picture with a caption

Save these three files in an empty folder.

```markdown {file="index.md"}
![A red circle](dot.svg "The record button")
```

```xml {file="dot.svg"}
<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32">
  <circle cx="16" cy="16" r="14" fill="red"/>
</svg>
```

```jinja {file="templates/markdown/image.html"}
{% if element.alone and element.title %}<figure>{% endif -%}
<img src="{{ element.url }}" alt="{{ element.text }}"{{ element.html_attributes }}>
{%- if element.alone and element.title %}
<figcaption>{{ element.title }}</figcaption>
</figure>
{% endif %}
```

Run this command in the folder.

```sh
bloodbinder build --strict
```

Start the [local server](quick-start.md#5-look-at-it) with `--directory public`. Open `/` in your browser.
You should see a red circle with **The record button** underneath. The alternative text is **A red circle**.
The template adds a caption only to a picture with a title that stands alone.

## Choose a template

Put the file in `templates/markdown/`. Bloodbinder uses it for every matching element, including those inside other elements.
Without a file, that element keeps its usual HTML. A warning names an unused file such as `picture.html`.

| File | What `element` has for this kind |
|---|---|
| `image.html` | `url`, alternative `text`, `title`, `width` and `height` as text, and `alone` for a picture on its own |
| `link.html` | `url`, `title`, `content` and `external`. A relative link to a page has `external` set to `false` |
| `heading.html` | `level` from 1 to 6, plain `text` and `content` |
| `quote.html` | `content` and `kind`. An ordinary quote has an empty kind. An [alert](markdown.md#alerts) has a kind such as `note` |

Each template also gets [`page` and `site`](templates.md#the-data). The page text is still under construction, so `page.content` is unavailable.
For a code block, use [`templates/code.html`](templates.md#code). Tables have no template of their own.

## Keep the links and attributes

Bloodbinder checks links, addresses, attributes and picture sizes before your template runs.
`element.url` already includes the path of the base address for a link to a page.
A missing title or unknown size gives empty text.

`element.content` is finished HTML. Write `{{ element.content }}` without `raw`.
For a link inside a heading inside a quote, Bloodbinder writes the link first, then the heading, then the quote.
An alert gives you its body without the title. The template supplies the title if you want one.

Every element has these four entries.

- `element.id` holds the identifier. Keep `id="{{ element.id }}"` on headings. Without it, links and the table of contents can break. Bloodbinder warns you.
- `element.classes` lists the class names. Join them with spaces for `class`.
- `element.attributes` is a map of other attributes. Test for a particular key with `is defined`.
- `element.html_attributes` gives you the attributes ready to put inside a tag, with a space before each.
  They include known picture sizes. Write the identifier and classes separately.

The example leaves out identifiers and classes. Add them if your pictures use them.
Bloodbinder drops the last line break of an image or link template so that no space appears before punctuation.
The usual [template limits](templates.md#limits) apply.
