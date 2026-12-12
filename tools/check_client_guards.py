#!/usr/bin/env python3
"""Fail when a GetClientOfUserId() result reaches a client native unchecked.

GetClientOfUserId() returns 0 once the player has left. Passing 0 (or a client
that is no longer in game) to GetClientTeam, IsPlayerAlive and friends raises a
native error and aborts the whole event handler, so every later line of that
handler is skipped for every player.

Check the variable first, for example `if (!IsValidClient(x)) return;` (alive
and bot flags are optional arguments), or compare it with 1 and MaxClients and
call IsClientInGame. This script only sees a guard that is written before the
unsafe call in the same function.
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE_SUFFIXES = {".sp", ".inc"}

# Natives that raise an error for client 0 or a client that is not in game.
CLIENT_NATIVES = (
    "GetClientTeam",
    "GetClientName",
    "GetClientAbsOrigin",
    "GetClientAbsAngles",
    "GetClientEyePosition",
    "GetClientEyeAngles",
    "GetClientWeapon",
    "GetClientHealth",
    "GetClientAuthId",
    "GetClientUserId",
    "GetClientModel",
    "IsPlayerAlive",
    "IsFakeClient",
    "GetPlayerWeaponSlot",
)
ASSIGN_RE = re.compile(r"\b(\w+)\s*=\s*GetClientOfUserId\s*\(")
NATIVE_RE = re.compile(r"\b(?:%s)\s*\(\s*(\w+)\s*[,)]" % "|".join(CLIENT_NATIVES))


def strip_comments_and_strings(text: str) -> str:
    """Blank out comments and string literals, keeping offsets and newlines."""
    out = []
    i, n = 0, len(text)
    while i < n:
        two = text[i : i + 2]
        if two == "//":
            j = text.find("\n", i)
            j = n if j < 0 else j
            out.append(" " * (j - i))
            i = j
        elif two == "/*":
            j = text.find("*/", i + 2)
            j = n if j < 0 else j + 2
            out.append("".join(c if c == "\n" else " " for c in text[i:j]))
            i = j
        elif text[i] == '"':
            j = i + 1
            while j < n and text[j] != '"':
                j += 2 if text[j] == "\\" else 1
            j = min(j + 1, n)
            out.append('"' + " " * (j - i - 2) + '"' if j - i >= 2 else " ")
            i = j
        else:
            out.append(text[i])
            i += 1
    return "".join(out)


def function_bodies(code: str):
    """Yield (start_offset, body_text) for each top-level {...} block."""
    depth = 0
    start = 0
    for i, ch in enumerate(code):
        if ch == "{":
            if depth == 0:
                start = i
            depth += 1
        elif ch == "}" and depth > 0:
            depth -= 1
            if depth == 0:
                yield start, code[start : i + 1]


def guard_re(var: str) -> re.Pattern[str]:
    """A written guard: a range or in-game test, or a Valid*/Is* predicate helper.

    The predicate helpers (IsValidClient, RS_IsTank, RSCS_IsChargeShotReady, ...)
    all start by range-checking and calling IsClientInGame. The natives in
    CLIENT_NATIVES (IsPlayerAlive, IsFakeClient) are not guards.
    """
    v = re.escape(var)
    natives = "|".join(CLIENT_NATIVES)
    return re.compile(
        rf"(?:{v}\s*(?:<|>|<=|>=|==|!=)\s*(?:\d|MaxClients)"
        rf"|(?:\d|MaxClients)\s*(?:<|>|<=|>=|==|!=)\s*{v}\b"
        rf"|!\s*{v}\b"
        rf"|\bIsClientInGame\s*\(\s*{v}\s*\)"
        rf"|\bIsClientConnected\s*\(\s*{v}\s*\)"
        rf"|\b(?!(?:{natives})\b)\w*(?:Valid|Is[A-Z])\w*\s*\(\s*{v}\b)"
    )


def check_file(path: Path):
    code = strip_comments_and_strings(path.read_text(encoding="utf-8", errors="replace"))
    for offset, body in function_bodies(code):
        for assign in ASSIGN_RE.finditer(body):
            var = assign.group(1)
            guard = guard_re(var)
            tail = body[assign.end() :]
            for use in NATIVE_RE.finditer(tail):
                if use.group(1) != var:
                    continue
                before = tail[: use.start()]
                if guard.search(before):
                    break
                line = code.count("\n", 0, offset + assign.end() + use.start()) + 1
                yield line, var, use.group(0).split("(")[0].strip()
                break


def main() -> int:
    failures = 0
    for path in sorted(ROOT.rglob("*")):
        if path.suffix not in SOURCE_SUFFIXES or ".git" in path.parts:
            continue
        for line, var, native in check_file(path):
            rel = path.relative_to(ROOT).as_posix()
            print(
                f"unchecked client: {rel}:{line} passes {var} (from GetClientOfUserId) "
                f"to {native} before checking it. Add `if (!IsValidClient({var}, false, true)) "
                f"return;` first (the third argument keeps bots; omit it to skip bots)."
            )
            failures += 1
    if failures:
        return 1
    print("client guard check passed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
