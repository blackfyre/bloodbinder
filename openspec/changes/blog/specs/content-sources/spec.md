## MODIFIED Requirements

### Requirement: Fields of a page
A page SHALL accept `path`, `title`, `description`, `date`, `updated`, `draft`, `weight`, `slug`, `template`, `params` and `body`, with the meaning and the checks of front matter. Only `path` SHALL be required by the message format. On posts also accept optional `summary`, `expires`, `id`, `tags` and declared taxonomy names. Accept a supplied `id` whether or not RSS is enabled.
Reject any other field, including `aliases` and `markdown`. Forbid free addresses, finished HTML and files.

#### Scenario: Unknown field
- **WHEN** an answer has the field `titel` in a page
- **THEN** the build fails with the category `answer`, the extension, the number of the line of its output, the path of the page and the nearest known field

#### Scenario: Draft
- **WHEN** a page has `"draft": true` and the build runs without `--drafts`
- **THEN** it is left out and counted as other drafts are

#### Scenario: Site requirements
- **WHEN** a program supplies a non-draft post without a date or, with the feed enabled, without an identifier
- **THEN** the build reports the missing fields for that post even though the message has a valid shape

#### Scenario: Declared taxonomy
- **WHEN** a source supplies `"series": ["Orchard"]` for a post and the site declares `series`
- **THEN** the term includes the post as it would a local post

#### Scenario: Unauthorised fields
- **WHEN** a source gives an undeclared list field, redirect paths or a Markdown copy request
- **THEN** the build rejects the answer before writing any file
