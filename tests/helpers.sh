# shellcheck shell=bash
# Shared by the *_test.sh files; sourced, not run.
# shellcheck disable=SC2034  # variables are used by the files that source this
#
# Every test runs in a fresh temporary directory with HOME inside it, with a small Go project
# template standing in for go-ianf-strict-template, and with stub devbox, curl and github
# commands first on the PATH, so no test needs Go, the network or credentials. Each stub
# appends its command line to $calls. A stub fails when its command line contains a string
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
    GO_TEMPLATE_DIR=$sandbox/template
    calls=$sandbox/calls
    fails=$sandbox/fails
    proxy=$sandbox/proxy
    stubs=$sandbox/bin
    export HOME GO_ANALYZERS_DIR GO_TEMPLATE_DIR calls fails proxy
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
    project_template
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

# project_template: a git repository at $GO_TEMPLATE_DIR shaped like go-ianf-strict-template,
# with one untracked file, which scaffold.sh must not copy
project_template() {
    local t=$GO_TEMPLATE_DIR
    mkdir -p "$t/cmd/app" "$t/.config"
    printf '{"packages": ["go@1.27.3"]}\n' >"$t/devbox.json"
    printf '.devbox/\n/bin/\n/cache/\n' >"$t/.gitignore"
    printf 'tool = true\n' >"$t/.config/ianf-repo-tools.toml"
    printf '@BASELINE.md\n' >"$t/CLAUDE.md"
    printf 'version: 3\n' >"$t/Taskfile.project.yml"
    printf 'package main\n' >"$t/cmd/app/main.go"
    printf 'template licence\n' >"$t/LICENSE"
    printf '# go-ianf-strict-template\n' >"$t/README.md"
    printf 'module github.com/ianflanagan1/go-ianf-strict-template\n\ngo 1.27\n\nrequire golang.org/x/tools v0.52.0 // indirect\n' >"$t/go.mod"
    printf 'sum\n' >"$t/go.sum"
    git -C "$t" init --quiet --initial-branch main
    git -C "$t" add --all
    git -C "$t" commit --quiet --message init
    printf 'untracked\n' >"$t/untracked.txt"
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
