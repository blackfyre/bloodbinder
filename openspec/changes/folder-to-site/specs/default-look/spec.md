## Purpose

Give every folder of Markdown a finished appearance from the first build, readable for everybody and without requests to other servers.

## ADDED Requirements

### Requirement: Navigation from the folder tree
Each page SHALL show the site's title, navigation made from the sections, the page's place in the site, and its table of contents when it has at least two headings.

#### Scenario: Two levels
- **WHEN** a site has a section with a section inside it
- **THEN** a page in the inner section shows links to both and marks itself as the present page

### Requirement: No script and no foreign requests
Built-in pages SHALL work without JavaScript and SHALL NOT request anything from another server.

#### Scenario: Requests of a page
- **WHEN** a built page is opened in a browser that records requests
- **THEN** every request goes to the site itself and none is for a script

### Requirement: Light and dark pages
The built-in look SHALL follow the reader's preference for a light or dark scheme.

#### Scenario: Both schemes
- **WHEN** the same page is opened with each preference
- **THEN** page, code and navigation all use the matching colours

### Requirement: Accessible pages
Built-in pages SHALL meet WCAG 2.2 level AA in the points that an automatic check can test, and SHALL be usable with a keyboard alone.

#### Scenario: Automatic check
- **WHEN** the documentation site is checked in both schemes with an accessibility checker
- **THEN** it reports no violation of level A or AA

### Requirement: Small screens and wide code
At a width of 320 pixels no page SHALL scroll sideways as a whole. Wide code and tables SHALL scroll in their own area.

#### Scenario: Long line of code
- **WHEN** a page with a 200-character line of code is opened 320 pixels wide
- **THEN** only the code block scrolls sideways, and the keyboard can scroll it

### Requirement: Language of the page
Each page SHALL state its language, taken from the configuration, with English as the default.

#### Scenario: Hungarian site
- **WHEN** the configuration has `language = "hu"`
- **THEN** each page has `lang="hu"`
