## Purpose

Turn Markdown into HTML in a way that authors of existing sites expect, and report what cannot be understood instead of dropping it.

## ADDED Requirements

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
- **WHEN** a code block has an attribute whose name begins with `data-`, and raw HTML is not allowed
- **THEN** a template finds it among the attributes of the block, it is not written to the page, and a warning says so

### Requirement: Heading identifiers
Every heading SHALL have an identifier that is unique in its page, made from its text in the style of GitHub unless the author sets one.

#### Scenario: Same heading twice
- **WHEN** a page has two headings "Example"
- **THEN** their identifiers are `example` and `example-1`

### Requirement: Image that stands alone
An image that is the only content of its paragraph SHALL be written without the paragraph around it.

#### Scenario: Image between paragraphs
- **WHEN** a line with one image stands between two paragraphs
- **THEN** the image is not inside a `<p>` element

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
Raw HTML SHALL be left out by default with a warning that names file and line, and SHALL pass unchanged when the configuration allows it.

#### Scenario: Not allowed
- **WHEN** a page contains `<kbd>Esc</kbd>` and the setting is off
- **THEN** the word "Esc" is shown without the tag and one warning is given

### Requirement: Table of contents
Each page SHALL offer its headings as a nested list to templates, with text, level and identifier.

#### Scenario: Skipped level
- **WHEN** a level-four heading follows a level-two heading
- **THEN** it is nested in the level-two heading and no empty entry is added
