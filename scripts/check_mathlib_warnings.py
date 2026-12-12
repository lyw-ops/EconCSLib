#!/usr/bin/env python3
"""Check Lean sources, Lake diagnostics and both style linters across the library."""

from __future__ import annotations

from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory
import tomllib

if __package__:
    from . import check_lean_placeholders as lean
else:
    import check_lean_placeholders as lean


ROOT = Path(__file__).resolve().parents[1]
ANSI = re.compile(r"\x1b\[[0-9;]*m")
# Direct Lean emits the location first. Canonicalize to Lake's spelling before
# deduplication and before applying the narrowly scoped open-answer rule.
LEAN_LOCATION = re.compile(r"(.+?:\d+:\d+:) (warning|info):(.*)")
OPEN_PROBLEM = re.compile(
    r"warning: EconCSLib/OpenProblem/[\w/]+\.lean:\d+:\d+: declaration uses `sorry`"
)
FORBIDDEN = {
    "set_option", "nolint", "native_decide", "withOptions", "modifyOptions",
    "withCurrHeartbeats", "withRecDepth",
}
LIMITS = {"maxHeartbeats", "maxRecDepth", "maxSynthPendingDepth"}
OPTION_SETTER = re.compile(
    r"(?:^|\.)(?:Options|KVMap|Option|linter(?:\.\w+)*|maxHeartbeats|maxRecDepth|"
    r"maxSynthPendingDepth|warningAsError)\.set\w*$"
)
CODE_LINE_LIMIT = 10_000
DIAGNOSTICS = {"check", "eval", "print", "reduce", "guard_msgs", "lint",
               "check_failure", "exit", "synth"}


def targets(root: Path) -> list[str]:
    sources = sorted((root / "EconCSLib").rglob("*.lean"))
    return ["EconCSLib", *(".".join(p.relative_to(root).with_suffix("").parts) for p in sources)]


def source_violations(path: Path, root: Path) -> list[str]:
    """Skip comments and literal strings, including in the standalone regression tests."""
    relative = path.relative_to(root)
    try:
        text = path.read_text(encoding="utf-8")
        tokens = lean.tokenize(text)
    except (OSError, UnicodeError, lean.LexError) as exc:
        return [f"{relative}: {exc}"]
    errors = []
    if text.count("\n") >= CODE_LINE_LIMIT:
        # Preserve literal spans (including multi-line strings), skipping comment trivia.
        code_lines = set()
        line, end = 1, 0
        for token in tokens:
            line += text.count("\n", end, token.start)
            end = token.end
            parts = text[token.start:end].split("\n")
            code_lines.update(line + i for i, part in enumerate(parts) if part.strip())
            line += len(parts) - 1
        if len(code_lines) > CODE_LINE_LIMIT:
            errors.append(f"{relative}: exceeds {CODE_LINE_LIMIT} non-comment code lines")
    # CI metaprograms register/read linter options, inspect quoted names such as
    # `sorryAx and recurse over syntax. The common prohibitions still apply.
    tool = relative.parts[:2] == ("scripts", "ci")
    previous = penultimate = ""
    for token in tokens:
        value = token.value
        name = lean.identifier_tail(value)
        # Lean.Parser.Module.import allows "all" between import and the name.
        importing = previous == "import" or (penultimate == "import" and previous == "all")
        whole_mathlib = value == "Mathlib" or (
            value == "«Mathlib»" and not text.startswith(".", token.end)
        )
        if (name in FORBIDDEN or OPTION_SETTER.search(value)
                or value in {"axiom", "axioms", "unsafe", "opaque", "extern"}
                or (importing and whole_mathlib)
                or (previous == "#" and value in DIAGNOSTICS)
                or (not tool and (name in LIMITS or value.startswith("linter.")
                                  or value == "partial"))
                or (tool and previous != "`" and name in {"sorry", "admit", "sorryAx"})
                or (tool and name in {"setBool", "setNat", "setString"})):
            line, column = lean.line_col(text, token.start)
            errors.append(f"{relative}:{line}:{column}: disallowed Lean token {value}")
        penultimate, previous = previous, value
    if not tool and any(marker in text for marker in ("sorry", "admit")):
        errors.extend(lean.check_file(path, root))
    return errors


