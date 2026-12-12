"""Regression tests for Lake warning coverage and failure propagation."""

from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

from scripts import check_mathlib_warnings as checks


class MathlibWarningsTest(unittest.TestCase):
    def test_warning_kinds_and_cached_replays(self):
        name = "warning: A.lean:5:0: `if_pos` has been deprecated: Use `ite_eq_left` instead"
        path = "warning: B.lean:2:0: 'Mathlib.Data.Real.Basic' has been deprecated: please replace this import by"
        legacy = ("warning: C.lean: imports `Mathlib.Tactic.Ring` from package `mathlib`, "
                  "which is designed for use with the module system; consider adding `module` "
                  "to the start of this file")
        output = "\n".join([
            f"\x1b[33m{name}\x1b[0m", path, legacy, legacy, name,
            "Hint: Replace the deprecated name:", "warning: D.lean:4:1: declaration uses `sorry`",
            "warning: E.lean:7:0: This simp argument is unused:",
        ])
        self.assertEqual(checks.diagnostics(output), ({name, path}, {legacy}))

    def test_optional_modules_are_included(self):
        with TemporaryDirectory() as directory:
            root = Path(directory)
            for name in ("Examples/A", "OpenProblem/B"):
                source = root / "EconCSLib" / (name + ".lean")
                source.parent.mkdir(parents=True)
                source.touch()
            self.assertEqual(checks.targets(root), [
                "EconCSLib", "EconCSLib.Examples.A", "EconCSLib.OpenProblem.B",
            ])

    @patch("sys.stderr")
    @patch("sys.stdout")
    @patch.object(checks.subprocess, "run")
    def test_build_result(self, run, stdout, stderr):
        for code, log, expected in [
            (0, "Build completed successfully", 0),
            (0, "warning: A.lean:5:0: `if_pos` has been deprecated", 1),
            (2, "error: build failed", 2),
        ]:
            run.return_value = subprocess.CompletedProcess([], code, log)
            self.assertEqual(checks.main(), expected)
            stdout.write.assert_any_call(log)


if __name__ == "__main__":
    unittest.main()
