#!/usr/bin/env bash
# Behaviour of the skill's scripts/scaffold.sh. Run with `devbox run -- task test`.

# shellcheck source=tests/helpers.sh
. "$(dirname "$0")/helpers.sh"

test_creates_the_analyzer_in_the_analyzers_directory_named_for_it() {
    out=$(bash "$scripts/scaffold.sh" no-foo-bar 'A Go analyzer that reports foo.')
    assertEquals 0 $?
    assertTrue "no go.mod" "[ -f '$GO_ANALYZERS_DIR/no-foo-bar/go.mod' ]"
    assertContains "$out" "Created $GO_ANALYZERS_DIR/no-foo-bar"
}

test_names_the_module_package_analyzer_and_command_from_the_name() {
    scaffold no-foo-bar
    dir=$GO_ANALYZERS_DIR/no-foo-bar
    assertContains "$(cat "$dir/go.mod")" 'module github.com/ianflanagan1/go-analyzer-no-foo-bar'
    assertContains "$(cat "$dir/core/nofoobar/nofoobar.go")" 'package nofoobar'
    assertContains "$(cat "$dir/core/nofoobar/nofoobar.go")" 'Name:'
    assertContains "$(cat "$dir/core/nofoobar/nofoobar.go")" '"nofoobar"'
    assertContains "$(cat "$dir/core/nofoobar/nofoobar_test.go")" 'package nofoobar_test'
    assertContains "$(cat "$dir/cmd/go-analyzer-no-foo-bar/main.go")" '"github.com/ianflanagan1/go-analyzer-no-foo-bar/core/nofoobar"'
}

test_takes_the_go_version_from_the_project_template() {
    scaffold no-foo-bar
    assertContains "$(cat "$GO_ANALYZERS_DIR/no-foo-bar/go.mod")" 'go 1.27'
}

test_fills_the_description_and_year() {
    scaffold no-foo-bar
    dir=$GO_ANALYZERS_DIR/no-foo-bar
    assertContains "$(cat "$dir/README.md")" 'A Go analyzer that reports foo.'
    assertContains "$(cat "$dir/LICENSE")" "Copyright (c) $(date +%Y) Ian Flanagan"
}

test_leaves_the_placeholders_only_claude_can_fill() {
    scaffold no-foo-bar
    dir=$GO_ANALYZERS_DIR/no-foo-bar
    remaining=$(grep --recursive --only-matching --no-filename --extended-regexp '__[A-Z_]+__' "$dir" --exclude-dir=.git | sort --unique | tr '\n' ' ')
    assertEquals '__ANALYZER_DOC__ __WHAT_IT_REPORTS__ ' "$remaining"
}

test_copies_the_project_templates_tracked_files_but_not_its_program_or_identity() {
    scaffold no-foo-bar
    dir=$GO_ANALYZERS_DIR/no-foo-bar
    for f in devbox.json .gitignore .config/ianf-repo-tools.toml CLAUDE.md Taskfile.project.yml; do
        assertTrue "no $f" "[ -f '$dir/$f' ]"
    done
    assertFalse "copied cmd/app" "[ -e '$dir/cmd/app' ]"
    assertFalse "copied an untracked file" "[ -e '$dir/untracked.txt' ]"
    assertFalse "copied the template's go.sum" "[ -e '$dir/go.sum' ]"
    assertNotContains "$(cat "$dir/README.md")" 'go-ianf-strict-template'
    assertNotContains "$(cat "$dir/LICENSE")" 'template licence'
}

test_names_no_file_or_directory_with_a_placeholder() {
    scaffold no-foo-bar
    assertEquals '' "$(cd "$GO_ANALYZERS_DIR/no-foo-bar" && find . -name '*__*' -not -path './.git/*')"
}

test_pins_the_baseline_tools_and_writes_its_settings_through_devbox() {
    scaffold no-foo-bar
    assertTrue "no baseline tool" "called 'go get -tool github.com/ianflanagan1/go-ianf-strict-baseline/cmd/go-ianf-strict-baseline@'"
    assertTrue "x/tools not at the template's version" "called 'go get golang.org/x/tools@v0.52.0'"
    assertTrue "no tidy" "called 'go mod tidy'"
    assertTrue "no write" "called 'go tool go-ianf-strict-baseline write'"
}

test_starts_a_git_repository_on_main_with_nothing_committed() {
    scaffold no-foo-bar
    dir=$GO_ANALYZERS_DIR/no-foo-bar
    assertEquals main "$(git -C "$dir" symbolic-ref --short HEAD)"
    assertFalse "has a commit" "git -C '$dir' rev-parse --verify --quiet HEAD"
}

test_a_name_that_isnt_kebab_case_is_refused() {
    for name in FooBar foo_bar -foo foo- 1foo 'foo bar'; do
        out=$(bash "$scripts/scaffold.sh" "$name" 'A Go analyzer.' 2>&1)
        assertEquals "$name" 1 $?
        assertContains "$out" 'must be kebab-case'
    done
}

test_an_existing_directory_is_refused_and_left_alone() {
    mkdir -p "$GO_ANALYZERS_DIR/no-foo-bar"
    echo keep >"$GO_ANALYZERS_DIR/no-foo-bar/f"
    out=$(bash "$scripts/scaffold.sh" no-foo-bar 'A Go analyzer.' 2>&1)
    assertEquals 1 $?
    assertContains "$out" 'already exists'
    assertEquals keep "$(cat "$GO_ANALYZERS_DIR/no-foo-bar/f")"
}

test_a_module_the_proxy_already_serves_is_refused() {
    on_proxy go-analyzer-no-foo-bar
    out=$(bash "$scripts/scaffold.sh" no-foo-bar 'A Go analyzer.' 2>&1)
    assertEquals 1 $?
    assertContains "$out" 'already published'
    assertFalse "created" "[ -e '$GO_ANALYZERS_DIR/no-foo-bar' ]"
}

test_a_missing_project_template_is_refused() {
    rm -rf "$GO_TEMPLATE_DIR"
    out=$(bash "$scripts/scaffold.sh" no-foo-bar 'A Go analyzer.' 2>&1)
    assertEquals 1 $?
    assertContains "$out" "$GO_TEMPLATE_DIR"
    assertFalse "created" "[ -e '$GO_ANALYZERS_DIR/no-foo-bar' ]"
}

test_an_empty_description_is_refused() {
    out=$(bash "$scripts/scaffold.sh" no-foo-bar '' 2>&1)
    assertEquals 1 $?
    assertContains "$out" 'description is empty'
}

test_a_failing_devbox_step_says_so() {
    fail_when 'go mod tidy'
    out=$(bash "$scripts/scaffold.sh" no-foo-bar 'A Go analyzer.' 2>&1)
    assertEquals 1 $?
    assertContains "$out" 'devbox'
}

# shellcheck disable=SC1090
. "$(shunit2_path)"
