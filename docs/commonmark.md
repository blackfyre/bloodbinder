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
| 520 | Links | images |
| 572 | Images | images |
| 573 | Images | images |
| 574 | Images | images |
| 575 | Images | images |
| 576 | Images | images |
| 577 | Images | images |
| 578 | Images | images |
| 580 | Images | images |
| 581 | Images | images |
| 582 | Images | images |
| 583 | Images | images |
| 584 | Images | images |
| 585 | Images | images |
| 586 | Images | images |
| 588 | Images | images |
| 589 | Images | images |
| 591 | Images | images |
| 602 | Autolinks | links |
| 606 | Autolinks | links |
| 608 | Autolinks | links |
| 611 | Autolinks | links |
| 612 | Autolinks | links |

The reasons:

- **images:** an image that is alone in its paragraph is written without the `<p>` around it, as our specification asks. Nothing else differs in these
  examples.
- **links:** a web or mail address in running text becomes a link without `<` and `>`. This is one of GitHub's extensions, which our specification asks
  for.

What the comparison does not count as a difference:

- `<br />` and `<br>` are the same. We write the second form, also for `<hr>` and `<img>`.
- The tags around a code block. A block is data for a template, so the comparison writes them in the form of CommonMark. The language and the text of
  the block are compared.
