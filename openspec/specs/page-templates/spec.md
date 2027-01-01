# page-templates Specification

## Purpose

Let a site change its pages with text files that are read at build time, without knowing Blood and without building the generator.

## Requirements

### Requirement: Templates are read at build time
A template in the site's `templates` folder SHALL be used in place of the built-in template with the same name, without building Bloodbinder again.

#### Scenario: One part replaced
- **WHEN** a site has only `templates/footer.html`
- **THEN** every page shows that footer and all other parts keep the built-in look

#### Scenario: Misspelt name of a file
- **WHEN** a site has `templates/foter.html`, which nothing uses, and no `templates/footer.html`
- **THEN** the build gives a warning that names the file and `footer.html`

#### Scenario: Template of a site's own
- **WHEN** a page, also a draft, or another template uses that file, a template includes one whose name only shows when a page is written, or the name of an unused file is not nearly that of a built-in template
- **THEN** no warning is given

### Requirement: Language of templates
Templates SHALL support values, filters with arguments, conditions, comparisons, loops, local names, includes with arguments, and base templates with blocks.

#### Scenario: Block in a base template
- **WHEN** `page.html` extends `base.html` and fills its block `main`
- **THEN** the result is the base template with that block replaced

### Requirement: Escaping
A value SHALL be escaped for HTML unless the template marks it as raw. Rendered page content SHALL count as finished HTML.

#### Scenario: Title with markup
- **WHEN** a title is `Tom & <Jerry>`
- **THEN** `{{ page.title }}` writes `Tom &amp; &lt;Jerry&gt;`

### Requirement: Control characters
No page SHALL hold a control character that HTML does not allow: one from U+0000 to U+001F other than tab, line feed, form feed and carriage return, or one from U+007F to U+009F. U+FFFD SHALL stand in its place, wherever the character comes from: page text, code, front matter, settings, the name of a file or a template.

#### Scenario: Zero byte in a title
- **WHEN** the front matter has `title: "a\0b"`
- **THEN** the page shows `a`, U+FFFD and `b`, and has no zero byte

#### Scenario: Escape character in the name of a file
- **WHEN** a template writes the name of a file that holds U+001B
- **THEN** the page has U+FFFD in its place, and a link to the file still leads to it

### Requirement: Places where HTML escaping is not enough
A value in an attribute without quotes, or inside a script or style element without the filter `json` or `raw`, SHALL fail the build. So SHALL a value elsewhere inside a tag, in an attribute for events without `json` or `raw`, and in `srcdoc` unless it is finished HTML or marked with `raw`.

#### Scenario: Value in a script
- **WHEN** a template has `<script>const t = {{ page.title }}</script>`
- **THEN** the build fails with file and line and suggests the filter `json`

#### Scenario: Attribute for events
- **WHEN** a template has `<button onclick="show('{{ page.title }}')">`
- **THEN** the build fails with file and line and suggests the filter `json`

### Requirement: Addresses
The filter `url` SHALL make a value safe as a whole address, and the filter `urlencode` as one part of an address. In an attribute that holds an address, such as `href` or `src`, a value whose scheme is not known to be harmless SHALL have no effect also without that filter.

#### Scenario: Address with a script
- **WHEN** a value `javascript:alert(1)` passes through the filter `url`
- **THEN** the result is an address without effect and a warning is given

#### Scenario: Part of an address
- **WHEN** a template has `<a href="/?q={{ page.title | urlencode }}">` and the title is `News: a & b`
- **THEN** the address is `/?q=News%3A%20a%20%26%20b`

### Requirement: Mistakes stop the build
An unknown name, filter, block or template SHALL fail the build with the template's file and line. A template SHALL be able to give a default for a missing value.

#### Scenario: Misspelt name
- **WHEN** line 2 of `page.html` has `{{ page.titel }}`
- **THEN** the build fails and the message has `page.html:2`, the unknown name and the nearest known name

#### Scenario: Value with a default
- **WHEN** a template has `{{ page.params.author | default("unknown") }}` and the page sets no author
- **THEN** the result is `unknown`

### Requirement: Mistakes in parts that no page runs
An unknown name SHALL also fail the build in a part of a template that no page runs, when it can be right on no page: nothing of the program and no template has it, or it is no entry of the site, a page, a file,
a heading, a code block or a loop. Names that belong to the author, names that a template asks for with `is defined`, `default` or `in`, and templates that no page uses SHALL be left alone.

