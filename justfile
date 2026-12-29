# The commands for this repository.

name := `sed -n 's/^name = "\(.*\)"/\1/p' typst.toml`
version := `sed -n 's/^version = "\(.*\)"/\1/p' typst.toml`

# The files of the package. `just package` copies them, Typst Universe gets them.
files := "typst.toml README.md CHANGELOG.md LICENSE src template assets docs/manual.pdf"

# List the recipes
default:
    @just --list

# Format every file (treefmt.toml). `just fmt --check` only reports.
fmt *flags:
    treefmt {{ if flags == "--check" { "--ci" } else { flags } }}

# Find spelling errors (typos)
lint:
    typos

# Compile the tests, the examples and the README examples. Writes no files in the repository.
test:
    #!/usr/bin/env bash
    set -euo pipefail
    tmp="$(mktemp -d)"
    trap 'rm -rf "${tmp}"' EXIT
    typst compile --root . tests/reexports.typ "${tmp}/reexports.pdf"
    typst compile --root . docs/example.typ "${tmp}/example.pdf"
    just package "${tmp}" >/dev/null
    typst compile --package-path "${tmp}" template/main.typ "${tmp}/template.pdf"
    # Each typ or typst block of the README that imports the package must compile.
    # Blocks tagged no-run or ignore are skipped.
    mkdir "${tmp}/readme"
    awk -v dir="${tmp}/readme" '
        /^```typ(st)?([ ,].*)?$/ && !inside { inside = 1; skip = ($0 ~ /no-run|ignore/); n++; file = dir "/" n ".typ"; next }
        /^```$/ && inside { inside = 0; next }
        inside && !skip { print > file }
    ' README.md
    for file in "${tmp}"/readme/*.typ; do
        [ -e "${file}" ] || continue
        grep -qF '@preview/{{ name }}:{{ version }}' "${file}" || continue
        typst compile --root "${tmp}/readme" --package-path "${tmp}" "${file}" "${file%.typ}.pdf"
    done

# Everything CI runs: format check, lint, tests, manual. Writes no files in the repository.
check: (fmt "--check") lint test
    #!/usr/bin/env bash
    set -euo pipefail
    tmp="$(mktemp -d)"
    trap 'rm -rf "${tmp}"' EXIT
    typst compile --root . docs/manual.typ "${tmp}/manual.pdf"
    typst compile --root . docs/thumbnail.typ "${tmp}/thumbnail.png" --ppi 144
    typst compile --root . docs/example.typ "${tmp}/preview.png" --ppi 96

# Build the files that the repository keeps: docs/manual.pdf, assets/thumbnail.png, assets/preview.png
doc:
    SOURCE_DATE_EPOCH=0 typst compile --root . docs/manual.typ docs/manual.pdf
    typst compile --root . docs/thumbnail.typ assets/thumbnail.png --ppi 144
    typst compile --root . docs/example.typ assets/preview.png --ppi 96

# Copy the package files into <out>/<namespace>/<name>/<version>
package out="dist" namespace="preview":
    #!/usr/bin/env sh
    set -eu
    dest="{{ out }}/{{ namespace }}/{{ name }}/{{ version }}"
    rm -rf "${dest}"
    mkdir -p "${dest}"
    tar -cf - {{ files }} | tar -xf - -C "${dest}"
    echo "package: ${dest}"

# Install the package as @local/<name>:<version>
install: (package data_directory() / "typst" / "packages" "local")

# Remove the package from @local
uninstall:
    rm -rf "{{ data_directory() / "typst" / "packages" / "local" / name / version }}"

# Remove the files that the recipes make
clean:
    rm -rf dist

# Write a new version into typst.toml, the imports, the links and CHANGELOG.md
bump new:
    #!/usr/bin/env sh
    set -eu
    old="{{ version }}"
    new="{{ new }}"
    printf '%s' "${new}" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' \
        || { echo "bump: version '${new}' is not X.Y.Z" >&2; exit 1; }
    [ -z "$(git status --porcelain)" ] || { echo "bump: working tree is not clean; commit first" >&2; exit 1; }
    # Imports (@preview/<name>:<version>) and links to a tag (/v<version>/).
    git grep -lF -e "@preview/{{ name }}:${old}" -e "/v${old}/" -- ':!CHANGELOG.md' | while read -r f; do
        sed -i.bak -e "s|@preview/{{ name }}:${old}|@preview/{{ name }}:${new}|g" -e "s|/v${old}/|/v${new}/|g" "${f}"
        rm "${f}.bak"
    done
    sed -i.bak "s/^version = \"${old}\"/version = \"${new}\"/" typst.toml
    rm typst.toml.bak
    awk -v new="${new}" -v date="$(date +%Y-%m-%d)" \
        '{ print } /^## \[Unreleased\]$/ { print ""; print "## [" new "] - " date }' CHANGELOG.md > CHANGELOG.md.new
    mv CHANGELOG.md.new CHANGELOG.md
    echo "bump: ${old} -> ${new}. Move the notes below '## [${new}]' in CHANGELOG.md, run just doc, then commit."

# Print the notes of a version from CHANGELOG.md
notes version=version:
    @awk -v v="{{ version }}" '/^## \[/ { if (found) exit; found = (index($0, "## [" v "]") == 1); next } found' CHANGELOG.md

# Tag v<version> and push the tag. `--check` validates only. CI then checks the package and publishes the GitHub Release.
release *flags:
    #!/usr/bin/env sh
    set -eu
    version="{{ version }}"
    tag="v${version}"
    case "{{ flags }}" in
        "" | --check) ;;
        *) echo "release: unknown flag '{{ flags }}' (known: --check)" >&2; exit 1 ;;
    esac
    ! git rev-parse -q --verify "refs/tags/${tag}" >/dev/null \
        || { echo "release: tag ${tag} exists; run just bump" >&2; exit 1; }
    grep -Eq "^## \[${version}\] - [0-9]{4}-[0-9]{2}-[0-9]{2}$" CHANGELOG.md \
        || { echo "release: CHANGELOG.md has no '## [${version}] - YYYY-MM-DD' section; run just bump" >&2; exit 1; }
    [ -n "$(just notes | tr -d '[:space:]')" ] \
        || { echo "release: the CHANGELOG.md section of ${version} is empty" >&2; exit 1; }
    [ -z "$(git status --porcelain)" ] || { echo "release: working tree is not clean; commit first" >&2; exit 1; }
    git fetch -q origin
    [ "$(git rev-parse HEAD)" = "$(git rev-parse '@{u}')" ] \
        || { echo "release: HEAD differs from upstream; push or pull first" >&2; exit 1; }
    just check
    if [ "{{ flags }}" = --check ]; then
        echo "release: ${tag} is ready"
        exit 0
    fi
    git tag -a "${tag}" -m "{{ name }} ${version}"
    git push origin "${tag}"
    echo "release: pushed ${tag}. CI checks the package and publishes the GitHub Release. Then run just submit."

# Push the package of the GitHub Release v<version> to a fork of typst/packages. Open the pull request by hand.
submit fork="bfeitknecht/packages":
    #!/usr/bin/env bash
    set -euo pipefail
    name="{{ name }}"
    version="{{ version }}"
    fork="{{ fork }}"
    branch="${name}-${version}"
    tmp="$(mktemp -d)"
    trap 'rm -rf "${tmp}"' EXIT
    # The archive that CI checked with the package check of typst/packages.
    gh release download "v${version}" --pattern "${name}-${version}.tar.gz" --dir "${tmp}"
    # Start at the last typst/packages commit that the fork has: the pull request then
    # holds only this package, and the fork needs no sync.
    base="$(gh api "repos/typst/packages/compare/main...${fork%%/*}:${fork#*/}:main" --jq .merge_base_commit.sha)"
    git init -q "${tmp}/packages"
    cd "${tmp}/packages"
    git remote add fork "git@github.com:${fork}.git"
    git sparse-checkout set "packages/preview/${name}"
    git fetch -q --depth 1 --filter=blob:none fork "${base}"
    git switch -q -c "${branch}" FETCH_HEAD
    dest="packages/preview/${name}/${version}"
    rm -rf "${dest}"
    mkdir -p "${dest}"
    tar -xzf "${tmp}/${name}-${version}.tar.gz" -C "${dest}"
    git add "${dest}"
    git commit -q -m "${name}:${version}"
    git push -q --force fork "HEAD:refs/heads/${branch}"
    echo "submit: pushed ${branch} to ${fork}. Write the pull request text into a file, then run:"
    echo "  gh pr create --repo typst/packages --base main --head ${fork%%/*}:${branch} --title '${name}:${version}' --body-file <file>"
