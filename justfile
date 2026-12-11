# The commands for this repository.

export TYPST_ROOT := justfile_directory()

# List the recipes
default:
    @just --list

# Format every file (treefmt.toml). `just fmt --check` only reports (CI uses it).
fmt *flags:
    treefmt {{ if flags == "--check" { "--ci" } else { flags } }}

# Run every check that CI runs. Writes no files in the repository.
check: (fmt "--check") test
    #!/usr/bin/env bash
    set -euo pipefail
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' EXIT
    typst compile docs/manual.typ "$tmp/manual.pdf"
    typst compile docs/thumbnail.typ "$tmp/thumbnail.png" --ppi 144
    typst compile docs/example.typ "$tmp/preview.png"

# Build the manual, the template thumbnail and the README example image
doc:
    typst compile docs/manual.typ docs/manual.pdf
    typst compile docs/thumbnail.typ assets/thumbnail.png --ppi 144
    typst compile docs/example.typ assets/preview.png

# Compile the examples and the packaged template against a local package
test:
    #!/usr/bin/env bash
    set -euo pipefail
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' EXIT
    typst compile docs/example.typ "$tmp/example.pdf"
    typst compile tests/reexports.typ "$tmp/reexports.pdf"
    . scripts/setup
    preview_root="$tmp/packages/preview"
    ./scripts/package "$preview_root"
    package_dir="$preview_root/$PKG_PREFIX/$VERSION"
    for file in typst.toml README.md LICENSE.md src/lib.typ template/main.typ assets/logo.svg \
        assets/thumbnail.png assets/preview.png docs/manual.pdf; do
        test -f "$package_dir/$file" || { echo "test: $file is not in the package" >&2; exit 1; }
    done
    for file in docs/release.md docs/example.typ justfile flake.nix flake.lock treefmt.toml .envrc; do
        test ! -e "$package_dir/$file" || { echo "test: $file is in the package" >&2; exit 1; }
    done
    typst compile --package-path "$tmp/packages" template/main.typ "$tmp/template.pdf"
    # Each `typ` block of the README that imports the package must compile.
    awk -v dir="$tmp" '
        /^```typ$/ { n++; file = dir "/readme-" n ".typ"; inside = 1; next }
        /^```$/ { inside = 0 }
        inside { print > file }
    ' README.md
    for file in "$tmp"/readme-*.typ; do
        grep -q '@preview/spicky:' "$file" || continue
        typst compile --root "$tmp" --package-path "$tmp/packages" "$file" "${file%.typ}.pdf"
    done

# Put the package into <target>/spicky/<version>. `@local` and `@preview` install it.
package target:
    ./scripts/package "{{ target }}"

# Install the package as @local/spicky
install: (package "@local")

# Install the package as @preview/spicky (local test before a release)
install-preview: (package "@preview")

[private]
remove target:
    ./scripts/uninstall "{{ target }}"

# Remove the package from @local
uninstall: (remove "@local")

# Remove the package from @preview
uninstall-preview: (remove "@preview")

# Tag v<version> from typst.toml and push. `--check` validates only. The tag starts the release workflow.
release *flags:
    #!/usr/bin/env sh
    set -eu
    version="$(sed -n 's/^version = "\(.*\)"/\1/p' typst.toml)"
    tag="v${version}"
    printf '%s' "${version}" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' \
        || { echo "release: typst.toml version '${version}' is not X.Y.Z" >&2; exit 1; }
    ! git rev-parse -q --verify "refs/tags/${tag}" >/dev/null \
        || { echo "release: tag ${tag} exists; bump typst.toml" >&2; exit 1; }
    grep -Eq "^## \[${version}\] - [0-9]{4}-[0-9]{2}-[0-9]{2}$" CHANGELOG.md \
        || { echo "release: CHANGELOG.md needs a dated '## [${version}] - YYYY-MM-DD' section" >&2; exit 1; }
    [ -z "$(git status --porcelain)" ] || { echo "release: working tree is not clean; commit first" >&2; exit 1; }
    git fetch -q origin
    [ "$(git rev-parse HEAD)" = "$(git rev-parse '@{u}')" ] \
        || { echo "release: HEAD differs from upstream; push or pull first" >&2; exit 1; }
    just check
    case "{{ flags }}" in *--check*) echo "${tag} is ready"; exit 0 ;; esac
    git tag -a "${tag}" -m "spicky ${version}"
    git push origin "${tag}"
    echo "release: pushed ${tag}; CI publishes the GitHub release and pushes the Universe branch. Open the pull request by hand (see the job summary)."
