#!/usr/bin/env python3
"""Check enforceable EFG architecture and lifecycle invariants.

This is intentionally a source-graph check rather than a Lean parser. It
guards the documented module register, explicit import-only facade lifecycle,
governed facade closures, root aggregate boundary, and dependency direction.
Lean elaboration and placeholder checks remain separate CI steps.
"""

from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path
import re
import sys

if __package__:
    from .check_lean_placeholders import strip_comments_and_strings as strip_lean_comments_and_strings
else:
    from check_lean_placeholders import strip_comments_and_strings as strip_lean_comments_and_strings


ROOT = Path(__file__).resolve().parents[1]
REGISTER = Path("docs/design/efg-module-status.md")
EFG_PREFIX = "EconCSLib.GameTheory.ExtensiveGame."
REMOVED_MODULE_PATHS = {EFG_PREFIX + "Play"}
IMPORT_RE = re.compile(
    r"^[ \t]*(?:(?:public|meta|private)\s+)*import\s+(?:all\s+)?(EconCSLib(?:\.[A-Za-z0-9_]+)*)[ \t]*$",
    re.MULTILINE,
)
STATUSES = {"Canonical", "Internal", "Frontend", "Historical", "Experimental"}


@dataclass(frozen=True)
class StatusRow:
    module: str
    status: str
    responsibility: str


def read_status_rows(path: Path) -> tuple[dict[str, StatusRow], list[str]]:
    rows: dict[str, StatusRow] = {}
    errors = []
    for line_no, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        if not line.startswith("| `EconCSLib."):
            continue
        cells = [field.strip() for field in line.strip("|").split("|")]
        if len(cells) != 3 or cells[1] not in STATUSES or not cells[2]:
            errors.append(f"{path}:{line_no}: invalid lifecycle entry")
            continue
        name = cells[0].strip("`")
        if name in rows:
            errors.append(f"{path}:{line_no}: duplicate module {name}")
        rows[name] = StatusRow(name, cells[1], cells[2])
    return rows, errors


def read_module_register() -> list[tuple[str, str, Path]]:
    rows, errors = read_status_rows(ROOT / REGISTER)
    if errors or rows.keys() != in_scope_modules(ROOT):
        raise ValueError("invalid or incomplete EFG register, run check_efg_governance.py")
    return [(m, row.status, module_path(m, ROOT)) for m, row in rows.items()]


def module_name(path: Path, root: Path) -> str | None:
    relative = path.relative_to(root)
    if relative == Path("EconCSLib.lean"):
        return "EconCSLib"
    if not relative.parts or relative.parts[0] != "EconCSLib":
        return None
    return ".".join(relative.with_suffix("").parts)


def module_path(module: str, root: Path) -> Path:
    if module == "EconCSLib":
        return root / "EconCSLib.lean"
    return root / Path(*module.split(".")).with_suffix(".lean")


def in_scope_modules(root: Path) -> set[str]:
    paths = list((root / "EconCSLib/GameTheory/ExtensiveGame").rglob("*.lean"))
    paths += [root / "EconCSLib/Math/DependentFiber.lean"]
    paths += [root / "EconCSLib/GameTheory/GameForm.lean"]
    paths += list((root / "EconCSLib/GameTheory/GameForm").rglob("*.lean"))
    paths += [root / "EconCSLib/Math/Probability/JointPrefixes.lean"]
    paths += [root / "EconCSLib/Math/Probability/KernelInvariant.lean"]
    paths += list((root / "EconCSLib/Math/Probability/PMF").rglob("*.lean"))
    paths += [root / "EconCSLib/Math/Probability/FiniteLaw.lean"]
    paths += list((root / "EconCSLib/Math/Probability/FiniteLaw").rglob("*.lean"))
    paths += [root / "EconCSLib/Math/Probability/Effective.lean"]
    paths += list((root / "EconCSLib/Math/Probability/Effective").rglob("*.lean"))
    paths += [root / "EconCSLib/Math/Probability/FiniteMarkovChain.lean"]
    paths += list(
        (root / "EconCSLib/Math/Probability/FiniteMarkovChain").rglob("*.lean")
    )
    paths += [root / "EconCSLib/Math/Probability/RationalIntervalUnion.lean"]
    paths += list(
        (root / "EconCSLib/Math/Probability/RationalIntervalUnion").rglob("*.lean")
    )
    return {
        name
        for path in paths
        if path.is_file() and (name := module_name(path, root)) is not None
    }


