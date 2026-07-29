# Configuration

p10k-tmux works without any theme-specific configuration. Configure it only
when the defaults do not match your tmux setup or visual preference.

Set p10k-tmux options before TPM initializes plugins. Provider plugins should be
declared after `mahoon2/p10k-tmux` so they can expand status formats created by
the theme.

```tmux
set -g @p10k_tmux_modules_right "application cpu ram battery uptime"

set -g @plugin 'mahoon2/p10k-tmux'
set -g @plugin 'tmux-plugins/tmux-cpu'
set -g @plugin 'tmux-plugins/tmux-battery'

run '~/.tmux/plugins/tpm/tpm'
```

## Required Setup

The theme itself has no required p10k-tmux options. These runtime pieces are
required only when you use the corresponding defaults.

| Requirement | When it is needed |
| --- | --- |
| Nerd Font | Required for the default separators and icons. |
| `tmux-plugins/tmux-cpu` | Required for default `cpu` and `ram` module text. |
| `tmux-plugins/tmux-battery` | Required for default `battery` module text. |

If you remove `cpu`, `ram`, or `battery` from `@p10k_tmux_modules_right`, you do
not need the matching provider plugin.

## Colors

The default palette is Catppuccin Mocha. Define `@p10k_tmux_colors` as
space-separated `name=#hex` assignments. Semantic color options can use either a
name from that palette or a raw tmux color value.

```tmux
set -g @p10k_tmux_colors "bg=#1e1e2e fg=#cdd6f4 mantle=#181825 crust=#11111b accent=#cba6f7"
set -g @p10k_tmux_current_bg "accent"
set -g @p10k_tmux_module_cpu_bg "#f9e2af"
```

Default palette names:

| Name | Default |
| --- | --- |
| `bg` | `#1e1e2e` |
| `fg` | `#cdd6f4` |
| `mauve` | `#cba6f7` |
| `maroon` | `#eba0ac` |
| `peach` | `#fab387` |
| `yellow` | `#f9e2af` |
| `teal` | `#94e2d5` |
| `sapphire` | `#74c7ec` |
| `blue` | `#89b4fa` |
| `lavender` | `#b4befe` |
| `overlay_0` | `#6c7086` |
| `surface_1` | `#45475a` |
| `surface_0` | `#313244` |
| `mantle` | `#181825` |
| `crust` | `#11111b` |

Semantic color options:

| Option | Default | Purpose |
| --- | --- | --- |
| `@p10k_tmux_status_bg` | `mantle` | Statusline background. |
| `@p10k_tmux_left_bg` | `surface_0` | Left inactive window background. |
| `@p10k_tmux_left_alt_bg` | `surface_1` | Alternating left inactive window background. |
| `@p10k_tmux_left_fg` | `fg` | Left inactive window foreground. |
| `@p10k_tmux_current_bg` | `mauve` | Active window background. |
| `@p10k_tmux_current_fg` | `crust` | Active window foreground. |
| `@p10k_tmux_prefix_normal_bg` | `overlay_0` | Prefix indicator background before the prefix key is pressed. |
| `@p10k_tmux_prefix_normal_fg` | `crust` | Prefix indicator foreground before the prefix key is pressed. |
| `@p10k_tmux_prefix_command_bg` | `teal` | Prefix indicator background after the prefix key is pressed. |
| `@p10k_tmux_prefix_command_fg` | `crust` | Prefix indicator foreground after the prefix key is pressed. |
| `@p10k_tmux_message_fg` | `teal` | tmux message foreground. |
| `@p10k_tmux_message_bg` | `overlay_0` | tmux message background. |
| `@p10k_tmux_mode_bg` | `surface_0` | tmux copy-mode selection background. |
| `@p10k_tmux_clock_color` | `blue` | tmux clock color. |
| `@p10k_tmux_pane_border_color` | `overlay_0` | Inactive pane border color. |
| `@p10k_tmux_pane_active_border_color` | `lavender` | Active pane border color. |
| `@p10k_tmux_popup_bg` | `bg` | Popup background on supported tmux versions. |
| `@p10k_tmux_popup_border_color` | `surface_1` | Popup border on supported tmux versions. |

## Window List

The left side is rendered by p10k-tmux. It starts with a prefix indicator, then
shows tmux windows as connected segments with this content format:

```text
<prefix_state>
<window_index>: <window_text> <window_flags>
```

Configurable option:

| Option | Default | Purpose |
| --- | --- | --- |
| `@p10k_tmux_prefix_normal_text` | `N` | Prefix indicator text before the prefix key is pressed. |
| `@p10k_tmux_prefix_command_text` | `C` | Prefix indicator text after the prefix key is pressed. |
| `@p10k_tmux_window_text` | `#{window_name}` | tmux format used for each window label. |
| `@p10k_tmux_window_attention_pattern` | empty | Active-pane title regex for a required user decision. |
| `@p10k_tmux_window_idle_pattern` | empty | Active-pane title regex for an idle, prompt-ready agent. |
| `@p10k_tmux_window_working_pattern` | empty | Active-pane title regex for a working agent. |
| `@p10k_tmux_window_name_max_length` | `24` | Maximum displayed window label length. Set `0` to disable truncation. |

