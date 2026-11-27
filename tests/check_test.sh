#!/usr/bin/env bash
# Behaviour of the skill's scripts/check.sh. Run with `devbox run -- task test`.

# shellcheck source=tests/helpers.sh
. "$(dirname "$0")/helpers.sh"

test_a_filled_analyzer_passes_when_its_check_task_does() {
    dir=$(filled_analyzer no-foo-bar)
    out=$(bash "$scripts/check.sh" "$dir" 2>&1)
    assertEquals 0 $?
    assertContains "$out" 'check: all passed'
    assertTrue "no task check" "called 'devbox run -- task check'"
}

test_an_unfilled_placeholder_fails_before_the_check_task_runs() {
    scaffold no-foo-bar
    : >"$calls"
    out=$(bash "$scripts/check.sh" "$GO_ANALYZERS_DIR/no-foo-bar" 2>&1)
    assertEquals 1 $?
    assertContains "$out" 'unfilled template placeholders'
    assertContains "$out" '__WHAT_IT_REPORTS__'
    assertFalse "ran task check" "called 'task check'"
}

test_a_failing_check_task_fails() {
    dir=$(filled_analyzer no-foo-bar)
    fail_when 'task check'
    out=$(bash "$scripts/check.sh" "$dir" 2>&1)
    assertEquals 1 $?
    assertNotContains "$out" 'all passed'
}

test_a_missing_directory_fails() {
    out=$(bash "$scripts/check.sh" "$sandbox/nothing" 2>&1)
    assertEquals 1 $?
    assertContains "$out" 'no such directory'
}

# shellcheck disable=SC1090
. "$(shunit2_path)"
