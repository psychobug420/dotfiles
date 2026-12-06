# macOS dotfiles

tmux + Neovim for C/C++, Python, and Zig. Build and run commands stay in your terminal; Neovim handles editing, navigation, diagnostics, formatting, and debugging.

## Install

Targets Apple Silicon and Intel Macs with recent Apple command-line tools. On macOS 15+ the default package source is Homebrew; on macOS 14 and older the installer automatically uses upstream prebuilt tools to avoid large Homebrew source builds. This setup has been checked on macOS 14.5 with command-line tools 16.2.
First install Apple's command-line tools if needed:

```sh
xcode-select --install
```

Finish that installation, clone this repository somewhere permanent, then run:

```sh
./install.sh
```

The script installs development tools, creates an isolated debugpy environment, links the configs, and downloads Neovim plugins using lazy.nvim. On the Homebrew path, it installs Homebrew if missing and uses [Brewfile](Brewfile). Network access is required; Homebrew may ask for your macOS password.

The portable path installs upstream release binaries under `~/.local/share/dotfiles/tools` with links in `~/.local/bin`, uses uv for managed Python and binary Python packages, and npm for an isolated Pyright installation. Apple's existing clangd, clang-format, and lldb-dap supply C/C++ support. It reuses existing Node/npm or downloads Node 22 when needed. Downloaded release versions and SHA256 hashes are recorded in `~/.local/share/dotfiles/installed-tools.json`. GitHub-provided hashes are checked when available, and Zig/Node release hashes are checked. Force this mode on a newer Mac with `./install.sh --portable`. Details live in [scripts/install-portable.py](scripts/install-portable.py).

**Existing `~/.zshrc`, `~/.tmux.conf`, and `~/.config/nvim` are moved to timestamped backups** under `~/.local/state/dotfiles/backups/`. The script prints the exact path. It respects `XDG_CONFIG_HOME`, `XDG_DATA_HOME`, and `XDG_STATE_HOME`. Your old zsh configuration is preserved in the backup; copy any settings you want to keep into `~/.zshrc.local`.

Re-running the script keeps correct symlinks and installs missing dependencies. Package installation may upgrade tools; this is a rolling setup, not an exact package version snapshot. To apply only configuration links, use `./install.sh --link-only`. To defer plugin downloads, use `./install.sh --skip-plugins`; they install on the first Neovim start.

Open a new terminal after installation:

```sh
./scripts/check.sh
tmux new -s dev
nvim .
```

Use a terminal with truecolor support, such as Terminal.app, iTerm2, Ghostty, or Kitty. No special font is needed for editor navigation; a Nerd Font is optional if you want all debugger UI icons. On some Macs, function keys need `fn`; all debugger actions also have Space-key bindings.

## What's included

| Area | Tools |
| --- | --- |
| Editor | Neovim, lazy.nvim, Gruvbox Material dark medium with soft material colors, status line, which-key help |
| Navigation | Telescope + native fzf sorter, ripgrep, fd, built-in netrw explorer |
| Editing | Tree-sitter syntax highlighting, LSP semantic highlighting and completion, bracket pairs, surround editing, Git change signs |
| C/C++ | LLVM clangd, clang-format, LLDB + nvim-dap |
| Python | Python, uv, Pyright, Ruff, debugpy + nvim-dap-python |
| Zig | Zig, ZLS, zig fmt, LLDB + nvim-dap |
| Terminal builds | Apple Clang, CMake, Ninja, pkg-config |
| Maintenance | ShellCheck, shfmt, StyLua |

There is no Mason layer: external tools are installed by `install.sh` through Homebrew, upstream releases, uv, or npm. Plugin dependencies are declared in `nvim/lua/plugins/`. The included `nvim/lazy-lock.json` records tested plugin revisions; the installer restores those versions. Use `:Lazy update` when you want updates, verify the result, and commit the updated lockfile.

Language servers use Neovim's modern `vim.lsp.config` / `vim.lsp.enable` API. See the [Neovim LSP documentation](https://neovim.io/doc/user/lsp). LLVM and [LLDB](https://formulae.brew.sh/formula/lldb) are separate Homebrew packages; the config finds their executables without replacing Apple's compiler on your shell PATH.