def local_import_graph(root: Path) -> tuple[dict[str, set[str]], list[str]]:
    graph: dict[str, set[str]] = {}
    errors: list[str] = []
    # Traverse only repository-owned Lean sources. Filtering `.lake` after a
    # repository-wide `rglob` is too late: the glob has already descended into
    # Mathlib and every cached dependency before the filter sees each path.
    paths = [root / "EconCSLib.lean"]
    paths.extend((root / "EconCSLib").rglob("*.lean"))
    for path in paths:
        if not path.is_file():
            continue
        module = module_name(path, root)
        if module is None:
            continue
        imports = set(IMPORT_RE.findall(strip_lean_comments_and_strings(path.read_text(encoding="utf-8"))))
        graph[module] = imports
    for importer, imports in graph.items():
        for imported in imports:
            if imported.startswith("EconCSLib") and imported not in graph:
                errors.append(
                    f"{module_path(importer, root)}: unresolved local import {imported}"
                )
    return graph, errors


def closure(graph: dict[str, set[str]], entry: str) -> set[str]:
    visited: set[str] = set()
    pending = list(graph[entry])
    while pending:
        module = pending.pop()
        if module in visited or module not in graph:
            continue
        visited.add(module)
        pending.extend(graph[module])
    return visited


def import_cycle(
    graph: dict[str, set[str]], modules: set[str]
) -> list[str] | None:
    """Return one in-scope import cycle, including the repeated endpoint."""

    state: dict[str, int] = {}
    path: list[str] = []

    def visit(module: str) -> list[str] | None:
        state[module] = 1
        path.append(module)
        for imported in sorted(graph.get(module, set())):
            if imported not in modules:
                continue
            if state.get(imported, 0) == 1:
                start = path.index(imported)
                return path[start:] + [imported]
            if state.get(imported, 0) == 0:
                found = visit(imported)
                if found is not None:
                    return found
        path.pop()
        state[module] = 2
        return None

    for module in sorted(modules):
        if state.get(module, 0) == 0:
            found = visit(module)
            if found is not None:
                return found
    return None


OBSERVED = EFG_PREFIX + "Observed."
CONTROLLED = OBSERVED + "Controlled."
WINNING = EFG_PREFIX + "Winning."
WINNING_ADAPTERS = {WINNING + "BasicCompat", WINNING + "DeterminacyCompat"}
OBSERVED_CHANCE = EFG_PREFIX + "Execution.Discrete.ObservedChance"


def controlled_core(module: str) -> bool:
    """The payoff-free layer excludes adapters back to observed games with payoffs."""
    return module == OBSERVED + "Controlled" or (
        module.startswith(CONTROLLED) and not module.startswith(CONTROLLED + "Compat.")
    )


