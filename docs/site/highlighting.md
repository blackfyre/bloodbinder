---
description: Languages, marked lines, a language of your own, and other colours.
weight: 4
---
# Highlighting

Name the language behind the fence, and the code gets colours:

````markdown
```python {file="count.py" mark="2"}
for tooth in range(1, 25):
    print(tooth)
```
````

It looks like this:

```python {file="count.py" mark="2"}
for tooth in range(1, 25):
    print(tooth)
```

`file` shows a name above the code, and `mark` marks lines, such as `mark="2,4-5"`. Both can be left out. The colours are in the finished pages, so readers
need no script.

- **241 languages** come with the program. The [list of languages](languages.md) has the names that you can write behind the fence.
- **Without a language, or with `text`,** code has no colours.
- **A language that the program does not know** gives a warning with similar names, and the code is shown without colours.

[Markdown](markdown.md#code) has the details and the HTML.

## A language of your own

A grammar is a file that describes a language. Each file in the folder `grammars` whose name ends with `.xml` is one, in the
[XML format of Chroma](https://github.com/alecthomas/chroma/tree/v3.1.1/lexers/embedded). This one is for recipes:

```xml {file="grammars/recipe.xml"}
<lexer>
  <config>
    <name>Recipe</name>
    <alias>rcp</alias>
  </config>
  <rules>
    <state name="root">
      <rule pattern="#[^\n]*"><token type="CommentSingle"/></rule>
      <rule pattern="\d+"><token type="LiteralNumber"/></rule>
      <rule words="mix bake" suffix="\b"><token type="Keyword"/></rule>
      <rule pattern="\w+|\s+|."><token type="Text"/></rule>
    </state>
  </rules>
</lexer>
```

A page then uses it by its name or its alias:

````markdown
```recipe
mix 2 eggs # fast
```
````

- **A grammar with the `<name>` of one that comes with the program** replaces it, also where other languages use it. Capitals do not count.
  Its aliases replace the old ones too, so list all that your pages use. If another language needs a state of the old grammar that the new one does not
  have, the build has an error that names the grammar of that language and the state.
- **A name or alias that leads to another grammar** gives a warning.
- **A faulty grammar is an error** with file, line and reason, also when no page uses it.
- **Other files** in the folder are not read, so a licence can stand beside a grammar.

## Other colours for code

Put the colours into a text file in the source folder, and name it in `bloodbinder.toml`:

```toml {file="bloodbinder.toml"}
theme = "colours.txt"
```

Each line of the file has a class, its colour in the light scheme and its colour in the dark one:

```text {file="colours.txt"}
# class     light    dark
background  #ffffff  #16181d
text        #1f2328  #e6e6e6
comment     #59636e  #9aa4b2
keyword     #a0111f  #ff8a80
```

- **`background` and `text`** are needed. The other classes are `comment`, `keyword`, `string`, `number`, `type`, `function`, `property`, `variable`,
  `operator`, `inserted` and `deleted`. Without a line they look like `text`.
- **`marked`** is the background of marked lines. Without it, only the bar beside them shows that they are marked.
- **A line that starts with `#`** is a remark.
- **A colour that is hard to read is an error:** each needs a contrast of at least 4.5 to 1 against `background` and `marked`, in both schemes.

The theme is for code. The colours of the page around it change only with a [style sheet of your own](look.md#colours).
