#!/usr/bin/env bash
#
# Creates a new Go analyzer module, as its own git repository, from the project template's
# tracked files and the skill's template, and pins go-ianf-strict-baseline and x/tools through
# devbox. It creates the analyzer and its test as stubs to fill in; it doesn't write their
# logic, commit or publish.
#
# Usage: scaffold.sh <name> <description>
#
#   name         kebab-case, e.g. no-escape-hatches. Becomes the directory <name>, the module
#                github.com/ianflanagan1/go-analyzer-<name>, the command go-analyzer-<name>, and
#                the package and analyzer name <name> without its hyphens.
#   description  one sentence for the README and the analyzer's Doc, with no backquote
#
# The analyzer is created in lib.sh's BASE_DIR. The script stops if the directory exists, the
# module proxy already serves the module, or the project template is missing.

set -o errexit -o nounset -o pipefail

# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")/lib.sh"

die() {
    echo "scaffold: $*" >&2
    exit 1
}

[ $# -eq 2 ] || die "usage: scaffold.sh <name> <description>"
name=$1
description=$2
[[ $name =~ ^[a-z][a-z0-9]*(-[a-z0-9]+)*$ ]] || die "name must be kebab-case, not '$name'"
[ -n "$description" ] || die "description is empty"
[[ $description != *'`'* ]] || die "description can't contain a backquote, since it becomes a Go raw string"

skill_template=$(cd "$(dirname "$0")/../template" && pwd -P)
dir="$BASE_DIR/$name"
module=$(module_path "$name")
package=$(package_name "$name")
command=$(repo_name "$name")

[ ! -e "$dir" ] || die "$dir already exists"
[ -f "$TEMPLATE_DIR/go.mod" ] || die "no project template at $TEMPLATE_DIR; set GO_TEMPLATE_DIR to go-ianf-strict-template's checkout"
if curl --fail --silent --show-error --output /dev/null "https://proxy.golang.org/$module/@v/list" 2>/dev/null; then
    die "$module is already published"
fi

go_version=$(sed -n 's/^go \([0-9.]*\)$/\1/p' "$TEMPLATE_DIR/go.mod")
tools_version=$(sed -n 's/^[[:space:]]*golang.org\/x\/tools \(v[^ ]*\).*/\1/p; s/^require golang.org\/x\/tools \(v[^ ]*\).*/\1/p' "$TEMPLATE_DIR/go.mod" | head -n 1)
[ -n "$go_version" ] || die "$TEMPLATE_DIR/go.mod has no go line"

mkdir -p "$dir"
# The project template's tracked files, apart from its program, its licence, README and module
git -C "$TEMPLATE_DIR" ls-files | grep --invert-match --extended-regexp '^(cmd/|LICENSE$|README\.md$|go\.mod$|go\.sum$)' | while IFS= read -r file; do
    mkdir -p "$dir/$(dirname "$file")"
    cp "$TEMPLATE_DIR/$file" "$dir/$file"
done
cp -R "$skill_template/." "$dir/"
cd "$dir"

printf 'module %s\n\ngo %s\n' "$module" "$go_version" >go.mod
mkdir -p "core/__PACKAGE__/testdata/src/example.com"

NAME=$name MODULE=$module PACKAGE=$package CMD=$command DESCRIPTION=$description YEAR=$(date +%Y) \
    find . -type f -not -path './.git/*' -exec perl -pi -e '
        s/__NAME__/$ENV{NAME}/g;
        s/__MODULE__/$ENV{MODULE}/g;
        s/__PACKAGE__/$ENV{PACKAGE}/g;
        s/__CMD__/$ENV{CMD}/g;
        s/__DESCRIPTION__/$ENV{DESCRIPTION}/g;
        s/__YEAR__/$ENV{YEAR}/g;
    ' {} +

# Files and directories stored with a placeholder in their names, deepest first
find . -depth -name '*__*__*' -not -path './.git/*' | while IFS= read -r path; do
    base=$(basename "$path")
    base=${base//__PACKAGE__/$package}
    base=${base//__CMD__/$command}
    mv "$path" "$(dirname "$path")/$base"
done

git init --quiet --initial-branch main

devbox run -- sh -c "GOPROXY=direct go get -tool $BASELINE_TOOL@$BASELINE_REF && go get golang.org/x/tools@${tools_version:-latest} && go mod tidy && go tool go-ianf-strict-baseline write" \
    || die "the devbox step that pins go-ianf-strict-baseline and writes its settings failed in $dir"

cat <<OUT
Created $dir
  module    $module
  command   cmd/$command
  analyzer  core/$package/$package.go (stub: fill __ANALYZER_DOC__ and Run)
  test      core/$package/${package}_test.go (stub: add tests), fixtures in core/$package/testdata/src/example.com/
  README    fill __WHAT_IT_REPORTS__
OUT
