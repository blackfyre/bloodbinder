## Purpose

Let a site add small functions in Lua to its templates, which can calculate with what they are given and can reach nothing else.

## ADDED Requirements

### Requirement: A function is used like a filter
Each name in `functions` of an extension of the kind `functions` SHALL be usable in every template of the site as a filter. The function SHALL get the value before the sign `|` as its first argument and the arguments in brackets after it.

#### Scenario: Smallest function
- **WHEN** `extensions/reading/reading.lua` defines `reading_minutes(text)`, the extension names it, the settings name the extension, and a template has `{{ page.content | reading_minutes }} min`
- **THEN** the page shows the number that the function returned, followed by ` min`

#### Scenario: Written as a call
- **WHEN** a template has `{{ reading_minutes(page.content) }}`
- **THEN** the build fails with file and line, and the message shows the form `value | reading_minutes`

### Requirement: A site has at most eight extensions with functions
A site SHALL have at most 8 extensions of the kind `functions`. One more SHALL fail the build with the category `settings`, before any script runs, and the message SHALL say that one extension can hold many functions. The limit of memory counts for each extension on a page, and whoever made a site is not to choose how much memory its build takes.

#### Scenario: Ninth extension
- **WHEN** the settings name nine extensions with functions
- **THEN** the build fails with the category `settings`, the line of the ninth one in the settings and the largest number that is allowed, and no script has run

#### Scenario: Other kinds do not count
- **WHEN** the settings name eight extensions with functions and a content source
- **THEN** the build does not fail because of their number

### Requirement: Names are used once
A function with the name of a filter of Bloodbinder, or with the name of a function of another extension, SHALL fail the build. So SHALL a name in `functions` that the file does not define as a function.

#### Scenario: Two extensions
- **WHEN** two extensions both have a function `shout`
- **THEN** the build fails with the category `settings` and names both extensions and the function

#### Scenario: Name of a filter
- **WHEN** an extension has a function `upper`
- **THEN** the build fails and says that Bloodbinder has a filter of this name

### Requirement: Values that go in and come out
A function SHALL get and return text, numbers, true and false, lists and maps. A date SHALL reach it as text in the form of front matter. A page or the site as a whole, and an empty value, SHALL be refused with file and line of the template. A result SHALL count as plain text or data and never as finished HTML, whatever went in.

#### Scenario: Markup in a result
- **WHEN** a function returns `<b>x</b>` and the template writes it without `raw`
- **THEN** the page shows these characters as text

#### Scenario: Table as a list or a map
- **WHEN** a function returns a table with the keys 1 to n, a table whose keys are all text, or an empty table
- **THEN** the template gets a list, a map in the order of its names, or an empty list

#### Scenario: Result that is no value
- **WHEN** a function returns a function, a table with both kinds of key, text that is not UTF-8, or a number that is infinite or no number
- **THEN** the build fails with the category `answer`, the extension, the function, and the file and line of the template

#### Scenario: Whole page as an argument
- **WHEN** a template has `{{ page | shout }}`
- **THEN** the build fails with file and line and says to give one of its entries, such as `page.title`

### Requirement: A function reaches nothing
A function SHALL NOT be able to read or write a file, open a connection, start a program, read the environment or the clock, load other code, or see data of the site that it was not given.

#### Scenario: Ways out
- **WHEN** a script asks for `io`, `os`, `debug`, `package`, `require`, `load`, `loadstring`, `loadfile`, `dofile`, `getfenv`, `setfenv` or `coroutine`
- **THEN** each of them is `nil`, and the names that do exist are exactly those of a list in the tests

### Requirement: The same arguments give the same result
A function SHALL give the same result for the same arguments on the same page in every build and on every machine. The script SHALL be loaded anew for each page, so that nothing it keeps reaches another page, and once more for the template of the page after the code blocks and elements in its text. Random numbers SHALL be the same in every build.

#### Scenario: Script that counts
- **WHEN** a script counts its calls in a global name and a template on each of two pages calls it once
- **THEN** both pages show 1

#### Scenario: Script that counts in code blocks
- **WHEN** the template for code calls that function, `page.html` calls it once, and a page has two code blocks
- **THEN** the blocks show 1 and 2, and the template of the page shows 1

### Requirement: Functions always end
A call of a function, and the loading of its file, SHALL be ended by a limit of steps, of memory and of depth, which the script cannot catch. Each call SHALL also count towards the steps of the page, and the calls for the text of a page SHALL count together with those of its template. So SHALL, on a page that called a function, all its other steps and each search for a name in a map. The value before the sign `|` and all arguments of one call together SHALL be no larger than one value of a template may be, and all results for one page together SHALL have a limit of their size. Reaching a limit SHALL fail the build with the category `limit`, the extension, the function, and the file and line of the template. Reaching a limit of the page itself, for its steps or the size of values and results, SHALL fail the build with the file and line of the template and the limit.

#### Scenario: Endless loop
- **WHEN** a function has `while true do pcall(f) end`
- **THEN** the build fails with the category `limit`

#### Scenario: Memory
- **WHEN** a function doubles a text without end, or asks for a text of 1 GB
- **THEN** the build fails with the category `limit`, and the memory of the program stayed below a limit that the documentation names

#### Scenario: Many calls in many parts of a page
- **WHEN** a page has three code blocks, and the template for code calls a function 4,000 times for each
- **THEN** the build fails, because the page takes more steps than it may, with the file and line of the template

#### Scenario: Large results in many parts of a page
- **WHEN** the template for code gets a text of 21 MB from a function, and a page has five code blocks
- **THEN** the build fails with the file and line of the template and the limit of 100,000,000 bytes for a page

#### Scenario: Many large arguments
- **WHEN** a template gives a text of 7 MB to a function as five arguments
- **THEN** the build fails with the file and line of the template, because together they are larger than one value may be

### Requirement: Mistakes in a script name their place
A script that cannot be read SHALL fail the build with its file and line. A function that raises an error SHALL fail the build with the extension, the function, its message, and the file and line of the template that called it. When the line in the script is not known, the message SHALL NOT invent one.

#### Scenario: Error in a function
- **WHEN** `shout` calls `error("no text")`, called from line 4 of `page.html`
- **THEN** the message has `page.html:4`, the extension, `shout`, the category `failed` and `no text`
