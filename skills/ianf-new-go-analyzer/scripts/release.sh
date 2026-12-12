#!/usr/bin/env bash
#
# Commits a new analyzer module as its first commit and tags it v0.1.0, once check.sh passes.
# The commit is "Add the <package> analyzer", with the README's description, its first line
# after the title, as its body. It runs the module's git pre-commit hook, which refuses unstaged
# or untracked files, so everything is staged first. Each step is skipped when already done, so
# after a failure fix the cause and run it again.
#
# Usage: release.sh <analyzer-dir>

set -o errexit -o nounset -o pipefail

# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")/lib.sh"

TAG=v0.1.0

die() {
    echo "release: $*" >&2
    exit 1
}

[ $# -eq 1 ] || die "usage: release.sh <analyzer-dir>"
dir=$(cd "$1" 2>/dev/null && pwd) || die "no such directory: $1"

"$(dirname "$0")/check.sh" "$dir" || die "check.sh failed; fix it and run release.sh again"

cd "$dir"
subject="Add the $(package_name "$(basename "$dir")") analyzer"
description=$(sed -n '3p' README.md)
[ -n "$description" ] || die "README.md has no description on its third line"

if ! git rev-parse --verify --quiet HEAD >/dev/null; then
    git add --all
    git commit --quiet --message "$subject" --message "$description" \
        || die "git commit failed; fix what its pre-commit hook reports and run release.sh again"
    echo "release: committed $subject"
elif [ -n "$(git status --porcelain)" ]; then
    die "$dir already has commits and also uncommitted changes; commit those yourself"
fi

if git rev-parse --verify --quiet "refs/tags/$TAG" >/dev/null; then
    echo "release: $TAG already tagged"
else
    git tag "$TAG"
    echo "release: tagged $TAG"
fi
