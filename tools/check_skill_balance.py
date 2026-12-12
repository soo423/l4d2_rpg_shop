#!/usr/bin/env python3
"""Skill coefficients in balance.cfg must reproduce the old formulas."""

from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))

from check_shop_balance import flatten, load_tree, parse_sp_block  # noqa: E402
from skill_coefficients import ROWS, log_name  # noqa: E402

SP = ROOT / "RPG_SHOP/RS_BALANCE/RS_Balance_Skills.sp"


def skill(flat, job, node, key):
    return float(flat["skills.%s.%s.%s" % (job, node, key)])


def old_eclipse(level, intel, rebirth, amp, final):
    damage = 65 + level * 8 + intel * 1.5 + rebirth * 5 + amp * 10
    return damage * (2.25 if final else 1)


def new_eclipse(flat, level, intel, rebirth, amp, final):
    damage = (
        skill(flat, "archmage", "AM1_BZ", "damage_base")
        + level * skill(flat, "archmage", "AM1_BZ", "damage_per_level")
        + intel * skill(flat, "archmage", "AM1_BZ", "damage_per_int")
        + rebirth * skill(flat, "archmage", "AM1_BZ", "damage_per_rebirth")
        + amp * skill(flat, "archmage", "AM1_BZ", "damage_per_amp")
    )
    if final:
        damage *= skill(flat, "archmage", "AM1_BZ", "final_multiplier")
    return damage


def old_fireball(level, intel, rebirth, amp):
    return 300 + 10 * level + 5 * intel + 50 * rebirth + 30 * amp


def new_fireball(flat, level, intel, rebirth, amp):
    return (
        skill(flat, "archmage", "AM1_IN", "damage_base")
        + skill(flat, "archmage", "AM1_IN", "damage_per_level") * level
        + skill(flat, "archmage", "AM1_IN", "damage_per_int") * intel
        + skill(flat, "archmage", "AM1_IN", "damage_per_rebirth") * rebirth
        + skill(flat, "archmage", "AM1_IN", "damage_per_amp") * amp
    )


def old_f18(level, strength, rebirth):
    return 100 + level * 4 + strength * 1.5 + rebirth * 4


def new_f18(flat, level, strength, rebirth):
    return (
        skill(flat, "tactician", "TC2_F18", "damage_base")
        + level * skill(flat, "tactician", "TC2_F18", "damage_per_level")
        + strength * skill(flat, "tactician", "TC2_F18", "damage_per_str")
        + rebirth * skill(flat, "tactician", "TC2_F18", "damage_per_rebirth")
    )


def old_cooldown(base, per, level, minimum):
    value = base - per * level
    return minimum if value < minimum else value


def main() -> int:
    errors = []
    flat = flatten(load_tree())
    for job, node, key, default, is_int, define, comment in ROWS:
        name = log_name(job, node, key)
        if name not in flat:
            errors.append("missing %s" % name)
            continue
        got = float(flat[name])
        if abs(got - float(default)) > 1e-6:
            errors.append("%s is %s, old is %s" % (name, got, default))

    text = SP.read_text(encoding="utf-8")
    defaults = parse_sp_block(text, "RS_SKILL_DEFAULTS_BEGIN", "RS_SKILL_DEFAULTS_END")
    seen = {name: value for name, value in defaults}
    # parse_sp_block reads ints. Skill defaults in the SP file are floats like 200.0.
    # Re-parse floats here.
    block = text.split("RS_SKILL_DEFAULTS_BEGIN", 1)[1].split("RS_SKILL_DEFAULTS_END", 1)[0]
    import re
    seen = {}
    for line in block.splitlines():
        match = re.search(r"([-+0-9.]+)\s*,\s*//\s*(\S+)", line)
        if match:
            seen[match.group(2)] = float(match.group(1))
    for job, node, key, default, is_int, define, comment in ROWS:
        name = log_name(job, node, key)
        if name not in seen:
            errors.append("SP default missing %s" % name)
        elif abs(seen[name] - float(default)) > 1e-6:
            errors.append("SP %s is %s, catalog %s" % (name, seen[name], default))

    samples = []
    for level in (1, 10, 20, 40):
        for intel, rebirth, amp in ((0, 0, 0), (100, 10, 5), (500, 100, 20)):
            for final in (False, True):
                old = old_eclipse(level, intel, rebirth, amp, final)
                new = new_eclipse(flat, level, intel, rebirth, amp, final)
                samples.append(("흑월식", "Lv%d I%d R%d A%d %s" % (level, intel, rebirth, amp, "막타" if final else "1타"), old, new))
            old = old_fireball(level, intel, rebirth, amp)
            new = new_fireball(flat, level, intel, rebirth, amp)
            samples.append(("파이어볼", "Lv%d I%d R%d A%d" % (level, intel, rebirth, amp), old, new))
        for strength in (0, 200, 500):
            old = old_f18(level, strength, rebirth=10)
            new = new_f18(flat, level, strength, 10)
            samples.append(("F-18", "Lv%d 힘%d 환생10" % (level, strength), old, new))
        old = old_cooldown(200, 2, level, 0)
        new = old_cooldown(skill(flat, "tactician", "TC1_MA", "cooldown_base"), skill(flat, "tactician", "TC1_MA", "cooldown_per_level"), level, skill(flat, "tactician", "TC1_MA", "cooldown_min"))
        samples.append(("탄약 제작 대기", "Lv%d" % level, old, new))
        old = old_cooldown(180, 1.5, level, 1)
        new = old_cooldown(skill(flat, "bishop", "BS2_GS", "cooldown_base"), skill(flat, "bishop", "BS2_GS", "cooldown_per_level"), level, skill(flat, "bishop", "BS2_GS", "cooldown_min"))
        samples.append(("제네시스 대기", "Lv%d" % level, old, new))

    mismatches = [row for row in samples if abs(row[2] - row[3]) > 1e-4]
    if mismatches or errors:
        print("FAILED")
        for error in errors:
            print(" -", error)
        for row in mismatches[:20]:
            print(" -", row)
        return 1

    print("OK: %d skill coefficients match, %d formula samples match." % (len(ROWS), len(samples)))
    print()
    print("| 스킬 | 표본 | 예전 | 파일 |")
    print("| --- | --- | ---: | ---: |")
    shown = 0
    for name, sample, old, new in samples:
        if shown >= 12:
            break
        if sample.endswith("1타") or name != "흑월식":
            print("| %s | %s | %g | %g |" % (name, sample, old, new))
            shown += 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
