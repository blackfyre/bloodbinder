# Messages of extensions

What an extension says and what it is told, as [JSON Schema](https://json-schema.org/draft/2020-12) with examples. Nothing of this can be used yet: no version of Bloodbinder runs extensions.
The [OpenSpec change](../openspec/changes/archive/2027-01-01-extensions/proposal.md) has the rules. The interfaces are experimental.

| Schema | Describes |
|---|---|
| [extension.json](extension.json) | the file `extension.toml` of an extension, by the values in it |
| [content-source-1/request.json](content-source-1/request.json) | the line that a content source gets |
| [content-source-1/answer.json](content-source-1/answer.json) | each line that a content source writes |
| [functions-1/arguments.json](functions-1/arguments.json) | what a function in Lua gets |
| [functions-1/result.json](functions-1/result.json) | what it returns |

The number in the name of a folder is the version of the interface.

## Examples

The examples of `NAME.json` are in the folder `NAME` beside it.

| Folder | The schema | The program |
|---|---|---|
| `valid` | allows it | takes it |
| `invalid` | does not allow it; in an answer, at least one line | refuses it |
| `refused` | allows it, each line of an answer by itself | refuses it, because of something that no schema says: the order of the lines, the files in the folder, or a secret |

A file is named after the scenario of the specification that it shows, and after a point comes the category of the failure: `end-without-done.ended.jsonl`. Names that are no scenario show a rule that a requirement states. An example without a category
in `invalid` is no failure of an extension: the schema forbids it to Bloodbinder itself, or a template is wrong.

- An example for `extension.toml` holds its values as JSON. The folder of the extension also has the files `reading.lua` and `books.py`, and the site grants the variable `BOOKS_TOKEN` only.
- An answer is a file with everything that a program writes before it ends with code 0. The variables in [content-source-1/environment.json](content-source-1/environment.json) are granted to it. Their values are made up.
- Some failures have no example, because they are no matter of messages: `not-allowed`, `start`, `timeout`, `limit` and `files`.
