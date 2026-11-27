# shellcheck shell=bash
# Shared by the scripts next to this file. Source it; don't run it.
# shellcheck disable=SC2034  # variables are used by the scripts that source this

VENDOR=ianflanagan1
# The module is github.com/$VENDOR/go-analyzer-<name>, and its GitHub repository go-analyzer-<name>
REPO_PREFIX=go-analyzer
BASE_DIR=${GO_ANALYZERS_DIR:-$HOME/projects/go/custom-analyzers}
# The project template whose tracked files, other than its program and identity, every analyzer starts from
TEMPLATE_DIR=${GO_TEMPLATE_DIR:-$HOME/projects/go/go-ianf-strict-template}
BASELINE_TOOL=github.com/ianflanagan1/go-ianf-strict-baseline/cmd/go-ianf-strict-baseline
# @latest resolves to go-ianf-strict-baseline v0.5.0, which predates its command's rename, so the
# baseline is pinned at its main branch until it tags a release with go-ianf-strict-baseline in it.
BASELINE_REF=${GO_BASELINE_REF:-main}
# The placeholders scaffold.sh fills, and those it leaves for Claude, as extended-regexp alternations
SCAFFOLD_PLACEHOLDERS='NAME|MODULE|PACKAGE|CMD|DESCRIPTION|YEAR'
CLAUDE_PLACEHOLDERS='ANALYZER_DOC|WHAT_IT_REPORTS'

# The repository, and command, for the kebab-case analyzer name $1: no-foo-bar → go-analyzer-no-foo-bar
repo_name() { echo "$REPO_PREFIX-$1"; }

# The module path for the analyzer name $1
module_path() { echo "github.com/$VENDOR/$(repo_name "$1")"; }

# The Go package, and analyzer, name for the analyzer name $1: no-foo-bar → nofoobar
package_name() { echo "${1//-/}"; }
