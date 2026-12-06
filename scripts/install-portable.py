#!/usr/bin/env python3
"""Install upstream macOS binaries when Homebrew bottles are unavailable."""

import gzip
import hashlib
import json
import os
from pathlib import Path
import platform
import re
import shutil
import subprocess
import tempfile


HOME = Path.home()
DATA = Path(os.environ.get("XDG_DATA_HOME", HOME / ".local/share")) / "dotfiles"
TOOLS = DATA / "tools"
BIN = HOME / ".local/bin"
ARM = platform.machine() == "arm64"
ARCH = "aarch64" if ARM else "x86_64"
APPLE_ARCH = "arm64" if ARM else "x86_64"
MANIFEST = {}


def run(*args, **kwargs):
    return subprocess.check_output([str(arg) for arg in args], text=True, **kwargs).strip()


def fetch_json(url):
    return json.loads(run("curl", "--fail", "--silent", "--show-error", "--location", "--retry", "3", url))


def link(source, name):
    target = BIN / name
    if target.is_symlink() and target.resolve() == source.resolve():
        return
    managed_python = Path(os.environ.get("XDG_DATA_HOME", HOME / ".local/share")) / "uv/python"
    if target.is_symlink() and any(target.resolve().is_relative_to(root.resolve()) for root in (DATA, managed_python)):
        target.unlink()
    if target.exists() or target.is_symlink():
        # Preserve any existing user-local command before taking its name.
        backup = target.with_name(name + ".before-dotfiles")
        if backup.exists() or backup.is_symlink():
            raise RuntimeError("Both command and backup exist: " + str(target))
        target.rename(backup)
    target.symlink_to(source)


def install_archive(name, version, url, digest=None):
    destination = TOOLS / name / version
    if not (destination / ".complete").exists():
        destination.mkdir(parents=True, exist_ok=True)
        with tempfile.TemporaryDirectory(prefix="dotfiles-download-") as temp:
            archive = Path(temp) / url.rsplit("/", 1)[-1]
            print("Downloading " + url, flush=True)
            subprocess.run(["curl", "--fail", "--silent", "--show-error", "--location", "--retry", "3", url, "-o", str(archive)], check=True)
            actual = hashlib.sha256(archive.read_bytes()).hexdigest()
            if digest and actual != digest.removeprefix("sha256:"):
                raise RuntimeError("SHA256 mismatch for " + name)
            if archive.suffix == ".zip":
                subprocess.run(["unzip", "-q", "-o", str(archive), "-d", str(destination)], check=True)
            elif ".tar." in archive.name or archive.name.endswith(".tgz"):
                subprocess.run(["tar", "-xf", str(archive), "-C", str(destination)], check=True)
            elif archive.suffix == ".gz":
                with gzip.open(archive, "rb") as compressed, (destination / name).open("wb") as binary:
                    shutil.copyfileobj(compressed, binary)
            else:
                shutil.copy2(archive, destination / name)
            (destination / ".complete").write_text(actual + "\n")
    MANIFEST[name] = {"version": version, "url": url, "sha256": (destination / ".complete").read_text().strip()}
    return destination


def expose(directory, binary):
    candidates = sorted(path for path in directory.rglob(binary) if path.is_file() and path.name == binary)
    # Prefer bin/<name> to avoid matching documentation or runtime test files.
    candidates.sort(key=lambda path: (path.parent.name != "bin", len(path.parts)))
    if not candidates:
        raise RuntimeError("Binary not found in release: " + binary)
    source = candidates[0]
    source.chmod(source.stat().st_mode | 0o111)
    link(source, binary)


def github(repo, pattern, binaries, release=None):
    release = release or fetch_json("https://api.github.com/repos/" + repo + "/releases/latest")
    assets = [asset for asset in release["assets"] if re.fullmatch(pattern, asset["name"])]
    if len(assets) != 1:
        raise RuntimeError("Expected one asset for " + repo + ": " + str([asset["name"] for asset in assets]))
    asset = assets[0]
    directory = install_archive(binaries[0], release["tag_name"], asset["browser_download_url"], asset.get("digest"))
    for binary in binaries:
        expose(directory, binary)
    print("Installed " + repo + " " + release["tag_name"], flush=True)


