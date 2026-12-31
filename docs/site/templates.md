# Templates

Templates turn pages into HTML. They are text files in the folder `templates` of your site, and they are read each time the site is built.
The language resembles Jinja and Twig.

> The command that builds a site does not exist yet. The templates described here are finished and tested, and `bloodbinder explain` works.
> The blocks with templates and commands and the examples of the filters are run by tests. The built-in templates and their style are checked in a browser.

## Which template a page gets

1. The one that its front matter names, as in `template: wide.html`. If there is none of this name, that is an error.
2. Otherwise `home.html` for the home page, `section.html` for a section, and `page.html` for any other page.

A template is first looked for in your folder `templates`, then among the built-in ones. So one file of yours replaces one built-in
template, and the others stay. To see what happens for a page, run this in the folder of the site:

```sh
bloodbinder explain guide/install.md
```

```text
guide/install.md
address: /docs/guide/install/
template: page.html
looked for page.html:
  1. templates/page.html: not there
  2. built-in/page.html: found
```

`--source FOLDER` names the folder of the site when you are somewhere else. The path of the page is always seen from that folder. A folder
stands for its own page, as in `bloodbinder explain guide`.

The built-in templates are:

| Template | For |
|---|---|
| `home.html`, `section.html`, `page.html` | the three kinds of page. Each builds on `base.html` and fills its block `main`. The first two list what lies below the page |
| `404.html` | the page `/404.html`, which most hosts show for an address that does not exist. It is not written when your site has something else at this address. Its `page.title` is the word `not_found`, see below |
| `base.html` | what surrounds every page, with the place of the page above its text. It has the blocks `title`, `meta` and `main` |
| `head.html` | the end of `<head>`: the link to the style sheet |
| `navigation.html` | the list of sections and pages. It includes itself for the sections above the page, with the name `section`. Of a section with more than 100 pages it shows only the present page, and it shows at most 40 levels. A site without sections and with more than 100 pages has no navigation: its home page lists them |
| `contents.html` | the table of contents, for pages with at least two headings. It includes itself, with the name `headings` |
| `footer.html` | the end of every page |
| `code.html` | each code block |

A `base.html` of yours needs the block `main` as long as one of the first four is not yours too, because the built-in ones fill it.

### Words

The built-in templates write a few words of their own. Change them in `bloodbinder.toml`, for example for a site in Hungarian. A word that you leave out is English:

