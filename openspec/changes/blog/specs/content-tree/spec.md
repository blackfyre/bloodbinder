## ADDED Requirements

### Requirement: Symbolic links to excluded posts
With `[blog]` enabled, a symbolic link that would publish an excluded post or one of its owned files under another name SHALL cause an error before writing. Follow links in parent folders when finding the target. Name the link, target, reason and the preview option that helps. Apply the same publication decision to the target and to any post at the link's path.

#### Scenario: An ordinary page would publish a future post
- **WHEN** `about.md` is a symbolic link to a future `news/tree.md` and the blog section is `news`
- **THEN** the build names both paths, the publication date and `--clock`, and writes nothing

#### Scenario: A folder link would publish an owned file
- **WHEN** a symbolic link to a parent of an expired page folder would publish its picture
- **THEN** the build names the picture paths, the expiry and `--clock`, and writes nothing

#### Scenario: Both paths are excluded
- **WHEN** a post path is a symbolic link to a future post and both paths are excluded
- **THEN** neither path is published and the link causes no error

#### Scenario: Preview includes the target
- **WHEN** the preview options make the target visible
- **THEN** the link follows the ordinary rules for symbolic links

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
Except for the selected blog section and term lists, lists SHALL order pages by `weight` when it is set, then by date with the newest first, then by title.

#### Scenario: Mixed pages
- **WHEN** an ordinary section has one page with a weight and two dated pages
- **THEN** the weighted page comes first, followed by the newer and the older page

#### Scenario: Post order
- **WHEN** the selected section has an older weighted post and a newer unweighted post
- **THEN** the newer post comes first

### Requirement: Sections
Every other folder that contains pages SHALL become a section with a page that lists its pages and sections. The chosen blog section instead lists posts across all depths in pages, with direct subsections on page one. `_index.md` supplies its title and text.

#### Scenario: Section without its own file
- **WHEN** `guide/` holds two pages and no `_index.md`
- **THEN** `/guide/` exists, takes its title from the folder name and lists both pages

### Requirement: Front matter
A page SHALL accept YAML front matter between `---` lines or TOML front matter between `+++` lines, with `title`, `description`, `date`, `updated`, `draft`, `weight`, `slug`, `url`, `template` and `params`.
Only on posts accept `summary`, `expires`, `id`, `tags` and configured taxonomy names. `id` stays known with RSS off.
Accept `aliases` and `markdown` on local pages only with their respective site switches.
Read active keys at the top level only.

#### Scenario: Unknown key
- **WHEN** the front matter has a key outside the active names
- **THEN** the build gives a warning with file and line that suggests `params`, and the page can read the value as a parameter

#### Scenario: Broken front matter
- **WHEN** the front matter cannot be parsed
- **THEN** the build fails with the file and the line inside that file

#### Scenario: Text that needs quotation marks
- **WHEN** the front matter has the line `title: Saws: a guide` in YAML, or `title = Saws` in TOML
- **THEN** the message also says that the text needs quotation marks, and shows the line with them

#### Scenario: Mistake that quotation marks do not solve
- **WHEN** a line cannot be read, and it still cannot with its value in quotation marks, or the value is a list, a map or already in quotation marks, or the key takes no text
- **THEN** the message says nothing about quotation marks

#### Scenario: Field outside its scope
- **WHEN** a page outside the selected section has `tags: [oak]`
- **THEN** it keeps the warning and `page.params.tags` value, and strict mode fails

#### Scenario: Field on a post
- **WHEN** a post has `tags: [oak, tools]` and an unrelated parameter under `params`
- **THEN** both tags apply without a warning and the parameter stays available as before
