#!/bin/sh

set -eu

socket="p10k-terminal-title-$$"
temp_dir=$(mktemp -d "${TMPDIR:-/tmp}/p10k-terminal-title.XXXXXX")
repo_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)

cleanup() {
  tmux -L "$socket" kill-server >/dev/null 2>&1 || true
  rm -rf "$temp_dir"
}
trap cleanup EXIT HUP INT TERM

make_agent() {
  path=$1
  title=$2
  printf '%s\n' \
    '#!/bin/sh' \
    "\"$repo_dir/scripts/set-pane-agent-state\" \"\$TMUX_PANE\" idle \"\$\$\"" \
    "tmux select-pane -t \"\$TMUX_PANE\" -T \"$title\"" \
    'while :; do sleep 1; done' >"$path"
  chmod +x "$path"
}

wait_for_agent_pid() {
  pane=$1
  attempt=0
  pid=""
  while [ -z "$pid" ] && [ "$attempt" -lt 30 ]; do
    sleep 0.1
    pid=$(tmux -L "$socket" show-option -pqv -t "$pane" \
      @p10k_tmux_agent_pid)
    attempt=$((attempt + 1))
  done
  case $pid in
    '' | *[!0-9]*)
      printf 'expected %s to store an agent PID\n' "$pane" >&2
      exit 1
      ;;
  esac
  printf '%s\n' "$pid"
}

assert_title() {
  pane=$1
  expected=$2
  actual=$(TMUX="$socket_path,0,0" \
    "$repo_dir/scripts/pane-terminal-title" "$pane")
  if [ "$actual" != "$expected" ]; then
    printf 'expected pane %s title %s, got %s\n' \
      "$pane" "$expected" "$actual" >&2
    exit 1
  fi
}

make_agent "$temp_dir/node" "[○] Codex | alpha"
make_agent "$temp_dir/2.1.220" "[○] Claude | alpha"
make_agent "$temp_dir/codex" "[○] Codex | beta"

tmux -L "$socket" -f /dev/null new-session -d -s alpha -n Shell
shell_pane=$(tmux -L "$socket" display-message -p -t alpha:Shell \
  "#{pane_id}")
tmux -L "$socket" set-option -g @p10k_tmux_terminal_title_fallback \
  '#{host_short}: #{b:pane_current_path}'

tmux -L "$socket" new-window -d -t alpha -n MacCodex
mac_codex_pane=$(tmux -L "$socket" display-message -p -t alpha:MacCodex \
  "#{pane_id}")
tmux -L "$socket" send-keys -t "$mac_codex_pane" "$temp_dir/node" Enter

tmux -L "$socket" new-window -d -t alpha -n MacClaude
mac_claude_pane=$(tmux -L "$socket" display-message -p -t alpha:MacClaude \
  "#{pane_id}")
tmux -L "$socket" send-keys -t "$mac_claude_pane" "$temp_dir/2.1.220" Enter

tmux -L "$socket" new-session -d -s beta -n LinuxCodex
linux_codex_pane=$(tmux -L "$socket" display-message -p -t beta:LinuxCodex \
  "#{pane_id}")
tmux -L "$socket" send-keys -t "$linux_codex_pane" "$temp_dir/codex" Enter

socket_path=$(tmux -L "$socket" display-message -p "#{socket_path}")
mac_codex_pid=$(wait_for_agent_pid "$mac_codex_pane")
mac_claude_pid=$(wait_for_agent_pid "$mac_claude_pane")
linux_codex_pid=$(wait_for_agent_pid "$linux_codex_pane")

assert_title "$mac_codex_pane" "[○] Codex | alpha"
assert_title "$mac_claude_pane" "[○] Claude | alpha"
assert_title "$linux_codex_pane" "[○] Codex | beta"

shell_fallback=$(tmux -L "$socket" display-message -p -t "$shell_pane" \
  '#{host_short}: #{b:pane_current_path}')
assert_title "$shell_pane" "$shell_fallback"

tmux -L "$socket" select-pane -t "$shell_pane" -T "[○] Unrelated process"
tmux -L "$socket" set-option -p -t "$shell_pane" \
  @p10k_tmux_agent_pid "$$"
assert_title "$shell_pane" "$shell_fallback"

kill "$mac_codex_pid"
attempt=0
while kill -0 "$mac_codex_pid" 2>/dev/null && [ "$attempt" -lt 30 ]; do
  sleep 0.1
  attempt=$((attempt + 1))
done
if kill -0 "$mac_codex_pid" 2>/dev/null; then
  printf 'expected the macOS-style Codex fixture to exit\n' >&2
  exit 1
fi

mac_codex_fallback=$(tmux -L "$socket" display-message -p \
  -t "$mac_codex_pane" '#{host_short}: #{b:pane_current_path}')
assert_title "$mac_codex_pane" "$mac_codex_fallback"

kill "$mac_claude_pid" "$linux_codex_pid" 2>/dev/null || true
