# shortcodes Specification

## Purpose

Let a page author request a block that the site defines, without granting the author a template language.

## Requirements

### Requirement: Calls in Markdown
Bloodbinder SHALL reserve any unescaped `:::` at column one of a top-level Markdown paragraph before inline processing.
Each marker SHALL occupy one whole paragraph on one line. An opener has exactly three colons immediately followed by its name, optional arguments and an optional final `/` for no body.
Separate arguments and the slash with spaces or tabs. Allow trailing spaces and tabs. Only `:::` alone closes a block.

#### Scenario: Short form
- **WHEN** separate paragraphs contain `:::note title="Before cutting"`, Markdown and `:::`
- **THEN** the note receives the title and the rendered Markdown body

#### Scenario: Standalone marker
- **WHEN** a marker shares a paragraph with a following line of prose
- **THEN** the build fails and asks for a separate paragraph

#### Scenario: Literal examples
- **WHEN** a marker appears in fenced or indented code, inline code spanning one or more lines, a list, a quote, a footnote definition or a raw HTML block
- **THEN** ordinary Markdown rules apply there and no shortcode runs

#### Scenario: Literal prefix
- **WHEN** a paragraph begins with `\:::` or `\:::note`, or contains `Type ::: here`
- **THEN** Markdown removes the escaping backslash where present and writes the colons literally without opening or closing a block

### Requirement: Invalid markers
Invalid markers SHALL fail at their own line before template lookup. Show the corrected form for the syntax error.

#### Scenario: Named closing attempts
- **WHEN** a marker has a leading slash as in `:::/note` or a bare second name as in `:::close note`
- **THEN** the error shows `:::` for closing and explains that arguments on openers require keys and quoted values

#### Scenario: Space before name
- **WHEN** a paragraph reads `::: note` or uses a tab before the name
- **THEN** the error shows `:::note`

#### Scenario: Labels and attributes
- **WHEN** a paragraph reads `:::note[Title]` or `:::note{...}`
- **THEN** the error shows a named argument as in `:::note title="Title"`

#### Scenario: Longer fences
- **WHEN** four or more colons start the paragraph, with or without a name
- **THEN** the error shows `:::note` to open and `:::` to close

### Requirement: Named arguments
Names and argument keys SHALL match `[a-z][a-z0-9_]{0,63}`.
An argument SHALL be `key="text"` with no spaces around `=`. Inside quotes only `\"` and `\\` are escapes for a quote and a backslash respectively.
Otherwise keep the text literally, including entities, braces and spaces. Reject other escapes, repeated keys, extra tokens and incomplete markers.

#### Scenario: Call without a body
- **WHEN** a paragraph reads `:::badge label="A & B" /`
- **THEN** the template gets the text `A & B` and empty content, and its result replaces the paragraph without a paragraph wrapper

#### Scenario: Invalid arguments
- **WHEN** a call repeats `label`, uses a positional argument, omits a closing quote or continues onto another line
- **THEN** the build fails at the opener and says which rule the call broke

### Requirement: Balanced blocks
An opener without a final slash SHALL take all complete intervening blocks up to the matching closer as its body.
Calls SHALL nest in source order, closing the innermost first, including for repeated names.
The body SHALL remain part of the same Markdown document for titles, heading identifiers, links, notes, code, attributes and element templates.
Markers SHALL take no attributes.

#### Scenario: Across paragraphs
- **WHEN** separate paragraphs open `note`, contain a heading, two paragraphs and another paired `note`, then close the outer `note`
- **THEN** the heading occurs once in the page outline and the outer template receives the finished inner result in place

#### Scenario: Closing text inside code
- **WHEN** only a fenced code block contains the apparent closer
- **THEN** the build fails at the opener with the expected closer

### Requirement: Unbalanced blocks
A bare `:::` with no open block SHALL fail immediately at its line. Only after reading the whole page SHALL the parser report missing closers.
Name the innermost remaining block and its opening line first, then every still open outer block with its line, nearest first.
Show the expected `:::`. A valid opener always opens, even as the last paragraph.

#### Scenario: Former separator
- **WHEN** line 9 contains `:::` alone in its paragraph with nothing open
- **THEN** the error names line 9 and asks for an opener or a literal `\:::`

#### Scenario: Repeated name at the page boundary
- **WHEN** `:::note` opens on line 3 and the final paragraph on line 11 reads `:::note` again
- **THEN** the error reports `note` at line 11 followed by `note` at line 3 and shows `:::`

#### Scenario: A missing closer shifts the matches
- **WHEN** `box`, `note` and `tip` open on lines 1, 3 and 5 and only one `:::` follows
- **THEN** it closes `tip` and the error lists `note` at line 3 then `box` at line 1

### Requirement: Site templates and output
Only a direct file `templates/shortcodes/NAME.html` with a valid name SHALL define a shortcode. Lookup SHALL be exact and case sensitive.
Bloodbinder SHALL provide no built-in shortcodes. A feed rendering SHALL prefer `NAME.feed.html` in the same folder and otherwise use the ordinary file.
Apply the choice independently at every depth. A feed file alone SHALL NOT define a name.
Ordinary builds SHALL skip feeds. Check only used templates.

