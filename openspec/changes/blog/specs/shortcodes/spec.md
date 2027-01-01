## MODIFIED Requirements

### Requirement: Site templates and output
Only a direct file `templates/shortcodes/NAME.html` with a valid name SHALL define a shortcode. Lookup SHALL be exact and case sensitive.
Bloodbinder SHALL provide no built-in shortcodes. A feed rendering SHALL prefer `NAME.feed.html` in the same folder and otherwise use the ordinary file.
Apply the choice independently at every depth. A feed file alone SHALL NOT define a name.
Builds SHALL skip feeds unless the site requests one. Check only used templates.

#### Scenario: Feed file alone
- **WHEN** a site has only `badge.feed.html` for `badge`
- **THEN** a call fails with the missing ordinary path

#### Scenario: Two renderings
- **WHEN** a test renders a box containing a badge for the page and for a feed, and only the badge has both files
- **THEN** the box uses its ordinary file twice and contains the corresponding badge each time

#### Scenario: Ordinary build
- **WHEN** an unused feed template contains a syntax error
- **THEN** a page using the ordinary file still builds

#### Scenario: Feed in a build
- **WHEN** a post in the feed uses a shortcode with both forms
- **THEN** the feed uses the feed form and the page keeps the ordinary form
