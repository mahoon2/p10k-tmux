#!/bin/sh

set -eu

socket="p10k-window-list-text-$$"

cleanup() {
  tmux -L "$socket" kill-server >/dev/null 2>&1 || true
}
trap cleanup EXIT HUP INT TERM

tmux -L "$socket" new-session -d -s alpha -n "Static name"
tmux -L "$socket" select-pane -t alpha:1.1 -T "Dynamic title"
tmux -L "$socket" set-option -g @p10k_tmux_window_text "#{window_name}"
tmux -L "$socket" set-option -g @p10k_tmux_window_attention_pattern ""
tmux -L "$socket" set-option -g @p10k_tmux_window_idle_pattern ""
tmux -L "$socket" set-option -g @p10k_tmux_window_working_pattern ""
socket_path=$(tmux -L "$socket" display-message -p "#{socket_path}")

rendered=$(TMUX="$socket_path,0,0" ./scripts/window-list 0 alpha)
case $rendered in
  *"1: Static name"*) ;;
  *)
    printf 'expected window_name to remain the default label\n' >&2
    printf '%s\n' "$rendered" >&2
    exit 1
    ;;
esac

tmux -L "$socket" set-option -g @p10k_tmux_window_attention_pattern 'Action [Rr]equired'
tmux -L "$socket" set-option -g @p10k_tmux_window_idle_pattern '^✳'
tmux -L "$socket" set-option -g @p10k_tmux_window_working_pattern '^[⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏]'
tmux -L "$socket" select-pane -t alpha:1.1 -T "Action Required"
rendered=$(TMUX="$socket_path,0,0" ./scripts/window-list 0 alpha)
case $rendered in
  *"1: Static name [.]"* | *"1: Static name [!]"*) ;;
  *)
    printf 'expected action-required titles to add an attention marker\n' >&2
    printf '%s\n' "$rendered" >&2
    exit 1
    ;;
esac

case $rendered in
  *"1: Static name [.]"*) initial_frame="[.]" ;;
  *"1: Static name [!]"*) initial_frame="[!]" ;;
esac
current_frame=$initial_frame
attempt=0
while [ "$current_frame" = "$initial_frame" ] && [ "$attempt" -lt 4 ]; do
  sleep 1
  rendered=$(TMUX="$socket_path,0,0" ./scripts/window-list 0 alpha)
  case $rendered in
    *"1: Static name [.]"*) current_frame="[.]" ;;
    *"1: Static name [!]"*) current_frame="[!]" ;;
    *) current_frame="missing" ;;
  esac
  attempt=$((attempt + 1))
done
if [ "$current_frame" = "$initial_frame" ] || [ "$current_frame" = "missing" ]; then
  printf 'expected the attention marker to animate\n' >&2
  printf '%s\n' "$rendered" >&2
  exit 1
fi

tmux -L "$socket" set-option -g @p10k_tmux_window_attention_pattern \
  'Action [Rr]equired|^[[]![]] (Claude|Codex)'
tmux -L "$socket" set-option -g @p10k_tmux_window_idle_pattern \
  '^[[]○[]] (Claude|Codex)'
tmux -L "$socket" select-pane -t alpha:1.1 -T "[!] Claude | project | main"
rendered=$(TMUX="$socket_path,0,0" ./scripts/window-list 0 alpha)
case $rendered in
  *"1: Static name [.]"* | *"1: Static name [!]"*) ;;
  *)
    printf 'expected unified agent titles to add an attention marker\n' >&2
    printf '%s\n' "$rendered" >&2
    exit 1
    ;;
esac

tmux -L "$socket" select-pane -t alpha:1.1 -T "[○] Claude | project | main"
rendered=$(TMUX="$socket_path,0,0" ./scripts/window-list 0 alpha)
case $rendered in
  *"1: Static name [○]"*) ;;
  *)
    printf 'expected unified ready titles to add a static idle marker\n' >&2
    printf '%s\n' "$rendered" >&2
    exit 1
    ;;
esac

