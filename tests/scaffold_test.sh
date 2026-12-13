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
    assertContains "$(cat "$dir/nofoobar/nofoobar.go")" 'package nofoobar'
    assertContains "$(cat "$dir/nofoobar/nofoobar.go")" 'Name:'
    assertContains "$(cat "$dir/nofoobar/nofoobar.go")" '"nofoobar"'
    assertContains "$(cat "$dir/nofoobar/nofoobar_test.go")" 'package nofoobar_test'
    assertContains "$(cat "$dir/cmd/go-analyzer-no-foo-bar/main.go")" '"github.com/ianflanagan1/go-analyzer-no-foo-bar/nofoobar"'
}

test_takes_the_go_and_tools_versions_from_the_preset() {
    sed -e 's/^go .*/go 1.31/' -e 's/v0.52.0/v0.60.1/' "$preset/go.mod" >"$preset/go.mod.new"
    mv "$preset/go.mod.new" "$preset/go.mod"
    scaffold no-foo-bar
    assertEquals 'module github.com/ianflanagan1/go-analyzer-no-foo-bar

go 1.31

require golang.org/x/tools v0.60.1' "$(cat "$GO_ANALYZERS_DIR/no-foo-bar/go.mod")"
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

test_gives_the_module_every_shared_file() {
    scaffold no-foo-bar
    dir=$GO_ANALYZERS_DIR/no-foo-bar
    for f in .agent-worktrees.toml .config/ianf-repo-tools.toml .envrc .githooks/pre-commit .gitignore \
        CLAUDE.md LICENSE README.md Taskfile.yml devbox.json devbox.lock; do
        assertTrue "no $f" "[ -f '$dir/$f' ]"
    done
    assertTrue "the hook isn't executable" "[ -x '$dir/.githooks/pre-commit' ]"
}

test_devbox_includes_the_preset_through_home_and_pins_no_tool_itself() {
    scaffold no-foo-bar
    devbox_json=$(cat "$GO_ANALYZERS_DIR/no-foo-bar/devbox.json")
    # shellcheck disable=SC2016  # devbox expands $HOME, not the shell
    assertContains "$devbox_json" '"include": ["path:$HOME/projects/go/presets/ianf-strict-2/plugin.json"]'
    assertContains "$devbox_json" '"packages": []'
    assertNotContains "$devbox_json" 'GOTOOLCHAIN'
}

test_the_instructions_and_readme_name_the_analyzer() {
    scaffold no-foo-bar
    dir=$GO_ANALYZERS_DIR/no-foo-bar
    assertEquals '# go-analyzer-no-foo-bar' "$(head -n 1 "$dir/CLAUDE.md")"
    # shellcheck disable=SC2088  # the text of the file, not a path
    assertContains "$(cat "$dir/CLAUDE.md")" '~/agent-worktrees/go/custom-analyzers/no-foo-bar/slot-NN'
    assertEquals '# go-analyzer-no-foo-bar' "$(head -n 1 "$dir/README.md")"
}

test_nothing_in_the_module_mentions_the_old_baseline_template_or_tasks() {
    scaffold no-foo-bar
    assertEquals '' "$(grep --recursive --extended-regexp 'go-ianf-strict-|lint-file|GOTOOLCHAIN' "$GO_ANALYZERS_DIR/no-foo-bar" --exclude-dir=.git)"
}

test_names_no_file_or_directory_with_a_placeholder() {
    scaffold no-foo-bar
    assertEquals '' "$(cd "$GO_ANALYZERS_DIR/no-foo-bar" && find . -name '*__*' -not -path './.git/*')"
}

test_resolves_the_modules_dependencies_then_turns_the_commit_hook_on_through_devbox() {
    scaffold no-foo-bar
    assertEquals 'devbox run -- go mod tidy
devbox run -- task setup' "$(grep '^devbox' "$calls")"
}

test_links_the_module_to_the_shared_workspace() {
    scaffold no-foo-bar
    dir=$GO_ANALYZERS_DIR/no-foo-bar
    assertEquals '../../shared.go.work' "$(readlink "$dir/go.work")"
    assertEquals "$(cat "$workspace")" "$(cat "$dir/go.work")"
}

test_lists_the_module_in_the_shared_workspace_and_keeps_the_rest() {
    scaffold no-foo-bar
    assertEquals "// The shared workspace.
go 1.27

use (
	/go/first
	/go/second
	$GO_ANALYZERS_DIR/no-foo-bar
)" "$(cat "$workspace")"
    assertEquals 'shared.go.work' "$(cd "$sandbox" && echo shared.go.work*)"
}

test_scaffolding_again_after_deleting_the_module_lists_it_once() {
    scaffold no-foo-bar
    before=$(cat "$workspace")
    rm -rf "$GO_ANALYZERS_DIR/no-foo-bar"
    scaffold no-foo-bar
    assertEquals 0 $?
    assertEquals "$before" "$(cat "$workspace")"
}

test_a_module_whose_name_starts_anothers_is_still_listed() {
    scaffold no-foo-bar
    scaffold no-foo
    assertEquals 1 "$(grep --count --line-regexp --fixed-strings "	$GO_ANALYZERS_DIR/no-foo" "$workspace")"
}

test_a_missing_shared_workspace_is_refused() {
    rm "$workspace"
    out=$(bash "$scripts/scaffold.sh" no-foo-bar 'A Go analyzer.' 2>&1)
    assertEquals 1 $?
    assertContains "$out" "$workspace"
    assertFalse "created" "[ -e '$GO_ANALYZERS_DIR/no-foo-bar' ]"
}

test_a_shared_workspace_with_no_use_block_is_refused_and_left_alone() {
    printf 'go 1.27\n\nuse /go/first\n' >"$workspace"
    out=$(bash "$scripts/scaffold.sh" no-foo-bar 'A Go analyzer.' 2>&1)
    assertEquals 1 $?
    assertContains "$out" 'no use ( … ) block'
    assertFalse "created" "[ -e '$GO_ANALYZERS_DIR/no-foo-bar' ]"
    assertEquals 'go 1.27

use /go/first' "$(cat "$workspace")"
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

test_a_missing_preset_is_refused() {
    rm -rf "$preset"
    out=$(bash "$scripts/scaffold.sh" no-foo-bar 'A Go analyzer.' 2>&1)
    assertEquals 1 $?
    assertContains "$out" "$preset"
    assertFalse "created" "[ -e '$GO_ANALYZERS_DIR/no-foo-bar' ]"
}

test_an_empty_description_is_refused() {
    out=$(bash "$scripts/scaffold.sh" no-foo-bar '' 2>&1)
    assertEquals 1 $?
    assertContains "$out" 'description is empty'
}

test_dependencies_that_dont_resolve_stop_it_before_it_lists_the_module() {
    before=$(cat "$workspace")
    fail_when 'go mod tidy'
    out=$(bash "$scripts/scaffold.sh" no-foo-bar 'A Go analyzer.' 2>&1)
    assertEquals 1 $?
    assertContains "$out" 'go mod tidy failed'
    assertEquals "$before" "$(cat "$workspace")"
}

test_a_failing_setup_task_says_how_to_finish() {
    fail_when 'task setup'
    out=$(bash "$scripts/scaffold.sh" no-foo-bar 'A Go analyzer.' 2>&1)
    assertEquals 1 $?
    assertContains "$out" 'devbox run -- task setup'
    assertNotContains "$out" 'Created'
}

# shellcheck disable=SC1090
. "$(shunit2_path)"
