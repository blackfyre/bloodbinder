---
description: Tables, alerts, attributes, code, footnotes, images and links.
weight: 3
---
# Markdown

Pages are written in Markdown: [CommonMark 0.31.2](https://spec.commonmark.org/0.31.2/) with the additions on this page. Where our result
differs from CommonMark on purpose, [this list](https://github.com/blackfyre/bloodbinder/blob/main/docs/commonmark.md) names the example and the
reason.

> [!NOTE]
> Behind each example is the HTML that it gives. You do not need it to write pages. It helps with templates and styles of your own.

## Tables, strikethrough, tasks and addresses

As on GitHub:

```markdown
| Tool | Price |
|------|------:|
| Saw  |    12 |

- [x] ~~Buy~~ Borrow a saw
- [ ] Read https://example.org
```

```html
<div class="table" tabindex="0"><table>
<thead>
<tr>
<th>Tool</th>
<th align="right">Price</th>
</tr>
</thead>
<tbody>
<tr>
<td>Saw</td>
<td align="right">12</td>
</tr>
</tbody>
</table></div>
<ul>
<li class="task"><label><input type="checkbox" disabled checked> <del>Buy</del> Borrow a saw</label></li>
<li class="task"><label><input type="checkbox" disabled> Read <a href="https://example.org">https://example.org</a></label></li>
</ul>
```

The element around a table scrolls it when it is wider than the page. `tabindex="0"` there and at code lets the keyboard scroll too.

A row with more cells than the table has columns gives a warning, because the cells that are too many are not shown.
To change the HTML, use [a table template](elements.md#a-table-with-a-caption).

## Alerts

A quote whose first line is `[!NOTE]`, `[!TIP]`, `[!IMPORTANT]`, `[!WARNING]` or `[!CAUTION]`, and nothing else, is an alert:

```markdown
> [!TIP]
> Sharpen the saw first.
```

```html
<div class="alert alert-tip">
<p class="alert-title">Tip</p>
<p>Sharpen the saw first.</p>
</div>
```

The title is always the English word. Another word in its place gives a warning and an ordinary quote.

## Headings

Each heading has an identifier, made from its text as GitHub does it. A second heading with the same text gets a number:

```markdown
## Cut the *board*
## Cut the board
```

```html
<h2 id="cut-the-board">Cut the <em>board</em></h2>
<h2 id="cut-the-board-1">Cut the board</h2>
```

The same holds when raw HTML on the page has the identifier already. An identifier of your own that is used twice gives a warning, and so does `page:text`, which
the built-in templates use. Identifiers in your own templates are not compared with those of a page.

## Attributes

Braces give an element an identifier with `#`, classes with `.`, and attributes with `name=value` or `name="some words"`. They stand:

- for a **heading** at the end of its line;
- for an **image** directly behind it;
- for a **code block** on the line of the fence, behind the language;
- for a **paragraph, list, table, quote or alert** on a line of their own directly below it. This place also works for the other three.

```markdown
## Safety {#safety .wide}

Wear glasses.
{.important lang=en}

- Gloves
- Glasses
{#gear}

See ![a saw](saw.jpg){width=300} here.
```

```html
<h2 id="safety" class="wide">Safety</h2>
<p class="important" lang="en">Wear glasses.</p>
<ul id="gear">
<li>Gloves</li>
<li>Glasses</li>
</ul>
<p>See <img src="/guide/saw.jpg" alt="a saw" width="300" height="150"> here.</p>
```

These attributes are possible:

| Element | Attributes |
|---|---|
| every one | `title`, `lang`, `dir`, `role`, `hidden`, `translate`, `tabindex`, `align`, `itemprop`, `itemscope`, `itemtype`, `itemid`, `itemref`, and names that start with `aria-` |
| image | also `width`, `height`, `loading`, `decoding`, `fetchpriority`, `sizes` |
| list | also `start`, `reversed`, `type` |
| quote | also `cite` |
| code block | any name. Those that are not in the first row are for templates and do not become attributes in the page |

The address in `cite` is written as it is: it is neither checked nor led to a page.

A name that starts with `data-` needs `raw_html = true`, because some libraries in the browser run what is in such an attribute. Without the setting it
is left out with a warning. A code block keeps it for templates, and the warning says that it is not in the page. An address that could run
a script, and a name with `.`, `:` or `@`, are left out there too.

Any other attribute is left out with a warning, above all those that could run a script:

```markdown
Text
{.a onclick="alert(1)"}
```

```html
<p class="a">Text</p>
```

```text
guide/example.md:2: warning: the attribute `onclick` is left out, because it could run a script. Attributes of any kind need `raw_html = true` in bloodbinder.toml
```

## Code

The word behind the fence is the language. `file` shows a name above the code, and `mark` marks lines: single ones and ranges, counted from 1.
Each line is an element of its own, whatever the language is:

````markdown
```json {file="saw.json" mark="2"}
{
  "teeth": 24
}
```
````

```html
<div class="code"><p class="code-file">saw.json</p><pre tabindex="0"><code class="language-json"><span class="line">{
</span><strong class="line marked">  <span class="tok-keyword">&#34;teeth&#34;</span>: <span class="tok-number">24</span>
</strong><span class="line">}
</span></code></pre></div>
```

- **The language** can be the name of a grammar, one of its short names such as `js`, or the end of a file name such as `yml`. Capitals do not count.
  The [list of languages](languages.md) has the names. A file in the folder `grammars` [adds or replaces one](highlighting.md#a-language-of-your-own).
- **Without a language, or with `text`,** code has no colours.
- **A marked line** is a `<strong>`. The built-in style shows a bar beside it, also when the line is empty and when the reader's own colours replace those of
  the page. Copying takes only the code.
- **A line in `mark` that does not exist** gives a warning, and so does anything that is no line. The other lines are marked.
- **Code that a grammar cannot get through** within a fixed limit of work is shown without colours, with a warning that names the grammar. No text is lost.

An unknown language gives a warning, and the code is shown without colours:

````markdown
```jsn
24
```
````

```html
<div class="code"><pre tabindex="0"><code class="language-jsn"><span class="line">24
</span></code></pre></div>
```

```text
guide/example.md:1: warning: there is no grammar for the language `jsn`, so this code has no colours; expected a known language such as `js`, `json`, `jsx`, or `text` for code without colours. A file in the folder `grammars` adds a language
```

## Footnotes

A footnote is defined on a line of its own anywhere on the page. Further paragraphs are indented by four spaces. Notes get their numbers in the
order in which the text refers to them, and stand at the end of the page:

```markdown
Measure twice.[^why]

[^why]: Wood does not grow back.

    Neither do fingers.
```

```html
<p>Measure twice.<sup id="fnref:1"><a href="#fn:1" class="footnote" role="doc-noteref">1</a></sup></p>
<section class="footnotes" role="doc-endnotes">
<ol>
<li id="fn:1">
<p>Wood does not grow back.</p>
<p>Neither do fingers. <a href="#fnref:1" class="footnote-back" role="doc-backlink">↩︎</a></p>
</li>
</ol>
</section>
```

A name can be any word or number without quotes, spaces and the signs ``[ ] { } < > | = \ ` ``. A name with any of these makes no footnote:
CommonMark reads `[^two words]: text` as the definition of a link. Capitals in a name do not count.

A reference without a definition stays as it is written, with a warning. There is also a warning when a note is defined twice or never used.

## Images

An image that is alone in its paragraph is written without the paragraph around it:

```markdown
![A saw](saw.jpg)
```

```html
<img src="/guide/saw.jpg" alt="A saw" width="600" height="300">
```

- **The width and height are those of the picture**, so that a browser keeps its place free and the text does not jump when the picture arrives. They are read
  from PNG, JPEG, GIF and WebP files, and from SVG files that state both in a unit that does not depend on the page. A JPEG or PNG
  picture that lies on its side counts as it is shown. A resolution in the Exif data, by which some browsers show a picture smaller, is not taken into account.
- **A width or height of your own** stays. When it is a number of pixels, the other one is added, so that the picture keeps its shape.
- **No size** is added to a picture on another server, to one with `#` in its address, or in raw HTML.
- **A file that is clearly broken**, such as an empty one, gives a warning.
- **A style sheet of your own** needs `height: auto` for `img` when it limits the width, as the built-in one does. Otherwise the picture loses its shape.

## Links

A link to another file of the site is written as the path of that file, as seen from the page. It works in an editor and on GitHub too, and the
built page gets the right address. This example is on the page `guide/example.md`:

```markdown
See [how to start](start.md#install), [the plan](../files/plan.pdf),
[the guide](./) and [about us](/about.md).
```

```html
<p>See <a href="/guide/start/#install">how to start</a>, <a href="/files/plan.pdf">the plan</a>,
<a href="/guide/">the guide</a> and <a href="/about/">about us</a>.</p>
```

- **A path** leads to a Markdown file, another file, or a folder that has a page. With `/` at the start it begins at the source folder. Then
  the address of a page, such as `/about/`, works too, without the path of the base address. If a file or folder has that name, the link leads there.
- **What follows `#`** has to be the identifier of a heading or another element of that page. For files that are no pages it is not checked.
- **Spaces** in a path are written `%20`, or the whole path stands between `<` and `>`. A `#`, `?` or `%` in the name of a file is written `%23`, `%3F`
  or `%25`.
- **A link to a draft that is left out is an error**, and the message says that it is a draft.
- **A link that leads nowhere is an error**:

```markdown
[Next](next.md)
```

```text
guide/example.md:1: error: the link to "next.md" leads nowhere: the site publishes nothing from guide/next.md; expected the path of a Markdown file, another file or the folder of a page, seen from the folder of this page
```

Addresses of other sites are not checked. For something else on your own host, write the whole address with `https://`.

Links may use the schemes `http`, `https`, `mailto`, `tel`, `sms`, `ftp`, `xmpp`, `irc`, `ircs`, `matrix`, `geo` and `magnet`. Images may also use `data:` with
PNG, GIF, JPEG, WebP or AVIF. Any other scheme could run a script, so the address is left out with a warning.

## HTML

HTML in a page is left out with a warning. The words between the tags stay. Comments are left out, and so is what stands in
`<script>` and `<style>`, unless a link or emphasis crosses their start or end:

```markdown
Press <kbd>Esc</kbd>.
```

```html
<p>Press Esc.</p>
```

```text
guide/example.md:1: warning: `<kbd>` is left out, because raw HTML is off; expected Markdown, or `raw_html = true` in bloodbinder.toml
```

With `raw_html = true` in `bloodbinder.toml`, HTML passes unchanged, and so do attributes and addresses of every kind. Links in such HTML are not
checked. Use it only when you trust everybody who writes pages.
