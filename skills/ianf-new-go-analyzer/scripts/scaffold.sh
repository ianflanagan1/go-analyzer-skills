#!/usr/bin/env bash
#
# Creates a new Go analyzer module on go-preset-ianf-strict-2, as its own git repository, from
# the skill's template, lists it in the shared Go workspace, where the preset's tasks find the
# unpublished analyzers they run, and turns on its git pre-commit hook. It creates the analyzer
# and its test as stubs to fill in; it doesn't write their logic, commit or publish.
#
# Usage: scaffold.sh <name> <description>
#
#   name         kebab-case, e.g. no-escape-hatches. Becomes the directory <name>, the module
#                github.com/ianflanagan1/go-analyzer-<name>, the command go-analyzer-<name>, and
#                the package and analyzer name <name> without its hyphens.
#   description  one sentence for the README and the analyzer's Doc, with no backquote
#
# The analyzer is created in lib.sh's BASE_DIR. The script stops before creating anything if the
# directory exists, the module proxy already serves the module, or the preset's checkout or the
# shared workspace is missing.

set -o errexit -o nounset -o pipefail

# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")/lib.sh"

die() {
    echo "scaffold: $*" >&2
    exit 1
}

# list_in_workspace dir: adds dir to the end of the shared workspace's use block, unless it's
# listed already. The file is replaced in one step, so no Go command reads half of it.
list_in_workspace() {
    cp -p "$WORKSPACE" "$WORKSPACE.new"
    module_dir=$1 awk '
        $0 == "use (" { in_use = 1 }
        in_use && $1 == ENVIRON["module_dir"] { listed = 1 }
        in_use && $1 == ")" {
            if (!listed) print "\t" ENVIRON["module_dir"]
            in_use = 0
            listed = 1
        }
        { print }
    ' "$WORKSPACE" >"$WORKSPACE.new"
    mv "$WORKSPACE.new" "$WORKSPACE"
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
[ -f "$PRESET_DIR/plugin.json" ] && [ -f "$PRESET_DIR/go.mod" ] || die "no checkout of go-preset-ianf-strict-2 at $PRESET_DIR"
[ -f "$WORKSPACE" ] || die "no shared Go workspace at $WORKSPACE"
grep --quiet '^use ($' "$WORKSPACE" || die "$WORKSPACE has no use ( … ) block to list the module in"
if curl --fail --silent --show-error --output /dev/null "https://proxy.golang.org/$module/@v/list" 2>/dev/null; then
    die "$module is already published"
fi

# The preset's own versions: its lint task fails a module whose go line isn't the preset's
go_version=$(sed -n 's/^go \([0-9.]*\)$/\1/p' "$PRESET_DIR/go.mod")
tools_version=$(sed -n 's/^\(require \)\{0,1\}[[:space:]]*golang.org\/x\/tools \(v[^ ]*\).*/\2/p' "$PRESET_DIR/go.mod")
[ -n "$go_version" ] || die "$PRESET_DIR/go.mod has no go line"
[ -n "$tools_version" ] || die "$PRESET_DIR/go.mod doesn't require golang.org/x/tools"

mkdir -p "$dir"
cp -R "$skill_template/." "$dir/"
cd "$dir"
dir=$(pwd -P)

printf 'module %s\n\ngo %s\n\nrequire golang.org/x/tools %s\n' "$module" "$go_version" "$tools_version" >go.mod
mkdir -p "__PACKAGE__/testdata/src/example.com"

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
    # Stored under another name so that Claude doesn't load it while working on the template
    base=${base//__CLAUDE__/CLAUDE}
    mv "$path" "$(dirname "$path")/$base"
done

git init --quiet --initial-branch main

devbox run -- go mod tidy || die "go mod tidy failed in $dir; fix the cause, delete that directory and run this again"

# After go.mod is whole, since every project in the workspace reads each module it lists
ln -s ../../shared.go.work go.work
list_in_workspace "$dir"

devbox run -- task setup || die "the setup task, which turns on the git pre-commit hook, failed; fix the cause, then run devbox run -- task setup in $dir"

cat <<OUT
Created $dir
  module    $module
  command   cmd/$command
  analyzer  $package/$package.go (stub: fill __ANALYZER_DOC__ and Run)
  test      $package/${package}_test.go (stub: add tests), fixtures in $package/testdata/src/example.com/
  README    fill __WHAT_IT_REPORTS__
  workspace listed in $WORKSPACE; if you delete the module, delete its line there too
OUT
