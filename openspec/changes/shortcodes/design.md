# Design

## Context

The [roadmap](../../../docs/roadmap.md) puts this work between the first extensions and Blog.
The [extensions design](../archive/2027-01-01-extensions/design.md) already gives us site templates, checked Markdown elements, page parts and Lua filters.
A shortcode lets a page choose one of the blocks the site offers. A table template applies automatically.

## Goals / Non-Goals

An author can write this in Markdown, with a blank line on each side of each marker.

```markdown
:::note title="Before cutting"

Check **both** measurements.

:::badge label="Metric" /

:::
```

The site provides `templates/shortcodes/note.html`.

```jinja
<aside><strong>{{ shortcode.args.title }}</strong>{{ shortcode.content }}</aside>
```

It also provides `templates/shortcodes/badge.html`.

```jinja
<span class="badge">{{ shortcode.args.label }}</span>
```

The label needs no closing marker. The note can contain several blocks and another note.
There is no inline call, author code, positional argument, expression, raw body mode, plugin interface or new dependency.

## Decisions

### What the author has to learn

| Current documentation | What the author does and what that costs |
|---|---|
| [Hugo](https://gohugo.io/content-management/shortcodes/) | Choose angle brackets for output after rendering or percent signs for output before rendering. An author must know which stage the template expects and whether it takes a body. |
| [Zola](https://www.getzola.org/documentation/content/overview/#migrating-from-shortcodes) | Zola removed shortcodes in 0.23. Authors use Tera components and must protect literal template syntax even in content. Components need to declare implicit parameters for page data. |
| [Eleventy](https://www.11ty.dev/docs/shortcodes/) | The site registers a callback and chooses paired or single use. Authors follow their template language's rules for arguments and closing tags. |
| [Astro](https://docs.astro.build/en/guides/integrations-guide/mdx/) and [MDX](https://mdxjs.com/docs/what-is-mdx/) | The site installs the integration. Authors can import components in MDX and must learn JSX syntax and which braces introduce expressions. |
| [MyST](https://mystmd.org/guide/syntax-overview) | Authors choose a role or directive, a fence and an option syntax. Colon fences leave Markdown bodies readable elsewhere. |
| [remark-directive](https://github.com/remarkjs/remark-directive) | Authors distinguish text, leaf and container forms. The site supplies a handler for their meaning. |

### One block form

Write the name immediately after three colons. A separate final slash marks a call without a body.
A bare `:::` closes the innermost block. Authors need no closing name, but a missing closer can shift every later match.
Only at the page boundary can the parser tell which blocks remain open. Report all their names and lines, innermost first.
An extra closer fails immediately because it has no possible match.

| Paragraph at column one | Interpretation and reason |
|---|---|
| `:::note` as the last paragraph | Open another note. Guessing a closer here would change the grammar with the position. Report the missing `:::` at the page boundary. |
| A word followed by a bare name, as in `:::close note`, or `:::/note` | Reject both. A bare name cannot be a named argument and a leading slash cannot start a name. Show `:::` to close. |
| `::: note` | Reject the space. Show `:::note` so authors can recognise the difference from a spaced directive. |
| `:::note[Title]` or `:::note{...}` | Reject both. Show `:::note title="Title"` because labels and attributes would introduce other ways to pass arguments. |
| `::::` or `::::note` and longer runs | Reject them. Show exactly three colons because nesting follows the open blocks, never the fence width. |

Named strings cost a few characters and keep their meaning when a site adds options.
A required blank line between paragraphs costs space. It lets the Markdown parser settle block boundaries, including code, before recognising a call.
Start and end of the document count as boundaries. Markdown can also separate blocks without a blank line.
A marker must itself be a whole paragraph. A continuation after a reserved first line is an error.
A marker after prose in the same paragraph stays text. No call can open inside a list and close outside it.

The body always goes through normal Markdown. The template gets only the checked result.
This avoids a second parser for nested closing markers and keeps one set of page identifiers and footnotes.
It narrows the options in the [inventory](../../../docs/hugo-inventory.md) to one body interpretation.
A template that hides a heading can break navigation. Site authors must preserve the body when relying on its anchors.

### Recognition and rendering

1. Index eligible site files once from the existing template list. Never construct a filesystem lookup from an argument.
2. In `markdown`, use source spans of root paragraphs and the original lines. Preserve front matter offsets and all line endings for diagnostics.
   Keep the marker text opaque to the footnote and attribute edits in `prepare.blood`. Use the existing collision-free marks where needed.
   Inspect ordinary inline source spans for Hugo prefixes before entity decoding, respecting escapes and code spans even across lines.
3. In `render.blood`, keep a bounded stack of names and opening lines across batches. Check syntax, bounds and names before expansion.
   Emit paired boundaries through the same mechanism as elements. Keep a marker separate from any preceding attribute target.
   In `finish.blood`, group the children into a shortcode part. Preserve link and code traversal in both `known_before` and `render_site`.
4. In `template/site.blood`, render parts from the inside out. Pass the output choice through all descendants.
   A test can request the feed form directly. For example, `badge.feed.html` can print just the escaped label.
   A missing variant falls back to the ordinary template. A broken selected variant fails.
   Blog owns feed generation, address policy and XML escaping.
5. Keep the existing checks before content sources start. A local unknown call must fail before any source runs.
   Preserve error grouping, suppression, strict warnings and the rule that a failed build leaves the previous site intact.

The proposed limits bound pending nesting, expansion count and argument storage before template execution.
Count the slash form towards calls but never push it. Check byte length before copying marker text.
Use a bounded row of distances per candidate for suggestions. Compare against the sorted name index once per distinct miss within message limits.
Keep the existing 10,000,000 steps per page, including 1,000 per Lua call, and all existing size and depth limits.
Never reset those budgets for a child or count an unused feed variant.

### Trust

Every eligible template is callable by every published page, including pages from a source. Move private helpers outside that directory.
Page text can choose a block and supply data. Only the trusted site supplies markup, includes and filter calls.
For example, `{{ shortcode.args.title | shout }}` invokes a registered Lua filter. Lua returns ordinary data.
This path grants no file, network, clock or process access. Existing content sources still require their own agreement.

With `raw_html = false`, Markdown removes disallowed input before a body or cell becomes finished HTML.
The site's permission never overrides a source's own setting. Arguments bypass Markdown and carry no HTML or URL privilege.
Write body and cell content between tags. Use checked Markdown links in the body for internal references.
A URL argument receives template escaping but no Markdown target check. Site authors must constrain destinations if needed.
A trusted template can deliberately bypass protection with `raw` or unsafe browser bindings. Never pass author text to either.
The setting cannot make a hostile site template safe.

### Table data

Keep the existing `write_table` output when no override exists. Otherwise keep each cell's inline parts until links, images and nested templates finish.
Store column alignment once internally. Expose it on each cell so authors can use one loop without indexing a separate list.
The usual element fields carry table attributes. The template owns the wrapper too. This minimal example preserves keyboard scrolling.

```jinja
<div class="table" tabindex="0"><table{% if element.id %} id="{{ element.id }}"{% endif %}{% if element.classes %} class="{{ element.classes | join(' ') }}"{% endif %}{{ element.html_attributes }}>
<thead><tr>{% for cell in element.head %}<th scope="col"{% if cell.align %} align="{{ cell.align }}"{% endif %}>{{ cell.content }}</th>{% endfor %}</tr></thead>
{% if element.rows %}<tbody>{% for row in element.rows %}<tr>{% for cell in row %}<td{% if cell.align %} align="{{ cell.align }}"{% endif %}>{{ cell.content }}</td>{% endfor %}</tr>{% endfor %}</tbody>{% endif %}
</table></div>
```

Charge padded cells before allocating them. A wide header followed by many short rows can multiply the work.
Apply the existing template value and page limits during construction. Preserve the existing surplus warning and header line.

## Risks / Trade-offs

### No built-in shortcodes

The site defines every shortcode. No name has a built-in fallback.
The inventory lists a figure for phase 2. The image template already supports captions and keeps image checks.
The built-in look already provides a table of contents. A video requires a site decision about hosts, privacy and fallback links.
Sites can supply a disclosure block with their own wording. Existing fenced code, checked links and template parameters cover the other immediate uses.
Leave QR generation for later as the inventory suggests.

### Migration

Sites without reserved markers, Hugo calls or a table override keep the same bytes.
A top-level paragraph starting at column one with `:::` now invokes the marker rules, even in a site without shortcode templates.
A former separator `:::` can close a block or fail as an unmatched closer. A paragraph starting with `::: example` now fails.
Write `\:::` for a literal separator or `\:::note` for a literal example. Markdown removes the backslash.
In `Type ::: here`, the colons stay ordinary prose. Code examples keep their usual meaning.
A former helper at `templates/markdown/table.html` now renders tables and loses the unknown-element warning. Move it and update includes.
Existing eligible files in `templates/shortcodes/` become callable. Audit them before accepting external content.

Report both Hugo forms because their timing differs. Reusing the delimiters would silently change link resolution or Markdown processing.
For example, report `guide.md:12: unsupported Hugo {{% call, expected a separate paragraph such as :::note or an example in code`.
Port the site template first. Change positional values to named strings. Surround a Markdown body with separate opening and closing paragraphs.
Use a final slash for a call without a body. Rewrite inline uses as prose or separate blocks and check the rendered result.
