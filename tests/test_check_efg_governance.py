"""Check the EFG import boundaries on a small, isolated source graph."""

from pathlib import Path
import re
from tempfile import TemporaryDirectory
import unittest

from scripts import check_efg_governance as checks


class EFGGovernanceTest(unittest.TestCase):
    def setUp(self):
        fixture = TemporaryDirectory()
        self.addCleanup(fixture.cleanup)
        self.root = Path(fixture.name)
        self.register = self.root / checks.REGISTER
        self.register.parent.mkdir(parents=True)
        self.analytic = checks.EFG_PREFIX + "Execution.InfiniteTrajectory"
        self.registry = set(checks.STRUCTURAL_IMPORTS)
        self.registry.update({
            checks.EFG_PREFIX + "Basic", checks.STRUCTURAL_CORE,
            checks.FINITE, self.analytic,
        })
        self.register.write_text("".join(
            f"| `{name}` | Canonical | Test |\n" for name in sorted(self.registry)
        ))
        for name in self.registry:
            self.write(name, "")
        self.write(checks.STRUCTURAL_CORE, "".join(
            f"import {name}\n" for name in sorted(checks.STRUCTURAL_IMPORTS)
        ))
        self.write(checks.FINITE, "".join(
            f"import {name}\n" for name in sorted(self.registry)
            if ".Observed." not in name and ".Interface." not in name and name != self.analytic
        ))
        self.write("EconCSLib", f"import {checks.FINITE}\n")
        self.assertEqual(checks.run(self.root), [])

    def write(self, name, text):
        target = checks.module_path(name, self.root)
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(text)

    def test_nested_comments_and_transitive_opt_in_import(self):
        carrier = checks.EFG_PREFIX + "Basic"
        self.write(carrier, f"/- /- note -/\nimport {self.analytic}\n-/\n")
        self.assertEqual(checks.run(self.root), [])
        self.write(carrier, f"public import {self.analytic}\n")
        self.assertIn(f"opt-in dependency in stable surface: {self.analytic}", checks.run(self.root))

    def test_import_all_opt_in(self):
        self.write(checks.EFG_PREFIX + "Basic", f"public import all {self.analytic}\n")
        self.assertIn(f"opt-in dependency in stable surface: {self.analytic}", checks.run(self.root))

    def test_observed_adapters_are_opt_in_and_one_way(self):
        game = checks.EFG_PREFIX + "Observed.Game"
        adapter = checks.CONTROLLED + "Compat.DiscreteLaw"
        controlled = checks.CONTROLLED + "Law.Discrete"
        middle = checks.CONTROLLED + "Intermediate"
        self.register.write_text("".join(
            f"| `{name}` | Canonical | Test |\n"
            for name in sorted(self.registry | {game, adapter, controlled, middle})
        ))
        self.write(game, "")
        self.write(controlled, f"import {middle}\n")
        self.write(middle, "")
        self.write(adapter, f"import {game}\nimport {controlled}\n")
        self.assertEqual(checks.run(self.root), [])
        self.write("EconCSLib", f"import {checks.FINITE}\nimport {game}\n")
        self.assertIn(f"opt-in dependency in stable surface: {game}", checks.run(self.root))
        self.write("EconCSLib", f"import {checks.FINITE}\n")
        self.write(middle, f"import {game}\n")
        self.assertIn(f"unexpected dependency of {controlled}: {game}", checks.run(self.root))
        self.write(adapter, f"import {game}\n")
        self.write(middle, f"import {adapter}\n")
        self.assertIn(f"unexpected dependency of {controlled}: {adapter}", checks.run(self.root))

    def test_controlled_leaf_import_boundaries(self):
        for leaf, excluded in checks.CONTROLLED_EXCLUSIONS.items():
            with self.subTest(leaf=leaf):
                middle = checks.CONTROLLED + "Intermediate"
                target = min(dep for dep in excluded if dep.startswith(checks.CONTROLLED))
                self.write(leaf, f"public import {middle}\n")
                self.write(middle, f"public import {target}\n")
                self.write(target, "")
                entries = self.registry | {leaf, middle, target}
                self.register.write_text("".join(
                    f"| `{name}` | Canonical | Test |\n" for name in sorted(entries)
                ))
                self.assertIn(f"unexpected dependency of {leaf}: {target}", checks.run(self.root))
                self.write(middle, "")
                self.assertEqual(checks.run(self.root), [])
                for module in entries - self.registry:
                    checks.module_path(module, self.root).unlink()

    def test_compilers_winning_fosg_and_simulation_stay_opt_in(self):
        group = {checks.EFG_PREFIX + name for name in (
            "Compiler.GameTreeOccurrenceObserved", "Winning.Basic", "FOSG.FOSG",
            "Simulation.Kernel.Arena", "Simulation.Presentation.Kernel.ProfileAssembly",
        )} | {
            "EconCSLib.Math.Probability.JointPrefixes",
            "EconCSLib.Math.Probability.KernelInvariant",
            "EconCSLib.Math.Probability.PMF.ToMeasure",
        }
        self.register.write_text("".join(
            f"| `{name}` | Canonical | Test |\n" for name in sorted(self.registry | group)
        ))
        for name in group:
            self.write(name, "")
        self.assertEqual(checks.run(self.root), [])
        for name in sorted(group):
            with self.subTest(module=name):
                self.write("EconCSLib", f"import {checks.FINITE}\npublic import {name}\n")
                self.assertIn(f"opt-in dependency in stable surface: {name}", checks.run(self.root))

    def test_winning_core_excludes_adapters_and_infrastructure_is_import_only(self):
        facade = checks.CONTROLLED + "Infrastructure"
        core = checks.EFG_PREFIX + "Winning.Basic"
        adapter = core + "Compat"
        self.register.write_text("".join(
            f"| `{name}` | Canonical | Test |\n"
            for name in sorted(self.registry | {facade, core, adapter})
        ))
        self.write(facade, f"module\npublic import {core}\n")
        self.write(core, "")
        self.write(adapter, f"import {core}\n")
        self.assertEqual(checks.run(self.root), [])
        self.write(facade, "def stray : Nat := 1\n")
        self.assertIn(f"{facade} must contain only project imports", checks.run(self.root))
        self.write(facade, f"public import {core}\n")
        self.write(adapter, "")
        self.write(core, f"import {adapter}\n")
        issues = checks.run(self.root)
        for name in (facade, core):
            self.assertIn(f"unexpected dependency of {name}: {adapter}", issues)

    def test_duplicate_status_row(self):
        self.register.write_text(self.register.read_text() * 2)
        self.assertTrue(any("duplicate module" in e for e in checks.run(self.root)))

    def test_payoff_dependency_inside_structural_history(self):
        self.write(checks.EFG_PREFIX + "Structural.History",
                   f"import {checks.EFG_PREFIX}Basic\n")
        self.assertTrue(any("structural dependency change" in e for e in checks.run(self.root)))

    def test_module_header_before_public_imports(self):
        facade = checks.module_path(checks.FINITE, self.root)
        imports = facade.read_text().replace("import ", "public import ")
        facade.write_text("/- copyright -/\nmodule\n\n" + imports)
        self.assertEqual(checks.run(self.root), [])
        for extra in ("module", "def stray : Nat := 1", "import Mathlib"):
            facade.write_text("module\n" + imports + extra + "\n")
            self.assertTrue(any("must contain only" in e for e in checks.run(self.root)))

    def test_declaration_in_import_only_facade(self):
        facade = checks.module_path(checks.FINITE, self.root)
        facade.write_text(facade.read_text() + "def stray : Nat := 1\n")
        self.assertTrue(any("must contain only" in e for e in checks.run(self.root)))

    def test_private_import_in_interface(self):
        facade = checks.EFG_PREFIX + "Interface.Core"
        self.register.write_text(self.register.read_text() + f"| `{facade}` | Canonical | Test |\n")
        self.write(facade, f"module\npublic import {checks.EFG_PREFIX}Basic\n")
        self.assertEqual(checks.run(self.root), [])
        for prefix in ("import", "public import all", "public meta import"):
            with self.subTest(prefix=prefix):
                self.write(facade, f"module\n{prefix} {checks.EFG_PREFIX}Basic\n")
                self.assertTrue(any("public import" in e for e in checks.run(self.root)))

    def test_discrete_facade_rejects_indirect_path_law(self):
        facade = checks.EFG_PREFIX + "Interface.Relations.Discrete"
        helper = checks.EFG_PREFIX + "Relations.Discrete.Morphism"
        self.register.write_text(self.register.read_text() + "".join(
            f"| `{name}` | Canonical | Test |\n" for name in (facade, helper)
        ))
        self.write(facade, f"module\npublic import {checks.FINITE}\npublic import {helper}\n")
        self.write(helper, "")
        self.assertEqual(checks.run(self.root), [])
        self.write(helper, f"import {self.analytic}\n")
        self.assertIn(f"unexpected dependency of {facade}: {self.analytic}", checks.run(self.root))
        self.write(helper, "")
        self.write(facade, f"module\npublic import {helper}\n")
        self.assertTrue(any("facade parents" in e for e in checks.run(self.root)))

    def test_preservation_excludes_restart_and_compilers(self):
        compiler = checks.EFG_PREFIX + "Compiler.GameTreeObserved"
        helper = checks.EFG_PREFIX + "Simulation.Restart.Core"
        for name in (helper, compiler):
            self.write(name, "")
        self.write(helper, f"public import {compiler}\n")
        facade = checks.EFG_PREFIX + "Interface.Preservation"
        self.register.write_text(self.register.read_text() + "".join(
            f"| `{name}` | Canonical | Test |\n" for name in (facade, helper, compiler)
        ))
        self.write(facade, f"module\npublic import {helper}\n")
        errors = checks.run(self.root)
        self.assertIn(f"unexpected dependency of {facade}: {compiler}", errors)
        self.assertIn(f"unexpected dependency of {facade}: {helper}", errors)

    def test_installed_interfaces(self):
        installed = checks.in_scope_modules(checks.ROOT)
        for name in checks.FACADE_PARENTS:
            self.assertIn(checks.INTERFACE + name, installed)

    def test_analytic_execution_excludes_conditioning(self):
        infinite = checks.INTERFACE + "Execution.Infinite"
        execution = checks.INTERFACE + "Execution.Analytic"
        path = checks.EFG_PREFIX + "Simulation.Continuation.Path"
        conditioning = checks.EFG_PREFIX + "Simulation.Continuation.Conditioning"
        self.register.write_text(self.register.read_text() + "".join(
            f"| `{name}` | Canonical | Test |\n"
            for name in (infinite, execution, path, conditioning)
        ))
        self.write(infinite, f"module\npublic import {checks.FINITE}\n")
        self.write(execution, f"module\npublic import {infinite}\npublic import {path}\n")
        self.write(path, "")
        self.write(conditioning, "")
        self.assertEqual(checks.run(self.root), [])
        self.write(path, f"import {conditioning}\n")
        error = f"unexpected dependency of {execution}: {conditioning}"
        self.assertIn(error, checks.run(self.root))

    def test_unregistered_interface_is_rejected(self):
        unknown = checks.INTERFACE + "Unregistered"
        self.register.write_text(self.register.read_text() + f"| `{unknown}` | Canonical | Test |\n")
        self.write(unknown, f"module\npublic import {checks.EFG_PREFIX}Basic\n")
        self.assertIn(f"unexpected facade parents of {unknown}: []", checks.run(self.root))

    def test_controlled_measure_contract_is_opt_in(self):
        core = checks.INTERFACE + "Core"
        contracts = checks.INTERFACE + "Preservation"
        helper = checks.CONTROLLED + "Intermediate"
        law = checks.CONTROLLED + "Law"
        self.register.write_text(self.register.read_text() + "".join(
            f"| `{name}` | Canonical | Test |\n" for name in (core, contracts, helper, law)
        ))
        self.write(core, f"module\npublic import {checks.EFG_PREFIX}Basic\n")
        self.write(contracts, f"module\npublic import {helper}\n")
        self.write(helper, f"public import {law}\n")
        self.write(law, "")
        self.assertEqual(checks.run(self.root), [])
        self.write(core, f"module\npublic import {helper}\n")
        self.assertIn(f"unexpected dependency of {core}: {law}", checks.run(self.root))

    def test_import_witnesses_cover_the_narrow_clients(self):
        # Only the 'for name' loops concern declarations visible at a higher tier.
        # The 'for reserved' loops protect retired, private or deferred names.
        def names(path):
            text = checks.strip_lean_comments_and_strings(path.read_text(encoding="utf-8"))
            result = set()
            for block in re.findall(r"for name in \[(.*?)\] do", text, re.DOTALL):
                for entry in block.split(","):
                    name = re.sub(r"\s*\+\+\s*", ".", entry.replace("`", "").strip())
                    self.assertRegex(name, r"^[A-Za-z0-9_.]+$", str(path))
                    result.add(name)
            return result

        examples = checks.ROOT / "EconCSLib/Examples/ExtensiveGame"
        clients = [*examples.glob("*ImportBoundary.lean"), checks.ROOT / "tests/ObservedFiniteClients.lean"]
        expected = set().union(*(names(path) for path in clients))
        self.assertTrue(expected)
        self.assertEqual(names(checks.ROOT / "tests/InterfaceImportWitnesses.lean"), expected)