tmux -L "$socket" select-pane -t alpha:1.1 -T "⠸ Claude working"
rendered=$(TMUX="$socket_path,0,0" ./scripts/window-list 0 alpha)
case $rendered in
  *"1: Static name [\]"* | *"1: Static name [|]"* | *"1: Static name [/]"* | *"1: Static name [-]"*) ;;
  *)
    printf 'expected working titles to add a spinner frame\n' >&2
    printf '%s\n' "$rendered" >&2
    exit 1
    ;;
esac

tmux -L "$socket" select-pane -t alpha:1.1 -T "Neutral title"
tmux -L "$socket" set-option -p -t alpha:1.1 @p10k_tmux_agent_pid "$$"
tmux -L "$socket" set-option -p -t alpha:1.1 @p10k_tmux_agent_state attention
rendered=$(TMUX="$socket_path,0,0" ./scripts/window-list 0 alpha)
case $rendered in
  *"1: Static name [.]"* | *"1: Static name [!]"*) ;;
  *)
    printf 'expected pane-local attention state to add an attention marker\n' >&2
    printf '%s\n' "$rendered" >&2
    exit 1
    ;;
esac

tmux -L "$socket" select-pane -t alpha:1.1 -T "Neutral title"
tmux -L "$socket" set-option -p -t alpha:1.1 @p10k_tmux_agent_pid "99999999"
rendered=$(TMUX="$socket_path,0,0" ./scripts/window-list 0 alpha)
case $rendered in
  *"1: Static name ["*)
    printf 'expected state from a terminated agent process to be hidden\n' >&2
    printf '%s\n' "$rendered" >&2
    exit 1
    ;;
esac

tmux -L "$socket" set-option -p -t alpha:1.1 @p10k_tmux_agent_pid "$$"

tmux -L "$socket" set-option -p -t alpha:1.1 @p10k_tmux_agent_state working
rendered=$(TMUX="$socket_path,0,0" ./scripts/window-list 0 alpha)
case $rendered in
  *"1: Static name [\]"* | *"1: Static name [|]"* | *"1: Static name [/]"* | *"1: Static name [-]"*) ;;
  *)
    printf 'expected pane-local working state to add a spinner frame\n' >&2
    printf '%s\n' "$rendered" >&2
    exit 1
    ;;
esac

tmux -L "$socket" set-option -p -t alpha:1.1 @p10k_tmux_agent_state idle
rendered=$(TMUX="$socket_path,0,0" ./scripts/window-list 0 alpha)
case $rendered in
  *"1: Static name [○]"*) ;;
  *)
    printf 'expected pane-local idle state to add a static idle marker\n' >&2
    printf '%s\n' "$rendered" >&2
    exit 1
    ;;
esac

tmux -L "$socket" set-option -p -t alpha:1.1 @p10k_tmux_agent_name codex
rendered=$(TMUX="$socket_path,0,0" ./scripts/window-list 0 alpha)
case $rendered in
  *"1: codex [○]"*) ;;
  *)
    printf 'expected a live agent display name to replace the launcher name\n' >&2
    printf '%s\n' "$rendered" >&2
    exit 1
    ;;
esac
tmux -L "$socket" set-option -pu -t alpha:1.1 @p10k_tmux_agent_name

tmux -L "$socket" select-pane -t alpha:1.1 -T "Action Required"
rendered=$(TMUX="$socket_path,0,0" ./scripts/window-list 0 alpha)
case $rendered in
  *"1: Static name [.]"* | *"1: Static name [!]"*) ;;
  *)
    printf 'expected a live attention title to override stored idle state\n' >&2
    printf '%s\n' "$rendered" >&2
    exit 1
    ;;
esac

tmux -L "$socket" set-option -p -t alpha:1.1 @p10k_tmux_agent_state attention
tmux -L "$socket" select-pane -t alpha:1.1 -T "⠸ Claude working"
rendered=$(TMUX="$socket_path,0,0" ./scripts/window-list 0 alpha)
case $rendered in
  *"1: Static name [.]"* | *"1: Static name [!]"*) ;;
  *)
    printf 'expected stored attention to override a working title\n' >&2
    printf '%s\n' "$rendered" >&2
    exit 1
    ;;
esac

