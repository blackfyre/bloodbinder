## Purpose

Let a site change its pages with text files that are read at build time, without knowing Blood and without building the generator.

## ADDED Requirements

### Requirement: Templates are read at build time
A template in the site's `templates` folder SHALL be used in place of the built-in template with the same name, without building Bloodbinder again.

#### Scenario: One part replaced
- **WHEN** a site has only `templates/footer.html`
- **THEN** every page shows that footer and all other parts keep the built-in look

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

### Requirement: Choice of template
A page SHALL use the template that its front matter names, or else `home.html`, `section.html` or `page.html` by its kind.

#### Scenario: Reason is visible
- **WHEN** the user runs `bloodbinder explain guide/start.md`
- **THEN** the command prints the page's address, its template and every place it looked for one, in order

### Requirement: Templates always end
A template that includes or extends itself without end SHALL fail the build with the chain of files. Templates that are nested too deeply, take too many steps or make too large a value or page SHALL fail the build with file and line.

#### Scenario: Loop of includes
- **WHEN** `a.html` includes `b.html` and `b.html` includes `a.html` without a condition
- **THEN** the build fails and names both files

#### Scenario: Loop of base templates
- **WHEN** `a.html` extends `b.html` and `b.html` extends `a.html`
- **THEN** the build fails and names both files
