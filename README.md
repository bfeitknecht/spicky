<p align="center">
  <img src="assets/logo.svg" alt="spicky" width="480">
</p>

# spicky

spicky is a compact toolkit for clear multi-column cheatsheets in Typst. It gives a page preset
and boxes for definitions, examples and recipes, tables and pseudocode.

The [manual](docs/manual.pdf) contains a guide and a reference.

## Quick start

Start a project from the template:

```sh
typst init @preview/spicky:0.2.0
```

Or import the package into a document:

```typ
#import "@preview/spicky:0.2.0": *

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

The [example source](https://github.com/bfeitknecht/spicky/blob/master/docs/example.typ) makes
this two-column sheet:

![A spicky cheatsheet with notes on calculus, discrete mathematics, linear algebra and probability](assets/example.png)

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
#import "@preview/spicky:0.2.0": *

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

The tools come from `flake.nix`. Use `nix develop` or direnv. These recipes are available:

| Recipe                   | Description                                                           |
| ------------------------ | --------------------------------------------------------------------- |
| `just`                   | Show the list of recipes.                                             |
| `just check`             | Do all the checks that CI does.                                       |
| `just test`              | Compile the examples, the README examples and the template.           |
| `just fmt`               | Format all files. `just fmt --check` only shows the bad files.        |
| `just doc`               | Compile the manual, the thumbnail and the README example image.       |
| `just package <dir>`     | Put the package into `<dir>/spicky/<version>`.                        |
| `just install`           | Install the package as `@local/spicky`.                               |
| `just uninstall`         | Remove the package from `@local`.                                     |
| `just install-preview`   | Install the package as `@preview/spicky` to test it before a release. |
| `just uninstall-preview` | Remove the package from `@preview`.                                   |
| `just release`           | Tag `v<version>` from `typst.toml` and push. `--check` only checks.   |

A tag `v<version>` starts the release workflow. Refer to the
[release guide](https://github.com/bfeitknecht/spicky/blob/master/docs/release.md).

## License

[Unlicense](LICENSE.md). spicky uses
[showybox](https://github.com/typst/packages/tree/main/packages/preview/showybox/2.0.4),
[tablem](https://github.com/typst/packages/tree/main/packages/preview/tablem/0.3.0),
[lovelace](https://github.com/typst/packages/tree/main/packages/preview/lovelace/0.3.1),
[syntree](https://github.com/typst/packages/tree/main/packages/preview/syntree/0.3.1),
[finite](https://github.com/typst/packages/tree/main/packages/preview/finite/0.5.1),
[lilaq](https://github.com/typst/packages/tree/main/packages/preview/lilaq/0.6.0) and
[fletcher](https://github.com/typst/packages/tree/main/packages/preview/fletcher/0.5.8).
