import io
import json
import os
import sys
import unittest
from contextlib import contextmanager, redirect_stderr, redirect_stdout
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch

from scripts.check_efg_computability import (
    DEFAULT_BASELINE,
    DEFAULT_CLASSIFICATION,
    MARKER,
    ROOT,
    audited_modules,
    declaration_changes,
    load_baseline,
    main,
    module_name,
    parse_audit_output,
    render_audit_source,
    review_violations,
    run_audit,
    run_command,
    write_baseline,
)


@contextmanager
def lean_fixture_project():
    """Use real Lake traces without adding audit fixtures to the library."""

    with TemporaryDirectory() as directory:
        project = Path(directory)
        (project / "lean-toolchain").write_text((ROOT / "lean-toolchain").read_text())
        (project / "lakefile.toml").write_text(
            'name = "efg_audit_fixture"\n'
            'version = "0.1.0"\n\n[[lean_lib]]\nname = "Fixture"\n'
        )
        (project / "Fixture.lean").write_text(
            (ROOT / "tests/fixtures/EfgComputabilityNoncomputable.lean").read_text()
        )
        with patch("scripts.check_efg_computability.ROOT", project):
            yield project


class EFGComputabilityTest(unittest.TestCase):
    def test_module_name_uses_repository_relative_import_path(self):
        path = Path(
            "EconCSLib/GameTheory/ExtensiveGame/Execution/Objective.lean"
        ).resolve()

        self.assertEqual(
            module_name(path),
            "EconCSLib.GameTheory.ExtensiveGame.Execution.Objective",
        )

    def test_audit_parser_ignores_unmarked_lean_output(self):
        output = (
            "build warning\n"
            f"{MARKER}\tEconCSLib.One\tArena.first\n"
            "other output\n"
            f"{MARKER}\tEconCSLib.Two\tGame.second\n"
        )

        self.assertEqual(
            parse_audit_output(output),
            [
                ("EconCSLib.One", "Arena.first"),
                ("EconCSLib.Two", "Game.second"),
            ],
        )

    def test_ratchet_accepts_a_strict_identity_subset(self):
        baseline = [
            ("EconCSLib.One", "Arena.first"),
            ("EconCSLib.One", "Arena.second"),
            ("EconCSLib.Two", "Game.third"),
        ]

        self.assertEqual(
            declaration_changes(
                baseline,
                [
                    ("EconCSLib.One", "Arena.first"),
                    ("EconCSLib.Two", "Game.third"),
                ],
            ),
            ([], [("EconCSLib.One", "Arena.second")]),
        )

    def test_ratchet_rejects_same_count_declaration_replacement(self):
        baseline = [
            ("EconCSLib.One", "Arena.first"),
            ("EconCSLib.One", "Arena.second"),
        ]

        self.assertEqual(
            declaration_changes(
                baseline,
                [
                    ("EconCSLib.One", "Arena.first"),
                    ("EconCSLib.One", "Arena.replacement"),
                ],
            ),
            (
                [("EconCSLib.One", "Arena.replacement")],
                [("EconCSLib.One", "Arena.second")],
            ),
        )

    def test_ratchet_rejects_declaration_in_new_module(self):
        self.assertEqual(
            declaration_changes(
                [("EconCSLib.One", "Arena.first")],
                [
                    ("EconCSLib.New", "Game.newDeclaration"),
                    ("EconCSLib.One", "Arena.first"),
                ],
            ),
            ([("EconCSLib.New", "Game.newDeclaration")], []),
        )

    def test_update_baseline_refuses_growth_and_preserves_file(self):
        baseline = [("EconCSLib.One", "Arena.first")]
        current = baseline + [("EconCSLib.One", "Arena.second")]
        with TemporaryDirectory() as directory:
            baseline_path = Path(directory) / "baseline.json"
            write_baseline(baseline_path, baseline)
            argv = [
                "check_efg_computability.py",
                "--baseline",
                str(baseline_path),
                "--update-baseline",
                "--skip-build",
            ]
            with (
                patch.object(sys, "argv", argv),
                patch(
                    "scripts.check_efg_computability.audited_modules",
                    return_value=["EconCSLib.One"],
                ),
                patch(
                    "scripts.check_efg_computability.run_audit",
                    return_value=current,
                ),
                redirect_stdout(io.StringIO()),
                redirect_stderr(io.StringIO()),
            ):
                self.assertEqual(main(), 1)

            self.assertEqual(load_baseline(baseline_path), baseline)

    def test_every_extensive_game_example_is_audited(self):
        modules = set(audited_modules())
        self.assertIn(
            "EconCSLib.Examples.ExtensiveGame.RandomTermination",
            modules,
        )
        self.assertIn(
            "EconCSLib.Examples.ExtensiveGame.TerminalStoppedExecution",
            modules,
        )

    def test_effective_probability_owners_and_semantics_are_audited(self):
        modules = set(audited_modules())
        effective = {
            module
            for module in modules
            if module == "EconCSLib.Math.Probability.Effective"
            or module.startswith("EconCSLib.Math.Probability.Effective.")
        }
        self.assertEqual(
            effective,
            {
                "EconCSLib.Math.Probability.Effective",
                "EconCSLib.Math.Probability.Effective.Analytic",
                "EconCSLib.Math.Probability.Effective.Core",
                "EconCSLib.Math.Probability.Effective.Enclosure",
                "EconCSLib.Math.Probability.Effective.Semantics",
                "EconCSLib.Math.Probability.Effective.Uniform",
                "EconCSLib.Math.Probability.Effective.UniformSemantics",
            },
        )

    def test_only_reviewed_analytic_modules_can_leave_the_zero_boundary(self):
        modules = audited_modules()
        entries = load_baseline(DEFAULT_BASELINE)
        policy = json.loads(DEFAULT_CLASSIFICATION.read_text(encoding="utf-8"))
        owners = {module for module, _ in entries}
        self.assertEqual(policy["zero_modules"], sorted(set(modules) - owners))
        self.assertEqual(review_violations(policy, entries, modules), [])

        # Reserve analytic constructions for these owners. A new entry in an
        # existing discrete module must fail even if both ledgers are edited.
        game = "EconCSLib.GameTheory.ExtensiveGame."
        example = "EconCSLib.Examples.ExtensiveGame."
        analytic = {
            game + "Observed.Controlled.Compat.AnalyticLaw",
            game + "Simulation.Continuation.Conditioning",
            game + "Simulation.Continuation.Observed",
            game + "Simulation.Continuation.Path",
            game + "Simulation.Equilibrium.Outcome",
            game + "Simulation.Kernel.Arena",
            game + "Simulation.Kernel.EventPath",
            game + "Simulation.Kernel.Execution",
            game + "Simulation.Kernel.HistoryPath",
            game + "Simulation.Kernel.RealizedInformation",
            game + "Simulation.Kernel.StatePath",
            game + "Simulation.Presentation.Chance.Measurable",
            game + "Simulation.Presentation.Chance.MeasurableHistory",
            game + "Simulation.Presentation.Chance.Realized",
            game + "Simulation.Presentation.Kernel.Core",
            game + "Simulation.Restart.Observed",
            game + "Simulation.Restart.Trajectory",
            example + "EventHistoryKernelBoundary",
            example + "HistoryDependentKernelBoundary",
            example + "MeasurableKernelContinuationNashBoundary",
            example + "MeasurableKernelFreshRestartClockBoundary",
            example + "MeasurableKernelRestartInformationRebaseBoundary",
            example + "NonmeasurableFiberLegalityBoundary",
            example + "ObservedChanceKernelBridgeBoundary",
            example + "ObservedChanceMeasurableUncountableBoundary",
            example + "ObservedChanceRealizedPresentationBoundary",
            example + "ObservedEventKernelBoundary",
            example + "ObservedKernelProfileAssemblyBoundary",
            example + "ObservedMeasurableKernelAlmostSureOutcomeBoundary",
            example + "ObservedMeasurableKernelOutcomeBoundary",
            example + "ObservedNonAtomicKernelBoundary",
            example + "RealizedInformationBoundary",
            example + "ReusableSemantics",
        }
        self.assertLessEqual(owners, analytic)
        sample = (game + "Simulation.Kernel.FiniteExecution", "unexpected")
        errors = review_violations(policy, entries + [sample], modules)
        self.assertTrue(any("protected executable boundary" in e for e in errors))

    def test_supplied_projections_and_finite_operations_avoid_analytic_construction(self):
        policy = json.loads(DEFAULT_CLASSIFICATION.read_text(encoding="utf-8"))
        entries = load_baseline(DEFAULT_BASELINE)
        modules = audited_modules()
        game = "EconCSLib.GameTheory.ExtensiveGame.Simulation."
        observed = "ExtensiveGame.ObservedGame."
        profile = observed + "MeasurableKernelPresentation.KernelBehavioralProfile."
        utility = observed + "MeasurableHistoryModel."
        # Projections consume external data. Their Lean status gives no algorithm
        # for constructing a posterior or numerically evaluating a real integral.
        supplied = game + "Continuation.ObservedConditioning"
        interfaces = {(r["module"], r["declaration"]) for r in policy["external_data_interfaces"]}
        self.assertIn((supplied, profile + "ConditionalContinuation"), interfaces)
        self.assertIn((supplied, utility + "BoundedPathUtility.ConditionalEvaluation"), interfaces)
        for identity in [
            (supplied, profile + "canonicalContinuationPrefixMass"),
            (supplied, profile + "conditionalContinuationEventPathMeasure"),
            (supplied, profile + "conditionalContinuationStatePathMeasure"),
            (supplied, utility + "BoundedPathUtility.conditionalContinuationExpectedUtility"),
            (game + "Equilibrium.Outcome", utility + "TerminalPayoffExtension.stoppedUtility"),
            (game + "Continuation.Path", "MeasurableKernelArena.EventHistoryActionPolicy.tailEventPath"),
        ]:
            with self.subTest(identity=identity):
                self.assertIn(list(identity), policy["protected_declarations"])
                self.assertNotIn(identity, entries)
                errors = review_violations(policy, entries + [identity], modules)
                label = " :: ".join(identity)
                self.assertIn(f"protected executable boundary regressed: {label}", errors)

    def test_mixed_examples_preserve_executable_data(self):
        policy = json.loads(DEFAULT_CLASSIFICATION.read_text(encoding="utf-8"))
        entries = load_baseline(DEFAULT_BASELINE)
        modules = audited_modules()
        examples = "EconCSLib.Examples.ExtensiveGame."
        # Module paths do not determine the public namespace of a Lean declaration.
        for owner, declaration in [
            ("EventHistoryKernelBoundary", examples + "EventHistoryKernelBoundary.recordsTrue"),
            ("HistoryDependentKernelBoundary", examples + "HistoryDependentKernelBoundary.chosenAction"),
            ("RealizedInformationBoundary", "Examples.RealizedInformationBoundary.terminalTaggedInformation"),
            ("RealizedInformationBoundary", "Examples.RealizedInformationBoundary.realizeBundle"),
        ]:
            with self.subTest(owner=owner, declaration=declaration):
                identity = (examples + owner, declaration)
                self.assertIn(list(identity), policy["protected_declarations"])
                self.assertNotIn(identity, entries)
                errors = review_violations(policy, entries + [identity], modules)
                label = " :: ".join(identity)
                self.assertIn(f"protected executable boundary regressed: {label}", errors)

    def test_unreviewed_baseline_entry_is_rejected(self):
        policy = json.loads(DEFAULT_CLASSIFICATION.read_text(encoding="utf-8"))
        record = policy["declarations"].pop()
        errors = review_violations(policy, load_baseline(DEFAULT_BASELINE), audited_modules())
        identity = f"{record['module']} :: {record['declaration']}"
        self.assertIn(f"missing classification: {identity}", errors)

    def test_analytic_module_protects_the_supplied_path_data_projection(self):
        policy = json.loads(DEFAULT_CLASSIFICATION.read_text(encoding="utf-8"))
        identity = (
            "EconCSLib.GameTheory.ExtensiveGame.Simulation.Kernel.StatePath",
            "MeasurableKernelArena.ActionPolicy.pathMeasure",
        )
        entries = load_baseline(DEFAULT_BASELINE)
        self.assertIn(identity[0], {module for module, _ in entries})
        self.assertNotIn(identity, entries)
        errors = review_violations(policy, entries + [identity], audited_modules())
        label = " :: ".join(identity)
        self.assertIn(f"protected executable boundary regressed: {label}", errors)

    def test_changed_reviewed_body_requires_new_evidence(self):
        policy = json.loads(DEFAULT_CLASSIFICATION.read_text(encoding="utf-8"))
        record = next(
            row for row in policy["declarations"]
            if row["declaration"] == "KernelArena.toMeasurable"
        )
        evidence = record["evidence"][0]
        relative = Path(evidence["path"])
        identity = (record["module"], record["declaration"])
        sample = {
            "declarations": [record], "zero_modules": [],
            "protected_declarations": [], "external_data_interfaces": [],
            "execution_regressions": [],
        }
        original = (ROOT / relative).read_text(encoding="utf-8")
        with TemporaryDirectory() as directory:
            project = Path(directory)
            source = project / relative
            source.parent.mkdir(parents=True)
            source.write_text(original, encoding="utf-8")
            with patch("scripts.check_efg_computability.ROOT", project):
                self.assertEqual(review_violations(sample, [identity], [identity[0]]), [])
                lines = original.splitlines()
                lines[evidence["end_line"] - 1] += " -- changed implementation"
                source.write_text("\n".join(lines) + "\n", encoding="utf-8")
                errors = review_violations(sample, [identity], [identity[0]])
                self.assertTrue(any("changed review evidence" in e for e in errors))

    def test_generated_audit_uses_lean_environment_attribute(self):
        source = render_audit_source(["EconCSLib.Example"])

        self.assertIn("import EconCSLib.Example", source)
        self.assertIn("Lean.isNoncomputable env declaration", source)
        self.assertIn("env.getModuleIdxFor? declaration", source)

    def test_lean_environment_reports_fixture_noncomputable_declaration(self):
        with lean_fixture_project() as project:
            self.assertIn(
                (
                    "Fixture",
                    "EFGComputabilityNoncomputable.selectedNat",
                ),
                run_audit(["Fixture"], build=True),
            )
            with TemporaryDirectory() as directory:
                baseline_path = Path(directory) / "baseline.json"
                write_baseline(baseline_path, [])
                argv = [
                    "check_efg_computability.py",
                    "--baseline",
                    str(baseline_path),
                    "--skip-build",
                ]
                output = io.StringIO()
                with (
                    patch.object(sys, "argv", argv),
                    patch(
                        "scripts.check_efg_computability.audited_modules",
                        return_value=["Fixture"],
                    ),
                    redirect_stdout(output),
                    redirect_stderr(output),
                ):
                    self.assertEqual(main(), 1)
                self.assertIn(
                    "new: Fixture :: "
                    "EFGComputabilityNoncomputable.selectedNat",
                    output.getvalue(),
                )

            # A data producer cannot hide a noncomputable dependency by omitting
            # its own marker, even when the dependency came from a proof helper.
            wrapper = project / "Executable.lean"
            wrapper.write_text(
                "import Fixture\n"
                "def protectedRun : Nat := EFGComputabilityNoncomputable.selectedNat\n"
            )
            result = run_command(["lake", "env", "lean", str(wrapper)])
            self.assertNotEqual(result.returncode, 0, result.stdout)
            self.assertIn("failed to compile definition", result.stdout)
            self.assertIn("selectedNat", result.stdout)

    def test_skip_build_rejects_changed_dependency_even_with_preserved_mtime(self):
        with lean_fixture_project() as project:
            dependency = project / "Fixture/Dependency.lean"
            dependency.parent.mkdir()
            dependency.write_text("def dependencyValue : Nat := 0\n")
            (project / "Fixture.lean").write_text(
                "import Fixture.Dependency\ndef fixtureValue : Nat := dependencyValue\n"
            )
            self.assertEqual(run_audit(["Fixture"], build=True), [])
            old = dependency.stat()
            dependency.write_text("def dependencyValue : Nat := 1\n")
            os.utime(dependency, ns=(old.st_atime_ns, old.st_mtime_ns))
            with redirect_stderr(io.StringIO()), self.assertRaisesRegex(
                RuntimeError, "stale or missing"
            ):
                run_audit(["Fixture"], build=False)
            self.assertEqual(run_audit(["Fixture"], build=True), [])
            (project / ".lake/build/lib/lean/Fixture.olean").unlink()
            with redirect_stderr(io.StringIO()), self.assertRaisesRegex(
                RuntimeError, "stale or missing"
            ):
                run_audit(["Fixture"], build=False)
