#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"

export PATH="$HOME/.local/bin:$PATH"
failed=0
for tool in nvim tree-sitter tmux git rg fd fzf cmake ninja pkg-config python3 uv pyright-langserver ruff zig zls stylua shellcheck shfmt; do
  if command -v "$tool" >/dev/null 2>&1; then
    printf 'PASS %s\n' "$tool"
  else
    printf 'FAIL missing command: %s\n' "$tool" >&2
    failed=1
  fi
done
for spec in llvm:clangd llvm:clang-format lldb:lldb-dap; do
  formula="${spec%%:*}"
  tool="${spec#*:}"
  if command -v "$tool" >/dev/null 2>&1 || { command -v brew >/dev/null 2>&1 && [[ -x "$(brew --prefix "$formula")/bin/$tool" ]]; }; then
    printf 'PASS %s\n' "$tool"
  else
    printf 'FAIL missing %s\n' "$tool" >&2
    failed=1
  fi
done
debugpy="${XDG_DATA_HOME:-$HOME/.local/share}/dotfiles/debugpy/bin/python"
if [[ -x "$debugpy" ]] && "$debugpy" -m debugpy --version; then
  echo 'PASS debugpy'
else
  echo 'FAIL debugpy; rerun ./install.sh' >&2
  failed=1
fi
if command -v zig >/dev/null 2>&1 && command -v zls >/dev/null 2>&1; then
  zig_version="$(zig version)"
  zls_version="$(zls --version)"
  if [[ "${zig_version%.*}" != "${zls_version%.*}" ]]; then
    printf 'FAIL Zig %s and ZLS %s must have matching major/minor versions.\n' "$zig_version" "$zls_version" >&2
    failed=1
  else
    printf 'PASS Zig %s / ZLS %s\n' "$zig_version" "$zls_version"
  fi
fi
[[ "$failed" == 0 ]] || exit 1

bash -n "$ROOT/install.sh" "$ROOT/scripts/check.sh"
zsh -n "$ROOT/zsh/zshrc"
shellcheck "$ROOT/install.sh" "$ROOT/scripts/check.sh"
stylua --check "$ROOT/nvim" "$ROOT/scripts/smoke-nvim.lua" "$ROOT/scripts/capture-errors.lua"

# Use a separate server/socket: this never reloads a running personal tmux session.
socket="dotfiles-check-$$"
cleanup() { tmux -L "$socket" kill-server >/dev/null 2>&1 || true; }
trap cleanup EXIT
tmux -L "$socket" -f /dev/null new-session -d -s check
output="$(tmux -L "$socket" source-file "$ROOT/tmux/tmux.conf" 2>&1)"
if [[ -n "$output" ]]; then
  printf 'FAIL tmux config: %s\n' "$output" >&2
  exit 1
fi
echo 'PASS tmux config'

export DOTFILES_ROOT="$ROOT"
nvim --headless \
  --cmd 'lua dofile(vim.env.DOTFILES_ROOT .. "/scripts/capture-errors.lua")' \
  '+lua dofile(vim.env.DOTFILES_ROOT .. "/scripts/smoke-nvim.lua")' +qa
echo 'PASS Neovim config and plugin wiring'
echo 'Interactive check: open each language and run :checkhealth vim.lsp telescope dap.'
