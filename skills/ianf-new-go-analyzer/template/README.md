# __CMD__

__DESCRIPTION__

## What it reports

__WHAT_IT_REPORTS__

## Running

```sh
go get -tool __MODULE__/cmd/__CMD__
go tool __CMD__ -test=false all
```

- **The pattern `all`** reads every package the program builds, its dependencies among them; `./...` reads only the project's own.
- **`-test=false`** leaves out test files, which aren't part of the program.

It reads one build: the platform and build tags it runs with. Run it once for each build the program has.

It exits with status 3 when it reports anything.

## Developing

`devbox run -- task check` runs the type checks, linters and tests.
