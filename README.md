# p10k-tmux

Powerlevel10k-style tmux statusline with connected slants and a small,
configurable module interface. This project is inspired by my long-time appreciation for
[Powerlevel10k](https://github.com/romkatv/powerlevel10k) and
[catppuccin/tmux](https://github.com/catppuccin/tmux).

## Installation

Install with TPM:

```tmux
set -g @plugin 'mahoon2/p10k-tmux'
```

If you use the default CPU, RAM, or battery modules, install their provider
plugins too. Keep provider plugins after `p10k-tmux` so they can expand the
status formats created by the theme.

```tmux
set -g @plugin 'mahoon2/p10k-tmux'
set -g @plugin 'tmux-plugins/tmux-cpu'
set -g @plugin 'tmux-plugins/tmux-battery'

run '~/.tmux/plugins/tpm/tpm'
```

## Dependencies

- tmux 3.4 or newer is recommended.
- A Nerd Font is required for Powerline separators and module icons.
- `tmux-cpu` is required for the default CPU and RAM modules.
- `tmux-battery` is required for the default battery module.

## Configuration

The default configuration is usable as-is. If you want to change colors, module
order, module content, or layout spacing, see [configuration.md](configuration.md).

## License

[MIT](LICENSE)
