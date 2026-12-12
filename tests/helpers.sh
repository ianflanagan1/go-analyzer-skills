# shellcheck shell=bash
# Shared by the *_test.sh files; sourced, not run.
# shellcheck disable=SC2034  # variables are used by the files that source this
#
# Every test runs in a fresh temporary directory with HOME inside it, with a small checkout
# standing in for go-preset-ianf-strict-2 and a small shared Go workspace beside the analyzers'
# directory, and with stub devbox, curl and github commands first on the PATH, so no test needs
# Go, the network or credentials, or touches the real workspace. Each stub appends its command line to $calls. A stub fails when its command line contains a string
# given to fail_when; curl, which scaffold.sh uses to ask the Go module proxy whether a module
# exists, fails unless its URL contains a string given to on_proxy.

root=$(cd "$(dirname "$0")/.." && pwd)
skill=$root/skills/ianf-new-go-analyzer
scripts=$skill/scripts

# The PATH without the directories that hold the real devbox and github. Taken here rather
# than when sourced, because shunit2 puts its default hooks on the PATH before it runs this.
oneTimeSetUp() {
    base_path=$(
        IFS=:
        kept=
        for d in $PATH; do
            [ -e "$d/devbox" ] || [ -e "$d/github" ] || kept=$kept${kept:+:}$d
        done
        echo "$kept"
    )
}

setUp() {
    sandbox=$(mktemp -d "${SHUNIT_TMPDIR:-${TMPDIR:-/tmp}}/test.XXXXXX")
    sandbox=$(cd "$sandbox" && pwd -P)
    HOME=$sandbox/home
    GO_ANALYZERS_DIR=$sandbox/analyzers
    preset=$HOME/projects/go/presets/ianf-strict-2
    workspace=$sandbox/shared.go.work
    calls=$sandbox/calls
    fails=$sandbox/fails
    proxy=$sandbox/proxy
    stubs=$sandbox/bin
    export HOME GO_ANALYZERS_DIR calls fails proxy
    mkdir -p "$HOME" "$stubs"
    : >"$calls"
    : >"$fails"
    : >"$proxy"
    # shellcheck disable=SC2016  # the stub bodies expand when the stubs run
    for command in devbox github; do
        stub "$command" '[ -s "$fails" ] && printf "%s\n" "$line" | grep --quiet --fixed-strings --file="$fails" && exit 1; exit 0'
    done
    # shellcheck disable=SC2016
    stub curl '[ -s "$proxy" ] && printf "%s\n" "$line" | grep --quiet --fixed-strings --file="$proxy" && exit 0; exit 22'
    PATH=$stubs:$base_path
    git config --global user.name test
    git config --global user.email test@example.com
    git config --global commit.gpgsign false
    git config --global tag.gpgsign false
    preset_checkout
    shared_workspace
    cd "$sandbox" || return 1
}

tearDown() {
    cd / && rm -rf "$sandbox"
}

# stub command body: a command that logs its command line to $calls, then runs body with the
# line in $line
stub() {
    cat >"$stubs/$1" <<EOF
#!/bin/sh
line="\$(basename "\$0") \$*"
printf '%s\n' "\$line" >>"\$calls"
$2
EOF
    chmod +x "$stubs/$1"
}

fail_when() { printf '%s\n' "$1" >>"$fails"; }
on_proxy() { printf '%s\n' "$1" >>"$proxy"; }

# called text: whether a stub was called with a command line containing text
called() { grep --quiet --fixed-strings -- "$1" "$calls"; }

# preset_checkout: the parts of go-preset-ianf-strict-2's checkout that scaffold.sh reads, at the
# fixed path every devbox.json includes it from
preset_checkout() {
    mkdir -p "$preset"
    printf '{"packages": ["go@1.27.4"]}\n' >"$preset/plugin.json"
    printf 'module github.com/ianflanagan1/go-preset-ianf-strict-2\n\ngo 1.27\n\nrequire golang.org/x/tools v0.52.0\n\nrequire golang.org/x/mod v0.42.0 // indirect\n' >"$preset/go.mod"
}

# shared_workspace: a Go workspace that lists two modules, beside the analyzers' directory
shared_workspace() {
    printf '// The shared workspace.\ngo 1.27\n\nuse (\n\t/go/first\n\t/go/second\n)\n' >"$workspace"
}

# scaffold name: scaffold the analyzer name with a fixed description, discarding the output
scaffold() { bash "$scripts/scaffold.sh" "$1" 'A Go analyzer that reports foo.' >/dev/null 2>&1; }

# filled_analyzer name: scaffold the analyzer name and fill in what the skill leaves to Claude,
# then clear $calls. Prints the analyzer's directory.
filled_analyzer() {
    scaffold "$1" || fail "scaffold.sh failed"
    local dir=$GO_ANALYZERS_DIR/$1
    find "$dir" -type f -not -path '*/.git/*' -exec perl -pi -e 's/__(ANALYZER_DOC|WHAT_IT_REPORTS)__/Reports foo./g' {} +
    : >"$calls"
    echo "$dir"
}

# released_analyzer name: an analyzer directory with one commit, tagged v0.1.0. Prints it.
released_analyzer() {
    local dir=$sandbox/analyzers/$1
    mkdir -p "$dir"
    git -C "$dir" init --quiet --initial-branch main
    echo x >"$dir/f"
    git -C "$dir" add --all
    git -C "$dir" commit --quiet --message init
    git -C "$dir" tag v0.1.0
    echo "$dir"
}

# Locate shunit2: $SHUNIT2, else on PATH (devbox)
shunit2_path() { echo "${SHUNIT2:-$(command -v shunit2)}"; }