def configuration_violations(root: Path) -> list[str]:
    """Keep the project-wide baseline intact, including opt-in libraries."""
    config = tomllib.loads((root / "lakefile.toml").read_text(encoding="utf-8"))
    baseline = {
        "pp": {"unicode": {"fun": True}},
        "relaxedAutoImplicit": False,
        "weak": {"linter": {"mathlibStandardSet": True}},
        "maxSynthPendingDepth": 3,
    }
    errors = []
    if config.get("requiresModuleSystem") is not True or config.get("leanOptions") != baseline:
        errors.append("lakefile.toml: preserve the Lean module and Mathlib style settings")
    libs = config.get("lean_lib", [])
    # The last matching library owns a module. The narrower root must come last.
    if [lib["name"] for lib in libs] != [
        "EconCSLib", "EconCSLib.OpenProblem", "EconCSLibLinters"
    ]:
        errors.append("lakefile.toml: check the stable and open-problem library roots")
    for lib in libs:
        if lib["name"] != "EconCSLibLinters" and lib.get("plugins") != ["EconCSLibLinters:shared"]:
            errors.append(f"{lib['name']}: the long-proof plugin is required")
        if lib["name"] == "EconCSLibLinters" and (
            lib.get("roots") != ["EconCSLibLinters"] or lib.get("srcDir") != "scripts/ci"
        ):
            errors.append("lakefile.toml: unexpected linter plugin source")
        expected = {"warningAsError": True} if lib["name"] == "EconCSLib" else {}
        if lib.get("leanOptions", {}) != expected:
            errors.append(f"{lib['name']}: unexpected compiler or linter overrides")
    for section in [config, *libs]:
        if section.get("moreLeanArgs") or section.get("weakLeanArgs"):
            errors.append("lakefile.toml: do not override flags with additional Lean arguments")
    for name in ("nolints-style.txt", "nolints.json"):
        path = root / "scripts" / name
        if path.exists() and path.read_text(encoding="utf-8").strip() not in ("", "[]"):
            errors.append(f"{name}: linter exceptions are not allowed")
    return errors


def diagnostics(output: str) -> tuple[set[str], set[str]]:
    """Deduplicate cached replays, keeping all unexpected warnings and Lean suggestions."""
    unexpected, open_problems = set(), set()
    for line in ANSI.sub("", output).splitlines():
        line = line.strip().replace("\\", "/")
        if not line.startswith(("warning:", "info:")) and (match := LEAN_LOCATION.fullmatch(line)):
            location, severity, message = match.groups()
            line = f"{severity}: {location}{message}"
        if OPEN_PROBLEM.fullmatch(line):
            open_problems.add(line)
        elif line.startswith(("warning:", "info: EconCSLib/", "info: EconCSLib.lean:")):
            unexpected.add(line)
    return unexpected, open_problems


def run(command: list[str], *, building: bool = False) -> int:
    result = subprocess.run(
        command, cwd=ROOT, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
    )
    sys.stdout.write(result.stdout)
    if result.returncode:
        return result.returncode
    unexpected, open_problems = diagnostics(result.stdout)
    if building:
        print(f"{len(command) - 2} modules, {len(unexpected)} unexpected diagnostics, "
              f"{len(open_problems)} open-problem placeholders.")
    elif open_problems:
        unexpected.update(open_problems)
    if unexpected:
        print("\n".join(sorted(unexpected)), file=sys.stderr)
        return 1
    return 0


def lint_declarations(modules: list[str]) -> int:
    """Lint the union of all modules once, without changing any public aggregate."""
    build = ROOT / ".lake/build/lib/lean"
    # runLinter locates the package by the first component of the module name.
    with TemporaryDirectory(prefix="StyleAudit", dir=build / "EconCSLib") as directory:
        source = Path(directory) / "All.lean"
        source.write_text("module\n" + "".join(f"public import {m}\n" for m in modules),
                          encoding="utf-8")
        module = ".".join(source.relative_to(build).with_suffix("").parts)
        code = run(["lake", "env", "lean", "-DwarningAsError=true", f"--root={build}", "-o",
                    str(source.with_suffix(".olean")), str(source)])
        return code or run(["lake", "exe", "runLinter", "--no-build", module])


def main() -> int:
    errors = configuration_violations(ROOT)
    modules = targets(ROOT)
    sources = [ROOT.joinpath(*m.split(".")).with_suffix(".lean") for m in modules]
    for directory in (ROOT / "tests", ROOT / "scripts/ci"):
        sources.extend(sorted(directory.rglob("*.lean")))
    for path in sources:
        errors.extend(source_violations(path, ROOT))
    if errors:
        print("\n".join(errors), file=sys.stderr)
        return 1
    return (run(["lake", "build", *modules], building=True)
            or run(["lake", "exe", "lint-style", *modules])
            or lint_declarations(modules)
            or run(["lake", "env", "lean", "-DwarningAsError=true", "--run",
                    "scripts/ci/DeclarationAudit.lean", *modules]))


if __name__ == "__main__":
    sys.exit(main())
