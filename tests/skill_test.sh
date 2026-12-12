#!/usr/bin/env bash
# The skill's SKILL.md: its frontmatter decisions, and permission for every script it runs.
# Run with `devbox run -- task test`.

# shellcheck source=tests/helpers.sh
. "$(dirname "$0")/helpers.sh"

frontmatter() { sed -n '2,/^---$/p' "$skill/SKILL.md"; }

test_agents_cannot_invoke_it_and_it_runs_inline() {
    assertContains "$(frontmatter)" 'disable-model-invocation: true'
    assertContains "$(frontmatter)" 'model: inherit'
}

test_it_runs_no_command_as_it_loads() {
    assertEquals '' "$(grep --fixed-strings '!`' "$skill/SKILL.md")"
}

test_allowed_tools_allow_every_script_it_names() {
    allowed=$(frontmatter | grep '^allowed-tools:')
    while IFS= read -r script; do
        assertContains "$script isn't allowed" "$allowed" "Bash(bash *$script*)"
        assertTrue "$script doesn't exist" "[ -f '$skill/$script' ]"
    done < <(grep --only-matching --extended-regexp 'scripts/[a-z-]+\.sh' "$skill/SKILL.md" | sort --unique)
}

test_nothing_in_the_skill_mentions_the_old_baseline_template_or_tasks() {
    assertEquals '' "$(grep --recursive --extended-regexp 'go-ianf-strict-|lint-file|GO_TEMPLATE_DIR|GOTOOLCHAIN' "$skill" "$root/README.md")"
}

# shellcheck disable=SC1090
. "$(shunit2_path)"
