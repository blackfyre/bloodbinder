---
title: Every element
description: A long page with everything that Markdown gives.
date: 2026-12-29
updated: 2026-12-31T18:05:00+01:00
weight: 1
---
This paragraph has *emphasis*, **strong words**, ~~words that no longer count~~, `code in a line` and [a link to another page](joints/dovetail.md#).
A line of technical text should not be so long that the eye loses its way back, and not so short that it jumps all the time.

## Headings

Each heading is an entry in the contents of this page.

### The third level

Text below a heading of the third level.

#### The fourth level

Text below a heading of the fourth level.

##### The fifth level

Text below a heading of the fifth level.

###### The sixth level

Text below a heading of the sixth level.

## Lists

- Saw
- Chisel
  - narrow
  - wide
    1. for oak
    2. for beech
- Plane

1. Measure twice.
2. Cut once.

   A second paragraph in the same entry.

3. Sweep the floor.

### Tasks

- [x] Sharpen the saw
- [ ] Order oak from [the wood yard](https://example.org/yard)
- [ ] Oil the bench
  - [x] Buy oil

## Notes and quotes

> [!NOTE]
> A note says what is good to know, with [a link](joints/lap.md) and `code`.

> [!TIP]
> Rub the blade with wax.

> [!IMPORTANT]
> Wear glasses.

> [!WARNING]
> A blunt chisel slips.

> [!CAUTION]
> Never cut towards your hand.
>
> ```sh
> ./saw --towards-hand
> ```

> A quote is somebody else's words. It can have more than one paragraph.
>
> > And a quote inside it.

## Tables

| Tool | Edge | Price |
|------|:----:|------:|
| Saw | 24 teeth | 12.50 |
| Chisel | 18 mm | 9.00 |
| Plane with a long name | `50 mm` | 140.00 |

This one is wider than the text. The planks in stock, invented for this page:

| Wood | January | February | March | April | May | June | July | August | September | October | November | December |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Oak | 11 | 12 | 13 | 14 | 11 | 12 | 13 | 14 | 11 | 12 | 13 | 14 |
| Beech | 9 | 10 | 11 | 12 | 9 | 10 | 11 | 12 | 9 | 10 | 11 | 12 |
| Pine | 14 | 15 | 16 | 17 | 14 | 15 | 16 | 17 | 14 | 15 | 16 | 17 |

## Pictures

![A drawing of a hand saw with a brown handle](saw.svg)

A small ![hand saw](saw.svg){width=60 height=21} stands in a line of text.

## Footnotes

Measure twice.[^why] Then measure again,[^again] because of the first reason.[^why]

[^why]: Wood does not grow back.

    Neither do fingers.

[^again]: It costs nothing.

---

## Code

```go {file="cmd/saw/main.go" mark="6-8"}
package main

import "fmt"

// Cut gives the length of each piece.
func Cut(length float64, pieces int) float64 {

	return length / float64(pieces) // the saw takes some too
}

func main() { fmt.Printf("%.1f cm\n", Cut(240, 7)) }
```

A line of 200 characters:

```sh
echo plank-01 plank-02 plank-03 plank-04 plank-05 plank-06 plank-07 plank-08 plank-09 plank-10 plank-11 plank-12 plank-13 plank-14 plank-15 plank-16 plank-17 plank-18 plank-19 plank-20 plank-21 plank-
```

Code without a language, with an empty line that is marked:

```text {mark=2}
above

below
```

```diff
- cut once, measure twice
+ measure twice, cut once
```

```html
<p class="saw">A &amp; B</p>
```

    An indented block has no language.
