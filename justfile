# The commands for this repository.

name := `sed -n 's/^name = "\(.*\)"/\1/p' typst.toml`
version := `sed -n 's/^version = "\(.*\)"/\1/p' typst.toml`

# The files of the package. `just build` copies them, Typst Universe gets them.
files := "typst.toml README.md CHANGELOG.md LICENSE src template assets docs/manual.pdf"

# List the commands
default:
    @just --list

# Build the package: the files that Typst Universe gets, in <out>/<namespace>/<name>/<version>
build out="dist" namespace="preview":
    #!/usr/bin/env sh
    set -eu
    dest="{{ out }}/{{ namespace }}/{{ name }}/{{ version }}"
    rm -rf "${dest}"
    mkdir -p "${dest}"
    tar -cf - {{ files }} | tar -xf - -C "${dest}"
    echo "build: ${dest}"

# Remake files that git keeps: --manual (docs/manual.pdf), --images (assets/*.png)
[arg("images", long, value="yes")]
[arg("manual", long, value="yes")]
generate manual="" images="":
    #!/usr/bin/env bash
    set -euo pipefail
    if [[ -z "{{ manual + images }}" ]]; then echo "generate: choose --manual --images"; fi
    if [[ -n "{{ manual }}" ]]; then
        SOURCE_DATE_EPOCH=0 typst compile --root . docs/manual.typ docs/manual.pdf
    fi
    if [[ -n "{{ images }}" ]]; then
        typst compile --root . docs/thumbnail.typ assets/thumbnail.png --ppi 144
        typst compile --root . docs/example.typ assets/preview.png --ppi 96
    fi

# Format every file (treefmt.toml). --check only reports.
[arg("check", long, value="--ci")]
fmt check="":
    treefmt {{ check }}

# Compile the tests, the examples and the README examples. Writes no files in the repository.
test:
    #!/usr/bin/env bash
    set -euo pipefail
    tmp="$(mktemp -d)"
    trap 'rm -rf "${tmp}"' EXIT
    typst compile --root . tests/reexports.typ "${tmp}/reexports.pdf"
    typst compile --root . docs/example.typ "${tmp}/example.pdf"
    just build "${tmp}" >/dev/null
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

# Everything CI runs: format, lint, tests, manual
check: (fmt "--ci") _lint test _manual

# Remove build output
clean:
    rm -rf dist

# Write the next version and date CHANGELOG.md. Review and commit it.
[arg("major", long, value="major")]
[arg("minor", long, value="minor")]
[arg("patch", long, value="patch")]
bump major="" minor="" patch="":
    #!/usr/bin/env bash
    set -euo pipefail
    old="{{ version }}"
    new="$(just _next "${old}" "{{ major + minor + patch }}" "")"
    [[ -z "$(git status --porcelain)" ]] || { echo "bump: the working tree is not clean; commit first" >&2; exit 1; }
    # Imports (@preview/<name>:<version>) and links to a tag (/v<version>/).
    git grep -lF -e "@preview/{{ name }}:${old}" -e "/v${old}/" -- ':!CHANGELOG.md' | while read -r f; do
        sed -i.bak -e "s|@preview/{{ name }}:${old}|@preview/{{ name }}:${new}|g" -e "s|/v${old}/|/v${new}/|g" "${f}"
        rm "${f}.bak"
    done
    sed -i.bak "s/^version = \"${old}\"/version = \"${new}\"/" typst.toml
    rm typst.toml.bak
    awk -v new="${new}" -v date="$(date +%Y-%m-%d)" '{ print } /^## \[Unreleased\]$/ { print ""; print "## [" new "] - " date }' CHANGELOG.md > CHANGELOG.md.new
    mv CHANGELOG.md.new CHANGELOG.md
    just generate --manual --images
    echo "bump: ${old} -> ${new}. Review the diff, commit, push, then run just release."

# Install the working copy as @local/<name>:<version>
install: (build data_directory() / "typst" / "packages" "local")

# Remove the package from @local
uninstall:
    rm -rf "{{ data_directory() / "typst" / "packages" / "local" / name / version }}"

