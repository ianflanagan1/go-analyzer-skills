# go-analyzer-skills

A Claude Code skill that creates a custom Go analyzer as its own module, test-first, and optionally publishes it to GitHub. `/ianf-new-go-analyzer` makes an analyzer on `golang.org/x/tools/go/analysis`, which reports code that breaks a convention, in the project's own packages or in every package a program builds.

## Why

A convention that's only written down gets broken; an analyzer enforces it in every project that runs it. Making each analyzer its own module lets a project add just the ones it wants, and version them separately. The cost is the same setup every time, which this skill makes deterministic.

## What it does

`/ianf-new-go-analyzer <what the analyzer should report>`:

1. Settles a name with you, following the Go ecosystem's naming: `no-<what it bans>` for a ban, as `noctx` and `gochecknoglobals` are. The module path is permanent once published.
2. Probes what Go actually does before encoding any assumption about it.
3. Scaffolds the module with `scripts/scaffold.sh`, from this skill's `template/`:
   - stubs for the analyzer, its test and its `singlechecker` command;
   - a README, a `CLAUDE.md` and an MIT licence;
   - the tools, tasks and checks of [go-preset-ianf-strict-2](https://github.com/ianflanagan1/go-preset-ianf-strict-2), and a git pre-commit hook, turned on, that runs them;
   - settings for the agent worktree pool, so parallel sessions can each work in a slot;
   - a line for the module in the shared Go workspace.
4. Writes behaviour-named `analysistest` tests with one fixture package each, and sees them fail.
5. Writes the analyzer, runs `scripts/check.sh` until everything passes, and runs the analyzer on a real program.
6. Commits, through the pre-commit hook, and tags `v0.1.0` with `scripts/release.sh`.
7. If you asked, publishes with `scripts/publish.sh`: the GitHub repository, through the `github` command from [repo-tools](https://github.com/ianflanagan1/repo-tools), then a request to the Go module proxy for the tag.
8. Offers to add it to go-preset-ianf-strict-2, which is how an analyzer reaches the projects, and to record it as an addon in code-rulebook.

Each analyzer is created in `~/projects/go/custom-analyzers/<name>/` as an independent git repository. Set `GO_ANALYZERS_DIR`, an absolute path, to use another directory; the shared workspace is then the `shared.go.work` beside that directory.

| | Example |
|---|---|
| Directory | `no-escape-hatches` |
| Module | `github.com/ianflanagan1/go-analyzer-no-escape-hatches` |
| GitHub repository and command | `go-analyzer-no-escape-hatches` |
| Package and `Analyzer.Name` | `noescapehatches` |

## Setup

1. Install [devbox](https://www.jetify.com/devbox). The analyzers' Go toolchain, golangci-lint and go-task come from the preset's `plugin.json`, which each module's `devbox.json` includes.
2. Check out go-preset-ianf-strict-2 at `~/projects/go/presets/ianf-strict-2`, and create the shared Go workspace, `~/projects/go/shared.go.work`, which lists the preset's checkout and those of the analyzers it runs until they are published.
3. Link the skill into Claude Code:

   ```sh
   ln -s ~/projects/claude/go-analyzer-skills/skills/ianf-new-go-analyzer ~/.claude/skills/ianf-new-go-analyzer
   ```

4. To publish, set up [repo-tools](https://github.com/ianflanagan1/repo-tools#setup) by following its README: `github` on your PATH, and the GitHub token.

To change the vendor or the module prefix, edit `VENDOR` and `REPO_PREFIX` in `skills/ianf-new-go-analyzer/scripts/lib.sh`; for the author, the skill's `template/LICENSE`.

The files every analyzer shares are copies, in `template/`, rather than read from another repository when a module is made, so a new module depends only on this skill's commit and the tests cover exactly what it gets. They hold little that changes: the tools, the checks and their settings are in the preset, which each module includes. The Go and `golang.org/x/tools` versions do change, so `scaffold.sh` reads those from the preset's `go.mod`. `template/__CLAUDE__.md` becomes the module's `CLAUDE.md`; under that name, Claude Code doesn't load it while working here.

## The scripts

```sh
scripts/scaffold.sh <name> "<description>"   # new module from the template
scripts/check.sh <analyzer-dir>              # placeholders, then the module's task check
scripts/release.sh <analyzer-dir>            # check, first commit through the hook, tag v0.1.0
scripts/publish.sh <analyzer-dir>            # GitHub repository, module proxy
```

The skill's `allowed-tools` allows all four, so Claude runs them without asking. `scripts/lib.sh` holds what they share.

## Development

```sh
devbox run -- task setup   # once after cloning: turn on the git pre-commit hook
devbox run -- task check   # ShellCheck and every shunit2 test, failing on any problem
```

Before each commit the hook runs `task pre-commit`, which runs ShellCheck and the faster shunit2 tests in a few seconds; the tests that scaffold a module run only in `task check` and `task test:all`. Stage everything first (`git add -A`): the hook refuses a commit that leaves changes unstaged or files untracked. The skill is live from this checkout through its link in `~/.claude/skills`, so the hook is what keeps a broken script out of every session.

To run parallel Claude Code sessions, each in its own worktree, start each with `task agent:start` from the repository root. That needs the agent-worktrees repository checked out at `~/projects/go/agent-worktrees`; the other tasks work without it.