## Neovim keys

Leader is **Space**. Press **Space ?** to open the keybinding popup immediately; press a group key to explore and **Esc** to close. Holding the prefix briefly also shows the popup. **Space fk** searches all keybindings by description. Code and Git shortcuts appear when their language server or repository is available.

| Key | Action |
| --- | --- |
| `Space ?` / `Space fk` | Show leader-key popup / search all keybindings |
| `Space ff` / `Space fg` | Find files / search project text |
| `Space fb` / `Space fr` | Open buffers / recent files |
| `Space fs` / `Space fd` | Symbols / diagnostics |
| `Space fh` / `Space e` | Help search / file explorer |
| `gd` / `gr` / `gI` | Definition / references / implementation |
| `K` / `Space rn` / `Space ca` | Documentation / rename / code action |
| `Space xd` / `Space xq` | Line diagnostics / diagnostics quickfix list |
| `Space cf` | Format buffer or selection (formatting is manual) |
| `Space cr` / `Space ca` | Rename symbol / code action |
| `Space cd` / `Space cD` / `Space ci` | Definition / declaration / implementation |
| `Space cR` / `Space ck` / `Space ch` | References / documentation / switch C/C++ source-header |
| `Ctrl-Space`, `Ctrl-n/p`, `Enter` | Open completion, select item, accept selected item |
| `Space w` | Save |
| `Space bn` / `Space bp` / `Space bd` | Next buffer / previous buffer / delete buffer |
| `Space sv` / `Space sh` / `Space se` / `Space sc` | Vertical split / horizontal split / equalize splits / close split |
| `Space qq` / `Space qa` | Quit window / quit Neovim (unsaved files are protected) |
| `Space gs` / `Space gc` / `Space gh` / `Space gb` | Git status / commits / hunk preview / line blame |
| `Space xn` / `Space xp` | Next / previous diagnostic |
| `Space tn` / `Space tw` | Toggle relative numbers / wrapping |
| `Ctrl-h/j/k/l` | Move between Neovim splits |
| `sa` / `sd` / `sr` | Add / delete / replace surrounding characters (mini.surround) |
| `Space db` / `Space dB` | Toggle breakpoint / conditional breakpoint |
| `F5` or `Space dc` | Start / continue debugging |
| `F10` or `Space dn` | Step over |
| `F11` or `Space di` | Step into |
| `F12` or `Space do` | Step out |
| `Space du` / `Space dq` / `Space de` | Toggle debug UI / stop / evaluate expression |

Formatting moved from `Space f` to `Space cf`, so the `Space f…` file-search shortcuts respond without a conflicting prefix. Existing `gd`, `gr`, `gI`, `K`, and `Space rn` shortcuts remain available.

## Code highlighting

Gruvbox colors both Tree-sitter syntax captures and LSP semantic tokens. Tree-sitter recognizes code structure without a build; clangd adds compiler-aware symbol highlighting for C/C++ using your project's includes, defines, and language standard. Neovim enables semantic highlighting automatically when a language server supports it.

