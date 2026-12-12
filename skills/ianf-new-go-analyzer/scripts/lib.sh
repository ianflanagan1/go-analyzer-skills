# shellcheck shell=bash
# Shared by the scripts next to this file. Source it; don't run it.
# shellcheck disable=SC2034  # variables are used by the scripts that source this

VENDOR=ianflanagan1
# The module is github.com/$VENDOR/go-analyzer-<name>, and its GitHub repository go-analyzer-<name>
REPO_PREFIX=go-analyzer
BASE_DIR=${GO_ANALYZERS_DIR:-$HOME/projects/go/custom-analyzers}
# The workspace the Go projects share, which lists each unpublished module's checkout. Each
# analyzer's go.work is a symlink to it, ../../shared.go.work, so it is beside BASE_DIR.
WORKSPACE=$(dirname "$BASE_DIR")/shared.go.work
# go-preset-ianf-strict-2's checkout, which every analyzer's devbox.json includes at this path
PRESET_DIR=$HOME/projects/go/presets/ianf-strict-2
# The placeholders scaffold.sh fills, and those it leaves for Claude, as extended-regexp alternations
SCAFFOLD_PLACEHOLDERS='NAME|MODULE|PACKAGE|CMD|DESCRIPTION|YEAR'
CLAUDE_PLACEHOLDERS='ANALYZER_DOC|WHAT_IT_REPORTS'

# The repository, and command, for the kebab-case analyzer name $1: no-foo-bar → go-analyzer-no-foo-bar
repo_name() { echo "$REPO_PREFIX-$1"; }

# The module path for the analyzer name $1
module_path() { echo "github.com/$VENDOR/$(repo_name "$1")"; }

# The Go package, and analyzer, name for the analyzer name $1: no-foo-bar → nofoobar
package_name() { echo "${1//-/}"; }