```toml {file="words.toml"}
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

The titles of [alerts](markdown.md#alerts), such as "Note", are always English.

### What the head says about a page

The block `meta` of `base.html` writes, each only when its value is there:

| What | From |
|---|---|
| description | `page.description`, or `site.description` on the home page |
| official address (`canonical`) | `page.absolute_url`, which needs `base_url` |
| Open Graph for previews of links: `og:title`, `og:description`, `og:url`, `og:type`, `og:site_name`, `og:locale` | the page's title, the two above, `article` for a page and `website` for the home page and sections, `site.title`, `site.locale` |

The page `404.html` has none of them. There is no picture for previews yet. To add something, fill the block in a template of yours and keep the rest with
`super()`. This is a `templates/page.html` for pages that name an author:

```html
{% extends "base.html" %}
{% block meta %}{{ super() }}{% if page.params.author is defined %}<meta name="author" content="{{ page.params.author }}">
{% endif %}{% endblock %}
{% block main %}{% if not page.title_in_content %}<h1>{{ page.title }}</h1>
{% endif %}{{ page.content }}{% endblock %}
```

### A style of your own

The style sheet is one file for the whole site. Its address, `site.style`, holds a part of a hash of its text, so a browser never uses an old one after a new build.
To change something, put a style sheet of yours beside your pages and load it after the built-in one, with this file as `templates/head.html`:

```html
<link rel="stylesheet" href="{{ site.style }}">
<link rel="stylesheet" href="{{ site.base_path }}own.css">
```

In `own.css`, for example, other colours for links, one for each scheme:

```css
:root { --link: #8a2c0d }
@media screen and (prefers-color-scheme: dark) { :root { --link: #ffb59a } }
```

The colours of the page are `--page`, `--soft`, `--line`, `--text`, `--quiet` and `--link`. Those of alerts are `--note`, `--tip`, `--important`, `--warning` and
`--caution`. The colours of code come from the [theme](content.md#theme). To use nothing of the built-in style, leave out the first line. Only the built-in
colours are checked for contrast, not yours. A browser may keep an old `own.css` for some time after a change.

The name of a template is its path in the folder `templates`, for example `parts/card.html`. Only files whose name ends with `.html` are templates.

## The example site

The examples are run with these files. Where nothing else is said, an example is the file `templates/page.html`, and the result is the page
`guide/install.md`.

```toml {file="bloodbinder.toml"}
title = "Workshop"
language = "en"
base_url = "https://example.org/docs/"

[params]
author = "Ann"
```

```markdown {file="guide/_index.md"}
---
title: The guide
---
```

```markdown {file="guide/saw.md"}
---
date: 2026-12-30
updated: 2026-12-30
params:
  tags: [wood]
---
# Use a saw
```

````markdown {file="guide/install.md"}
---
title: Install & run
date: 2026-12-31
updated: 2027-01-05T18:05:00+01:00
params:
  tags: [linux, tools]
---
## Download

## Check it {#check}

```sh {file="check.sh" mark="2" .wide}
# "x" is fine
sha256sum -c SUMS
```
````

## The language

`{{ }}` writes a value, `{% %}` holds a tag, and `{# #}` holds a remark that is not written.

```jinja
{# A remark #}
<h1>{{ page.title }}</h1>
{% if page.params.tags is defined %}
<ul>
{%- for tag in page.params.tags %}
<li>{{ loop.index }}: {{ tag | upper }}</li>
{%- endfor %}
</ul>
{% else %}
<p>No tags</p>
{% endif %}
```

```html

<h1>Install &amp; run</h1>

<ul>
<li>1: LINUX</li>
<li>2: TOOLS</li>
</ul>

```

A hyphen, as in `{%-` or `-%}`, removes the white space on that side.

| Part | Written |
|---|---|
| Values | `page.title`, `page.params["my-key"]`, `page.params.tags[0]` |
| Fixed values | `"text"`, `'text'`, `12`, `1.5`, `true`, `false`, `none`, `[1, 2]`, `{a: 1}` |
| Comparisons | `==`, `!=`, `<`, `<=`, `>`, `>=`, `in`, `not in`, `is defined`, `is not defined` |
| Together | `and`, `or`, `not`, brackets; `~` joins texts |
| Conditions | `{% if a %}`, `{% elif b %}`, `{% else %}`, `{% endif %}` |
| Loops | `{% for tag in list %}`, `{% for key, value in map %}`, `{% else %}` for an empty list, `{% endfor %}` |
| Names of your own | `{% set name = value %}`. A name that is set in a loop, a block or an included template ends with it |
| Other templates | `{% include "card.html" %}`, `{% include "card.html" with {title: page.title} %}` |
| Base templates | `{% extends "base.html" %}`, `{% block main %}`, `{% endblock %}`, and `{{ super() }}` for what the base template has in the block |

- **In a condition**, `false`, 0, an empty text, an empty list and an empty value count as no.
- **An unknown name is an error**, with file, line and the nearest known name. For a value that can be missing, write `default` or `is defined`.
- **An empty value is an error** where it would be written, such as `page.date` of a page without a date. Ask first: `{% if page.date %}`.
- **There is no arithmetic**, and there are no functions of your own.

In a loop, `loop` tells where it stands:

| Entry | Meaning |
|---|---|
| `loop.index` | the number of the turn, from 1 |
| `loop.index0` | the same from 0 |
| `loop.first` | whether this is the first turn |
| `loop.last` | whether this is the last turn |
| `loop.length` | the number of turns |

### A base template

What pages have in common stands in one template. Others extend it and fill its blocks.

```jinja {file="templates/base.html"}
<title>{% block title %}{{ site.title }}{% endblock %}</title>
<main>{% block main %}{% endblock %}</main>
```

```jinja
{% extends "base.html" %}
{% block title %}{{ page.title }} - {{ super() }}{% endblock %}
{% block main %}<h1>{{ page.title }}</h1>{% endblock %}
```

```html
<title>Install &amp; run - Workshop</title>
<main><h1>Install &amp; run</h1></main>
```

## The data

Every template has the names `site` and `page`. The template `code.html` also has `code`. "Can be empty" means that the entry is always
there, but has no value on some pages.

### site

| Entry | Value |
|---|---|
| `site.title` | the title in the settings, or else the title of the home page |
| `site.description` | text, from the settings |
| `site.language` | code of the language, for `<html lang="...">` |
| `site.locale` | language and region as `pt_BR`, when `language` is exactly these two, such as `pt-BR`. Can be empty: a region is not guessed |
| `site.base_url` | the base address in the settings with a slash at the end, or an empty text |
| `site.base_path` | its path: `/`, or for example `/docs/`. Put it before the address of a file of yours: `{{ site.base_path }}style.css` |
| `site.style` | the address of the style sheet, for `<link rel="stylesheet" href="...">` |
| `site.params` | your own keys in the settings |
| `site.home` | the home page |
| `site.pages` | all pages with the home page first. A section comes before what it holds |
| `site.files` | the files that belong to no page |

### page

| Entry | Value |
|---|---|
| `page.kind` | `home`, `section` or `page` |
| `page.title` | text |
| `page.title_in_content` | whether the title is a heading in `page.content` already, so that you do not show it twice |
| `page.description` | text, which can be an empty one |
| `page.content` | the finished HTML of the text, with the code blocks. A template for code does not have this entry |
| `page.url` | the address for links, with the path of the base address: `/docs/guide/install/` |
| `page.absolute_url` | the whole address: `https://example.org/docs/guide/install/`. Can be empty: it needs `base_url`, and the page `/404.html` has none |
| `page.date` | date. Can be empty |
| `page.updated` | date. Can be empty |
| `page.weight` | whole number. Can be empty |
| `page.params` | your own keys in the front matter |
| `page.file` | the path in the source folder. Can be empty: a section or a home page may have no file |
| `page.files` | the other files in the folder of the page |
| `page.headings` | the headings, each with those below it |
| `page.heading_count` | the number of all of them |
| `page.parent` | the section that holds the page. Can be empty: the home page has none |
| `page.ancestors` | all sections above the page, from the home page down |
| `page.pages` | the pages directly in a section, in the order of lists |
| `page.sections` | the sections directly in a section, in the order of lists |

`site.home`, `page.parent` and the items of `site.pages`, `page.ancestors`, `page.pages` and `page.sections` are pages with all of these
entries. Two of them are equal when they are the same page.

### Headings and files

| Entry of a heading | Value |
|---|---|
| `level` | 1 to 6 |
| `id` | the identifier, for a link: `#{{ heading.id }}` |
| `text` | the text without markup |
| `headings` | the headings below it |

| Entry of a file | Value |
|---|---|
| `name` | the name without its folder |
| `file` | the path in the source folder |
| `url` | the address for links |

### code

| Entry | Value |
|---|---|
| `code.language` | the language as the page names it, or an empty text |
| `code.id` | the identifier, or an empty text |
| `code.classes` | list of texts |
| `code.attributes` | map of all other attributes, for example `code.attributes.file`. Not every block has each one, so ask with `is defined` or give a `default` |
| `code.html_attributes` | those that belong into a tag, as finished HTML with a space in front: `<pre{{ code.html_attributes }}>` |
| `code.source` | the whole text |
| `code.lines` | the lines |

| Entry of a line | Value |
|---|---|
| `tokens` | the pieces of the line. Each has a `text` and a `class`, such as `tok-keyword`, which is empty for text without a colour |
| `marked` | whether the attribute `mark` names the line |

The texts of all pieces together are the source: each line ends with its line break. Write every piece without white space around it, or
the reader sees and copies other code.

## Examples

### Navigation

A template can include itself. This one shows the whole tree and marks the present page:

```jinja {file="templates/tree.html"}
<ul>
{%- for item in section.sections %}
<li><a href="{{ item.url }}"{% if item == page %} aria-current="page"{% endif %}>{{ item.title }}</a>{% include "tree.html" with {section: item} %}</li>
{%- endfor %}
{%- for item in section.pages %}
<li><a href="{{ item.url }}"{% if item == page %} aria-current="page"{% endif %}>{{ item.title }}</a></li>
{%- endfor %}
</ul>
```

```jinja
<nav>{% include "tree.html" with {section: site.home} %}</nav>
```

```html
<nav><ul>
<li><a href="/docs/guide/">The guide</a><ul>
<li><a href="/docs/guide/install/" aria-current="page">Install &amp; run</a></li>
<li><a href="/docs/guide/saw/">Use a saw</a></li>
</ul>
</li>
</ul>
</nav>
```

To open only the sections above the present page, put the inner `include` into `{% if item == page or item in page.ancestors %}`.

### The place of the page

```jinja
{% for above in page.ancestors %}<a href="{{ above.url }}">{{ above.title }}</a> / {% endfor %}{{ page.title }}
```

```html
<a href="/docs/">Workshop</a> / <a href="/docs/guide/">The guide</a> / Install &amp; run
```

### Table of contents

```jinja
{% if page.heading_count > 1 %}<ul>{% for heading in page.headings %}
<li><a href="#{{ heading.id }}">{{ heading.text }}</a></li>{% endfor %}
</ul>{% endif %}
```

```html
<ul>
<li><a href="#download">Download</a></li>
<li><a href="#check">Check it</a></li>
</ul>
```

### Dates

A date is written as `2026-12-31`, or with its time as `2027-01-05T18:05:00+01:00`. The filter `date` writes it in another form:

```jinja
<time datetime="{{ page.date }}">{{ page.date | date("%d/%m/%Y") }}</time>
<time datetime="{{ page.updated }}">{{ page.updated | date("%Y. %-m. %-d.") }}</time>
```

```html
<time datetime="2026-12-31">31/12/2026</time>
<time datetime="2027-01-05T18:05:00+01:00">2027. 1. 5.</time>
```

| Code | Writes |
|---|---|
| `%Y`, `%y` | the year: 2026, 26 |
| `%m`, `%d` | month and day with two digits |
| `%H`, `%M`, `%S` | hour from 00 to 23, minute and second with two digits |
| `%-m`, `%-d`, `%-H` | month, day and hour without a zero in front |
| `%z`, `%:z` | the time zone: +0100, +01:00 |
| `%%` | a percent sign |

The codes are those of `strftime` in Python and other languages. Codes for names of months and days, such as `%B`, are an error, because the names
depend on the language. A time is shown in the zone in which it was written.

A date such as `2026-12-31` has no time, so the codes for hour, minute, second and time zone are an error for it. When a template gets both
kinds of date, ask with the filter `has_time`:

```jinja
{% for day in [page.date, page.updated] %}
<p>{{ day | date("%d/%m/%Y") }}{% if day | has_time %} at {{ day | date("%H:%M") }}{% endif %}</p>
{%- endfor %}
```

```html
<p>31/12/2026</p>
<p>05/01/2027 at 18:05</p>
```

Where dates are compared or sorted, one without a time counts as the start of its day in UTC.

Dates among your own keys are dates in TOML and text in YAML. The filters `date` and `has_time` take dates only.

### Lines of code with numbers

With this file as `templates/code.html`, all code blocks of the site have numbers:

```jinja {file="templates/code.html"}
<pre{{ code.html_attributes }}><code>
{%- for line in code.lines %}<span class="line{% if line.marked %} marked{% endif %}" data-number="{{ loop.index }}">
{%- for token in line.tokens %}{% if token.class %}<span class="{{ token.class }}">{{ token.text }}</span>{% else %}{{ token.text }}{% endif %}{% endfor -%}
</span>{% endfor -%}
</code></pre>
```

```jinja
{{ page.content }}
```

```html
<h2 id="download">Download</h2>
<h2 id="check">Check it</h2>
<pre><code><span class="line" data-number="1"><span class="tok-comment"># &#34;x&#34; is fine</span>
</span><span class="line marked" data-number="2">sha256sum -c SUMS
</span></code></pre>
```

Show the numbers with a style, such as `.line::before { content: attr(data-number) }`. Then they are not copied with the code.

## Filters

A filter changes a value: `{{ value | filter }}`. Several work from left to right.

| Filter | Does | Example | Result |
|---|---|---|---|
| `date` | writes a date in a form of yours | `{{ page.date \| date("%d.%m.%Y") }}` | `31.12.2026` |
| `default` | gives a value in place of a missing or empty one. With `true` as second argument it also replaces an empty text, an empty list, 0 and `false` | `{{ page.params.author \| default("nobody") }}` | `nobody` |
| `first` | the first item of a list | `{{ page.params.tags \| first }}` | `linux` |
| `has_time` | whether a date has a time | `{{ page.date \| has_time }}` | `false` |
| `join` | joins a list to one text, with an optional text between the items | `{{ page.params.tags \| join(", ") }}` | `linux, tools` |
| `json` | writes a value for a script | `{{ [1, true, none] \| json }}` | `[1,true,null]` |
| `last` | the last item of a list | `{{ page.params.tags \| last }}` | `tools` |
| `length` | the number of items in a list or a map, or of characters in a text | `{{ page.params.tags \| length }}` | `2` |
| `lower` | small letters | `{{ "ÁRVÍZ" \| lower }}` | `árvíz` |
| `raw` | writes a text without escaping. Only for text that you trust | `{{ "<b>" \| raw }}` | `<b>` |
| `replace` | replaces a text by another one, everywhere | `{{ "a-b-c" \| replace("-", "+") }}` | `a+b+c` |
| `reverse` | a list from its end to its start | `{{ [1, 2, 3] \| reverse \| join }}` | `321` |
| `trim` | removes white space at both ends | `{{ " a " \| trim }}` | `a` |
| `upper` | capital letters | `{{ "árvíz" \| upper }}` | `ÁRVÍZ` |
| `url` | makes a value safe as a whole address | `{{ "/a b?x=ű" \| url }}` | `/a%20b?x=%C5%B1` |
| `urlencode` | makes a value safe as one part of an address | `{{ "a & b/c" \| urlencode }}` | `a%20%26%20b%2Fc` |

`json` does not take a page or the site, because they lead to all other pages. Choose what you need: `{{ {title: page.title, url: page.url} | json }}`.

## Escaping

A value is written so that it cannot become markup. How depends on the place where it stands:

| Place | A value |
|---|---|
| between tags | is escaped, so `<` becomes `&lt;`. `page.content` is finished HTML and stays |
| in an attribute with quotation marks | is escaped |
| in an attribute with an address, such as `href` or `src` | is replaced by `#` with a warning when it starts with a scheme that is not known to be harmless, such as `javascript:` |
| in `<script>`, `<style>`, or an attribute for events such as `onclick` | needs the filter `json` or `raw` |
| in the attribute `style` | may have letters, digits, spaces and `# % . , - _`. Anything else needs a filter |
| in `srcdoc` | is an error, except finished HTML at the start of the attribute |
| in an attribute without quotation marks, or elsewhere in a tag | is an error. Only a whole number may be in the name of a tag: `<h{{ heading.level }}>` |

```jinja
<h1>{{ page.title }}</h1>
<script>const title = {{ page.title }}</script>
```

```text
templates/page.html:2: error: this value is inside `<script>`, where escaping for HTML does not protect; expected the filter `json`, as in `{{ value | json }}` (in the page guide/install.md and 1 more page)
```

```jinja
<script>const title = {{ page.title | json }}</script>
```

```html
<script>const title = "Install \u0026 run"</script>
```

**Attributes that a library runs as code are not recognised.** Some libraries in the browser read attributes such as `x-on:click`, `@click`, `:class`,
`v-html` or `hx-on` and run what is in them. The program does not know these names. It escapes a value there as in any other attribute, and
**that does not protect**: text from a page could run as a script. Do not put values into such attributes. Put them into an attribute that
your libraries do not read, such as `data-title`, and read them from there.

A template is trusted: what you write in it is not checked for scripts. The filter `raw` turns the protection off for one value.

## Limits

A build stops with file and line when a template never ends or takes too much: 50 templates inside each other through `include`, 300 levels of tags,
blocks and templates together, 10,000,000 steps for a page, 100 MB for a page, and about 32 MB for a value that a template makes.

A message about a template names the first page on which it came up, and how many more pages have it.