def main():
    if platform.system() != "Darwin":
        raise RuntimeError("This installer is for macOS")
    BIN.mkdir(parents=True, exist_ok=True)
    TOOLS.mkdir(parents=True, exist_ok=True)
    os.environ["PATH"] = str(BIN) + os.pathsep + os.environ["PATH"]
    github("neovim/neovim", "nvim-macos-" + APPLE_ARCH + r"\.tar\.gz", ["nvim"])
    github("tree-sitter/tree-sitter", "tree-sitter-macos-" + ("arm64" if ARM else "x64") + r"\.gz", ["tree-sitter"])
    github("tmux/tmux-builds", r"tmux-.*-macos-" + APPLE_ARCH + r"\.tar\.gz", ["tmux"])
    github("astral-sh/uv", "uv-" + ARCH + r"-apple-darwin\.tar\.gz", ["uv", "uvx"])
    github("BurntSushi/ripgrep", r"ripgrep-.*-" + ARCH + r"-apple-darwin\.tar\.gz", ["rg"])
    github("sharkdp/fd", r"fd-.*-" + ARCH + r"-apple-darwin\.tar\.gz", ["fd"])
    github("junegunn/fzf", r"fzf-.*-darwin_" + ("arm64" if ARM else "amd64") + r"\.tar\.gz", ["fzf"])
    github("JohnnyMorganz/StyLua", "stylua-macos-" + ARCH + r"\.zip", ["stylua"])
    github("koalaman/shellcheck", r"shellcheck-.*\.darwin\." + ARCH + r"\.tar\.xz", ["shellcheck"])
    github("mvdan/sh", r"shfmt_.*_darwin_" + ("arm64" if ARM else "amd64"), ["shfmt"])

    zls = fetch_json("https://api.github.com/repos/zigtools/zls/releases/latest")
    series = ".".join(zls["tag_name"].lstrip("v").split(".")[:2])
    zig_index = fetch_json("https://ziglang.org/download/index.json")
    versions = [version for version in zig_index if re.fullmatch(re.escape(series) + r"\.\d+", version)]
    if not versions:
        raise RuntimeError("No stable Zig release matches ZLS " + series)
    version = max(versions, key=lambda value: tuple(map(int, value.split("."))))
    zig = zig_index[version][ARCH + "-macos"]
    expose(install_archive("zig", version, zig["tarball"], zig["shasum"]), "zig")
    github("zigtools/zls", r"zls-" + ARCH + r"-macos(?:-.*)?\.tar\.xz", ["zls"], zls)

    # uv downloads a relocatable CPython; packages stay out of system Python.
    subprocess.run([str(BIN / "uv"), "python", "install", "3.13"], check=True)
    python = run(BIN / "uv", "python", "find", "--managed-python", "3.13")
    link(Path(python), "python3")
    environment = DATA / "python-tools"
    if not (environment / "bin/python").exists():
        subprocess.run([str(BIN / "uv"), "venv", "--python", python, str(environment)], check=True)
    subprocess.run([str(BIN / "uv"), "pip", "install", "--only-binary=:all:", "--python", str(environment / "bin/python"), "ruff", "cmake", "ninja", "pkgconf"], check=True)
    for binary in ("ruff", "cmake", "ctest", "cpack", "ninja", "pkgconf", "pkg-config"):
        link(environment / "bin" / binary, binary)

    # Existing Node is reused; bootstrap Node 22 LTS when npm is absent.
    if not shutil.which("npm"):
        releases = fetch_json("https://nodejs.org/dist/index.json")
        version = next(release["version"] for release in releases if release["version"].startswith("v22."))
        filename = "node-" + version + "-darwin-" + ("arm64" if ARM else "x64") + ".tar.gz"
        base = "https://nodejs.org/dist/" + version + "/"
        checksums = run("curl", "--fail", "--silent", "--show-error", "--location", base + "SHASUMS256.txt")
        digest = next(line.split()[0] for line in checksums.splitlines() if line.split()[-1] == filename)
        directory = install_archive("node", version, base + filename, digest)
        for binary in ("node", "npm", "npx"):
            expose(directory, binary)
    npm_prefix = DATA / "node"
    subprocess.run(["npm", "install", "--prefix", str(npm_prefix), "--no-audit", "--no-fund", "pyright"], check=True)
    for binary in ("pyright", "pyright-langserver"):
        link(npm_prefix / "node_modules/.bin" / binary, binary)

    # Apple CLT tools track the installed macOS SDK and need no compiler builds.
    for binary in ("clangd", "clang-format", "lldb-dap"):
        link(Path(run("xcrun", "--find", binary)), binary)
    (DATA / "installed-tools.json").write_text(json.dumps(MANIFEST, indent=2) + "\n")
    print("Portable macOS tool installation complete.", flush=True)


if __name__ == "__main__":
    main()
