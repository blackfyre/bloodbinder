## MODIFIED Requirements

### Requirement: Place gives the address
Unless publication excludes it or an explicit address or blog pattern overrides it, a Markdown file SHALL be published at the address given by its path, without its extension and with a slash at the end.

#### Scenario: Plain file
- **WHEN** the source holds `guide/first-steps.md`
- **THEN** the page is at `/guide/first-steps/`

#### Scenario: Name with spaces, capitals and accents
- **WHEN** the source holds `Guide/Első Lépés.md`
- **THEN** the page is at `/guide/első-lépés/`, and links to it are percent-encoded

#### Scenario: Pattern
- **WHEN** a published post has both a blog pattern and `url: /new/`
- **THEN** its official address is `/new/`

### Requirement: Order
Except for the separate blog lists, lists SHALL order pages by `weight` when it is set, then by date with the newest first, then by title.

#### Scenario: Mixed pages
- **WHEN** a section has one page with a weight and two dated pages
- **THEN** the weighted page comes first, followed by the newer and the older page

#### Scenario: Post order
- **WHEN** an older post has a weight and a newer post has none
- **THEN** the section lists the older one first and the blog archive lists the newer one first