tmux -L "$socket" set-option -p -t alpha:1.1 @p10k_tmux_agent_state idle
rendered=$(TMUX="$socket_path,0,0" ./scripts/window-list 0 alpha)
case $rendered in
  *"1: Static name [\]"* | *"1: Static name [|]"* | *"1: Static name [/]"* | *"1: Static name [-]"*) ;;
  *)
    printf 'expected a live working title to override stored idle state\n' >&2
    printf '%s\n' "$rendered" >&2
    exit 1
    ;;
esac

case $rendered in
  *"1: Static name [\]"*) initial_frame='[\]' ;;
  *"1: Static name [|]"*) initial_frame='[|]' ;;
  *"1: Static name [/]"*) initial_frame='[/]' ;;
  *"1: Static name [-]"*) initial_frame='[-]' ;;
esac
sleep 1
rendered=$(TMUX="$socket_path,0,0" ./scripts/window-list 0 alpha)
case $rendered in
  *"1: Static name $initial_frame"*)
    printf 'expected the working marker to advance every second\n' >&2
    printf '%s\n' "$rendered" >&2
    exit 1
    ;;
esac

tmux -L "$socket" set-option -g @p10k_tmux_window_attention_pattern 'priority'
tmux -L "$socket" set-option -g @p10k_tmux_window_idle_pattern 'priority'
tmux -L "$socket" set-option -g @p10k_tmux_window_working_pattern 'priority'
tmux -L "$socket" select-pane -t alpha:1.1 -T "priority"
rendered=$(TMUX="$socket_path,0,0" ./scripts/window-list 0 alpha)
case $rendered in
  *"1: Static name [.]"* | *"1: Static name [!]"*) ;;
  *)
    printf 'expected attention to take priority over working and idle\n' >&2
    printf '%s\n' "$rendered" >&2
    exit 1
    ;;
esac

tmux -L "$socket" set-option -g @p10k_tmux_window_attention_pattern ""
tmux -L "$socket" set-option -g @p10k_tmux_window_idle_pattern ""
tmux -L "$socket" set-option -g @p10k_tmux_window_working_pattern ""
tmux -L "$socket" set-option -pu -t alpha:1.1 @p10k_tmux_agent_state
tmux -L "$socket" set-option -pu -t alpha:1.1 @p10k_tmux_agent_pid
tmux -L "$socket" set-option -g @p10k_tmux_window_text "#{pane_title}"
tmux -L "$socket" select-pane -t alpha:1.1 -T "Dynamic title"
rendered=$(TMUX="$socket_path,0,0" ./scripts/window-list 0 alpha)
case $rendered in
  *"1: Dynamic title"*) ;;
  *)
    printf 'expected configured pane_title label\n' >&2
    printf '%s\n' "$rendered" >&2
    exit 1
    ;;
esac

tmux -L "$socket" split-window -d -t alpha:1
tmux -L "$socket" select-pane -t alpha:1.2 -T "Second pane"
tmux -L "$socket" select-pane -t alpha:1.2
rendered=$(TMUX="$socket_path,0,0" ./scripts/window-list 0 alpha)
case $rendered in
  *"1: Second pane"*) ;;
  *)
    printf 'expected the active pane title for a multi-pane window\n' >&2
    printf '%s\n' "$rendered" >&2
    exit 1
    ;;
esac

tmux -L "$socket" set-option -g @p10k_tmux_window_name_max_length "0"
tmux -L "$socket" select-pane -t alpha:1.2 -T "Wait #1"
rendered=$(TMUX="$socket_path,0,0" ./scripts/window-list 0 alpha)
case $rendered in
  *"1: Wait ##1"*) ;;
  *)
    printf 'expected configured labels to escape tmux format markers\n' >&2
    printf '%s\n' "$rendered" >&2
    exit 1
    ;;
esac

tmux -L "$socket" set-option -g @p10k_tmux_window_name_max_length "8"
tmux -L "$socket" select-pane -t alpha:1.2 -T "123456789"
rendered=$(TMUX="$socket_path,0,0" ./scripts/window-list 0 alpha)
case $rendered in
  *"1: 12345..."*) ;;
  *)
    printf 'expected configured labels to be truncated\n' >&2
    printf '%s\n' "$rendered" >&2
    exit 1
    ;;
esac