State patterns preserve the stable tmux window name while adding a badge.
Attention alternates between `[.]` and `[!]`, idle displays `[○]`, and working
cycles through `[\]`, `[|]`, `[/]`, and `[-]` on the one-second status refresh.
The bundled Claude Code and Codex helpers also persist the current state in the
pane-local `@p10k_tmux_agent_state` option. They bind it to the agent process
using `@p10k_tmux_agent_pid` and store the portable lowercase agent label in
`@p10k_tmux_agent_name`. While that process is alive, the window list displays
`claude` or `codex` instead of platform-specific launcher names such as `node`
or `2.1.220`. This state survives application title changes, cannot leak into
another pane or session, and disappears from the renderer as soon as the agent
process exits after commands such as `/quit`. The original tmux window label
then returns, and a stale matching pane title is suppressed at the same time.

A live attention title has the highest priority, followed by stored attention,
a live working title, stored working, stored idle, and a live idle title. This
keeps an explicit decision visible if an application replaces its title with a
working spinner, while still letting current Codex activity replace a
previously stored idle state immediately.

```tmux
set -g @p10k_tmux_window_attention_pattern 'Action [Rr]equired|^[[]![]] (Claude|Codex)'
set -g @p10k_tmux_window_idle_pattern '^[[]○[]] (Claude|Codex)'
set -g @p10k_tmux_window_working_pattern '^[⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏]'
```

The renderer expands this format inside a session-targeted `list-windows`
query. Keeping that expansion session-scoped prevents one attached client's
window labels from appearing in another client's status line.

To use the active pane title as the window label instead of the stable window
name, opt in explicitly:

```tmux
set -g @p10k_tmux_window_text "#{pane_title}"
```

### Claude Code State Titles

Claude Code hooks can emit supported terminal title sequences through Claude's
own terminal output path. Configure these user-level hooks in
`~/.claude/settings.json` to make prompt submission, ordinary completion, and
explicit decisions unambiguous:

```json
{
  "env": {
    "CLAUDE_CODE_DISABLE_TERMINAL_TITLE": "1"
  },
  "hooks": {
    "SessionStart": [
      {
        "matcher": "startup|resume|clear",
        "hooks": [
          {
            "type": "command",
            "command": "/absolute/path/to/p10k-tmux/scripts/claude-pane-state idle"
          }
        ]
      }
    ],
    "UserPromptSubmit": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "/absolute/path/to/p10k-tmux/scripts/claude-pane-state working"
          }
        ]
      }
    ],
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "/absolute/path/to/p10k-tmux/scripts/claude-pane-state idle"
          }
        ]
      }
    ],
    "Notification": [
      {
        "matcher": "permission_prompt|elicitation_dialog",
        "hooks": [
          {
            "type": "command",
            "command": "/absolute/path/to/p10k-tmux/scripts/claude-pane-state attention"
          }
        ]
      }
    ]
  }
}
```

The `SessionStart` matcher initializes new, resumed, and cleared sessions as
idle before the first prompt. It deliberately excludes `compact`, because
compaction can happen while Claude is still working.

The helper stores the state on `TMUX_PANE` and returns an OSC 2 sequence using
Claude Code's `terminalSequence` JSON field. Titles use a shared
`[state] Agent | project | branch` layout. The project is the Git repository
name, falling back to the current directory, and the branch is omitted outside
a Git worktree. `CLAUDE_CODE_DISABLE_TERMINAL_TITLE` prevents Claude Code's
automatic context title from replacing the hook-provided state title. Both
updates are scoped to the pane where that Claude process is running. The
pane-local state remains valid even if another application replaces the
terminal title.

### Codex Turn Completion

Codex sets action-required and working terminal titles, but a normally
completed turn can return to a prompt-ready title without an idle marker. The
included notifier bridge records that completion as pane-local idle state and
sets the unified `[○] Codex | project | branch` pane title.

Configure the bridge in the user-level `~/.codex/config.toml`. Codex appends its
notification JSON as the final argument:

```toml
notify = [
  "/absolute/path/to/p10k-tmux/scripts/codex-turn-complete",
]

[tui]
terminal_title = ["spinner", "app-name", "project", "git-branch"]
```

If another completion notifier is already configured, preserve it with
`--chain`. All remaining configured arguments, including Codex's appended JSON,
are passed to the downstream command unchanged:

```toml
notify = [
  "/absolute/path/to/p10k-tmux/scripts/codex-turn-complete",
  "--chain",
  "/absolute/path/to/existing-notifier",
  "turn-ended",
]
```

Inside tmux, the bridge uses `TMUX_PANE` to update only the Codex pane after a
turn completes. Its idle title uses the same `[state] Agent | project | branch`
layout as Claude Code. It performs the state and title updates synchronously
before running the downstream notifier. Outside tmux, it skips those updates
while still running the downstream notifier. Codex's next live attention or
working title takes priority over the stored idle state.

