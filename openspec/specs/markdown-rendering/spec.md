# markdown-rendering Specification

## Purpose

Turn Markdown into HTML in a way that authors of existing sites expect, and report what cannot be understood instead of dropping it.

## Requirements

### Requirement: CommonMark and GitHub extensions
Page text SHALL be read as CommonMark 0.31.2 with tables, strikethrough, task lists, automatic links and alerts.

#### Scenario: Conformance
- **WHEN** the examples of the CommonMark 0.31.2 specification are rendered with raw HTML allowed and heading identifiers off
- **THEN** each result equals the expected HTML, apart from a published list of intended differences

### Requirement: Footnotes
References `[^name]` with a definition SHALL become numbered notes at the end of the page with a link in both directions. A definition SHALL accept several paragraphs.

#### Scenario: Missing definition
- **WHEN** a page refers to `[^one]` and nothing defines it
- **THEN** the text is shown as written and a warning names file and line

### Requirement: Attributes
Headings, paragraphs, lists, tables, block quotes, images and code blocks SHALL accept an identifier, classes and attributes in braces.

#### Scenario: Heading and code block
- **WHEN** a page contains `## Setup {#setup .wide}` and a code fence with `{file="main.go"}`
- **THEN** the heading has that identifier and class, and the file name is available to the template and shown by the built-in look

#### Scenario: Script in an attribute
- **WHEN** an attribute name starts with `on`, or an address uses `javascript:`, and raw HTML is not allowed
- **THEN** the attribute is left out and a warning names file and line

#### Scenario: Attribute that a library could run
- **WHEN** a paragraph has an attribute whose name begins with `data-`, and raw HTML is not allowed
- **THEN** the attribute is left out and a warning names file, line and the setting `raw_html`

#### Scenario: Such an attribute of a code block
- **WHEN** a code block has an attribute such as `data-title="Setup"`, and raw HTML is not allowed
- **THEN** a template finds it among the attributes of the block, it is not written to the page, and a warning says so

### Requirement: Heading identifiers
Every heading SHALL have an identifier that is unique in its page, made from its text in the style of GitHub unless the author sets one. Identifiers in raw HTML, those of footnotes and `page:text`, the place
of the text in the built-in templates, SHALL count as used. Identifiers that a site's own templates write are not known.

#### Scenario: Same heading twice
- **WHEN** a page has two headings "Example"
- **THEN** their identifiers are `example` and `example-1`

#### Scenario: Identifier that raw HTML has already
- **WHEN** raw HTML is allowed and a page contains `<a id="setup"></a>` and a heading "Setup"
- **THEN** the raw HTML stays as it is, and the identifier of the heading is `setup-1`

#### Scenario: Identifier of the author that is taken
- **WHEN** an author gives an element the identifier `page:text`, or one that another element of the page has
- **THEN** the build gives a warning with file and line, and the identifier is left out, or stays when it is in raw HTML

### Requirement: Image that stands alone
An image that is the only content of its paragraph SHALL be written without the paragraph around it.

#### Scenario: Image between paragraphs
- **WHEN** a line with one image stands between two paragraphs
- **THEN** the image is not inside a `<p>` element

### Requirement: Place of a picture
An image in Markdown whose target is a file of the site SHALL state the width and height of that file in pixels, turned as the picture is shown, so that the text does not
move when it arrives. This holds for PNG, JPEG, GIF, WebP and SVG files that state a size. Values that the author gives SHALL stay. No size SHALL be guessed.

#### Scenario: Picture of the site
- **WHEN** a page contains `![Map](map.png)` and the file is 1200 pixels wide and 800 high
- **THEN** the image has `width="1200"` and `height="800"`

#### Scenario: Photograph from a camera that lay on its side
- **WHEN** a JPEG file has 4000 times 3000 pixels and its Exif data say that it is to be turned by a quarter
- **THEN** the image has `width="3000"` and `height="4000"`

#### Scenario: Width by the author
- **WHEN** a page contains `![Map](map.png){width=300}` and the file is 1200 pixels wide and 800 high
- **THEN** the image has `width="300"` and `height="200"`

#### Scenario: Width that is no number of pixels
- **WHEN** a page contains `![Map](map.png){width=50%}`
- **THEN** the width stays and no height is added

#### Scenario: Picture on another server
- **WHEN** a page shows `https://example.org/map.png`
- **THEN** the image has no size, and nothing is requested

#### Scenario: Size that is not known
- **WHEN** a page shows an SVG file that states only a `viewBox`, or a file of a kind that is not in this list
- **THEN** the image has no size and no warning is given

#### Scenario: Raw HTML
- **WHEN** raw HTML is allowed and a page contains `<img src="map.png">`
- **THEN** no size is added to it

### Requirement: Picture files are not trusted
The build SHALL read only a limited part of the head of each picture file. A file SHALL give a warning only when no browser could show it and a page shows it.

#### Scenario: Broken file
- **WHEN** two pages show `map.png`, and the file is empty, ends within its head or is no picture
- **THEN** one warning names `map.png` and says why, and the images have no size

#### Scenario: Hostile file
- **WHEN** a file states a length or place beyond its end, a size larger than HTML can hold, or parts without end
- **THEN** the build goes on after it has read a limited part of the file, and the image has no size

### Requirement: Links are checked
A relative link or image that points to a source file SHALL be written as that file's address, and the build SHALL fail when the target or its heading does not exist.

#### Scenario: Link to a Markdown file
- **WHEN** a page contains `[start](../guide/start.md#install)`
- **THEN** the output links to the address of that page with `#install`

#### Scenario: Link from the source folder
- **WHEN** the site has the base address `https://example.org/docs/` and a page contains `[about](/about.md)` or `[about](/about/)`
- **THEN** both lead to `/docs/about/`

#### Scenario: Broken link
- **WHEN** the target does not exist
- **THEN** the build fails and names the file, the line and the target

### Requirement: Raw HTML
Raw HTML SHALL be left out by default with a warning that names file and line, and SHALL pass unchanged when the configuration allows it. For a page from a content source, only the setting `raw_html` in the table of that extension SHALL count, for raw HTML and for attributes.

#### Scenario: Not allowed
- **WHEN** a page contains `<kbd>Esc</kbd>` and the setting is off
- **THEN** the word "Esc" is shown without the tag and one warning is given

#### Scenario: Page from a content source
- **WHEN** the site has `raw_html = true`, the table of the extension does not, and a page from it contains `<kbd>Esc</kbd>`
- **THEN** the word "Esc" is shown without the tag and one warning names the extension and the page

### Requirement: Table of contents
Each page SHALL offer its headings as a nested list to templates, with text, level and identifier.

#### Scenario: Skipped level
- **WHEN** a level-four heading follows a level-two heading
- **THEN** it is nested in the level-two heading and no empty entry is added
