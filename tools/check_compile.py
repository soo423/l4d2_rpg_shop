#!/usr/bin/env python3
"""Compile RPG_SHOP_Su_In.sp and fail on any error or any new compiler warning.

Warnings that already exist are listed per file and warning number in
tools/compile_warning_baseline.json. A change may remove warnings but may not add
one. Warning 253 (implicit int to float) is how `#define X 5` passed to
CreateTimer() shows up: the int bits are read as a float and the timer fires at
once. Fix the code, or lower the baseline with --update-baseline after fixing.

    SPCOMP=/path/to/spcomp64 SM_INCLUDE=/path/to/include python3 tools/check_compile.py
"""
from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import tempfile
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ENTRY = "RPG_SHOP_Su_In.sp"
BASELINE = ROOT / "tools" / "compile_warning_baseline.json"
WARNING_RE = re.compile(r"^(?P<file>.+?)\(\d+\) : warning (?P<code>\d+):", re.MULTILINE)
ERROR_RE = re.compile(r"^.+\(\d+\) : (?:fatal )?error \d+:.*$", re.MULTILINE)


def compile_output(spcomp: str, include_dirs: list[str]) -> tuple[int, str]:
    with tempfile.TemporaryDirectory() as tmp:
        command = [spcomp, ENTRY, f"-o{Path(tmp) / 'out.smx'}"]
        command += [f"-i{path}" for path in include_dirs]
        result = subprocess.run(
            command, cwd=ROOT, capture_output=True, text=True, check=False
        )
    return result.returncode, result.stdout + result.stderr


def warning_counts(output: str) -> Counter[str]:
    return Counter(
        f"{Path(m['file']).as_posix()}|{m['code']}" for m in WARNING_RE.finditer(output)
    )


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--update-baseline", action="store_true")
    args = parser.parse_args()

    spcomp = os.environ.get("SPCOMP")
    if not spcomp:
        print("SPCOMP is not set: set SPCOMP (and SM_INCLUDE) to run the compile check.")
        return 2
    include_dirs = [p for p in os.environ.get("SM_INCLUDE", "").split(os.pathsep) if p]

    code, output = compile_output(spcomp, include_dirs)
    errors = ERROR_RE.findall(output)
    if code != 0 or errors:
        print("\n".join(errors) or output)
        print("compile failed: fix the errors above.")
        return 1

    counts = warning_counts(output)
    if args.update_baseline:
        BASELINE.write_text(json.dumps(dict(sorted(counts.items())), indent=1) + "\n")
        print(f"baseline written: {sum(counts.values())} warnings")
        return 0

    baseline = json.loads(BASELINE.read_text())
    grew = {k: (baseline.get(k, 0), v) for k, v in counts.items() if v > baseline.get(k, 0)}
    for key, (was, now) in sorted(grew.items()):
        path, warning = key.rsplit("|", 1)
        print(f"new compiler warning {warning} in {path}: {was} -> {now}")
        for m in WARNING_RE.finditer(output):
            if m["code"] == warning and Path(m["file"]).as_posix() == path:
                line = output[m.start() : output.index("\n", m.start())]
                print(f"  {line}")
    if grew:
        print("Fix the new warning(s). The compiler message names the line.")
        return 1
    print(f"compile check passed ({sum(counts.values())} known warnings, none new)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
