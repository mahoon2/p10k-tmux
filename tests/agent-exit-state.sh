#!/bin/sh

set -eu

socket="p10k-agent-exit-state-$$"
temp_dir=$(mktemp -d "${TMPDIR:-/tmp}/p10k-agent-exit-state.XXXXXX")

cleanup() {
  tmux -L "$socket" kill-server >/dev/null 2>&1 || true
  rm -rf "$temp_dir"
}
trap cleanup EXIT HUP INT TERM

fake_agent="$temp_dir/fake-agent"
printf '%s\n' \
  '#!/bin/sh' \
  '"$STATE_HELPER" "$TMUX_PANE" idle "$$" codex' \
  'while :; do sleep 1; done' >"$fake_agent"
chmod +x "$fake_agent"

tmux -L "$socket" new-session -d -s alpha -n Agent
target_pane=$(tmux -L "$socket" display-message -p -t alpha:1.1 "#{pane_id}")
socket_path=$(tmux -L "$socket" display-message -p "#{socket_path}")
tmux -L "$socket" set-option -g @p10k_tmux_window_text "#{window_name}"
tmux -L "$socket" set-option -g @p10k_tmux_window_attention_pattern ""
tmux -L "$socket" set-option -g @p10k_tmux_window_idle_pattern ""
tmux -L "$socket" set-option -g @p10k_tmux_window_working_pattern ""
tmux -L "$socket" send-keys -t "$target_pane" \
  "STATE_HELPER=$PWD/scripts/set-pane-agent-state $fake_agent" Enter

attempt=0
agent_pid=""
while [ -z "$agent_pid" ] && [ "$attempt" -lt 20 ]; do
  sleep 0.1
  agent_pid=$(tmux -L "$socket" show-option -pqv -t "$target_pane" @p10k_tmux_agent_pid)
  attempt=$((attempt + 1))
done

case $agent_pid in
  '' | *[!0-9]*)
    printf 'expected the fake agent to persist its process ID\n' >&2
    exit 1
    ;;
esac

rendered=$(TMUX="$socket_path,0,0" ./scripts/window-list 0 alpha)
case $rendered in
  *"1: codex [○]"*) ;;
  *)
    printf 'expected the running fake agent to show its idle marker\n' >&2
    printf '%s\n' "$rendered" >&2
    exit 1
    ;;
esac

kill "$agent_pid"
attempt=0
while kill -0 "$agent_pid" 2>/dev/null && [ "$attempt" -lt 20 ]; do
  sleep 0.1
  attempt=$((attempt + 1))
done

if kill -0 "$agent_pid" 2>/dev/null; then
  printf 'expected the fake agent process to exit\n' >&2
  exit 1
fi

if ! tmux -L "$socket" display-message -p -t "$target_pane" "#{pane_id}" >/dev/null; then
  printf 'expected the tmux pane to remain alive after the agent exits\n' >&2
  exit 1
fi

rendered=$(TMUX="$socket_path,0,0" ./scripts/window-list 0 alpha)
case $rendered in
  *"1: codex"* | *"1: Agent ["*)
    printf 'expected the marker to disappear after the agent exits\n' >&2
    printf '%s\n' "$rendered" >&2
    exit 1
    ;;
  *"1: Agent"*) ;;
  *)
    printf 'expected the original window name after the agent exits\n' >&2
    printf '%s\n' "$rendered" >&2
    exit 1
    ;;
esac