# Keep narrow imports usable without the stronger hypotheses of adjacent layers.
CONTROLLED_EXCLUSIONS = {
    CONTROLLED + "Infrastructure.Recall": {
        CONTROLLED + "Infrastructure.Finite", EFG_PREFIX + "Execution.Length",
        CONTROLLED + "Semantics",
    },
    CONTROLLED + "Morphism.Core": {
        CONTROLLED + "Infrastructure.Subgame", CONTROLLED + "Infrastructure.Recall",
        CONTROLLED + "Infrastructure.Finite", EFG_PREFIX + "Execution.Length",
        CONTROLLED + "Semantics", CONTROLLED + "Law",
    },
    CONTROLLED + "Law.Discrete": {
        CONTROLLED + "Law", EFG_PREFIX + "Execution.InfiniteTrajectory",
        EFG_PREFIX + "Execution.Objective", "EconCSLib.Math.Probability.FiniteLaw.Measure",
    },
}
STRUCTURAL_CORE = EFG_PREFIX + "Interface.StructuralCore"
FINITE = EFG_PREFIX + "Interface.Execution.Finite"
STRUCTURAL_IMPORTS = {
    EFG_PREFIX + name for name in (
        "Structural.Basic", "Structural.History", "Structural.Reachability",
        "Execution.CompletePlay", "Observed.Controlled",
        "Observed.Controlled.Infrastructure.WellFormed",
    )
}
INTERFACE = EFG_PREFIX + "Interface."
# Direct parents within Interface. Leaf imports are constrained transitively below.
FACADE_PARENTS = {
    "Core": set(),
    "Objective": {"Core"},
    "Winning": {"Objective"},
    "Winning.Stochastic": {"Winning", "Execution.Infinite"},
    "Execution.Infinite": {"Execution.Finite"},
    "Execution.Analytic": {"Execution.Infinite"},
    "Relations.Discrete": {"Execution.Finite"},
    "Preservation": set(),
    "Equilibrium.Discrete": {"Relations.Discrete"},
    "Equilibrium.Analytic": {"Equilibrium.Discrete", "Execution.Analytic"},
    "Compilation.Discrete": {"Equilibrium.Discrete"},
    "Restart": {"Equilibrium.Analytic"},
}
ANALYTIC = {"Execution.Analytic", "Equilibrium.Analytic", "Restart"}
PATH_LAWS = ANALYTIC | {"Execution.Infinite", "Winning.Stochastic"}
OPT_IN = {INTERFACE + name for name in FACADE_PARENTS} | {
    OBSERVED_CHANCE,
    EFG_PREFIX + "BehaviorStrategy",
    EFG_PREFIX + "Execution.InfiniteTrajectory",
    EFG_PREFIX + "Execution.Objective",
    "EconCSLib.GameTheory.GameForm.LimitSPE",
    "EconCSLib.Math.Probability.FiniteLaw.Measure",
    "EconCSLib.Math.Probability.JointPrefixes",
    "EconCSLib.Math.Probability.KernelInvariant",
    "EconCSLib.Math.Probability.PMF.ToMeasure",
    "EconCSLib.Math.Probability.Effective.Analytic",
    "EconCSLib.Math.Probability.Effective.Semantics",
    "EconCSLib.Math.Probability.Effective.UniformSemantics",
    "EconCSLib.Math.Probability.RationalIntervalUnion.Volume",
}


