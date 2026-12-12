#!/usr/bin/env python3
"""Fail when a .sp/.inc file is not reachable from RPG_SHOP_Su_In.sp.

An unreachable source file is never compiled, so it silently drifts from the
live copy and gets copied or edited by mistake. Delete it, or #include it from
RPG_SHOP_Su_In.sp (or from a file it includes).
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ENTRY = ROOT / "RPG_SHOP_Su_In.sp"
SOURCE_SUFFIXES = {".sp", ".inc"}
INCLUDE_RE = re.compile(r'^\s*#(?:try)?include\s+"([^"]+)"', re.MULTILINE)


def resolve(including: Path, name: str) -> Path | None:
    for base in (ROOT, including.parent):
        candidate = (base / name).resolve()
        if candidate.is_file():
            return candidate
    return None


def reachable_sources() -> set[Path]:
    seen: set[Path] = set()
    pending = [ENTRY.resolve()]
    while pending:
        current = pending.pop()
        if current in seen:
            continue
        seen.add(current)
        text = current.read_text(encoding="utf-8", errors="replace")
        for name in INCLUDE_RE.findall(text):
            target = resolve(current, name)
            if target is not None:
                pending.append(target)
    return seen


def all_sources() -> set[Path]:
    return {
        path.resolve()
        for path in ROOT.rglob("*")
        if path.suffix in SOURCE_SUFFIXES and ".git" not in path.parts
    }


def main() -> int:
    orphans = sorted(all_sources() - reachable_sources())
    for path in orphans:
        rel = path.relative_to(ROOT).as_posix()
        print(
            f"orphan source: {rel} is not included from {ENTRY.name}. "
            f"Delete it, or #include it from {ENTRY.name}."
        )
    if orphans:
        return 1
    print("orphan source check passed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
