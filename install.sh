#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
BACKUP_DIR="$STATE_HOME/dotfiles/backups/$(date +%Y%m%d-%H%M%S)-$$"
LINK_ONLY=0
SKIP_PLUGINS=0
PORTABLE=0

usage() {
  cat <<'EOF'
Usage: ./install.sh [--link-only] [--skip-plugins] [--portable]

Installs Homebrew packages, an isolated debugpy environment, and Neovim plugins.
Links Neovim, tmux, and zsh configs, backing up existing files first.
  --link-only     Only link configs (no downloads or package installs).
  --skip-plugins  Install packages and link configs; defer plugins to first nvim start.
  --portable      Use upstream prebuilt tools (automatic on macOS 14 and older).
EOF
}

for arg in "$@"; do
  case "$arg" in
  --link-only) LINK_ONLY=1 ;;
  --skip-plugins) SKIP_PLUGINS=1 ;;
  --portable) PORTABLE=1 ;;
  -h | --help)
    usage; exit 0
    ;;
  *)
    printf 'Unknown option: %s\n' "$arg" >&2
    usage >&2; exit 1
    ;;
  esac
done

if [[ "$(uname -s)" != Darwin ]]; then
  echo 'This installer targets macOS.' >&2
  exit 1
fi

link_config() {
  local source="$1" target="$2" name="$3"
  if [[ -L "$target" && "$(readlink "$target")" == "$source" ]]; then
    printf 'Already linked: %s\n' "$target"
    return
  fi
  mkdir -p "$(dirname "$target")"
  if [[ -e "$target" || -L "$target" ]]; then
    mkdir -p "$BACKUP_DIR"
    mv "$target" "$BACKUP_DIR/$name"
    printf 'Backed up %s to %s/%s\n' "$target" "$BACKUP_DIR" "$name"
  fi
  ln -s "$source" "$target"
  printf 'Linked: %s\n' "$target"
}

if [[ "$LINK_ONLY" == 0 ]]; then
  if ! xcode-select -p >/dev/null 2>&1; then
    echo 'Run xcode-select --install, finish the macOS dialog, then rerun this script.' >&2
    exit 1
  fi

  # Find Homebrew even when this is a fresh shell without brew on PATH.
  if [[ -x /opt/homebrew/bin/brew ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  elif [[ -x /usr/local/bin/brew ]]; then
    eval "$(/usr/local/bin/brew shellenv)"
  fi
  macos_major="$(sw_vers -productVersion | cut -d. -f1)"
  if [[ "$macos_major" -lt 15 ]]; then
    PORTABLE=1
  fi
  if [[ "$PORTABLE" == 1 ]]; then
    echo 'Using upstream prebuilt macOS tools (no Homebrew source builds).'
    python3 "$ROOT/scripts/install-portable.py"
  else
    if ! command -v brew >/dev/null 2>&1; then
      installer="$(mktemp -t dotfiles-homebrew)"
      trap 'rm -f "$installer"' EXIT
      curl --fail --show-error --location https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh -o "$installer"
      /bin/bash "$installer"
      if [[ -x /opt/homebrew/bin/brew ]]; then
        eval "$(/opt/homebrew/bin/brew shellenv)"
      else
        eval "$(/usr/local/bin/brew shellenv)"
      fi
    fi

    brew bundle --file="$ROOT/Brewfile"
  fi
  export PATH="$HOME/.local/bin:$PATH"
  debugpy_env="$DATA_HOME/dotfiles/debugpy"
  if [[ ! -x "$debugpy_env/bin/python" ]]; then
    uv venv --python "$(command -v python3)" "$debugpy_env"
  fi
  uv pip install --python "$debugpy_env/bin/python" 'debugpy>=1.8,<2'
fi

link_config "$ROOT/nvim" "$CONFIG_HOME/nvim" nvim
link_config "$ROOT/tmux/tmux.conf" "$HOME/.tmux.conf" tmux.conf
link_config "$ROOT/zsh/zshrc" "$HOME/.zshrc" zshrc

if [[ "$LINK_ONLY" == 0 && "$SKIP_PLUGINS" == 0 ]]; then
  export DOTFILES_ROOT="$ROOT"
  nvim --headless \
    --cmd 'lua dofile(vim.env.DOTFILES_ROOT .. "/scripts/capture-errors.lua")' \
    '+Lazy! restore' \
    '+lua require("config.highlighting").install()' \
    '+lua dofile(vim.env.DOTFILES_ROOT .. "/scripts/smoke-nvim.lua")' +qa
fi

cat <<EOF

Dotfiles ready. Open a new terminal, then run: tmux new -s dev
Existing configs, if any, were moved to: $BACKUP_DIR
Keep this repository at: $ROOT (the configs are symlinks).
Put personal shell customizations in ~/.zshrc.local.
Run ./scripts/check.sh after installation for tool and configuration checks.
EOF
