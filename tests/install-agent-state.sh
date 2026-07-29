#!/bin/sh

set -eu

temp_dir=$(mktemp -d "${TMPDIR:-/tmp}/p10k-install-agent-state.XXXXXX")

cleanup() {
  rm -rf "$temp_dir"
}
trap cleanup EXIT HUP INT TERM

mkdir -p "$temp_dir/.claude" "$temp_dir/.codex"

printf '%s\n' \
  "set -g @plugin 'tmux-plugins/tpm'" \
  "set -g @plugin 'mahoon2/p10k-tmux'" \
  "set -g @p10k_tmux_window_idle_pattern 'old'" \
  "set -g @p10k_tmux_agent_command_pattern 'old'" \
  "run '~/.tmux/plugins/tpm/tpm'" >"$temp_dir/.tmux.conf"

printf '%s\n' \
  '{' \
  '  "env": {' \
  '    "CLAUDE_CODE_DISABLE_TERMINAL_TITLE": "0",' \
  '    "PRESERVED_VARIABLE": "yes"' \
  '  },' \
  '  "hooks": {' \
  '    "Stop": [{"hooks": [{"type": "command", "command": "/existing/stop"}]}]' \
  '  },' \
  '  "custom": true' \
  '}' >"$temp_dir/.claude/settings.json"

printf '%s\n' \
  'model = "gpt-test"' \
  'notify = ["/existing/notifier", "turn-ended"]' \
  '' \
  '[tui]' \
  'terminal_title = ["spinner", "project"]' >"$temp_dir/.codex/config.toml"

printf '%s\n' \
  '{' \
  '  "description": "existing hooks",' \
  '  "hooks": {' \
  '    "SessionStart": [{"matcher": "compact", "hooks": [{"type": "command", "command": "/existing/compact"}]}],' \
  '    "Stop": [{"hooks": [{"type": "command", "command": "/existing/codex-stop"}]}]' \
  '  }' \
  '}' >"$temp_dir/.codex/hooks.json"

./scripts/install-agent-state --home "$temp_dir" >/dev/null

perl -MJSON::PP -0777 - "$temp_dir/.claude/settings.json" <<'PERL'
use strict;
use warnings;

my $path = shift;
open my $input, "<:raw", $path or die "$path: $!\n";
my $settings = decode_json(<$input>);

die "custom setting was not preserved\n" unless $settings->{custom};
die "existing Claude environment variable was not preserved\n"
  unless $settings->{env}{PRESERVED_VARIABLE} eq "yes";
die "automatic Claude terminal titles were not disabled\n"
  unless $settings->{env}{CLAUDE_CODE_DISABLE_TERMINAL_TITLE} eq "1";
die "existing Stop hook was not preserved\n"
  unless @{$settings->{hooks}{Stop}} == 2;

my %expected = (
  SessionStart => "idle",
  UserPromptSubmit => "working",
  Stop => "idle",
  Notification => "attention",
);

for my $event (keys %expected) {
  my $state = $expected{$event};
  my $found = 0;
  for my $group (@{$settings->{hooks}{$event}}) {
    for my $hook (@{$group->{hooks}}) {
      $found = 1
        if $hook->{command} =~ m{/scripts/claude-pane-state\s+\Q$state\E$};
    }
  }
  die "missing Claude $state hook\n" unless $found;
}