To forward the active pane title only while Claude Code or Codex controls the
pane, configure tmux's native title handling:

```tmux
set -g @p10k_tmux_terminal_title_fallback "#{host_short}: #{b:pane_current_path}"
set -g set-titles on
set -g set-titles-string "#(#{@p10k_tmux_plugin_dir}/scripts/pane-terminal-title #{pane_id})"
```

The helper receives the exact active pane ID and verifies that the pane-local
agent PID is both alive and descended from that pane's shell. It therefore works
with npm launchers such as `node`, versioned executables, and ordinary
`claude`/`codex` command names on macOS and Linux. When the agent exits, it
exposes the configurable host-and-directory fallback instead of the stale pane
title. Explicit pane targeting prevents the command result from leaking across
clients attached to different sessions.

To initialize the same idle state as soon as Codex starts, add a user-level
`~/.codex/hooks.json` entry:

```json
{
  "hooks": {
    "SessionStart": [
      {
        "matcher": "startup|resume|clear",
        "hooks": [
          {
            "type": "command",
            "command": "/absolute/path/to/p10k-tmux/scripts/codex-turn-complete"
          }
        ]
      }
    ]
  }
}
```

This matcher also excludes `compact` so an in-progress turn is not reset to
idle. After changing user-level Codex hooks, restart Codex and use `/hooks` to
review and trust the new hook.

Example: use Catppuccin Mocha palette names to adjust the command indicator.

```tmux
set -g @p10k_tmux_prefix_command_text "CMD"
set -g @p10k_tmux_prefix_command_bg "teal"
set -g @p10k_tmux_prefix_command_fg "crust"
```

The window renderer, separator glyph, active-window bold style, and alternating
inactive backgrounds are implementation details in the current release.

## Right Modules

The right side is controlled by `@p10k_tmux_modules_right`.

```tmux
set -g @p10k_tmux_modules_right "application cpu ram battery uptime"
```

Built-in modules are `application`, `cpu`, `ram`, `battery`, and `uptime`.
Change the list to reorder modules or remove modules.

```tmux
set -g @p10k_tmux_modules_right "application battery uptime"
```

Each module uses this option pattern:

```tmux
set -g @p10k_tmux_module_<name>_icon "..."
set -g @p10k_tmux_module_<name>_text "..."
set -g @p10k_tmux_module_<name>_bg "..."
set -g @p10k_tmux_module_<name>_fg "..."
```

Built-in defaults:

| Module | Icon | Text | Background | Foreground | Provider |
| --- | --- | --- | --- | --- | --- |
| `application` | `` | `#{pane_current_command}` | `maroon` | `crust` | tmux |
| `cpu` | `` | `#{cpu_percentage}` | `yellow` | `crust` | `tmux-cpu` |
| `ram` | `` | `#{ram_percentage}` | `peach` | `crust` | `tmux-cpu` |
| `battery` | `󰁹` | `#{battery_percentage}` | `lavender` | `crust` | `tmux-battery` |
| `uptime` | `󰔟` | `#(uptime | sed ...)` | `sapphire` | `crust` | shell |

Example: override the CPU module.

```tmux
set -g @p10k_tmux_module_cpu_icon "CPU"
set -g @p10k_tmux_module_cpu_text "#{cpu_percentage}"
set -g @p10k_tmux_module_cpu_bg "yellow"
set -g @p10k_tmux_module_cpu_fg "crust"
```

### Custom Modules

Custom right-side modules are supported. Add the module name to
`@p10k_tmux_modules_right`, then define at least an icon or text option.

```tmux
set -g @p10k_tmux_modules_right "application git cpu ram battery uptime"
set -g @p10k_tmux_module_git_icon ""
set -g @p10k_tmux_module_git_text "#(git -C #{pane_current_path} branch --show-current 2>/dev/null)"
set -g @p10k_tmux_module_git_bg "teal"
set -g @p10k_tmux_module_git_fg "crust"
```

## Layout

Global module spacing options:

| Option | Default | Purpose |
| --- | --- | --- |
| `@p10k_tmux_module_left_pad` | ` ` | Text inserted before every module icon. |
| `@p10k_tmux_module_gap` | ` ` | Text inserted between icon and content. |
| `@p10k_tmux_module_right_pad` | ` ` | Text inserted after every module content. |

These options are global. Per-module padding is not part of the public
interface.

## Internal Behavior

These choices are intentionally owned by the theme in the current release. Treat
them as implementation details rather than supported configuration.

- `status-left`, `status-right`, `window-status-format`, and
  `window-status-current-format` are rebuilt by p10k-tmux.
- `window-status-separator` is set to an empty string.
- `status-left-length` is set to `140`.
- `status-right-length` is set to `120`.
- `status-interval` is set to `1`.
- Window refresh hooks are installed for window selection, linking, unlinking,
  and renaming.
- `@p10k_tmux_resolved_*` options are internal outputs used by
  `scripts/window-list`.

If you need to override one of these, open an issue or patch the theme. They are
not currently stable public options.
