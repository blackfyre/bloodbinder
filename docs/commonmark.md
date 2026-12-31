# CommonMark: the intended differences

Bloodbinder reads Markdown as CommonMark 0.31.2 with some extensions. The examples of that specification are rendered on every check, with raw
HTML allowed and identifiers of headings off. Each result has to equal the expected HTML, except for the examples in this list. The check fails when
an example is missing here, and when an example is here that gives the expected HTML.

```sh
./dev sh tools/commonmark.sh        # the examples that differ
./dev sh tools/commonmark.sh 611    # one of them in full
```

| Example | Section | Reason |
|---|---|---|
| 602 | Autolinks | links |
| 606 | Autolinks | links |
| 608 | Autolinks | links |
| 611 | Autolinks | links |
| 612 | Autolinks | links |

The reasons:

- **links:** a web or mail address in running text becomes a link without `<` and `>`. This is one of GitHub's extensions, which our specification asks
  for.

What the comparison does not count as a difference:

- `<br />` and `<br>` are the same. We write the second form, also for `<hr>` and `<img>`.
- The tags around a code block. A block is data for a template, so the comparison writes them in the form of CommonMark. The language and the text of
  the block are compared.
