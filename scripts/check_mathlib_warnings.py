#!/usr/bin/env python3
"""Build all library modules and reject deprecations and legacy imports.

Lake replays warnings for cached targets. Include optional modules explicitly
so they stay covered without adding them to the stable aggregate import.
"""

from __future__ import annotations

from pathlib import Path
import re
import subprocess
import sys


ROOT = Path(__file__).resolve().parents[1]
ANSI = re.compile(r"\x1b\[[0-9;]*m")
DEPRECATION = re.compile(r"\bdeprecated\b", re.IGNORECASE)
LEGACY_IMPORT = "designed for use with the module system"


def targets(root: Path) -> list[str]:
    sources = sorted((root / "EconCSLib").rglob("*.lean"))
    return ["EconCSLib", *(".".join(p.relative_to(root).with_suffix("").parts) for p in sources)]


def diagnostics(output: str) -> tuple[set[str], set[str]]:
    """Count a diagnostic once, even if several Lake targets replay it."""
    deprecated, imports = set(), set()
    for line in ANSI.sub("", output).splitlines():
        if not line.startswith("warning: "):
            continue
        if DEPRECATION.search(line):
            deprecated.add(line)
        if LEGACY_IMPORT in line:
            imports.add(line)
    return deprecated, imports


def main() -> int:
    modules = targets(ROOT)
    build = subprocess.run(
        ["lake", "build", *modules], cwd=ROOT, text=True,
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
    )
    sys.stdout.write(build.stdout)
    if build.returncode:
        return build.returncode
    deprecated, imports = diagnostics(build.stdout)
    print(f"{len(modules)} modules, {len(deprecated)} deprecations, "
          f"{len(imports)} legacy imports.")
    if deprecated or imports:
        for diagnostic in sorted(deprecated | imports):
            print(diagnostic, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
