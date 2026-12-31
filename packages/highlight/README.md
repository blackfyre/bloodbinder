# highlight

Syntax highlighting for Blood programs: a text in any language becomes lines of tokens, or HTML with CSS for the light and the dark scheme. Languages
come from grammar files in the XML format of [Chroma](https://github.com/alecthomas/chroma). It is made for
[Bloodbinder](../../README.md), and works without it.

- **It takes text and gives text.** It reads no files and needs no access to files, network or environment (`caps: []`). The page needs no script.
- **The text is never lost.** All tokens joined are the source. If a grammar reaches a limit or would change the text, the result is
  plain text with a warning. If a rule only stands still, the warning comes with the tokens.
- **Each line is an element of its own**, whether the language is known or not.
- **Pale colours are refused:** a theme needs a contrast of at least 4.5 to 1 for each of its colours, in both schemes.

## State

The package comes with the tags of Bloodbinder, the first of which is `v0.1.0`. Its own version is still 0.0.0: names can change. To use it, name a commit, as the
example does, or write `tag: "v0.1.0"` in place of `rev`. Tested with
Blood 0.0.28 on Linux x86-64. Blood's own packages always have the version of the compiler, so another Blood version may refuse this package.

## Example

Three files. A manifest that takes the package from this repository through Git, at a commit:

```blood file=package.blood
Package {
    name: "notes"
    version: "0.1.0"
    entry: "notes.main"
    deps: [
        Dep {
            name: "highlight"
            source: .Git {
                url: "https://github.com/blackfyre/bloodbinder.git"
                rev: "f0f3f6c12f78e951ce5a0b21517cbc3a66c4ef7e"
                path: "packages/highlight"
            }
            caps: []
        }
    ]
}
```

A grammar for a small language of recipes, a theme, and a page. The grammar and the theme are in the program here; they can just as well be read from files.

```blood file=src/main.blood
namespace notes

const GRAMMAR: str = r##"<lexer>
  <config>
    <name>Recipe</name>
    <alias>recipe</alias>
  </config>
  <rules>
    <state name="root">
      <rule pattern="#[^\n]*"><token type="CommentSingle"/></rule>
      <rule pattern="\d+( ?(g|ml|min))?\b"><token type="LiteralNumber"/></rule>
      <rule words="mix bake rest" suffix="\b"><token type="Keyword"/></rule>
      <rule pattern="\w+|\s+|."><token type="Text"/></rule>
    </state>
  </rules>
</lexer>"##

const THEME: str = "# class    light    dark
background #ffffff  #16181d
text       #1f2328  #e6e6e6
comment    #59636e  #9aa4b2
keyword    #a0111f  #ff8a80
number     #0550ae  #79c0ff
"

const RECIPE: str = "# Bread & butter
mix 500 g flour
bake 40 min
"

pub fn main() -> u8 needs { std.sys.Stdio } fails { std.sys.IoError } {
    let library = highlight.Library.load([highlight.Source { file: "recipe.xml", text: GRAMMAR }])
    for f in library.faults { std.sys.Stdio.eprintln("${f.file}:${f.line}: ${f.why}") }
    let theme = try { highlight.Theme.read(highlight.Source { file: "theme.txt", text: THEME })? } catch {
        e => {
            for f in e.faults { std.sys.Stdio.eprintln("${e.file}:${f.line}: ${f.why}") }
            return 1
        }
    }
    let result = library.highlight("recipe", RECIPE)
    if result.warning is .Some(w) { std.sys.Stdio.eprintln(w.message()) }
    std.sys.Stdio.write_out("<style>\n${theme.css()}</style>\n<pre class=\"code\"><code>${result.html()}</code></pre>\n")?
    // The same as data: lines of tokens, each with its kind and its text.
    for token in result.lines[1] { std.sys.Stdio.eprintln("${token.kind.name()} ${std.json.encode(token.text)}") }
    if library.faults.is_empty() { 0 } else { 1 }
}
```

`blood pkg lock`, then `blood run`, prints this page:

```html file=page.html
<style>
.code { background-color: #ffffff }
.code { color: #1f2328 }
.code .tok-comment { color: #59636e }
.code .tok-keyword { color: #a0111f }
.code .tok-number { color: #0550ae }
@media screen and (prefers-color-scheme: dark) {
.code { background-color: #16181d }
.code { color: #e6e6e6 }
.code .tok-comment { color: #9aa4b2 }
.code .tok-keyword { color: #ff8a80 }
.code .tok-number { color: #79c0ff }
}
</style>
<pre class="code"><code><span class="line"><span class="tok-comment"># Bread &amp; butter</span>
</span><span class="line"><span class="tok-keyword">mix</span> <span class="tok-number">500 g</span> flour
</span><span class="line"><span class="tok-keyword">bake</span> <span class="tok-number">40 min</span>
</span></code></pre>
```

and, on standard error, the tokens of the second line:

```text file=tokens.txt
Keyword "mix"
Text " "
LiteralNumber "500 g"
Text " flour\n"
```

`tools/check.sh example` builds these files as a package of its own, and compares both outputs with this page. It takes the highlighter through Git, but from
a commit that it makes of the present files, so address and commit of the manifest are replaced. `./dev sh tools/example.sh --as-written` builds the
example with the address and the commit above. Run it when the example or the interface changes, and name a newer commit if it fails.

## What there is

| | |
|---|---|
| `Library.load(sources)` | Loads grammar files together, because one can use another. A later one replaces an earlier one with the same name. `faults` names file, line and reason for each that cannot be used |
| `Library.open(shelf, sources)`, `listing(source)` | For a program with many grammars: `listing` gives what a grammar is called and uses, and `open` takes such a list and reads a grammar of it only when a text needs it. The grammars in `sources` are loaded at once |
| `library.load_and_highlight(language, text)` | Like `highlight`, for a library that was made with `open` |
| `library.highlight(language, text)` | Gives `lines` of tokens and a `warning`, or none. `language` is a grammar's name or alias, in capitals or not, or the end of a file name, such as `yml`; empty or `text`, in capitals or not, means plain text |
| `library.find(name)`, `library.languages()` | The name of the grammar for a language, if there is one, and the names of all grammars |
| `library.known()` | For each grammar its `file`, `name` and `aliases` |
| `result.html()` | The lines as HTML, for the inside of `<pre class="code"><code>` |
| `token.kind.name()`, `token.kind.class()` | Chroma's name of the kind, such as `LiteralNumber`, and the class in HTML and themes, such as `number` |
| `Theme.read(source)` | Reads and checks a theme, or fails with everything that is wrong with it |
| `theme.css()` | The style sheet for both schemes |

**Grammars** are not part of this package. [packages/grammars](../grammars/README.md) has 241, with their licences. A program that passes them on has to
pass on their notices.

**A theme** is a text with a line for each class: its name, its colour in the light scheme and in the dark one, as `#rrggbb`. A line that starts with `#` is
a remark. `background` and `text` are needed. `marked` is the background of lines that a page marks with an element of the class `marked`; without a line they
have no background of their own. Every colour is checked against both backgrounds. The others are `comment`, `keyword`, `string`, `number`, `type`, `function`, `property`, `variable`, `operator`,
`inserted` and `deleted`; without a line they look like `text`.

**Limits.** Highlighting one text stops at a limit of steps, of nesting and of work in one regular expression; there is no limit in seconds. What differs
from Chroma is in [packages/grammars](../grammars/README.md#what-differs-from-chroma).

## Licence

[MIT](../../LICENSE)
