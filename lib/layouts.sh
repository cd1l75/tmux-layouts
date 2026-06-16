# shellcheck shell=bash

die() {
  printf 'tmux-up: %s\n' "$*" >&2
  exit 2
}

trim() {
  local value="$1"
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  printf '%s' "$value"
}

unquote() {
  local value="$1"
  value="${value%\"}"
  value="${value#\"}"
  printf '%s' "$value"
}

parse_array() {
  local raw="$1"
  raw="${raw#\[}"
  raw="${raw%\]}"
  raw="${raw//\"/}"
  raw="${raw// /}"
  printf '%s' "$raw"
}

parse_layout() {
  local file="$1"
  local line key value section=""
  local current_name="" current_cmd=""
  local joined=""

  LAYOUT_NAME=""
  LAYOUT_VERSION=""
  LAYOUT_SESSION=""
  ENV_REQUIRED=()
  WINDOW_NAMES=()
  WINDOW_COMMANDS=()

  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%%#*}"
    line="$(trim "$line")"
    [[ -z "$line" ]] && continue
    case "$line" in
      "[[windows]]")
        if [[ -n "$current_name" ]]; then
          WINDOW_NAMES+=("$current_name")
          WINDOW_COMMANDS+=("$current_cmd")
        fi
        section="windows"
        current_name=""
        current_cmd=""
        continue
        ;;
      "[layout]") section="layout"; continue ;;
      "[session]") section="session"; continue ;;
      "[env]") section="env"; continue ;;
      \[*) section="other"; continue ;;
    esac
    key="$(trim "${line%%=*}")"
    value="$(trim "${line#*=}")"
    case "$section:$key" in
      layout:name) LAYOUT_NAME="$(unquote "$value")" ;;
      layout:version) LAYOUT_VERSION="$value" ;;
      session:name) LAYOUT_SESSION="$(unquote "$value")" ;;
      env:required)
        joined="$(parse_array "$value")"
        IFS=',' read -r -a ENV_REQUIRED <<< "$joined"
        ;;
      windows:name) current_name="$(unquote "$value")" ;;
      windows:command) current_cmd="$(unquote "$value")" ;;
    esac
  done < "$file"

  if [[ -n "$current_name" ]]; then
    WINDOW_NAMES+=("$current_name")
    WINDOW_COMMANDS+=("$current_cmd")
  fi

  [[ -n "$LAYOUT_NAME" ]] || die "layout name missing in $file"
  [[ ${#WINDOW_NAMES[@]} -gt 0 ]] || die "no windows in $file"
}

audit_env() {
  local name missing=0
  for name in "$@"; do
    if [[ -z "${!name:-}" ]]; then
      printf 'tmux-up: missing environment variable: %s\n' "$name" >&2
      missing=1
    fi
  done
  return "$missing"
}

bootstrap_session() {
  local session="$1"
  local existing="" index name command target
  if tmux has-session -t "=$session" 2>/dev/null; then
    existing="$(tmux list-windows -t "=$session" -F '#{window_name}' 2>/dev/null || true)"
    for index in "${!WINDOW_NAMES[@]}"; do
      name="${WINDOW_NAMES[$index]}"
      command="${WINDOW_COMMANDS[$index]}"
      if grep -Fxq -- "$name" <<< "$existing"; then
        continue
      fi
      tmux new-window -t "$session" -n "$name"
      target="$session:$name"
      if [[ -n "$command" ]]; then
        tmux send-keys -t "$target" "$command" C-m
      fi
    done
    return 0
  fi

  tmux new-session -d -s "$session" -n "${WINDOW_NAMES[0]}"
  for index in "${!WINDOW_NAMES[@]}"; do
    name="${WINDOW_NAMES[$index]}"
    command="${WINDOW_COMMANDS[$index]}"
    if ((index > 0)); then
      tmux new-window -t "$session" -n "$name"
    fi
    target="$session:$name"
    if [[ -n "$command" ]]; then
      tmux send-keys -t "$target" "$command" C-m
    fi
  done
}
