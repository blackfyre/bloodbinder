## ADDED Requirements

### Requirement: Templates for Markdown elements
A site SHALL be able to give the look of an image, a link, a heading and a quote with the templates `markdown/image.html`, `markdown/link.html`, `markdown/heading.html` and `markdown/quote.html` in its folder `templates`. Each such element in the text of a page SHALL then be written by its template, also one inside another element. An element without a template SHALL be written as before, with the same bytes.

#### Scenario: Pictures with a caption
- **WHEN** a site has `templates/markdown/image.html` that writes a `figure` with the title of the image as its caption
- **THEN** every image in Markdown has that form, and the rest of each page is as before

#### Scenario: Element in an element
- **WHEN** a site has templates for headings and links, and a page has a link in a heading in a quote
- **THEN** the link is written by its template, and the result is part of what the template for headings gets as `content`

#### Scenario: Unknown element
- **WHEN** a site has `templates/markdown/picture.html`, which nothing uses
- **THEN** the build gives a warning that names the file and the names that are possible in this folder

#### Scenario: Template with an error
- **WHEN** line 2 of `markdown/link.html` has a name that does not exist
- **THEN** the build fails with that file and line and the place of the first link in the pages that uses it

### Requirement: Data of an element
The template of an element SHALL get `element`, `page` and `site`. Every element SHALL have `id`, `classes`, `attributes` and `html_attributes`, as code blocks have. An image SHALL also have `url`, `text`, `title`, `width`, `height` and `alone`; a link `url`, `title`, `content` and `external`; a heading `level`, `text` and `content`; a quote `kind` and `content`.

#### Scenario: Alert and quote
- **WHEN** a page has an ordinary quote and an alert `[!NOTE]`, and the site has a template for quotes
- **THEN** `element.kind` is empty for the first and `note` for the second, and `element.content` is finished HTML without the title of the alert

### Requirement: Checks come before the template
Links, addresses, attributes and the sizes of pictures SHALL be checked before the template of an element gets them, with the same messages as without a template.

#### Scenario: Address with a script
- **WHEN** a page has `[x](javascript:alert(1))` and the site has a template for links
- **THEN** the template does not get that address, and the warning is as without a template

#### Scenario: Link to another page
- **WHEN** a page has the link `[start](../guide/start.md)`
- **THEN** `element.url` is the address of that page with the path of the base address, and `element.external` is false

### Requirement: Elements in a line of text
The line break at the end of the file of a template for an image or a link SHALL NOT be written.

#### Scenario: Link before a full stop
- **WHEN** a page has `See [this](a.md).` and `markdown/link.html` ends with a line break
- **THEN** no space stands between the link and the full stop

### Requirement: Headings can still be reached
When the template for headings does not write the identifier of a heading as an `id`, the build SHALL give a warning that names the template, because the table of contents and links from other pages lead there.

#### Scenario: Forgotten identifier
- **WHEN** `markdown/heading.html` is `<h{{ element.level }}>{{ element.content }}</h{{ element.level }}>`
- **THEN** one warning names the template and `element.id`

### Requirement: Diagrams from code blocks
The template `code.html` SHALL be able to write something else than the code for chosen languages, by giving `code.source` to a function of an extension and marking the result with `raw`.

#### Scenario: Block that becomes a picture
- **WHEN** `code.html` writes `{{ code.source | bars | raw }}` for the language `bars` and has the built-in form for all others
- **THEN** blocks in `bars` show the SVG that the function returned, and all other blocks are as before

#### Scenario: Label that holds a script
- **WHEN** a block in `bars`, also in a page of a content source, has the label `</text><script>alert(1)</script>`
- **THEN** the function of the documentation's example shows these characters as text, and the documentation says that a function whose result gets `raw` has to escape what it was given
