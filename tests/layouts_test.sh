#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/layouts.sh
. "$SCRIPT_DIR/../lib/layouts.sh"

fail() {
  printf 'not ok: %s\n' "$*" >&2
  exit 1
}

assert_eq() {
  local actual="$1"
  local expected="$2"
  [[ "$actual" == "$expected" ]] || fail "expected '$expected', got '$actual'"
}

parse_layout "$SCRIPT_DIR/../layouts/default.toml"
assert_eq "$LAYOUT_NAME" "default"
assert_eq "$LAYOUT_VERSION" "1"
assert_eq "$LAYOUT_SESSION" "dev"
assert_eq "${#WINDOW_NAMES[@]}" "3"
assert_eq "${WINDOW_NAMES[0]}" "editor"
assert_eq "${WINDOW_COMMANDS[0]}" "nvim"
assert_eq "${WINDOW_NAMES[1]}" "shell"
assert_eq "${WINDOW_COMMANDS[1]}" ""
assert_eq "${WINDOW_NAMES[2]}" "logs"
assert_eq "${WINDOW_COMMANDS[2]}" "tail -f /tmp/app.log"
assert_eq "${ENV_REQUIRED[0]}" "HOME"
assert_eq "${ENV_REQUIRED[1]}" "PATH"
assert_eq "${ENV_REQUIRED[2]}" "USER"

parse_layout "$SCRIPT_DIR/../layouts/audit.toml"
assert_eq "$LAYOUT_NAME" "audit"
assert_eq "$LAYOUT_SESSION" "audit"
assert_eq "${ENV_REQUIRED[2]}" "TMUX_UP_AUDIT"

if audit_env PATH TMUX_UP_MISSING_TEST 2>/dev/null; then
  fail "missing environment variable was accepted"
fi

audit_env PATH HOME
printf 'ok: layout parsing and env audit\n'
