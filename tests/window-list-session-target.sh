#!/bin/sh

set -eu

socket="p10k-window-list-target-$$"

cleanup() {
  tmux -L "$socket" kill-server >/dev/null 2>&1 || true
}
trap cleanup EXIT HUP INT TERM

tmux -L "$socket" new-session -d -s alpha -n A0
tmux -L "$socket" new-window -t alpha -n A1
tmux -L "$socket" new-session -d -s beta -n B0
tmux -L "$socket" new-window -t beta -n B1
tmux -L "$socket" select-pane -t alpha:1.1 -T "[!] Alpha required"
tmux -L "$socket" select-pane -t beta:1.1 -T "[!] Beta required"
tmux -L "$socket" set-option -p -t alpha:1.1 @p10k_tmux_agent_pid "$$"
tmux -L "$socket" set-option -p -t beta:1.1 @p10k_tmux_agent_pid "$$"
tmux -L "$socket" set-option -p -t alpha:1.1 @p10k_tmux_agent_state attention
tmux -L "$socket" set-option -p -t beta:1.1 @p10k_tmux_agent_state idle
tmux -L "$socket" set-option -g @p10k_tmux_window_text "#{pane_title}"
tmux -L "$socket" set-option -g @p10k_tmux_window_attention_pattern ""
tmux -L "$socket" set-option -g @p10k_tmux_window_idle_pattern ""
tmux -L "$socket" set-option -g @p10k_tmux_window_working_pattern ""
socket_path=$(tmux -L "$socket" display-message -p "#{socket_path}")

rendered_alpha=$(TMUX="$socket_path,0,0" ./scripts/window-list 0 alpha)
rendered_beta=$(TMUX="$socket_path,0,0" ./scripts/window-list 0 beta)

case $rendered_alpha in
  *"1: [!] Alpha required [.]"* | *"1: [!] Alpha required [!]"*) ;;
  *)
    printf 'expected alpha pane title in explicit render\n' >&2
    printf '%s\n' "$rendered_alpha" >&2
    exit 1
    ;;
esac

case $rendered_alpha in
  *"Beta required"*)
    printf 'expected explicit alpha render not to include beta pane titles\n' >&2
    printf '%s\n' "$rendered_alpha" >&2
    exit 1
    ;;
esac

case $rendered_beta in
  *"1: [!] Beta required [○]"*) ;;
  *)
    printf 'expected beta pane title in explicit render\n' >&2
    printf '%s\n' "$rendered_beta" >&2
    exit 1
    ;;
esac

case $rendered_beta in
  *"Alpha required"*)
    printf 'expected explicit beta render not to include alpha pane titles\n' >&2
    printf '%s\n' "$rendered_beta" >&2
    exit 1
    ;;
esac

TMUX="$socket_path,0,0" ./scripts/apply-theme
status_left=$(tmux -L "$socket" show-options -gqv status-left)

case $status_left in
  *'#{session_id}'*) ;;
  *)
    printf 'expected status-left command to include #{session_id}\n' >&2
    printf '%s\n' "$status_left" >&2
    exit 1
    ;;
esac
