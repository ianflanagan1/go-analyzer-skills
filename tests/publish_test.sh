#!/usr/bin/env bash
# Behaviour of the skill's scripts/publish.sh. Run with `devbox run -- task test`.

# shellcheck source=tests/helpers.sh
. "$(dirname "$0")/helpers.sh"

test_publishes_to_the_github_repository_named_for_the_module() {
    dir=$(released_analyzer no-foo-bar)
    bash "$scripts/publish.sh" "$dir" >/dev/null 2>&1
    assertEquals 0 $?
    assertTrue "no github publish" "called 'github publish $dir go-analyzer-no-foo-bar'"
}

test_asks_the_module_proxy_for_the_tagged_version() {
    dir=$(released_analyzer no-foo-bar)
    bash "$scripts/publish.sh" "$dir" >/dev/null 2>&1
    assertTrue "proxy not asked" "called 'https://proxy.golang.org/github.com/ianflanagan1/go-analyzer-no-foo-bar/@v/v0.1.0.info'"
}

test_a_proxy_that_doesnt_answer_yet_still_publishes() {
    dir=$(released_analyzer no-foo-bar)
    out=$(bash "$scripts/publish.sh" "$dir" 2>&1)
    assertEquals 0 $?
    assertContains "$out" 'proxy'
}

test_an_untagged_analyzer_is_refused() {
    dir=$(released_analyzer no-foo-bar)
    git -C "$dir" tag --delete v0.1.0 >/dev/null
    out=$(bash "$scripts/publish.sh" "$dir" 2>&1)
    assertEquals 1 $?
    assertContains "$out" 'run release.sh first'
    assertFalse "published" "called 'github publish'"
}

test_a_missing_github_command_points_to_the_setup() {
    dir=$(released_analyzer no-foo-bar)
    rm "$stubs/github"
    out=$(bash "$scripts/publish.sh" "$dir" 2>&1)
    assertEquals 1 $?
    assertContains "$out" 'repo-tools#setup'
}

test_a_failing_github_publish_fails() {
    dir=$(released_analyzer no-foo-bar)
    fail_when 'github publish'
    out=$(bash "$scripts/publish.sh" "$dir" 2>&1)
    assertEquals 1 $?
    assertContains "$out" 'github publish failed'
}

# shellcheck disable=SC1090
. "$(shunit2_path)"
