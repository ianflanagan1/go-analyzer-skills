# go-analyzer-skills

## Checks

The git pre-commit hook, `.githooks/pre-commit`, which `task setup` turns on, runs `task pre-commit`. That task refuses to run while the working tree has unstaged changes or untracked files, so commit with `git add -A && git commit -m "…"`. No Claude Code hook checks this project: static-checks leaves alone a project with a `pre-commit` task.

Run each as `devbox run -- task <name>`:

| Task | Runs |
|---|---|
| `fix`, `fix:check` | Nothing: the scripts are formatted by hand |
| `lint` | Nothing: the project has no rules of its own yet |
| `analyze` | ShellCheck on the skill's scripts and the tests |
| `test:unit` | The shunit2 tests but `scaffold_test.sh` and `release_test.sh`, which scaffold a module in nearly every test and are too slow for the hook; or just the test files given after `--` |
| `test:all` (alias `test`) | Every shunit2 test, or just the test files given after `--` |
| `pre-commit` | Refuses unless everything is staged, then `fix`, `lint`, `analyze`, `test:unit`, then `git add -A`; the hook and `task agent:land` run it |
| `check` | `fix:check`, `lint`, `analyze`, `test:all`; for CI |

The hook doesn't run the scaffolding tests, so run `devbox run -- task test:all` before committing a change to `scaffold.sh`, `release.sh`, `lib.sh` or the template.

Parallel agent sessions each work in a slot of the agent worktree pool (`task agent:start`; see `~/projects/agent-worktrees/README.md`), configured by `.agent-worktrees.toml`. A slot is at `~/agent-worktrees/claude/go-analyzer-skills/slot-NN`, so a path to anything outside the repository must not be relative.

@~/projects/agent-worktrees/AGENT.md
