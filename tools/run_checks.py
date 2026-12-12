#!/usr/bin/env python3
"""Run every repo check. CI and local runs use this same command:

    python3 tools/run_checks.py

tools/check_*.py are checks (exit 0 = pass) and tools/test_*.py are unittest files.
A new check only needs the right file name to run in CI. check_compile.py needs
SPCOMP and SM_INCLUDE (see its docstring) and is skipped with a notice when
SPCOMP is unset, unless --require-compile is passed (CI does).
"""
from __future__ import annotations

import argparse
import os
import subprocess
import sys
from pathlib import Path

TOOLS = Path(__file__).resolve().parent


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--require-compile", action="store_true")
    args = parser.parse_args()

    scripts = sorted(TOOLS.glob("check_*.py")) + sorted(TOOLS.glob("test_*.py"))
    env = dict(os.environ, PYTHONDONTWRITEBYTECODE="1")
    failed = []
    for script in scripts:
        if script.name == "check_compile.py" and not os.environ.get("SPCOMP"):
            if args.require_compile:
                print(f"FAIL {script.name}: SPCOMP is not set")
                failed.append(script.name)
            else:
                print(f"SKIP {script.name}: SPCOMP is not set")
            continue
        result = subprocess.run(
            [sys.executable, str(script)], cwd=TOOLS.parent, env=env,
            capture_output=True, text=True, check=False,
        )
        if result.returncode == 0:
            print(f"PASS {script.name}")
            continue
        print(f"FAIL {script.name}")
        print((result.stdout + result.stderr).rstrip())
        failed.append(script.name)
    if failed:
        print(f"{len(failed)} check(s) failed: {', '.join(failed)}")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
