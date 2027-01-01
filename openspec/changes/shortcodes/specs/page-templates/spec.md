## ADDED Requirements

### Requirement: Template for a Markdown table
When present, `templates/markdown/table.html` SHALL render every Markdown table as a block, including its surrounding wrapper, also inside another element.
Without it, the existing renderer SHALL keep identical bytes. Recognise `table.html` among the known element files.
Apply the same checks, context, escaping, limits, Lua rules and diagnostics as for other block elements.
Supply `page`, `site`, and `element` with the usual `id`, `classes`, `attributes` and `html_attributes`.

#### Scenario: Default rendering
- **WHEN** a site has no table template
- **THEN** the existing wrapper and table stay byte for byte

### Requirement: Table cells
Add `element.head` as a list of cells and `element.rows` as a list of lists of cells, in document order.
Each cell SHALL have `align` (`left`, `center`, `right` or empty text) from its column and `content` as finished inline HTML without cell tags.
Render head then rows, left to right, before the table.
Pad missing cells with empty content. Omit surplus cells with the existing warning.

#### Scenario: Alignment and width
- **WHEN** a table has four columns with delimiters `:---`, `:---:`, `---:` and `---`, then rows of three and five cells
- **THEN** the head and both rows have four cells aligned left, centre, right and unspecified respectively, with one empty cell and one warning

#### Scenario: Head alone
- **WHEN** the table ends after the delimiter row
- **THEN** the template receives the head and an empty list of rows

#### Scenario: Checked children
- **WHEN** a table in a quote contains emphasis, a link and an image, and all four elements have templates
- **THEN** the table gets the emphasis and the rendered link and image once without double escaping, and the quote gets the rendered table

#### Scenario: Restrictions still apply
- **WHEN** a source without raw HTML permission supplies a table with a forbidden event attribute and a script address
- **THEN** the usual warnings remain and neither reaches the output through normal interpolation of `html_attributes` or cell content

#### Scenario: Table error
- **WHEN** a table template requests `page.content`
- **THEN** the error names the template line and the first table's page and header line
