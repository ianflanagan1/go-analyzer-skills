# go-analyzer-skills

A Claude Code skill that creates a custom Go analyzer as its own module, test-first, and optionally publishes it to GitHub. `/ianf-new-go-analyzer` makes an analyzer on `golang.org/x/tools/go/analysis`, which reports code that breaks a convention, in the project's own packages or in every package a program builds.

## Why

A convention that's only written down gets broken; an analyzer enforces it in every project that runs it. Making each analyzer its own module lets a project add just the ones it wants, and version them separately. The cost is the same setup every time, which this skill makes deterministic.

## What it does

`/ianf-new-go-analyzer <what the analyzer should report>`:

1. Settles a name with you, following the Go ecosystem's naming: `no-<what it bans>` for a ban, as `noctx` and `gochecknoglobals` are. The module path is permanent once published.
2. Probes what Go actually does before encoding any assumption about it.
3. Scaffolds the module with `scripts/scaffold.sh`, from your go-ianf-strict-template checkout's tracked files and this skill's `template/`:
   - stubs for the analyzer, its test and its `singlechecker` command;
   - a README and an MIT licence;
   - go-ianf-strict-baseline and `golang.org/x/tools`, pinned through devbox.
4. Writes behaviour-named `analysistest` tests with one fixture package each, and sees them fail.
5. Writes the analyzer, runs `scripts/check.sh` until everything passes, and runs the analyzer on a real program.
6. Commits and tags `v0.1.0` with `scripts/release.sh`.
7. If you asked, publishes with `scripts/publish.sh`: the GitHub repository, through the `github` command from [repo-tools](https://github.com/ianflanagan1/repo-tools), then a request to the Go module proxy for the tag.
8. Offers to run it in the project that needed it, and to record it as an addon in code-rulebook when it makes one of the vocabulary's assumptions hold.

Each analyzer is created in `~/projects/go/custom-analyzers/<name>/` as an independent git repository. Set `GO_ANALYZERS_DIR` to use another directory, and `GO_TEMPLATE_DIR` if go-ianf-strict-template isn't checked out at `~/projects/go/go-ianf-strict-template`.

| | Example |
|---|---|
| Directory | `no-escape-hatches` |
| Module | `github.com/ianflanagan1/go-analyzer-no-escape-hatches` |
| GitHub repository and command | `go-analyzer-no-escape-hatches` |
| Package and `Analyzer.Name` | `noescapehatches` |

## Setup

1. Install [devbox](https://www.jetify.com/devbox). The analyzers' Go toolchain, golangci-lint and go-task come from each module's `devbox.json`.
2. Check out go-ianf-strict-template at `~/projects/go/go-ianf-strict-template`.
3. Link the skill into Claude Code:

   ```sh
   ln -s ~/projects/claude/go-analyzer-skills/skills/ianf-new-go-analyzer ~/.claude/skills/ianf-new-go-analyzer
   ```

4. To publish, set up [repo-tools](https://github.com/ianflanagan1/repo-tools#setup) by following its README: `github` on your PATH, and the GitHub token.

To change the vendor or the module prefix, edit `VENDOR` and `REPO_PREFIX` in `skills/ianf-new-go-analyzer/scripts/lib.sh`; for the author, the skill's `template/LICENSE`.

`scripts/lib.sh` pins go-ianf-strict-baseline at its `main` branch, since `@latest` resolves to v0.5.0, which predates the command's rename. Set `BASELINE_REF` there to a tag once the baseline releases one with `cmd/go-ianf-strict-baseline`.

## The scripts

```sh
scripts/scaffold.sh <name> "<description>"   # new module from the templates
scripts/check.sh <analyzer-dir>              # placeholders, then the module's task check
scripts/release.sh <analyzer-dir>            # check, first commit, tag v0.1.0
scripts/publish.sh <analyzer-dir>            # GitHub repository, module proxy
```

The skill's `allowed-tools` allows all four, so Claude runs them without asking. `scripts/lib.sh` holds what they share.
