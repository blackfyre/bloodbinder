---
description: Add a reusable block to a Markdown page and move shortcode calls from Hugo.
weight: 11
---
# Shortcodes

A shortcode is a block that you can call from Markdown. Its template gives the block its HTML.
Bloodbinder comes with no ready-made shortcodes. Your site supplies every shortcode template.
The examples here need a [build from source after version 0.2.0](status.md#shortcodes-and-table-templates).

## A note and a badge

Save these three files in an empty folder. The names after the colons match the filenames in `templates/shortcodes/`.

```markdown {file="index.md"}
# At the workbench

:::note title="Before cutting"

Check **both** measurements.

:::badge label="Metric" /

:::
```

```jinja {file="templates/shortcodes/note.html"}
<aside><strong>{{ shortcode.args.title }}</strong>{{ shortcode.content }}</aside>
```

```jinja {file="templates/shortcodes/badge.html"}
<span class="badge">{{ shortcode.args.label }}</span>
```

Run this command in the folder.

```sh
bloodbinder build --strict
```

Start the [local server](quick-start.md#5-look-at-it) with `--directory public`. Open `/` in your browser.
You should see **Before cutting**, the note with **both** in bold, and **Metric** inside the note.

## Write a call

Start a top-level paragraph in the first column with three colons and the template name, such as `:::note`.
Put each marker on its own line. Leave a blank line between each marker and the surrounding text.
A bare `:::` closes the innermost open shortcode. A separate slash at the end makes a call without a body.
A marker inside code, a list, a quote or a footnote stays text.

Use names and argument keys that start with a lower-case ASCII letter. After that, use lower-case letters, digits or underscores.
Each name can have up to 64 characters. Write arguments as `key="text"` and separate them with spaces or tabs.
Inside quotes, write `\"` for a quote and `\\` for a backslash.

Bloodbinder renders the body as part of the page's Markdown. Links, headings, footnotes and nested shortcodes use their usual rules.
The template gets `page`, `site`, `shortcode.name`, `shortcode.args` and `shortcode.content`.
`page.content` is unavailable while the shortcode template runs.
Arguments are literal text, so `A & B` displays an ampersand and `A &amp; B` displays the entity as text.
The template can place the checked body HTML between tags with `{{ shortcode.content }}`.

Use checked Markdown links in the body for internal references. A destination supplied as an argument goes through template address checks.
Constrain destinations yourself when your site accepts only particular hosts or paths. Keep author text away from `raw` and browser code bindings.
Every published page can call a shortcode in this folder, including [pages from a program](content-sources.md).
Put private template helpers outside `templates/shortcodes/`.

## Limits

A page can contain up to 1,000 calls, with at most 32 open at once.
A call can have up to 32 arguments.
A marker can take up to 8,192 UTF-8 bytes, excluding the line ending.

## Move calls from Hugo

| In Hugo | In Bloodbinder |
|---|---|
| A call with a body using `{{< … >}}` or `{{% … %}}` | Open with `:::note title="Title"` and close with `:::` in a separate paragraph. |
| A call without a body | End the marker with a separate slash, as in `:::badge label="Metric" /`. |
| Positional arguments | Name each value and put it in double quotes, as in `label="Metric"`. |
| A call inside a sentence | Use ordinary Markdown or move the call into its own paragraph. |
| A built-in shortcode such as `figure` | Use a site template, or use the [image template](elements.md#a-picture-with-a-caption) for a picture with a caption. |
| A link made with `ref` or `relref` | Use a Markdown link. Bloodbinder checks its target. |

Create the site template first. Then update the calls and build the site.
Both Hugo delimiters give an error in prose. Put literal examples inside backticks or a fenced code block.

At the start of a top-level paragraph, unescaped `:::` now has a meaning even on sites without shortcode templates.
Write `\:::` for a literal separator, or `\:::note` to show a literal example. Markdown removes the backslash.
If you already have files in `templates/shortcodes/`, review which ones you want pages to call.