my ($session_group) = grep {
  ($_->{matcher} // "") eq "startup|resume|clear"
} @{$settings->{hooks}{SessionStart}};
die "Claude SessionStart must exclude compact\n" unless $session_group;
PERL

perl -MJSON::PP -0777 - "$temp_dir/.codex/hooks.json" <<'PERL'
use strict;
use warnings;

my $path = shift;
open my $input, "<:raw", $path or die "$path: $!\n";
my $settings = decode_json(<$input>);

die "Codex hooks description was not preserved\n"
  unless $settings->{description} eq "existing hooks";
die "existing Codex Stop hook was not preserved\n"
  unless @{$settings->{hooks}{Stop}} == 1;
die "existing Codex compact hook was not preserved\n"
  unless @{$settings->{hooks}{SessionStart}} == 2;

my ($session_group) = grep {
  ($_->{matcher} // "") eq "startup|resume|clear"
} @{$settings->{hooks}{SessionStart}};
die "missing Codex SessionStart hook\n" unless $session_group;
die "Codex SessionStart must exclude compact\n"
  if $session_group->{matcher} =~ /compact/;

my $found = 0;
for my $hook (@{$session_group->{hooks}}) {
  $found = 1
    if $hook->{command} =~ m{/scripts/codex-turn-complete$};
}
die "missing Codex startup idle helper\n" unless $found;
PERL

grep -F '/scripts/codex-turn-complete",' "$temp_dir/.codex/config.toml" >/dev/null
grep -F '"--chain",' "$temp_dir/.codex/config.toml" >/dev/null
grep -F '"/existing/notifier", "turn-ended"' "$temp_dir/.codex/config.toml" >/dev/null
grep -F 'model = "gpt-test"' "$temp_dir/.codex/config.toml" >/dev/null
grep -F 'terminal_title = ["spinner", "app-name", "project", "git-branch"]' "$temp_dir/.codex/config.toml" >/dev/null

block_line=$(grep -n '^# BEGIN p10k-tmux agent state$' "$temp_dir/.tmux.conf" | cut -d: -f1)
tpm_line=$(grep -n "tmux/plugins/tpm/tpm" "$temp_dir/.tmux.conf" | cut -d: -f1)
if [ "$block_line" -ge "$tpm_line" ]; then
  printf 'expected the agent-state block before TPM initialization\n' >&2
  exit 1
fi

if [ "$(grep -c '@p10k_tmux_window_idle_pattern' "$temp_dir/.tmux.conf")" -ne 1 ]; then
  printf 'expected the installer to replace existing tmux state options\n' >&2
  exit 1
fi

grep -F 'set -g set-titles on' "$temp_dir/.tmux.conf" >/dev/null
grep -F 'set -g @p10k_tmux_terminal_title_fallback "#{host_short}: #{b:pane_current_path}"' \
  "$temp_dir/.tmux.conf" >/dev/null
grep -F 'set -g set-titles-string "#(#{@p10k_tmux_plugin_dir}/scripts/pane-terminal-title #{pane_id})"' \
  "$temp_dir/.tmux.conf" >/dev/null
if grep -F '@p10k_tmux_agent_command_pattern' "$temp_dir/.tmux.conf" >/dev/null; then
  printf 'expected the installer to remove the obsolete command-name guard\n' >&2
  exit 1
fi
grep -F "set -g @p10k_tmux_window_attention_pattern 'Action [Rr]equired|^[[]![]] (Claude|Codex)'" \
  "$temp_dir/.tmux.conf" >/dev/null
grep -F "set -g @p10k_tmux_window_idle_pattern '^[[]○[]] (Claude|Codex)'" \
  "$temp_dir/.tmux.conf" >/dev/null

cp "$temp_dir/.tmux.conf" "$temp_dir/tmux.before"
cp "$temp_dir/.claude/settings.json" "$temp_dir/claude.before"
cp "$temp_dir/.codex/config.toml" "$temp_dir/codex.before"
cp "$temp_dir/.codex/hooks.json" "$temp_dir/codex-hooks.before"
./scripts/install-agent-state --home "$temp_dir" >/dev/null
cmp "$temp_dir/tmux.before" "$temp_dir/.tmux.conf"
cmp "$temp_dir/claude.before" "$temp_dir/.claude/settings.json"
cmp "$temp_dir/codex.before" "$temp_dir/.codex/config.toml"
cmp "$temp_dir/codex-hooks.before" "$temp_dir/.codex/hooks.json"

invalid_home="$temp_dir/invalid"
mkdir -p "$invalid_home/.claude" "$invalid_home/.codex"
printf '%s\n' '{}' >"$invalid_home/.claude/settings.json"
printf '%s\n' 'model = "gpt-test"' >"$invalid_home/.codex/config.toml"
printf '%s\n' "set -g @plugin 'tmux-plugins/tpm'" >"$invalid_home/.tmux.conf"

if ./scripts/install-agent-state --home "$invalid_home" >/dev/null 2>&1; then
  printf 'expected installation without the p10k-tmux plugin to fail\n' >&2
  exit 1
fi

if [ "$(cat "$invalid_home/.claude/settings.json")" != "{}" ]; then
  printf 'expected failed validation not to modify Claude settings\n' >&2
  exit 1
fi

no_tui_home="$temp_dir/no-tui"
mkdir -p "$no_tui_home/.claude" "$no_tui_home/.codex"
printf '%s\n' \
  "set -g @plugin 'mahoon2/p10k-tmux'" \
  "run '~/.tmux/plugins/tpm/tpm'" >"$no_tui_home/.tmux.conf"
printf '%s\n' '{}' >"$no_tui_home/.claude/settings.json"
printf '%s\n' 'model = "gpt-test"' >"$no_tui_home/.codex/config.toml"

./scripts/install-agent-state --home "$no_tui_home" >/dev/null
grep -F '[tui]' "$no_tui_home/.codex/config.toml" >/dev/null
grep -F 'terminal_title = ["spinner", "app-name", "project", "git-branch"]' \
  "$no_tui_home/.codex/config.toml" >/dev/null

multiline_home="$temp_dir/multiline"
mkdir -p "$multiline_home/.claude" "$multiline_home/.codex"
printf '%s\n' \
  "set -g @plugin 'mahoon2/p10k-tmux'" \
  "run '~/.tmux/plugins/tpm/tpm'" >"$multiline_home/.tmux.conf"
printf '%s\n' '{}' >"$multiline_home/.claude/settings.json"
printf '%s\n' \
  '[tui]' \
  'terminal_title = [' \
  '  "spinner",' \
  '  "project",' \
  ']' >"$multiline_home/.codex/config.toml"
cp "$multiline_home/.codex/config.toml" "$multiline_home/codex.before"

if ./scripts/install-agent-state --home "$multiline_home" >/dev/null 2>&1; then
  printf 'expected a multiline terminal title to require manual cleanup\n' >&2
  exit 1
fi
cmp "$multiline_home/codex.before" "$multiline_home/.codex/config.toml"

invalid_hooks_home="$temp_dir/invalid-hooks"
mkdir -p "$invalid_hooks_home/.claude" "$invalid_hooks_home/.codex"
printf '%s\n' '{}' >"$invalid_hooks_home/.claude/settings.json"
printf '%s\n' 'model = "gpt-test"' >"$invalid_hooks_home/.codex/config.toml"
printf '%s\n' '{invalid' >"$invalid_hooks_home/.codex/hooks.json"
printf '%s\n' \
  "set -g @plugin 'mahoon2/p10k-tmux'" \
  "run '~/.tmux/plugins/tpm/tpm'" >"$invalid_hooks_home/.tmux.conf"

if ./scripts/install-agent-state --home "$invalid_hooks_home" >/dev/null 2>&1; then
  printf 'expected invalid Codex hooks to fail installation\n' >&2
  exit 1
fi

if [ "$(cat "$invalid_hooks_home/.claude/settings.json")" != "{}" ]; then
  printf 'expected invalid Codex hooks not to modify Claude settings\n' >&2
  exit 1
fi
