"""Regression tests for Lean source policy, warning coverage and failure propagation."""

import os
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

    def test_direct_lean_and_lake_diagnostics(self):
        direct = "/tmp/Style Audit/All.lean:3:17: warning: unused variable"
        lake = "warning: /tmp/Style Audit/All.lean:3:17: unused variable"
        info = "EconCSLib/A.lean:4:0: info: Try this:"
        allowed = "EconCSLib/OpenProblem/A.lean:5:0: warning: declaration uses `sorry`"
        output = "\n".join([direct, lake, info, allowed, OPEN, f"\x1b[33m{direct}\x1b[0m"])
        self.assertEqual(checks.diagnostics(output),
                         ({lake, "info: EconCSLib/A.lean:4:0: Try this:"}, {OPEN}))
        for message in [direct, allowed + " extra", allowed.replace("/OpenProblem/", "/Other/")]:
            with self.subTest(message=message):
                self.assertTrue(checks.diagnostics(message)[0])

    @patch.object(checks, "run", return_value=1)
    def test_aggregate_warnings_stop_before_linter(self, run):
        with TemporaryDirectory() as directory, patch.object(checks, "ROOT", Path(directory)):
            (checks.ROOT / ".lake/build/lib/lean/EconCSLib").mkdir(parents=True)
            self.assertEqual(checks.lint_declarations(["EconCSLib"]), 1)
            run.assert_called_once()
            command = run.call_args.args[0]
            self.assertIn("-DwarningAsError=true", command)
            self.assertEqual(Path(command[-1]).name, "All.lean")

    def test_import_forms_and_ci_tools(self):
        with TemporaryDirectory() as directory:
            root = Path(directory)
            for name in ("tests/A.lean", "scripts/ci/Tool.lean", "EconCSLib/A.lean"):
                source = root / name
                source.parent.mkdir(parents=True)
                for code in ("set_option linter.all false", "@[nolint] def x := 1",
                             "example : False := by sorry"):
                    source.write_text(code)
                    self.assertTrue(checks.source_violations(source, root))
                for prefix in ("import", "public import", "meta import", "public meta import"):
                    for modifier in ("", " /- nested /- comment -/ -/ all\n"):
                        for module in ("Mathlib", "«Mathlib»"):
                            with self.subTest(name=name, prefix=prefix, modifier=modifier,
                                              module=module):
                                header = f"module\n{prefix}{modifier} {module}"
                                source.write_text(header)
                                self.assertTrue(checks.source_violations(source, root))
                                source.write_text(header + '.Data.Nat.Basic\n'
                                                  'def msg := "import all Mathlib"\n')
                                self.assertEqual(checks.source_violations(source, root), [])
            for path in (checks.ROOT / "scripts/ci").glob("*.lean"):
                self.assertEqual(checks.source_violations(path, checks.ROOT), [])

    def test_ci_metaprogram_names_and_writes(self):
        with TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / "scripts/ci/Audit.lean"
            source.parent.mkdir(parents=True)
            source.write_text("def banned := #[`sorryAx, `maxHeartbeats, `warningAsError]\n"
                              "register_option linter.audit : Bool := { defValue := true }\n"
                              "private partial def visit := visit")
            self.assertEqual(checks.source_violations(source, root), [])
            for code in ("sorryAx.{0}", "«sorryAx»", "Lean.sorryAx.{0}",
                         "linter.audit.set opts false", "opts.setBool `linter.all false",
                         "maxHeartbeats.set opts 0", "warningAsError.set opts false"):
                with self.subTest(code=code):
                    source.write_text(code)
                    self.assertTrue(checks.source_violations(source, root))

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
                "#exit",
                "#synth Inhabited Nat",
                "#check_failure 1 + true",
                "#guard_msgs in\n#check Nat",
                "axiom bogus : False",
                "unsafe def x := 1",
                "opaque secret : Nat",
                "partial def spin : Nat := spin",
                "@[extern] def foreign := 0",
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

    @patch.object(checks, "CODE_LINE_LIMIT", 2)
    def test_code_lines_skip_whitespace_and_comments(self):
        with TemporaryDirectory() as directory:
            source = Path(directory) / "Test.lean"
            code = 'module\n /- a\nb -/\n\n-- text\ndef a := "b"\n'
            source.write_text(code)
            self.assertEqual(checks.source_violations(source, source.parent), [])
            source.write_text(code + "def b := a -- comment")
            self.assertTrue(checks.source_violations(source, source.parent))

    def test_config_rejects_overrides_and_exemptions(self):
        template = (checks.ROOT / "lakefile.toml").read_text()
        with TemporaryDirectory() as directory:
            root = Path(directory)
            config = root / "lakefile.toml"
            config.write_text(template)
            self.assertEqual(checks.configuration_violations(root), [])
            for changed in [
                template.replace('plugins = ["EconCSLibLinters:shared"]', '', 1),
                template.replace('srcDir = "scripts/ci"', 'srcDir = "elsewhere"'),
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
            (0, "C:\\proj\\Main.lean:2:0: warning: unused variable", 1),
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
        for path in (checks.ROOT / "scripts/ci").glob("*.lean"):
            sources.assert_any_call(path, checks.ROOT)
        run.side_effect = [0, 0]
        self.assertEqual(checks.main(), 3)
        lint.assert_called_once_with(["EconCSLib"])
        lint.return_value = 0
        run.side_effect = [0, 0, 4]
        self.assertEqual(checks.main(), 4)
        self.assertIn("scripts/ci/DeclarationAudit.lean", run.call_args.args[0])


class LeanQualityIntegrationTest(unittest.TestCase):
    """Use actual Lean diagnostics, including private declarations and the plugin."""

    @staticmethod
    def lean(*args, env=None):
        return subprocess.run(
            ["lake", "env", "lean", *args], cwd=checks.ROOT, env=env,
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=120,
        )

    def test_direct_lean_warning(self):
        with TemporaryDirectory() as directory:
            source = Path(directory) / "Probe.lean"
            source.write_text("module\ndef keepFirst (x y : Nat) : Nat := x\n")
            probe = self.lean(source)
            self.assertEqual(probe.returncode, 0, probe.stdout)
            self.assertIn("warning:", probe.stdout)
            self.assertTrue(checks.diagnostics(probe.stdout)[0])
            strict = self.lean("-DwarningAsError=true", source)
            self.assertNotEqual(strict.returncode, 0, strict.stdout)
            self.assertIn("error:", strict.stdout)

    def test_private_axiom_and_transitive_dependency_rejected(self):
        with TemporaryDirectory() as directory:
            source = Path(directory) / "Bad.lean"
            source.write_text("module\nprivate axiom badAxiom : False\n"
                              "private theorem consequence : False := badAxiom\n")
            built = self.lean(f"--root={directory}", "-o", source.with_suffix(".olean"), source)
            self.assertEqual(built.returncode, 0, built.stdout)
            env = dict(os.environ, LEAN_PATH=directory)
            result = self.lean("-DwarningAsError=true", "--run", "scripts/ci/DeclarationAudit.lean",
                               "Bad", env=env)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("local axiom", result.stdout)
            self.assertIn("consequence depends on", result.stdout)

    def test_long_proof_boundary(self):
        build = checks.ROOT / ".lake/build/lib"
        subprocess.run(["lake", "build", "EconCSLibLinters:shared"], cwd=checks.ROOT,
                       check=True, timeout=180, stdout=subprocess.PIPE)
        plugins = [p for p in build.glob("*EconCSLibLinters.*")
                   if p.suffix in {".so", ".dylib", ".dll"}]
        self.assertEqual(len(plugins), 1)
        with TemporaryDirectory() as directory:
            source = Path(directory) / "Long.lean"
            for skips in (198, 199):
                source.write_text("module\nexample : True := by\n  /- comment\n  -/\n"
                                  + "  skip\n" * skips + "  trivial\n")
                result = self.lean("-DwarningAsError=true", f"--plugin={plugins[0]}", source)
                if skips == 198:
                    self.assertEqual(result.returncode, 0, result.stdout)
                else:
                    self.assertNotEqual(result.returncode, 0)
                    self.assertIn("201 non-comment lines", result.stdout)


if __name__ == "__main__":
    unittest.main()