def run(root: Path) -> list[str]:
    """Check registry, facades and dependency direction on the integrated surface."""
    rows, errors = read_status_rows(root / REGISTER)
    scoped = in_scope_modules(root)
    for name in sorted(scoped ^ rows.keys()):
        errors.append(f"lifecycle register and source disagree on {name}")
    graph, issues = local_import_graph(root)
    errors.extend(issues)
    cycle = import_cycle(graph, set(graph))
    if cycle:
        errors.append("import cycle: " + " -> ".join(cycle))
    for name in sorted(REMOVED_MODULE_PATHS & graph.keys()):
        errors.append(f"retired module reintroduced: {name}")
    facades = [STRUCTURAL_CORE, FINITE]
    facades.extend(sorted(m for m in scoped if m.startswith(INTERFACE) and m not in facades))
    for suffix in ("Morphism", "Infrastructure"):
        if CONTROLLED + suffix in graph:
            facades.append(CONTROLLED + suffix)
    for facade in facades:
        if facade not in graph:
            errors.append(f"missing facade {facade}")
            continue
        source = module_path(facade, root).read_text(encoding="utf-8")
        # A Lean module header is allowed only before the imports.
        stripped = strip_lean_comments_and_strings(source)
        body = re.sub(r"\A\s*module[ \t]*\n", "", stripped)
        if facade.startswith(INTERFACE) and facade not in {STRUCTURAL_CORE, FINITE}:
            suffix = facade.removeprefix(INTERFACE)
            parents = {m.removeprefix(INTERFACE) for m in graph[facade] if m.startswith(INTERFACE)}
            if FACADE_PARENTS.get(suffix) != parents:
                errors.append(f"unexpected facade parents of {facade}: {sorted(parents)}")
            if body == stripped or not graph[facade] or any(
                match[0].split() != ["public", "import", match[1]]
                for match in IMPORT_RE.finditer(body)
            ):
                errors.append(f"{facade} requires a module header and plain public imports")
        if IMPORT_RE.sub("", body).strip():
            errors.append(f"{facade} must contain only project imports")
    if errors:
        return errors

    structural = closure(graph, STRUCTURAL_CORE)
    if structural != STRUCTURAL_IMPORTS:
        errors.append(f"structural dependency change: {sorted(structural ^ STRUCTURAL_IMPORTS)}")

    finite = closure(graph, FINITE)
    expected = {
        m for m in scoped if m.startswith(EFG_PREFIX + "Execution.") and m not in OPT_IN
    } | {EFG_PREFIX + "Basic"} | {
        m for m in scoped if m.startswith(EFG_PREFIX + "Structural.")
    }
    actual = {m for m in finite if m.startswith(EFG_PREFIX)}
    if actual != expected:
        errors.append(f"finite execution dependency change: {sorted(actual ^ expected)}")

    for leaf, excluded in CONTROLLED_EXCLUSIONS.items():
        if leaf in graph:
            for dep in sorted(closure(graph, leaf) & excluded):
                errors.append(f"unexpected dependency of {leaf}: {dep}")

    stable = closure(graph, "EconCSLib")
    if FINITE not in graph["EconCSLib"]:
        errors.append(f"root must import {FINITE}")
    for name in sorted(stable | finite):
        if name in OPT_IN or name.startswith((
            EFG_PREFIX + "Relations.", EFG_PREFIX + "Compiler.", EFG_PREFIX + "FOSG.",
            EFG_PREFIX + "Simulation.", WINNING, OBSERVED, "EconCSLib.Examples", "EconCSLib.OpenProblem",
        )):
            errors.append(f"opt-in dependency in stable surface: {name}")
    for module in sorted(scoped):
        deps = closure(graph, module)
        if module.startswith(INTERFACE):
            tier = module.removeprefix(INTERFACE)
            for dep in sorted(deps):
                leaf = dep.removeprefix(EFG_PREFIX)
                if ((leaf.startswith(("Compiler.", "FOSG.")) and tier != "Compilation.Discrete")
                        or (leaf.startswith(("Simulation.Equilibrium.", "Simulation.Continuation."))
                            and leaf != "Simulation.Continuation.Path"
                            and tier not in {"Equilibrium.Analytic", "Restart"})
                        or (leaf.startswith("Simulation.Restart.") and tier != "Restart")
                        or (leaf.startswith("Simulation.") and tier not in ANALYTIC)
                        or (leaf == "Execution.InfiniteTrajectory" and tier not in PATH_LAWS)
                        or (dep == CONTROLLED + "Law"
                            and tier not in PATH_LAWS and tier != "Preservation")
                        or (dep == "EconCSLib.Math.Probability.FiniteLaw.Measure"
                            and tier not in PATH_LAWS)):
                    errors.append(f"unexpected dependency of {module}: {dep}")
        if controlled_core(module) or (module.startswith(WINNING) and module not in WINNING_ADAPTERS):
            for dep in sorted(deps):
                if (dep == OBSERVED_CHANCE or dep in WINNING_ADAPTERS
                        or (dep.startswith(OBSERVED) and not controlled_core(dep))):
                    errors.append(f"unexpected dependency of {module}: {dep}")
        if module.startswith("EconCSLib.Math."):
            if any(not d.startswith(("EconCSLib.Math.", "EconCSLib.Foundation.")) for d in deps):
                errors.append(f"domain dependency in {module}")
        if module.startswith("EconCSLib.GameTheory.GameForm"):
            if any(d.startswith(EFG_PREFIX) for d in deps):
                errors.append(f"game form depends on extensive games: {module}")
        if module.startswith(EFG_PREFIX + "Structural."):
            if any(not d.startswith(EFG_PREFIX + "Structural.") for d in deps):
                errors.append(f"nonstructural dependency in {module}")
        if any(d.startswith(("EconCSLib.Examples", "EconCSLib.OpenProblem")) for d in deps):
            errors.append(f"experimental dependency in {module}")
    return errors


if __name__ == "__main__":
    problems = run(ROOT)
    for problem in problems:
        print(problem, file=sys.stderr)
    if problems:
        sys.exit(1)
    print(f"EFG governance passed for {len(in_scope_modules(ROOT))} registered modules.")
