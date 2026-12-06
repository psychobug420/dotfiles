"""Regression checks for preserving user commands during portable upgrades."""

import importlib.util
from pathlib import Path
import tempfile
import unittest


SPEC = importlib.util.spec_from_file_location(
    "portable_installer", Path(__file__).resolve().parents[1] / "scripts/install-portable.py"
)
PORTABLE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(PORTABLE)


class PortableLinkTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="dotfiles portable ")
        self.addCleanup(self.temp.cleanup)
        base = Path(self.temp.name)
        self.data = base / "data"
        self.bin = base / "bin"
        self.bin.mkdir()
        self.old_data, self.old_bin = PORTABLE.DATA, PORTABLE.BIN
        PORTABLE.DATA, PORTABLE.BIN = self.data, self.bin
        self.addCleanup(self.restore_globals)

    def restore_globals(self):
        PORTABLE.DATA, PORTABLE.BIN = self.old_data, self.old_bin

    def release(self, version):
        binary = self.data / "tools/test" / version / "test"
        binary.parent.mkdir(parents=True)
        binary.write_text(version)
        return binary

    def test_multiple_upgrades_preserve_original_command_once(self):
        (self.bin / "test").write_text("original user command")
        for version in ("1", "2", "3"):
            binary = self.release(version)
            PORTABLE.link(binary, "test")
            PORTABLE.link(binary, "test")
            self.assertEqual((self.bin / "test").resolve(), binary.resolve())
            self.assertEqual((self.bin / "test.before-dotfiles").read_text(), "original user command")

    def test_refuses_to_overwrite_an_existing_user_backup(self):
        (self.bin / "test").write_text("current user command")
        (self.bin / "test.before-dotfiles").write_text("older user command")
        with self.assertRaises(RuntimeError):
            PORTABLE.link(self.release("1"), "test")
        self.assertEqual((self.bin / "test").read_text(), "current user command")
        self.assertEqual((self.bin / "test.before-dotfiles").read_text(), "older user command")


if __name__ == "__main__":
    unittest.main()
