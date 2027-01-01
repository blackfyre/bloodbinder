## MODIFIED Requirements

### Requirement: Navigation from the folder tree
Each page SHALL show the site's title, navigation made from the sections, the page's place in the site, and its table of contents when it has at least two headings.
Within the chosen blog branch show only the section link, the current chain of subsections and the current post, when applicable.
Link to page one from later pages. Keep the existing rules elsewhere.

#### Scenario: Two levels
- **WHEN** an ordinary section contains another section outside the blog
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

#### Scenario: Large blog
- **WHEN** a blog has 500 posts and a reader opens one in a subsection
- **THEN** its side navigation includes the blog, the subsection and that post, with no sibling posts or page numbers