#### Scenario: Feed file alone
- **WHEN** a site has only `badge.feed.html` for `badge`
- **THEN** a call fails with the missing ordinary path

#### Scenario: Two renderings
- **WHEN** a test renders a box containing a badge for the page and for a feed, and only the badge has both files
- **THEN** the box uses its ordinary file twice and contains the corresponding badge each time

#### Scenario: Ordinary build
- **WHEN** an unused feed template contains a syntax error
- **THEN** a page using the ordinary file still builds

### Requirement: Shortcode values and result
The template SHALL receive `page`, `site` and `shortcode` with `name`, `args` (a map of text in ascending key order) and `content` (finished body HTML).
Use the same restrictions on page content as for Markdown elements. Preserve block output including its final newline if present.
Never interpret the result again as Markdown, a call or template source.

#### Scenario: Missing data
- **WHEN** the template prints a missing argument without a guard or requests `page.content`
- **THEN** the usual template error identifies the template line and the calling page and line

### Requirement: Author text and trust
A content source SHALL have the same calls as a file. Arguments SHALL start as plain text with normal contextual escaping.
Body Markdown SHALL pass all ordinary checks before the template runs, even if it omits the body.
Only the source's own `raw_html` setting SHALL govern its raw markup and restricted attributes, defaulting to false.

#### Scenario: Separate permissions
- **WHEN** a source enables raw HTML and the site disables it
- **THEN** the source body retains permitted markup while arguments still start as text

### Requirement: Template authority
The site template remains trusted, including its explicit use of `raw`. No argument SHALL acquire a checked address or finished HTML status by parsing.
Only templates SHALL select filters, including registered Lua functions under their existing restrictions. A call SHALL start no program.

#### Scenario: Hostile source
- **WHEN** only the site enables raw HTML and a source supplies a script tag in an argument, raw tags in the body and a forbidden event attribute
- **THEN** normal text interpolation escapes the argument, Markdown omits the tags and attribute with its usual warnings, and the template can still supply an aside

#### Scenario: Address and filter
- **WHEN** a template puts a `javascript:` argument in a quoted `href` and prints a Lua result containing angle brackets as text
- **THEN** the address becomes `#` with a warning and the brackets appear as text

#### Scenario: Ignored body
- **WHEN** the template omits a body containing a broken Markdown link
- **THEN** the build fails at the original link

### Requirement: Actionable errors
Every shortcode error SHALL fail the build without changing published files. Give file, original line, offending token and expected form.
For a source give extension, virtual path and line in its body under the existing message limits and redaction rules.
For an unknown name suggest the closest valid name by Levenshtein distance, breaking ties in ASCII order.
With none show the expected path. Include template file, line and first call location for template errors.

#### Scenario: Before a source runs
- **WHEN** a local page calls an unknown shortcode in a site with an authorised content source
- **THEN** the build fails before starting the source

#### Scenario: No available templates
- **WHEN** a page calls `card` without any shortcode files
- **THEN** the message names `templates/shortcodes/card.html`

#### Scenario: Unknown name
- **WHEN** line 7 of `guide.md` calls `not` with only `now` and `note` available
- **THEN** the message gives `guide.md:7`, `not` and `note`

### Requirement: Hugo notation
In Markdown prose an unescaped `{{<` or `{{%` SHALL fail with a Hugo migration hint, even mid-paragraph or without an ending.
Exclude code spans, code blocks, raw HTML tokens and blocks, link destinations and marker arguments. Do not execute Hugo syntax.

#### Scenario: Hugo migration
- **WHEN** prose contains `{{< figure >}}` or `{{% note %}}`
- **THEN** the error names the file, line and Hugo notation and shows the standalone `:::note` form and how to quote the example as code

### Requirement: Bounded repeatable rendering
Bloodbinder SHALL accept at most 32 open calls at once, 1,000 calls per page, 32 arguments per call and 8,192 UTF-8 bytes per marker excluding the line ending.
Fail at the first excess before expanding it. Charge work and output to the existing page and template limits.

#### Scenario: Boundaries
- **WHEN** each limit is reached separately and then exceeded by one
- **THEN** the first case succeeds and the second fails with the limit and location

#### Scenario: Shared work
- **WHEN** several individually small templates together exceed the page step limit
- **THEN** the build fails without resetting the count at each call

### Requirement: Rendering order
Calls SHALL share the page body's Lua state with code and elements. Render children before parents and siblings in document order.
Start afresh for each page, output form and page template. Identical inputs, including source pages and clock, SHALL produce identical bytes.

#### Scenario: Repeat build
- **WHEN** a Lua counter runs in nested calls on two pages in two builds with identical inputs
- **THEN** the inner call runs first, each page starts with the same count and both output trees match byte for byte
