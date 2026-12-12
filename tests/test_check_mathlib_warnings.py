"""Regression tests for Lean source policy, warning coverage and failure propagation."""

from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

from scripts import check_mathlib_warnings as checks


OPEN = "warning: EconCSLib/OpenProblem/A.lean:5:0: declaration uses `sorry`"


class MathlibWarningsTest(unittest.TestCase):
    def test_warning_kinds_and_cached_replays(self):
        unexpected = {
            "warning: A.lean:5:0: `if_pos` has been deprecated: Use `ite_eq_left` instead",
            "warning: B.lean:2:0: 'Mathlib.Data.Real.Basic' has been deprecated",
            "warning: C.lean: imports a package designed for use with the module system",
            "warning: D.lean:4:1: declaration uses `sorry`",
            "warning: EconCSLib/OpenProblem/E.lean:7:0: This simp argument is unused:",
            "warning: Lake package configuration changed",
            "info: EconCSLib/A.lean:7:0: Try this:",
            OPEN + " and another warning",
            OPEN.replace("/OpenProblem/", "/OpenProblemExtra/"),
        }
        output = "\n".join([*unexpected, *unexpected, f"\x1b[33m{OPEN}\x1b[0m", OPEN])
        self.assertEqual(checks.diagnostics(output), (unexpected, {OPEN}))

    def test_source_policy(self):
        with TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / "EconCSLib/OpenProblem/A.lean"
            source.parent.mkdir(parents=True)
            for code in [
                "set_option linter.unusedVariables false",
                "set_option pp.universes true in\nexample : True := trivial",
                "@[nolint docBlame] def x := 0",
                "example : True := by native_decide",
                "public import /- comment -/ Mathlib",
                "run_cmd Lean.withOptions (fun o => o) (pure ())",
                "run_cmd let _ := Lean.Options.setBool",
                "#guard_msgs in\n#check Nat",
                "theorem unscoped : False := by sorry",
            ]:
                with self.subTest(code=code):
                    source.write_text(code)
                    self.assertTrue(checks.source_violations(source, root))
            source.write_text(
                'module\npublic import Mathlib.Data.Nat.Basic\n'
                '/- set_option /- nolint -/ native_decide -/\n'
                'def banner := "set_option" -- import Mathlib\n'
                'theorem unsolved : answer(sorry) ↔ True := by sorry\n'
            )
            self.assertEqual(checks.source_violations(source, root), [])
            other = root / "A.lean"
            other.write_text(source.read_text())
            self.assertTrue(checks.source_violations(other, root))

    def test_config_rejects_overrides_and_exemptions(self):
        template = (checks.ROOT / "lakefile.toml").read_text()
        with TemporaryDirectory() as directory:
            root = Path(directory)
            config = root / "lakefile.toml"
            config.write_text(template)
            self.assertEqual(checks.configuration_violations(root), [])
            for changed in [
                template.replace("warningAsError = true", "warningAsError = false"),
                template.replace("mathlibStandardSet = true", "mathlibStandardSet = false"),
                template + "\nmoreLeanArgs = ['-DmaxHeartbeats=0']\n",
                template + "\nleanOptions = { linter.all = false }\n",
            ]:
                config.write_text(changed)
                self.assertTrue(checks.configuration_violations(root))
            config.write_text(template)
            (root / "scripts").mkdir()
            (root / "scripts/nolints-style.txt").write_text("EconCSLib/A.lean")
            self.assertTrue(checks.configuration_violations(root))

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
            (0, OPEN, 0),
            (0, "warning: A.lean:5:0: `if_pos` has been deprecated", 1),
            (0, "warning: B.lean:1:0: unexpected lint", 1),
            (2, "error: build failed", 2),
        ]:
            run.return_value = subprocess.CompletedProcess([], code, log)
            self.assertEqual(checks.run(["lake", "build", "A"], building=True), expected)
            stdout.write.assert_any_call(log)

    @patch.object(checks, "targets", return_value=["EconCSLib"])
    @patch.object(checks, "source_violations", return_value=[])
    @patch.object(checks, "lint_declarations", return_value=3)
    @patch.object(checks, "run")
    def test_both_linters_are_required(self, run, lint, sources, targets):
        run.side_effect = [0, 2]
        self.assertEqual(checks.main(), 2)
        self.assertEqual(run.call_args.args[0], ["lake", "exe", "lint-style", "EconCSLib"])
        lint.assert_not_called()
        run.side_effect = [0, 0]
        self.assertEqual(checks.main(), 3)
        lint.assert_called_once_with(["EconCSLib"])


if __name__ == "__main__":
    unittest.main()
