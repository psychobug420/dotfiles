"""Exercise the real link-only entry point without touching the user's home."""

import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


REPO = Path(__file__).resolve().parents[1]


class InstallerTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="dotfiles test ")
        self.addCleanup(self.temp.cleanup)
        self.base = Path(self.temp.name)
        self.home = self.base / "home"
        self.home.mkdir()
        self.repo = self.base / "repo with spaces"
        self.repo.mkdir()
        shutil.copy2(REPO / "install.sh", self.repo)
        for directory in ("nvim", "tmux", "zsh"):
            shutil.copytree(REPO / directory, self.repo / directory)
        self.config = self.home / "custom config"
        self.state = self.home / "custom state"
        mockbin = self.base / "bin"
        mockbin.mkdir()
        # Also allows running these installer tests on Linux CI.
        (mockbin / "uname").write_text("#!/bin/sh\necho Darwin\n")
        (mockbin / "uname").chmod(0o755)
        self.env = dict(os.environ, HOME=str(self.home),
                        XDG_CONFIG_HOME=str(self.config),
                        XDG_STATE_HOME=str(self.state),
                        PATH=f"{mockbin}:/usr/bin:/bin")

    def run_installer(self, *args, check=True):
        return subprocess.run(["/bin/bash", str(self.repo / "install.sh"), *args],
                              env=self.env, text=True, capture_output=True, check=check)

    def test_links_and_second_run_is_noop(self):
        self.run_installer("--link-only")
        expected = {self.config / "nvim": self.repo / "nvim",
                    self.home / ".tmux.conf": self.repo / "tmux/tmux.conf",
                    self.home / ".zshrc": self.repo / "zsh/zshrc"}
        for target, source in expected.items():
            self.assertTrue(target.is_symlink())
            self.assertEqual(target.resolve(), source.resolve())
        self.run_installer("--link-only")
        self.assertFalse((self.state / "dotfiles/backups").exists())

    def test_preserves_directory_file_and_broken_symlink(self):
        (self.config / "nvim").mkdir(parents=True)
        (self.config / "nvim/init.lua").write_text("-- original config\n")
        (self.home / ".zshrc").write_text("# original shell\n")
        (self.home / ".tmux.conf").symlink_to(self.home / "missing")
        self.run_installer("--link-only")
        backups = list((self.state / "dotfiles/backups").iterdir())
        self.assertEqual(len(backups), 1)
        backup = backups[0]
        self.assertEqual((backup / "nvim/init.lua").read_text(), "-- original config\n")
        self.assertEqual((backup / "zshrc").read_text(), "# original shell\n")
        self.assertTrue((backup / "tmux.conf").is_symlink())
        self.assertEqual(os.readlink(backup / "tmux.conf"), str(self.home / "missing"))
        self.run_installer("--link-only")
        self.assertEqual(len(list((self.state / "dotfiles/backups").iterdir())), 1)

    def test_help_and_bad_options_do_not_change_home(self):
        self.run_installer("--help")
        self.assertNotEqual(self.run_installer("--invalid", check=False).returncode, 0)
        self.assertEqual(list(self.home.iterdir()), [])


if __name__ == "__main__":
    unittest.main()
