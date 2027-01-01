# default-look Specification

## Purpose

Give every folder of Markdown a finished appearance from the first build, readable for everybody and without requests to other servers.

## Requirements

### Requirement: Navigation from the folder tree
Each page SHALL show the site's title, navigation made from the sections, the page's place in the site, and its table of contents when it has at least two headings.

#### Scenario: Two levels
- **WHEN** a site has a section with a section inside it
- **THEN** a page in the inner section shows links to both and marks itself as the present page

#### Scenario: Large site
- **WHEN** a site has many sections, and one of them has more than 100 pages
- **THEN** the navigation of a page opens only the sections above it, and of a section with more than 100 pages it shows only the present one

#### Scenario: Very many sections
- **WHEN** a site has more than 100 sections beside each other, at the top or in a section
- **THEN** of these the navigation of a page shows only the one that holds the page, and the page of the section above lists them all

#### Scenario: Nothing to list
- **WHEN** a site has no sections or more than 100 at the top, and no page or more than 100 beside them
- **THEN** its pages outside of all sections have no navigation, and their place in the site leads to the home page, which lists all pages and sections

### Requirement: Text before navigation on small screens
On a narrow screen, navigation and table of contents SHALL be closed above the text and open without a script. On a wide screen both SHALL be open beside the text, in browsers that can show closed parts by style.

#### Scenario: Narrow and wide
- **WHEN** a page with many headings in a large site is opened 320 and 1280 pixels wide
- **THEN** at 320 pixels its title is on the first screen, and at 1280 pixels navigation and table of contents are visible

### Requirement: Page for unknown addresses
The built-in templates SHALL give a page `404.html` with the site's navigation and a link to the home page, unless the site publishes something of its own at or below that address.

#### Scenario: Unknown address
- **WHEN** a site has neither a file nor a page at `/404.html`
- **THEN** the page says that nothing was found, and its links begin with the path of the base address

### Requirement: No script and no foreign requests
Built-in pages SHALL work without JavaScript and SHALL NOT request anything from another server.

#### Scenario: Requests of a page
- **WHEN** a built page is opened in a browser that records requests
- **THEN** every request goes to the site itself and none is for a script

### Requirement: One style sheet
All pages SHALL load one style sheet of the site, whose address begins with the path of the base address and changes when its text changes. A site SHALL be able to load a style sheet of its own by replacing one short template.

#### Scenario: Other theme
- **WHEN** the theme of a site changes and the site is built again
- **THEN** the pages refer to a style sheet with another address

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

### Requirement: Marked lines have a sign
A marked line of code SHALL have a sign that is neither its background nor its colour, also when the line is empty.

#### Scenario: Forced colours
- **WHEN** a page with an empty marked line is opened while the reader's own colours replace those of the page
- **THEN** a bar stands beside that line and beside no line that is not marked

### Requirement: Small screens and wide code
At a width of 320 pixels no page SHALL scroll sideways as a whole. Wide code and tables SHALL scroll in their own area.

#### Scenario: Long line of code
- **WHEN** a page with a 200-character line of code is opened 320 pixels wide
- **THEN** only the code block scrolls sideways, and the keyboard can scroll it

#### Scenario: Wide table
- **WHEN** a page with a table that is wider than the screen is opened
- **THEN** only the table scrolls sideways, and the keyboard can scroll it

### Requirement: Headings and pictures have their place
The title of a page SHALL grow with the width of the screen. A heading that is reached by a link SHALL stand below the edge of the window. The place of a picture whose
size is known SHALL be free before the picture arrives. Lines of a paragraph SHALL break without a single short word at the end where the browser can do that, and the line below a link SHALL
keep a distance from its letters.

#### Scenario: Two widths
- **WHEN** a page is opened 320 and 1280 pixels wide
- **THEN** its title is 2rem high at 320 pixels and 2.5rem at 1280 pixels

#### Scenario: Link to a heading
- **WHEN** the reader follows a link to a heading in the middle of a long page
- **THEN** there is a small space between the edge of the window and the heading

#### Scenario: Browser without the newer wrapping
- **WHEN** a browser does not know `text-wrap: pretty`
- **THEN** paragraphs wrap as usual

#### Scenario: Slow picture
- **WHEN** a page with a picture of the site is opened and the picture arrives later than the text
- **THEN** the text below the picture does not move

### Requirement: Language of the page
Each page SHALL state its language, taken from the configuration, with English as the default.

#### Scenario: Hungarian site
- **WHEN** the configuration has `language = "hu"`
- **THEN** each page has `lang="hu"`

### Requirement: What the head of a page says
Each built-in page SHALL state in its head, from its own data, its description, its official address, and for previews of links (Open Graph) its title, description, address, type, the title of the site, and language with region. A value that the page does not have SHALL be left out, and none SHALL be guessed. The description of the site SHALL count as that of its home page only. A site SHALL be able to change or extend this without copying the template that surrounds every page.

#### Scenario: Everything is known
- **WHEN** a page has a description, and the settings have a `base_url` and `language = "pt-BR"`
- **THEN** its head has one link to the official address, equal to `page.absolute_url`, and the Open Graph values title, description, address, type, site name and the locale `pt_BR`

#### Scenario: Little is known
- **WHEN** a page has no description, and the settings have no `base_url` and `language = "hu"`
- **THEN** its head has no description, no official address and no locale

#### Scenario: Page for unknown addresses
- **WHEN** the built-in page `404.html` is written for a site with a `base_url`
- **THEN** its head has no official address and no Open Graph values

#### Scenario: Hostile text
- **WHEN** the title and description of a page contain quotes and tags
- **THEN** they are text in the head, and the page has no tag from them

### Requirement: Words of the templates
Every word that the built-in templates write SHALL be replaceable in the settings, under `params.words`. A word that is missing there SHALL be English.

#### Scenario: One word replaced
- **WHEN** the configuration has only `contents = "Tartalom"` under `[params.words]`
- **THEN** the table of contents has this title, and the other words are English

#### Scenario: Misspelt word
- **WHEN** the configuration has `contens = "Tartalom"` under `[params.words]`
- **THEN** the build gives a warning with the file and the line, and names the words that there are

#### Scenario: Words of a site's own templates
- **WHEN** a template of the site has the name of that key in it, or reads words in another way than by name, such as in a loop
- **THEN** no warning is given
