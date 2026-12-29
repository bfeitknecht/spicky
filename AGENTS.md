# spicky

GitHub is `origin`. Push there. The knot is a mirror. Run `just release` and `just publish` only on request.

## Boundaries

- The public surface is in `src/lib.typ`. A change needs an entry in `CHANGELOG.md`.
- Keep the minimum Typst version in `typst.toml`. CI tests it.
- Write versions with `just bump`. Never move a tag.

## Finish

- Record user-visible changes below `Unreleased` in `CHANGELOG.md`.
- Run `just fmt`, then `just check`. CI runs the same checks.
- Run `just generate` when the manual or a preview changes. See [CONTRIBUTING.md](CONTRIBUTING.md).
