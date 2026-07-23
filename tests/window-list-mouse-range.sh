#!/bin/sh

set -eu

socket="p10k-window-list-mouse-$$"

cleanup() {
  tmux -L "$socket" kill-server >/dev/null 2>&1 || true
}
trap cleanup EXIT HUP INT TERM

tmux -L "$socket" new-session -d -s alpha -n A0
tmux -L "$socket" new-window -t alpha -n A1
tmux -L "$socket" set-option -g @p10k_tmux_window_text "#{window_name}"
tmux -L "$socket" set-option -g @p10k_tmux_window_attention_pattern ""
tmux -L "$socket" set-option -g @p10k_tmux_window_idle_pattern ""
tmux -L "$socket" set-option -g @p10k_tmux_window_working_pattern ""
socket_path=$(tmux -L "$socket" display-message -p "#{socket_path}")

rendered=$(TMUX="$socket_path,0,0" ./scripts/window-list 0 alpha)

case $rendered in
  *'#[range=window|1] 1: A0 #[norange]'*) ;;
  *)
    printf 'expected first window body to be marked as mouse-selectable\n' >&2
    printf '%s\n' "$rendered" >&2
    exit 1
    ;;
esac

case $rendered in
  *'#[range=window|2] 2: A1 #[norange]'*) ;;
  *)
    printf 'expected second window body to be marked as mouse-selectable\n' >&2
    printf '%s\n' "$rendered" >&2
    exit 1
    ;;
esac

case $rendered in
  *'#[range=window|1] 1: A0 #[fg='* | *'#[range=window|2] 2: A1 #[fg='*)
    printf 'expected window range to close before the separator style\n' >&2
    printf '%s\n' "$rendered" >&2
    exit 1
    ;;
esac
