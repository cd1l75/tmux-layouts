# tmux-layouts

Versioned tmux layouts with a small session bootstrap. Layout files live in
`layouts/` and are parsed by `bin/tmux-up`; required environment variables are
audited before any tmux command runs.

## Quick start

```sh
bin/tmux-up --layout layouts/default.toml --session dev --dry-run
bin/tmux-up --layout layouts/default.toml --session dev
```

The first command prints the tmux commands without creating anything. The
second creates the session when missing and adds only absent windows.

## Flags

| Flag | Default | Purpose |
| --- | --- | --- |
| `--layout PATH` | `layouts/default.toml` | Layout file to read |
| `--session NAME` | layout `session.name` | Override the session name |
| `--dry-run` | off | Print commands instead of running tmux |
| `--list` | off | Print layout name, session, and windows |
| `--check-env` | off | Audit required variables and exit |
| `--help` | off | Show usage |

Exit codes:

| Code | Meaning |
| --- | --- |
| `0` | Success or dry run completed |
| `1` | Missing required environment variable |
| `2` | Invalid arguments or layout file |
| `3` | tmux command failed |

## Sample input and output

`layouts/default.toml`:

```toml
[layout]
name = "default"

[session]
name = "dev"

[env]
required = ["HOME", "PATH", "USER"]

[[windows]]
name = "editor"
command = "nvim"
```

Dry run:

```text
$ bin/tmux-up --layout layouts/default.toml --session audit --dry-run
tmux new-session -d -s audit -n editor
tmux send-keys -t audit:editor 'nvim' C-m
tmux new-window -t audit -n shell
```

## Layout files

Each layout declares one session name, an optional list of required environment
variables, and one or more `[[windows]]` tables. Commands are sent only when a
window is newly created. Existing sessions are left running; missing windows are
appended by name.

## Tests

```sh
bash tests/layouts_test.sh
```
