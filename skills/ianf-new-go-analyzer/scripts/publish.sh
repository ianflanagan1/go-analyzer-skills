#!/usr/bin/env bash
#
# Publishes a released analyzer module: creates its GitHub repository go-analyzer-<name> and
# pushes to it with the github command from repo-tools, then asks the Go module proxy for the
# tagged version, so that pkg.go.dev and `go get` see it. A Go module needs no registry beyond
# that. github publish skips what's already done, so after a failure fix the cause and run it
# again.
#
# Usage: publish.sh <analyzer-dir>

set -o errexit -o nounset -o pipefail

# shellcheck source-path=SCRIPTDIR
. "$(dirname "$0")/lib.sh"

SETUP=https://github.com/ianflanagan1/repo-tools#setup

die() {
    echo "publish: $*" >&2
    exit 1
}

[ $# -eq 1 ] || die "usage: publish.sh <analyzer-dir>"
dir=$(cd "$1" 2>/dev/null && pwd) || die "no such directory: $1"
name=$(basename "$dir")

command -v github >/dev/null || die "github isn't on your PATH; set it up as $SETUP says"
tag=$(git -C "$dir" describe --tags --abbrev=0 2>/dev/null) || die "$dir has no tag; run release.sh first"

github publish "$dir" "$(repo_name "$name")" || die "github publish failed; if it's credentials, see $SETUP"

module=$(module_path "$name")
if curl --fail --silent --show-error --output /dev/null "https://proxy.golang.org/$module/@v/$tag.info" 2>/dev/null; then
    echo "publish: the module proxy serves $module@$tag"
else
    echo "publish: the module proxy hasn't fetched $module@$tag yet; it will the first time someone asks for it"
fi
