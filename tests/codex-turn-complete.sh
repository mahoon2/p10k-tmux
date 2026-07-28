#!/bin/sh

set -eu

socket="p10k-codex-turn-complete-$$"
temp_dir=$(mktemp -d "${TMPDIR:-/tmp}/p10k-codex-turn-complete.XXXXXX")
repo_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)

cleanup() {
  tmux -L "$socket" kill-server >/dev/null 2>&1 || true
  rm -rf "$temp_dir"
}
trap cleanup EXIT HUP INT TERM

fake_notifier="$temp_dir/notifier"
notifier_output="$temp_dir/notifier-output"
printf '%s\n' \
  '#!/bin/sh' \
  'printf "%s\n" "$@" > "$NOTIFIER_OUTPUT"' >"$fake_notifier"
chmod +x "$fake_notifier"

tmux -L "$socket" new-session -d -s alpha "sleep 30"
first_pane=$(tmux -L "$socket" display-message -p -t alpha:1.1 "#{pane_id}")
tmux -L "$socket" select-pane -t "$first_pane" -T "Codex idle"
tmux -L "$socket" split-window -d -t alpha:1 "sleep 30"
second_pane=$(tmux -L "$socket" display-message -p -t alpha:1.2 "#{pane_id}")
tmux -L "$socket" select-pane -t "$second_pane" -T "Other pane"
socket_path=$(tmux -L "$socket" display-message -p "#{socket_path}")

mkdir -p "$temp_dir/title-project"
(
  cd "$temp_dir/title-project"
  TMUX="$socket_path,0,0" \
  TMUX_PANE="$first_pane" \
  NOTIFIER_OUTPUT="$notifier_output" \
    "$repo_dir/scripts/codex-turn-complete" \
      --chain "$fake_notifier" turn-ended '{"type":"agent-turn-complete"}'
)

attempt=0
first_title=$(tmux -L "$socket" display-message -p -t "$first_pane" "#{pane_title}")
while [ "$first_title" != "[○] Codex | title-project" ] && [ "$attempt" -lt 4 ]; do
  sleep 1
  first_title=$(tmux -L "$socket" display-message -p -t "$first_pane" "#{pane_title}")
  attempt=$((attempt + 1))
done

if [ "$first_title" != "[○] Codex | title-project" ]; then
  printf 'expected the targeted pane to receive the ready title\n' >&2
  exit 1
fi

first_state=$(tmux -L "$socket" show-option -pqv -t "$first_pane" @p10k_tmux_agent_state)
if [ "$first_state" != "idle" ]; then
  printf 'expected the targeted pane to persist the idle state\n' >&2
  exit 1
fi

first_name=$(tmux -L "$socket" show-option -pqv -t "$first_pane" \
  @p10k_tmux_agent_name)
if [ "$first_name" != "codex" ]; then
  printf 'expected the targeted pane to persist the Codex display name\n' >&2
  exit 1
fi

first_pid=$(tmux -L "$socket" show-option -pqv -t "$first_pane" @p10k_tmux_agent_pid)
case $first_pid in
  '' | *[!0-9]*)
    printf 'expected the targeted pane to persist a numeric Codex process ID\n' >&2
    exit 1
    ;;
esac

second_title=$(tmux -L "$socket" display-message -p -t "$second_pane" "#{pane_title}")
if [ "$second_title" != "Other pane" ]; then
  printf 'expected the untargeted pane title to remain unchanged\n' >&2
  exit 1
fi

second_state=$(tmux -L "$socket" show-option -pqv -t "$second_pane" @p10k_tmux_agent_state)
if [ -n "$second_state" ]; then
  printf 'expected the untargeted pane to have no Codex state\n' >&2
  exit 1
fi

second_pid=$(tmux -L "$socket" show-option -pqv -t "$second_pane" @p10k_tmux_agent_pid)
if [ -n "$second_pid" ]; then
  printf 'expected the untargeted pane to have no Codex process ID\n' >&2
  exit 1
fi

second_name=$(tmux -L "$socket" show-option -pqv -t "$second_pane" \
  @p10k_tmux_agent_name)
if [ -n "$second_name" ]; then
  printf 'expected the untargeted pane to have no Codex display name\n' >&2
  exit 1
fi

expected_output=$(printf '%s\n' 'turn-ended' '{"type":"agent-turn-complete"}')
actual_output=$(cat "$notifier_output")
if [ "$actual_output" != "$expected_output" ]; then
  printf 'expected downstream notifier arguments to remain unchanged\n' >&2
  printf '%s\n' "$actual_output" >&2
  exit 1
fi

NOTIFIER_OUTPUT="$notifier_output" \
  ./scripts/codex-turn-complete \
    --chain "$fake_notifier" outside-tmux '{"type":"agent-turn-complete"}'

expected_output=$(printf '%s\n' 'outside-tmux' '{"type":"agent-turn-complete"}')
actual_output=$(cat "$notifier_output")
if [ "$actual_output" != "$expected_output" ]; then
  printf 'expected downstream notification to work outside tmux\n' >&2
  printf '%s\n' "$actual_output" >&2
  exit 1
fi

TMUX="$socket_path,0,0" \
TMUX_PANE="%99999" \
NOTIFIER_OUTPUT="$notifier_output" \
  ./scripts/codex-turn-complete \
    --chain "$fake_notifier" invalid-pane '{"type":"agent-turn-complete"}'

expected_output=$(printf '%s\n' 'invalid-pane' '{"type":"agent-turn-complete"}')
actual_output=$(cat "$notifier_output")
if [ "$actual_output" != "$expected_output" ]; then
  printf 'expected an invalid pane not to block downstream notification\n' >&2
  printf '%s\n' "$actual_output" >&2
  exit 1
fi
