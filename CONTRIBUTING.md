# Contributing to spicky

## Tools

The tools come from `flake.nix`. Use `nix develop`, or direnv with the `.envrc` file. The
formatters are in `treefmt.toml`. `just fmt`, `nix fmt`, CI and Zed (`.zed/settings.json`) all
use them.

## Recipes

Run `just` to see the list of recipes.

| Recipe                   | Description                                                                                                                    |
| ------------------------ | ------------------------------------------------------------------------------------------------------------------------------ |
| `just build [out]`       | Copy the package files into `<out>/preview/spicky/<version>`.                                                                  |
| `just generate`          | Remake the files that Git keeps: `--manual` (`docs/manual.pdf`) and `--images` (`assets/thumbnail.png`, `assets/preview.png`). |
| `just fmt`               | Format all files. `just fmt --check` only shows the bad files.                                                                 |
| `just test`              | Compile the tests, the examples and the README examples.                                                                       |
| `just check`             | Do all the checks that CI does.                                                                                                |
| `just clean`             | Remove the files that the recipes make.                                                                                        |
| `just bump --patch`      | Write the next version into all files and date `CHANGELOG.md`. Or `--minor`, `--major`.                                        |
| `just install`           | Install the package as `@local/spicky`.                                                                                        |
| `just uninstall`         | Remove the package from `@local`.                                                                                              |
| `just release [--check]` | Tag the version and push the tag. `--check` validates only.                                                                    |
| `just publish`           | Push the released package to the fork of `typst/packages`.                                                                     |

## CI

- `ci.yaml` runs `just check` with the tools of `flake.lock`. It also runs `just test` with the
  minimum Typst version, the `compiler` field in `typst.toml`.
- `release.yaml` runs on a tag `v<version>`. It runs `just check` and makes the package. It
  checks the package with the image of the `typst/packages` bot
  (`ghcr.io/typst/package-check`). Then it publishes the GitHub Release with the notes from
  `CHANGELOG.md` (they are in the tag message), the manual and the package archive.

## Release

1. Write the changes below `## [Unreleased]` in `CHANGELOG.md`.
2. Run `just bump --patch`, `--minor` or `--major`. It writes the version, dates the notes and
   makes the manual and the images again.
3. Review the diff. Commit and push to `main`.
4. Run `just release --check`, then `just release`.
5. Wait for the `Release` workflow. If it fails, fix the problem and release a new patch
   version. Do not move a tag.

## Typst Universe

CI does not submit the package. After the GitHub Release:

1. Run `just publish`. It pushes the package archive of the GitHub Release to the branch
   `spicky-X.Y.Z` of the fork `bfeitknecht/packages`.
2. Write the pull request text. Use the template of `typst/packages`: new package or update,
   a description, and the reasons for any allowed lint.
3. Run the `gh pr create` command that `just publish` shows.

## Notes

- `compiler` in `typst.toml` is 0.13.1. `finite` 0.5.1 imports `cetz` 0.4.2, which needs Typst
  0.13.1. Thus `typst.toml` allows the lint `manifest/package/compiler/patch`.
