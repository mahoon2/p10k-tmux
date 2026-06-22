# p10k-tmux

Powerlevel10k-style tmux statusline with connected slants and a small,
configurable module interface.

## Installation

Install with TPM:

```tmux
set -g @plugin 'mahoon2/p10k-tmux'
```

If you use the built-in CPU, RAM, or battery modules, install their provider
plugins too:

```tmux
set -g @plugin 'tmux-plugins/tmux-cpu'
set -g @plugin 'tmux-plugins/tmux-battery'
```

Configure p10k-tmux before TPM is initialized:

```tmux
set -g @p10k_tmux_modules_right "application cpu ram battery uptime"

set -g @plugin 'mahoon2/p10k-tmux'
set -g @plugin 'tmux-plugins/tmux-cpu'
set -g @plugin 'tmux-plugins/tmux-battery'

run '~/.tmux/plugins/tpm/tpm'
```

## Dependencies

- tmux 3.4 or newer is recommended.
- A Nerd Font is required for Powerline separators and module icons.
- `tmux-cpu` is required for the built-in CPU and RAM modules.
- `tmux-battery` is required for the built-in battery module.

## Colors

The default color palette is Catppuccin Mocha. Override colors with
`@p10k_tmux_colors`:

```tmux
set -g @p10k_tmux_colors "bg=#1e1e2e fg=#cdd6f4 surface_0=#313244 mantle=#181825 crust=#11111b accent=#cba6f7"
set -g @p10k_tmux_current_bg "accent"
set -g @p10k_tmux_module_cpu_bg "#f9e2af"
```

Semantic color options can use a named color from `@p10k_tmux_colors` or a raw
hex color.

## Modules

Set right-side module order with `@p10k_tmux_modules_right`:

```tmux
set -g @p10k_tmux_modules_right "application battery uptime"
```

Built-in modules are `application`, `cpu`, `ram`, `battery`, and `uptime`.
Each module supports these options:

```tmux
set -g @p10k_tmux_module_cpu_icon ""
set -g @p10k_tmux_module_cpu_text "#{cpu_percentage}"
set -g @p10k_tmux_module_cpu_bg "yellow"
set -g @p10k_tmux_module_cpu_fg "crust"
```

Global layout options:

```tmux
set -g @p10k_tmux_window_name_max_length "24"
set -g @p10k_tmux_module_left_pad " "
set -g @p10k_tmux_module_right_pad " "
set -g @p10k_tmux_module_gap " "
```
