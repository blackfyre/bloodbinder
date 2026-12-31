# code-highlighting Specification

## Purpose

Show code correctly in every language, known or not: the text is never lost, the structure is always the same, and colours need no script in the browser.

## Requirements

### Requirement: Text is never lost
For every code block, the highlighted output with its tags removed and its entities decoded SHALL equal the source of the block. In a finished page, U+FFFD stands
for each control character that HTML does not allow, as `page-templates` says.

#### Scenario: Any input
- **WHEN** blocks of random text, in every shipped language and in an unknown one, are highlighted
- **THEN** the text of each result equals its source, including tabs, trailing spaces, empty lines and characters outside ASCII

### Requirement: Same structure for every language
Every source line SHALL be in its own line element, whether the language is known, unknown or missing. A line ends at a line feed, at a carriage return
with a line feed, or at a carriage return alone.

#### Scenario: Unknown language
- **WHEN** a three-line block names the language `nosuch`
- **THEN** the output has three line elements, exactly as a three-line Go block has

### Requirement: Unknown languages are reported
A language without a grammar SHALL give plain text and a warning with file, line and language name. A block without a language, or with `text`, SHALL give no warning.

#### Scenario: Warning
- **WHEN** line 12 of `notes.md` opens a block with the language `dbmll`
- **THEN** a warning names `notes.md:12`, `dbmll` and similar known names, and the page still shows the code

### Requirement: No script in the browser
Colours SHALL be present in the built files. Showing them SHALL NOT need JavaScript.

#### Scenario: Scripts switched off
- **WHEN** a page with highlighted code is opened with scripts switched off
- **THEN** the code has the same colours as with scripts

### Requirement: A language is added with a file
A grammar file in the site's `grammars` folder SHALL add a language or replace a shipped one, without building Bloodbinder again.

#### Scenario: New language
- **WHEN** a site adds a grammar with the name `recipe` and a page has a block in that language
- **THEN** the block is coloured by that grammar

#### Scenario: Faulty grammar
- **WHEN** a grammar has an invalid regular expression or enters a state that does not exist
- **THEN** the build fails and names the file, the line and the reason

### Requirement: Grammars always end
Highlighting SHALL stop at a fixed limit of work for each block, including the work inside one regular expression. A block that reaches the limit SHALL be shown as plain text, with a warning.

#### Scenario: Grammar that never moves forward
- **WHEN** a grammar has a rule that matches nothing and stays in the same state
- **THEN** the build ends, the block's text is complete and a warning names the grammar

#### Scenario: Expensive expression
- **WHEN** a regular expression uses up its limit on a certain text
- **THEN** this is not treated as "no match": the block is plain text and a warning names the grammar

### Requirement: Shipped languages are proven
A grammar SHALL be shipped only when it gives the expected tokens for at least one test file. For a grammar from another project these SHALL be that project's test files where it has them, and otherwise files of our own.
A file that expects an error of that project's engine SHALL be named as an exception with its reason, and does not count.

#### Scenario: Test files of a language
- **WHEN** the checks run
- **THEN** each shipped language has and passes a test file, and the list of languages that were left out is printed with reasons

### Requirement: Minimum languages
The program SHALL ship grammars for at least Bash, Blade, C, CSS, DBML, Diff, Dockerfile, G-code, Go, HTML, HTTP, INI, Java, JavaScript, JSON, Markdown, PHP, Python, Rust, SCSS, SQL, TOML, TypeScript, Vue and YAML.

#### Scenario: Every minimum language
- **WHEN** a page has one valid block in each of these languages
- **THEN** each block has at least one coloured token and the build gives no warning

### Requirement: Nested languages return
When a language contains another one, the outer language SHALL continue with its own colours after the inner part ends.

#### Scenario: Template language
- **WHEN** a Blade block has an echo `{{ $name }}` followed by an HTML tag
- **THEN** the tag is coloured as it would be without the echo

### Requirement: Light and dark
A theme SHALL define colours for a light and a dark scheme, and the page SHALL follow the reader's setting without a script.

#### Scenario: Reader prefers dark
- **WHEN** the browser reports a preference for dark
- **THEN** code uses the dark colours

### Requirement: Readable colours
The build SHALL refuse a theme in which a token colour has a contrast below 4.5 to 1 against its background, or against the background of marked lines if the theme has one, in either scheme.

#### Scenario: Pale comment colour
- **WHEN** the comment colour has a contrast of 2.2 to 1 in the light scheme
- **THEN** the build fails and names the class, the scheme and the measured contrast

### Requirement: Marked lines
A code fence SHALL accept a list of lines to mark, and the marked lines SHALL be recognisable without colour.

#### Scenario: Marked range
- **WHEN** a fence has `{mark="2,4-5"}`
- **THEN** lines 2, 4 and 5 are marked, and copying the code gives only the code

### Requirement: Lines and tokens as data
Templates SHALL receive a code block as its language, attributes, source text and lines of tokens, not only as finished HTML.

#### Scenario: Own code template
- **WHEN** a site's code template numbers each line itself
- **THEN** it can do so from the list of lines without searching in HTML

### Requirement: Usable alone
The highlighter SHALL be a package that another Blood program can add on its own. It SHALL need no access to files, network or environment.

#### Scenario: Another program
- **WHEN** a program outside this repository adds the package from its tag and gives it a grammar and a text
- **THEN** it receives the lines of tokens, without adding any other package of Bloodbinder
