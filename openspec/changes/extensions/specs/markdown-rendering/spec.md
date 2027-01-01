## MODIFIED Requirements

### Requirement: Raw HTML
Raw HTML SHALL be left out by default with a warning that names file and line, and SHALL pass unchanged when the configuration allows it. For a page from a content source, only the setting `raw_html` in the table of that extension SHALL count, for raw HTML and for attributes.

#### Scenario: Not allowed
- **WHEN** a page contains `<kbd>Esc</kbd>` and the setting is off
- **THEN** the word "Esc" is shown without the tag and one warning is given

#### Scenario: Page from a content source
- **WHEN** the site has `raw_html = true`, the table of the extension does not, and a page from it contains `<kbd>Esc</kbd>`
- **THEN** the word "Esc" is shown without the tag and one warning names the extension and the page
