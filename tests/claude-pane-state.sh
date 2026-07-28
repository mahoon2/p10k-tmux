#!/bin/sh

set -eu

socket="p10k-claude-pane-state-$$"
temp_dir=$(mktemp -d "${TMPDIR:-/tmp}/p10k-claude-pane-state.XXXXXX")
repo_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)

cleanup() {
  tmux -L "$socket" kill-server >/dev/null 2>&1 || true
  rm -rf "$temp_dir"
}
trap cleanup EXIT HUP INT TERM

assert_title() {
  state=$1
  expected_title=$2
  sequence=$("$repo_dir/scripts/claude-pane-state" "$state" | perl -MJSON::PP -ne 'binmode STDOUT, ":utf8"; print JSON::PP::decode_json($_)->{terminalSequence}')
  expected_sequence=$(printf '\033]2;%s\007' "$expected_title")

  if [ "$sequence" != "$expected_sequence" ]; then
    printf 'expected %s to emit the %s pane title\n' "$state" "$expected_title" >&2
    exit 1
  fi
}

mkdir -p "$temp_dir/plain-project"
(
  cd "$temp_dir/plain-project"
  assert_title attention "[!] Claude | plain-project"
  assert_title idle "[○] Claude | plain-project"
  assert_title working "[-] Claude | plain-project"
)

git -C "$temp_dir" init -q title-project
git -C "$temp_dir/title-project" symbolic-ref HEAD refs/heads/feat/title-test
(
  cd "$temp_dir/title-project"
  assert_title idle "[○] Claude | title-project | feat/title-test"
)

if ./scripts/claude-pane-state invalid >/dev/null 2>&1; then
  printf 'expected an invalid Claude pane state to fail\n' >&2
  exit 1
fi

tmux -L "$socket" new-session -d -s alpha "sleep 30"
first_pane=$(tmux -L "$socket" display-message -p -t alpha:1.1 "#{pane_id}")
tmux -L "$socket" split-window -d -t alpha:1 "sleep 30"
second_pane=$(tmux -L "$socket" display-message -p -t alpha:1.2 "#{pane_id}")
socket_path=$(tmux -L "$socket" display-message -p "#{socket_path}")

for state in working attention idle; do
  TMUX="$socket_path,0,0" TMUX_PANE="$first_pane" \
    ./scripts/claude-pane-state "$state" >/dev/null
  actual_state=$(tmux -L "$socket" show-option -pqv -t "$first_pane" @p10k_tmux_agent_state)
  if [ "$actual_state" != "$state" ]; then
    printf 'expected %s to persist as pane-local Claude state\n' "$state" >&2
    exit 1
  fi

  actual_name=$(tmux -L "$socket" show-option -pqv -t "$first_pane" \
    @p10k_tmux_agent_name)
  if [ "$actual_name" != "claude" ]; then
    printf 'expected %s to persist the Claude display name\n' "$state" >&2
    exit 1
  fi

  expected_title=$("$repo_dir/scripts/agent-terminal-title" Claude "$state")
  actual_title=$(tmux -L "$socket" display-message -p -t "$first_pane" \
    "#{pane_title}")
  if [ "$actual_title" != "$expected_title" ]; then
    printf 'expected %s to set the targeted Claude pane title\n' "$state" >&2
    exit 1
  fi

  actual_pid=$(tmux -L "$socket" show-option -pqv -t "$first_pane" @p10k_tmux_agent_pid)
  case $actual_pid in
    '' | *[!0-9]*)
      printf 'expected %s to persist a numeric Claude process ID\n' "$state" >&2
      exit 1
      ;;
  esac
done

second_state=$(tmux -L "$socket" show-option -pqv -t "$second_pane" @p10k_tmux_agent_state)
if [ -n "$second_state" ]; then
  printf 'expected the untargeted pane to have no Claude state\n' >&2
  exit 1
fi

second_pid=$(tmux -L "$socket" show-option -pqv -t "$second_pane" @p10k_tmux_agent_pid)
if [ -n "$second_pid" ]; then
  printf 'expected the untargeted pane to have no Claude process ID\n' >&2
  exit 1
fi

second_name=$(tmux -L "$socket" show-option -pqv -t "$second_pane" \
  @p10k_tmux_agent_name)
if [ -n "$second_name" ]; then
  printf 'expected the untargeted pane to have no Claude display name\n' >&2
  exit 1
fi
