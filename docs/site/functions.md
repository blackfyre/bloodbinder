---
description: Add a filter in Lua and draw a bar from a code block without turning its label into markup.
weight: 11
---
# Functions in Lua

You can add a filter to every [template](templates.md) in your site. This one writes a title in capitals and adds an exclamation mark.
You need a [build with extensions](status.md#extensions). Bloodbinder includes Lua.

## A filter for titles

Save these five files in an empty folder. The name `words` connects the settings to the folder `extensions/words/`.

```toml {file="bloodbinder.toml"}
[extensions.words]
```

```toml {file="extensions/words/extension.toml"}
interface = 1
kind = "functions"
file = "words.lua"
functions = ["shout"]
```

```text {file="extensions/words/words.lua"}
function shout(text)
  return string.upper(text) .. "!"
end
```

```markdown {file="saw.md"}
# Use a saw
```

The last file replaces the template for ordinary pages.

```jinja {file="templates/page.html"}
<h1>{{ page.title | shout }}</h1>
```

Run these commands in the folder.

```sh
bloodbinder test-extension words
bloodbinder build
```

Start the [local server](quick-start.md#5-look-at-it) with `--directory public`. Open `/saw/`. The heading reads **USE A SAW!**

`test-extension` checks that the script defines its functions. It tries sample values twice on fresh pages and compares the answers.
The build tries your actual template.

## What a function gets

Write `page.title | shout`. Lua gets the value on the left first. Any arguments in brackets after the filter follow it.
A call such as `shout(page.title)` is an error in a template.

List at least one function in `functions`. Use each name once. Use ASCII letters, digits and `_`, with no digit first.
Define each name in the script.
A name that another extension or a [built-in filter](templates.md#filters) uses stops the build.

| Value | In Lua |
|---|---|
| Text, number, `true` or `false` | A UTF-8 string, a finite number or a boolean |
| Date | Text as in [front matter](content.md#front-matter) |
| List | A table with keys from 1 to the length, without gaps |
| Map | A table with text keys. Bloodbinder sorts the result by key |

Give the function one entry such as `page.title`. A whole page, the site or an absent value fails.
Use `default` before the function for a value that may be absent.
Lua can represent every integer from −9,007,199,254,740,992 to 9,007,199,254,740,992 exactly.
Pass larger numbers as text if Lua would round them.

Return one value. An empty table gives an empty list. A mixture of keys, a cycle, `nil` or a function fails.
The template [escapes](templates.md#escaping) the result, even if the argument was finished HTML.

## A picture from a code block

You can turn a block marked `bars` into a little chart. Try these files in a **new** folder.

```toml {file="bloodbinder.toml"}
[extensions.chart]
```

```toml {file="extensions/chart/extension.toml"}
interface = 1
kind = "functions"
file = "chart.lua"
functions = ["bars"]
```

````markdown {file="index.md"}
```bars
Oak & ash 80
Pine 40
```

```text
40 < 80
```
````

```text {file="extensions/chart/chart.lua"}
function bars(source)
  local out, y = {}, 0
  local escape = {["&"]="&amp;", ["<"]="&lt;", [">"]="&gt;"}
  for label, size in source:gmatch("([^\n]-) (%d+)\n") do
    local text = label:gsub("[&<>]", escape)
    out[#out+1] = string.format(
      '<text y="%d">%s</text><rect y="%d" width="%s" height="8"/>',
      y+16, text, y+20, size)
    y = y+36
  end
  return '<svg fill="currentColor" height="' .. y .. '">' ..
         table.concat(out) .. '</svg>'
end
```

```jinja {file="templates/code.html"}
{% if code.language == "bars" %}
{{ code.source | bars | raw }}
{% else %}
<pre><code>{{ code.source }}</code></pre>
{% endif %}
```

```sh
bloodbinder test-extension chart
bloodbinder build
```

Serve `public` as before. Open `/`. The bar for **Oak & ash** is twice as wide as the bar for **Pine**.
Bloodbinder warns that `bars` has no [grammar](highlighting.md#a-language-of-your-own). With `--strict` the warning stops the build.
This short template shows other blocks as plain code. To keep their colours, put the
[built-in template](https://github.com/blackfyre/bloodbinder/blob/main/built-in/templates/code.html) between `else` and `endif`.

**Why escape the label first?** The filter `raw` lets the browser read the result as SVG.
Without escaping, a label such as `</text><script>alert(1)</script>` could run a script.
The function replaces `&`, `<` and `>` in the text and accepts only digits for the width.
A [content source](content-sources.md) can supply the block or a value in `params`. Never put either straight through `raw`.

## Limits

Bloodbinder runs Lua 5.1 without access to files, the network, other programs, the environment or the clock.
A script cannot load more code. It needs no agreement. Random numbers start from the same seed in each build.
Each page starts afresh.
Code blocks and [elements](elements.md) share state on that page. Its page template starts afresh again.

| What counts | Limit |
|---|---|
| Extensions with functions in a site | 8. Each can hold many functions |
| Memory for Lua on a page | 64 MiB for each extension with functions |
| Script | 1 MiB, an ordinary file inside the extension, without links or `..` |
| Loading the script and each call | 10,000,000 steps, 200 levels of calls and 262,144 tables |
| All inputs to one call together | About 32,000,000 bytes |
| Lists and maps in an argument or result | 100 levels |
| All results on a page together | About 100,000,000 bytes |
| All templates of a page together | 10,000,000 steps. Each call costs 1,000 steps. After a call, searches in maps also cost steps |

The page totals include the text of the page and its template. A step limit gives no deadline for a page or a site.
When a function fails, the message names the function and the line of the template that called it. Lua may give no line in the script.
See [what each failure means](settings.md#extension-errors).
