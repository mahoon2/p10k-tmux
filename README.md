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

### Agent state indicators

To show Claude Code and Codex attention, working, and idle states beside stable
tmux window names, run the installer from the TPM checkout:

```sh
~/.tmux/plugins/p10k-tmux/scripts/install-agent-state
```

The installer updates `~/.tmux.conf`, merges the required hooks into
`~/.claude/settings.json` and `~/.codex/hooks.json`, and configures
`~/.codex/config.toml`. It gives both agents a
`[state] Agent | project | branch` terminal title and enables tmux to forward
it while the recorded agent process remains attached to that pane. This works
with npm wrappers and versioned executables as well as direct `claude` and
`codex` commands. The window list uses the stable `codex` or `claude` label
while the corresponding agent is alive, instead of exposing launcher names
such as `node` or `2.1.220`. Once the agent exits, the original tmux window
label returns and the outer terminal title changes to a neutral
host-and-directory label. It disables Claude Code's automatic context titles
so they cannot overwrite the hook-provided state title. Existing hooks and
Claude Code environment variables are preserved. If Codex already has a
completion notifier, the installer keeps it through the notifier bridge's
`--chain` option. Running the installer again is safe. The shell installer
works on macOS and Linux, including Ubuntu, using Perl's core `JSON::PP` module
for JSON merging.

Reload tmux after installation, then restart Claude Code and Codex inside tmux.
Codex asks you to review newly added user hooks; open `/hooks` and trust the
installed `SessionStart` hook.

```sh
tmux source-file ~/.tmux.conf
```

See [configuration.md](configuration.md#window-list) for the generated options,
state precedence, and manual configuration examples.

## License

[MIT](LICENSE)