The installer installs the Tree-sitter CLI and parsers for C, C++, Python, Zig, Lua, shell, JSON, TOML, CMake, Vim, help, queries, and Markdown. This requires Neovim 0.12+, a C compiler, and network access during installation. Unsupported filetypes retain ordinary syntax highlighting. Use `:Inspect` on a symbol to see its syntax and semantic highlight groups, or `:InspectTree` to inspect the syntax tree. See [Tree-sitter setup](https://github.com/nvim-treesitter/nvim-treesitter).

After updating the Tree-sitter plugin with `:Lazy update`, run `:TSUpdate` and reopen source files. If you installed with `--skip-plugins`, finish parser installation with `:lua require('config.highlighting').install()` or rerun `./install.sh`.

## tmux keys

Prefix is **Ctrl-b**, followed by the key below.

| Key | Action |
| --- | --- |
| `\|` / `-` | Split into side-by-side / stacked panes |
| `h/j/k/l` | Move between panes |
| `H/J/K/L` | Resize pane |
| `c` / `n` / `p` | New / next / previous window |
| `d` | Detach; reconnect with `tmux attach -t dev` |
| `[` | Copy mode; `v` selects and `y` copies to macOS clipboard |
| `r` | Reload config |

A useful layout is Neovim in one pane and builds, tests, and Git commands in another. New panes start in the active pane's working directory. Neovim's Ctrl keys move between editor splits; tmux prefix keys move between terminal panes.

## Project workflows

Run Neovim from the project root so Telescope and debugger paths are predictable.

### C/C++

For CMake projects, generate the compilation database so clangd knows include paths and compiler flags:

```sh
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Debug -DCMAKE_EXPORT_COMPILE_COMMANDS=ON
cmake --build build
```

clangd discovers `build/compile_commands.json`. For another build directory, link its database into the project root or use a project `.clangd` file. See [clangd setup](https://clangd.llvm.org/installation.html).

For example, if you build in `out/debug`, add a `.clangd` file at the project root:

```yaml
CompileFlags:
  CompilationDatabase: out/debug
```

Or run `ln -s build/compile_commands.json compile_commands.json` from the project root when no root compilation database exists. The database supplies compiler context; it does not build the project. Restart Neovim if you change the database location in an existing session.

For a single file:

```sh
clang++ -std=c++20 -g -O0 main.cpp -o app
# Or: clang -g -O0 main.c -o app
```

Open a source file, set a breakpoint, then press `Space dc`. Enter the executable path, such as `./build/my_app` or `./app`. Arguments are separated with `|`, so `hello world|--verbose` passes two arguments. This simple prompt does not support a literal `|` inside an argument; customize `nvim/lua/plugins/debug.lua` for that case. Debugging does not build the executable automatically.

### Python

Keep dependencies in the project environment:

```sh
uv init                  # only for a new project
uv add --dev pytest
uv sync
uv run pytest
```

Alternatively create `.venv` with `uv venv` and install the project's requirements. Pyright and the debugger prefer a project-root `.venv` or `venv`, then an activated `VIRTUAL_ENV`, then `python3`. Open Neovim from the project root. When changing environments in an open session, restart Neovim. Ruff supplies lint diagnostics and manual formatting.

debugpy is installed separately under `~/.local/share/dotfiles/debugpy`. This is the adapter's interpreter; the program being debugged uses the project interpreter. See [nvim-dap-python](https://github.com/mfussenegger/nvim-dap-python). Set a breakpoint in a Python file and press `Space dc`, then choose the file launch configuration. Inspect the defaults with `:lua vim.print(require('dap').configurations.python)` as a starting point for custom module or argument launch configs in `debug.lua`.

### Zig

```sh
zig init                 # only for a new project
zig build -Doptimize=Debug
zig build test
```

Open a Zig source file, set a breakpoint, press `Space dc`, and point LLDB at `zig-out/bin/<your-app>`. The build must include debug information. Zig and ZLS need matching major/minor release versions; keep both updated together. See [ZLS compatibility guidance](https://zigtools.org/zls/install/).

## Checks and troubleshooting

`./scripts/check.sh` checks dependencies, debugpy, Zig/ZLS compatibility, configuration syntax, plugin wiring, and tmux parsing in a separate server. It does not prove a breakpoint can be hit in your projects; check one interactively in each language. Inside Neovim, run `:checkhealth`, `:checkhealth telescope`, `:checkhealth vim.lsp`, `:checkhealth dap`, and `:ConformInfo` when diagnosing a tool.

Run installer safety checks without downloading or installing anything:

```sh
python3 -m unittest discover -s tests -v
```

To roll back, move the symlinks out of the way and move the backed-up `nvim`, `tmux.conf`, and `zshrc` back to their original destinations. Package uninstall is separate; the script never removes Homebrew packages. Keep this repository in place while using the links. Edit package choices in `Brewfile`, tmux settings in `tmux/tmux.conf`, shell settings in `zsh/zshrc`, and editor settings in `nvim/`.
