<p align="center">
  <img src="assets/logo.svg" alt="The word spicky in black and white letters on a background of rainbow stripes" width="480">
</p>

# spicky

spicky is a compact toolkit for clear multi-column cheatsheets in Typst. It gives a page preset
and boxes for definitions, examples and recipes, tables and pseudocode.

The [manual](docs/manual.pdf) contains a guide and a reference.

## Quick start

Start a project from the template:

```sh
typst init @preview/spicky:0.2.2
```

Or import the package into a document:

```typ
#import "@preview/spicky:0.2.2": *

#show: conf.with(
  title: "My Cheatsheet",
  authors: ("Your Name",),
  description: "A concise reference for the course.",
)

= Core ideas

#definition[Definition][
  A useful fact, stated clearly.
][
  An optional third argument is the footer.
]

#example[Example][
  Show the idea in context.
]

#recipe[Recipe][
  Write a short procedure.
]

#grid[
  | *Symbol* | *Meaning* |
  | --- | --- |
  | $alpha$ | First item |
  | $beta$ | Second item |
]

#pseudo[
  + input := data;
  + *for* item *in* input *do*
    + process(item);
  + *end*
]
```

The [example source](https://github.com/bfeitknecht/spicky/blob/v0.2.2/docs/example.typ) makes
this two-column sheet:

![A spicky cheatsheet with notes on calculus, discrete mathematics, linear algebra and probability](assets/preview.png)

## Overview

| Definition                        | Description                                                                         |
| --------------------------------- | ----------------------------------------------------------------------------------- |
| `conf`                            | The page preset. Use it in a show rule: `#show: conf.with(..)`.                     |
| `definition`, `example`, `recipe` | Tinted boxes: a title, a body and an optional footer. They do not break by default. |
| `container`                       | The box below the three helpers above. Set your own `fill` and `border-color`.      |
| `grid`                            | A [tablem](https://typst.app/universe/package/tablem) table with thin inner rules.  |
| `pseudo`, `pseudocode`            | The pseudocode list of [lovelace](https://typst.app/universe/package/lovelace).     |

The boxes accept these named arguments: `fill`, `border-color`, `thickness`, `radius`, `inset` and
`breakable`. They also accept all arguments of
[showybox](https://typst.app/universe/package/showybox).

spicky also exports these functions from other packages: `showybox`, `tablem`, `listtree`,
`syntree`, `automaton`, `lq` (Lilaq) and `diagram`, `edge`, `node` and `fletcher` (Fletcher).

## Configuration

`conf` uses landscape pages, three columns, 8 pt New Computer Modern and numbered headings. Change
only the values that you need:

```typ
#import "@preview/spicky:0.2.2": *

#show: conf.with(
  title: "Linear Algebra",
  authors: ("A. Student",),
  columns: 2,
  margin: 8pt,
  gutter: 4%,
  size: 9pt,
  lang: "en",
  page-numbering: "1/1",
  heading-numbering: "1.1.",
  flipped: true,
)
```

spicky needs Typst 0.13.1 or newer.

## Development

See [CONTRIBUTING.md](https://github.com/bfeitknecht/spicky/blob/master/CONTRIBUTING.md) for the development tools and the release procedure.

## License

[Unlicense](LICENSE). spicky uses
[showybox](https://typst.app/universe/package/showybox),
[tablem](https://typst.app/universe/package/tablem),
[lovelace](https://typst.app/universe/package/lovelace),
[syntree](https://typst.app/universe/package/syntree),
[finite](https://typst.app/universe/package/finite),
[lilaq](https://typst.app/universe/package/lilaq) and
[fletcher](https://typst.app/universe/package/fletcher).
