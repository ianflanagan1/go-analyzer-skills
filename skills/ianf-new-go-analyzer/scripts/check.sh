#!/usr/bin/env bash
#
# Runs every check an analyzer module must pass before it's committed or published: no unfilled
# template placeholders, then the module's own `task check` through devbox. That is CI's version
# of the checks: it changes nothing, and fails where a fixer would change a file. The fixers run
# from the module's `task fix`, and from its git pre-commit hook at each commit.
#
# Usage: check.sh <analyzer-dir>
#
# Exits 0 when every check passes, 1 otherwise.

set -o errexit -o nounset -o pipefail

# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")/lib.sh"

die() {
    echo "check: $*" >&2
    exit 1
}

[ $# -eq 1 ] || die "usage: check.sh <analyzer-dir>"
dir=$(cd "$1" 2>/dev/null && pwd) || die "no such directory: $1"

if placeholders=$(grep --recursive --line-number --extended-regexp "__($SCAFFOLD_PLACEHOLDERS|$CLAUDE_PLACEHOLDERS)__" "$dir" --exclude-dir=.git --exclude-dir=.devbox); then
    echo "$placeholders" >&2
    die "unfilled template placeholders"
fi

(cd "$dir" && devbox run -- task check) || die "task check failed"
echo "check: all passed"
