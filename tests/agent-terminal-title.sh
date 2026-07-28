#!/bin/sh

set -eu

temp_dir=$(mktemp -d "${TMPDIR:-/tmp}/p10k-agent-terminal-title.XXXXXX")
repo_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)

cleanup() {
  rm -rf "$temp_dir"
}
trap cleanup EXIT HUP INT TERM

mkdir -p "$temp_dir/plain|project"
plain_title=$(
  cd "$temp_dir/plain|project"
  "$repo_dir/scripts/agent-terminal-title" Claude working
)
if [ "$plain_title" != "[-] Claude | plain-project" ]; then
  printf 'unexpected title outside Git: %s\n' "$plain_title" >&2
  exit 1
fi

git -C "$temp_dir" init -q repository
git -C "$temp_dir/repository" symbolic-ref HEAD refs/heads/feat/title-test
mkdir -p "$temp_dir/repository/nested"
git_title=$(
  cd "$temp_dir/repository/nested"
  "$repo_dir/scripts/agent-terminal-title" Codex attention
)
if [ "$git_title" != "[!] Codex | repository | feat/title-test" ]; then
  printf 'unexpected title inside Git: %s\n' "$git_title" >&2
  exit 1
fi

if "$repo_dir/scripts/agent-terminal-title" Other idle >/dev/null 2>&1; then
  printf 'expected an unsupported agent to fail\n' >&2
  exit 1
fi

if "$repo_dir/scripts/agent-terminal-title" Claude other >/dev/null 2>&1; then
  printf 'expected an unsupported state to fail\n' >&2
  exit 1
fi