# Tag the version in typst.toml and push. CI publishes the GitHub Release. --check only validates.
[arg("check", long, value="yes")]
[group("on request")]
release check="":
    #!/usr/bin/env bash
    set -euo pipefail
    version="{{ version }}"
    tag="v${version}"
    stop() { echo "release: $1" >&2; exit 1; }
    if git ls-remote --exit-code --tags origin "refs/tags/${tag}" >/dev/null; then stop "tag ${tag} exists; run just bump"; fi
    grep -Eq "^## \[${version}\] - [0-9]{4}-[0-9]{2}-[0-9]{2}$" CHANGELOG.md || stop "CHANGELOG.md has no dated section ${version}; run just bump"
    notes="$(awk -v v="${version}" '/^## \[/ { if (found) exit; found = (index($0, "## [" v "]") == 1); next } found' CHANGELOG.md)"
    [[ -n "${notes//[[:space:]]/}" ]] || stop "the CHANGELOG.md section ${version} is empty"
    git fetch -q origin
    head="$(git rev-parse HEAD)"
    [[ -z "$(git status --porcelain)" ]] || stop "the working tree is not clean; commit first"
    [[ "${head}" == "$(git rev-parse origin/main)" ]] || stop "HEAD differs from origin/main; push or pull first"
    just check
    [[ -z "$(git status --porcelain)" && "${head}" == "$(git rev-parse HEAD)" ]] || stop "the checkout changed during the checks"
    if [[ -n "{{ check }}" ]]; then echo "release: ${tag} is ready"; exit; fi
    git tag -a --cleanup=whitespace "${tag}" "${head}" -m "Release ${version}" -m "${notes}"
    git push origin "refs/tags/${tag}"
    echo "release: pushed ${tag}; CI publishes the GitHub Release; then run just publish"

# Push the released package to a fork of typst/packages. Open the pull request by hand.
[group("on request")]
publish fork="bfeitknecht/packages":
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
    echo "publish: pushed ${branch} to ${fork}. Write the pull request text into a file, then run:"
    echo "  gh pr create --repo typst/packages --base main --head ${fork%%/*}:${branch} --title '${name}:${version}' --body-file <file>"

# Find spelling errors (typos)
_lint:
    typos

_manual:
    #!/usr/bin/env bash
    set -euo pipefail
    tmp="$(mktemp -d)"
    trap 'rm -rf "${tmp}"' EXIT
    typst compile --root . docs/manual.typ "${tmp}/manual.pdf"
    typst compile --root . docs/thumbnail.typ "${tmp}/thumbnail.png" --ppi 144
    typst compile --root . docs/example.typ "${tmp}/preview.png" --ppi 96

# Print the version after `current`. A level ends a pre-release: 0.3.0-rc.1, minor, gives 0.3.0.
[positional-arguments]
_next current level pre="":
    #!/usr/bin/env bash
    set -euo pipefail
    [[ "$1" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)(-([a-z]+)\.([0-9]+))?$ ]] || { echo "version '$1' is not X.Y.Z or X.Y.Z-name.N" >&2; exit 1; }
    major="${BASH_REMATCH[1]}" minor="${BASH_REMATCH[2]}" patch="${BASH_REMATCH[3]}" name="${BASH_REMATCH[5]}" number="${BASH_REMATCH[6]}"
    [[ "$3" =~ ^[a-z]*$ ]] || { echo "--pre takes a name such as rc, alpha or preview" >&2; exit 1; }
    end=""
    if [[ -n "$name" && -z "$3" ]]; then end=yes; fi
    case "$2" in
        major) if [[ -z "$end" || "$minor.$patch" != 0.0 ]]; then major=$((major + 1)); fi; minor=0 patch=0 ;;
        minor) if [[ -z "$end" || "$patch" != 0 ]]; then minor=$((minor + 1)); fi; patch=0 ;;
        patch) if [[ -z "$end" ]]; then patch=$((patch + 1)); fi ;;
        "") [[ -n "$name" && -n "$3" ]] || { echo "choose one: --major, --minor or --patch" >&2; exit 1; } ;;
        *) echo "choose only one: --major, --minor or --patch" >&2; exit 1 ;;
    esac
    if [[ -z "$3" ]]; then echo "$major.$minor.$patch"
    elif [[ -z "$2" && "$name" == "$3" ]]; then echo "$major.$minor.$patch-$3.$((number + 1))"
    else echo "$major.$minor.$patch-$3.1"; fi
