#!/bin/sh
# p10k-tmux: a Powerlevel10k-style tmux statusline.

CURRENT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

# Keep the theme body as tmux syntax so this file works with TPM's executable
# plugin model. Source the body through a quoted heredoc so shell expansion does
# not corrupt tmux formats such as #{...}, #(...), or shell $ variables.
tmux set -gq @p10k_tmux_plugin_dir "$CURRENT_DIR"
tmux source-file - <<'TMUX'

set -ogq @p10k_tmux_colors "bg=#1e1e2e fg=#cdd6f4 mauve=#cba6f7 maroon=#eba0ac peach=#fab387 yellow=#f9e2af teal=#94e2d5 sapphire=#74c7ec blue=#89b4fa lavender=#b4befe overlay_0=#6c7086 surface_1=#45475a surface_0=#313244 mantle=#181825 crust=#11111b"

set -ogq @p10k_tmux_status_bg "mantle"
set -ogq @p10k_tmux_left_bg "surface_0"
set -ogq @p10k_tmux_left_alt_bg "surface_1"
set -ogq @p10k_tmux_left_fg "fg"
set -ogq @p10k_tmux_current_bg "mauve"
set -ogq @p10k_tmux_current_fg "crust"
set -ogq @p10k_tmux_prefix_normal_text "N"
set -ogq @p10k_tmux_prefix_command_text "C"
set -ogq @p10k_tmux_prefix_normal_bg "overlay_0"
set -ogq @p10k_tmux_prefix_normal_fg "crust"
set -ogq @p10k_tmux_prefix_command_bg "teal"
set -ogq @p10k_tmux_prefix_command_fg "crust"

set -ogq @p10k_tmux_message_fg "teal"
set -ogq @p10k_tmux_message_bg "overlay_0"
set -ogq @p10k_tmux_mode_bg "surface_0"
set -ogq @p10k_tmux_clock_color "blue"
set -ogq @p10k_tmux_pane_border_color "overlay_0"
set -ogq @p10k_tmux_pane_active_border_color "lavender"
set -ogq @p10k_tmux_popup_bg "bg"
set -ogq @p10k_tmux_popup_border_color "surface_1"

set -ogq @p10k_tmux_modules_right "application cpu ram battery uptime"
set -ogq @p10k_tmux_window_text "#{window_name}"
set -ogq @p10k_tmux_window_attention_pattern ""
set -ogq @p10k_tmux_window_idle_pattern ""
set -ogq @p10k_tmux_window_working_pattern ""
set -ogq @p10k_tmux_window_name_max_length "24"
set -ogq @p10k_tmux_terminal_title_fallback "#{host_short}: #{b:pane_current_path}"
set -ogq @p10k_tmux_module_left_pad " "
set -ogq @p10k_tmux_module_right_pad " "
set -ogq @p10k_tmux_module_gap " "

set -ogq @p10k_tmux_module_application_icon ""
set -ogq @p10k_tmux_module_application_text "#{pane_current_command}"
set -ogq @p10k_tmux_module_application_bg "maroon"
set -ogq @p10k_tmux_module_application_fg "crust"

set -ogq @p10k_tmux_module_cpu_icon ""
set -ogq @p10k_tmux_module_cpu_text "#{cpu_percentage}"
set -ogq @p10k_tmux_module_cpu_bg "yellow"
set -ogq @p10k_tmux_module_cpu_fg "crust"

set -ogq @p10k_tmux_module_ram_icon ""
set -ogq @p10k_tmux_module_ram_text "#{ram_percentage}"
set -ogq @p10k_tmux_module_ram_bg "peach"
set -ogq @p10k_tmux_module_ram_fg "crust"

set -ogq @p10k_tmux_module_battery_icon "󰁹"
set -ogq @p10k_tmux_module_battery_text "#{battery_percentage}"
set -ogq @p10k_tmux_module_battery_bg "lavender"
set -ogq @p10k_tmux_module_battery_fg "crust"

set -ogq @p10k_tmux_module_uptime_icon "󰔟"
set -ogq @p10k_tmux_module_uptime_text "#(uptime | sed 's/^.* up  *//; s/,  *[0-9][0-9]* users.*//; s/,  *[0-9][0-9]* user.*//; s/,  *load average.*//')"
set -ogq @p10k_tmux_module_uptime_bg "sapphire"
set -ogq @p10k_tmux_module_uptime_fg "crust"

run-shell "#{@p10k_tmux_plugin_dir}/scripts/apply-theme"
TMUX