#### Scenario: Misspelt name in a branch that is not taken
- **WHEN** `page.html` has `{% if page.description %}{{ page.descripton }}{% endif %}` and no page has a description
- **THEN** the build fails as for any misspelt name

#### Scenario: Name that can be right
- **WHEN** a branch that is not taken has `{{ page.params.author }}`, or a template asks `{% if page.subtitle is defined %}` and uses `page.subtitle` behind it
- **THEN** no message is given

#### Scenario: Template chosen by a value
- **WHEN** `page.html` has `{% include page.params.part %}`, each page names `card.html` there, and `later.html` is unfinished
- **THEN** misspelt names in `card.html` fail the build, and those in `later.html` give no message

### Requirement: Data of templates
Every template SHALL get the site with the address of its style sheet and the page, with everything that navigation, the place of the page in the site and a table of contents need: the pages above and below a page, headings, addresses, language, dates and the site's and the page's own parameters. A page SHALL lead to other pages with all of their data, however large the site is.

#### Scenario: Place of the page
- **WHEN** the template of `guide/start.md` writes the title and address of each page above it
- **THEN** the result has the home page and the section `guide`, in that order

#### Scenario: Navigation
- **WHEN** a template lists the pages of a section and marks the one that is being written
- **THEN** exactly that page is marked

### Requirement: Template for code blocks
Each code block in a page SHALL be written by the template `code.html`, which gets its language, attributes, source and lines of tokens. The built-in one SHALL keep the text of the block.

#### Scenario: Numbered lines
- **WHEN** a site has a `templates/code.html` that writes the number of each line
- **THEN** every code block of the site has numbers, and the rest of each page is as before

### Requirement: Dates
The filter `date` SHALL write a date in a form that the template gives, with numbers only. A form that asks for the name of a month or a day SHALL fail the build with file and line. A form that asks for a part of the time or for the time zone of a date without a time SHALL fail the build with file and line, because nobody wrote that time. A template SHALL be able to ask whether a date has a time. For comparing and sorting, a date without a time counts as the start of its day in UTC.

#### Scenario: Another form
- **WHEN** a page has the date 2026-12-31 and a template has `{{ page.date | date("%d.%m.%Y") }}`
- **THEN** the result is `31.12.2026`

#### Scenario: Time that nobody wrote
- **WHEN** a page has the date 2026-12-31 and line 2 of `page.html` has `{{ page.date | date("%d.%m.%Y %H:%M") }}`
- **THEN** the build fails and the message has `page.html:2`, the date, `%H` and how to write a date with a time

#### Scenario: One template for both kinds of date
- **WHEN** a template writes the hour only inside `{% if page.date | has_time %}`
- **THEN** a page with the date 2026-12-31 gets no hour, and a page with the date 2026-12-31T18:30 gets `18`

### Requirement: Choice of template
A page SHALL use the template that its front matter names, or else `home.html`, `section.html` or `page.html` by its kind. A template in the site's `templates` folder SHALL come before the built-in one of the same name.

#### Scenario: Reason is visible
- **WHEN** the user runs `bloodbinder explain guide/start.md`
- **THEN** the command prints the page's address, its template and every place it looked for one, in order

#### Scenario: Template that does not exist
- **WHEN** line 3 of `guide/start.md` names a template with the ending `.html` that is neither in the site's `templates` folder nor built in
- **THEN** the build fails and the message has `guide/start.md:3` and the nearest known name

#### Scenario: Name without its ending
- **WHEN** a page has `template: wide`
- **THEN** the build fails, and the message says that the name of a template ends with `.html`. It names `wide.html` when that template exists

### Requirement: Empty pages are named
A template of the site's own that gives a page without any text SHALL give a warning that names the template.

#### Scenario: Empty template
- **WHEN** `templates/page.html` is empty and the site has two pages that use it
- **THEN** one warning names `templates/page.html` and says how to get the built-in template

#### Scenario: Empty template that no page is made of
- **WHEN** `templates/footer.html`, which the template of a page includes, is empty, or an empty template is used by no page
- **THEN** no warning is given

### Requirement: Templates always end
A template that includes or extends itself without end SHALL fail the build with the chain of files. Templates that are nested too deeply, take too many steps or make too large a value or page SHALL fail the build with file and line.

#### Scenario: Loop of includes
- **WHEN** `a.html` includes `b.html` and `b.html` includes `a.html` without a condition
- **THEN** the build fails and names both files

#### Scenario: Loop of base templates
- **WHEN** `a.html` extends `b.html` and `b.html` extends `a.html`
- **THEN** the build fails and names both files
