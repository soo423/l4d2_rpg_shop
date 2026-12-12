#!/usr/bin/env python3
"""Shipped shop balance must reproduce the pre-balance.cfg formulas.

The numbers below are transcribed from the ConVar defaults and the charge
formulas in RS_Shop_Menu.sp / RS_RebirthSkills.inc before this change.
The script checks three copies against that list:

  * addons/sourcemod/configs/rpg_shop/balance.cfg
  * the fallback tables in RPG_SHOP/RS_BALANCE/RS_Balance.sp
  * sample prices computed with the old formula and with the file values
"""

from __future__ import annotations

import math
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CFG = ROOT / "addons/sourcemod/configs/rpg_shop/balance.cfg"
SP = ROOT / "RPG_SHOP/RS_BALANCE/RS_Balance.sp"

# item id, cfg key, price, Korean name. Discount defaults to 1.
# Ids match RepeatBuy cases (the weapon that is actually given).
FLAT_ITEMS = [
    (0, "adrenaline", 5, "아드레날린"),
    (1, "pills", 10, "진통제"),
    (2, "medkit", 40, "의료킷"),
    (3, "defib", 100, "전기충격기"),
    (4, "heal", 50, "완전 회복"),
    (5, "incap_heal", 10, "무력화 회복"),
    (6, "ak47", 15, "AK-47"),
    (7, "m16", 15, "M16"),
    (8, "scar", 15, "SCAR"),
    (9, "sg552", 15, "SG552"),
    (10, "smg_silenced", 10, "소음 기관단총"),
    (11, "smg_mp5", 10, "MP5"),
    (12, "smg", 10, "기관단총"),
    (13, "m60", 20, "M60"),
    (14, "sniper_hunting", 15, "헌팅 라이플"),
    (15, "sniper_awp", 15, "AWP"),
    (16, "sniper_military", 15, "밀리터리 스나이퍼"),
    (17, "sniper_scout", 10, "스카웃"),
    (18, "pipe_bomb", 10, "파이프 폭탄"),
    (19, "molotov", 15, "화염병"),
    (20, "vomitjar", 10, "담즙병"),
    (21, "shotgun", 5, "펌프 샷건"),
    (22, "shotgun_auto", 10, "오토 샷건"),
    (23, "shotgun_spas", 10, "스파스 샷건"),
    (24, "shotgun_chrome", 5, "크롬 샷건"),
    (25, "pistol", 5, "권총"),
    (26, "magnum", 5, "매그넘"),
    (27, "explosive_ammo", 10, "폭발탄 상자"),
    (28, "incendiary_ammo", 10, "소이탄 상자"),
    (29, "firework", 20, "폭죽 상자"),
    (30, "katana", 5, "카타나"),
    (31, "knife", 5, "카스칼"),
    (32, "chainsaw", 5, "전기톱"),
    (33, "tonfa", 5, "통파"),
    (34, "machete", 5, "정글도"),
    (35, "golfclub", 5, "골프채"),
    (36, "crowbar", 5, "빠루"),
    (37, "fireaxe", 5, "소방 도끼"),
    (38, "electric_guitar", 5, "일렉 기타"),
    (39, "frying_pan", 5, "프라이팬"),
    (40, "cricket_bat", 5, "크리켓 방망이"),
    (41, "baseball_bat", 5, "야구 방망이"),
    (42, "shovel", 5, "삽"),
    (43, "pitchfork", 5, "쇠스랑"),
    (44, "laser_sight", 0, "레이저 사이트"),
    (45, "teammate_respawn", 50, "동료 옆 부활"),
    (46, "suicide", 100, "자살"),
    (47, "ammo_resupply", 5, "탄약 충전"),
]

# log name -> old constant. Formula coefficients and shop gates.
OLD_SCALARS = {
    "shop.items.%s.price" % key: price for _, key, price, _ in FLAT_ITEMS
}
OLD_SCALARS.update({
    "shop.reincarnation.base": 500,
    "shop.reincarnation.per_rebirth": 20,
    "shop.reincarnation.required_level": 70,
    "shop.jump_upgrade.price": 3000,
    "shop.jump_upgrade.limit": 1,
    "shop.jump_upgrade.required_level": 50,
    # Character shop no longer sells ammo upgrade. Keys stay so this check still matches balance.cfg.
    "shop.ammo_upgrade.base": 1500,
    "shop.ammo_upgrade.stage_step": 1,
    "shop.ammo_upgrade.limit": 40,
    "shop.ammo_upgrade.required_level": 70,
    "shop.level_up.base": 30,
    "shop.level_up.per_level": 5,
    "shop.full_reset.price": 200,
    "shop.full_reset.required_level": 20,
    "shop.skill_reset.price": 0,
    "shop.perk_reset.price": 50,
    "shop.rebirth_coin_shop.skill_point_cost": 1,
    "shop.rebirth_coin_shop.skill_point_amount": 10,
    "shop.rebirth_coin_shop.stat_point_cost": 1,
    "shop.rebirth_coin_shop.stat_point_amount": 60,
    "shop.rebirth_coin_shop.perk_learn_cost": 1,
    "shop.discount.percent_per_level": 2,
    "shop.discount.job": 6,
    "shop.limits.ammo_resupply": 5,
    "shop.limits.throwables": 5,
})

# Character-shop and coin-shop items are not discounted. Flat goods are.
OLD_DISCOUNT = {"shop.items.%s.discount" % key: 1 for _, key, _, _ in FLAT_ITEMS}
OLD_DISCOUNT.update({
    "shop.reincarnation.discount": 0,
    "shop.jump_upgrade.discount": 0,
    "shop.ammo_upgrade.discount": 0,
    "shop.level_up.discount": 0,
    "shop.full_reset.discount": 0,
    "shop.skill_reset.discount": 0,
    "shop.perk_reset.discount": 0,
    "shop.rebirth_coin_shop.skill_discount": 0,
    "shop.rebirth_coin_shop.stat_discount": 0,
})


def round_half_away(value: float) -> int:
    """SourcePawn RoundToNearest for the values this shop produces."""
    if value >= 0:
        return int(math.floor(value + 0.5))
    return int(math.ceil(value - 0.5))


def discounted(base: int, meister_level: int, percent_per_level: int, job_matches: bool) -> int:
    if job_matches and meister_level > 0:
        price = float(base) - (((float(base) / 100.0) * float(meister_level)) * float(percent_per_level))
        rounded = round_half_away(price)
        return 0 if rounded < 0 else rounded
    return 0 if base < 0 else base


def old_level_up(level: int) -> int:
    return 30 + (level * 5)


def old_ammo_up(stage: int) -> int:
    return 1500 * (stage + 1)


def old_rebirth(count: int) -> int:
    return 500 + (count * 20)


def strip_comments(text: str) -> str:
    out = []
    for line in text.splitlines():
        cut = len(line)
        quote = False
        i = 0
        while i < len(line) - 1:
            ch = line[i]
            if ch == '"':
                quote = not quote
            elif not quote and line[i:i + 2] == "//":
                cut = i
                break
            i += 1
        out.append(line[:cut])
    return "\n".join(out)


def tokenize(text: str) -> list[str]:
    return re.findall(r'"[^"]*"|\{|\}', strip_comments(text))


def parse_kv(tokens: list[str]) -> dict:
    def parse_block(index: int) -> tuple[dict, int]:
        node: dict = {}
        while index < len(tokens) and tokens[index] != "}":
            key_tok = tokens[index]
            if not key_tok.startswith('"'):
                raise ValueError("expected key, got %s" % key_tok)
            key = key_tok[1:-1]
            index += 1
            if index >= len(tokens):
                raise ValueError("truncated after %s" % key)
            nxt = tokens[index]
            if nxt == "{":
                child, index = parse_block(index + 1)
                if index >= len(tokens) or tokens[index] != "}":
                    raise ValueError("unclosed section %s" % key)
                index += 1
                node[key] = child
            elif nxt.startswith('"'):
                node[key] = nxt[1:-1]
                index += 1
            else:
                raise ValueError("bad value for %s: %s" % (key, nxt))
        return node, index

    if len(tokens) < 2 or tokens[1] != "{":
        raise ValueError("root must be a section")
    root_name = tokens[0][1:-1]
    body, index = parse_block(2)
    if index >= len(tokens) or tokens[index] != "}":
        raise ValueError("unclosed root")
    if index + 1 != len(tokens):
        raise ValueError("trailing tokens")
    return {root_name: body}


def flatten(node, prefix="") -> dict[str, str]:
    flat = {}
    for key, value in node.items():
        path = "%s.%s" % (prefix, key) if prefix else key
        if isinstance(value, dict):
            flat.update(flatten(value, path))
        else:
            flat[path] = value
    return flat


def load_tree() -> dict:
    tree = parse_kv(tokenize(CFG.read_text(encoding="utf-8")))
    if "RPGShopBalance" not in tree:
        raise SystemExit("balance.cfg root is not RPGShopBalance")
    return tree["RPGShopBalance"]


def parse_sp_block(text: str, begin: str, end: str) -> list[tuple[str, int]]:
    try:
        block = text.split(begin, 1)[1].split(end, 1)[0]
    except IndexError as exc:
        raise SystemExit("missing %s in %s" % (begin, SP)) from exc
    rows = []
    for line in block.splitlines():
        match = re.search(r"(-?\d+)\s*,\s*//\s*(.+?)\s*$", line)
        if match:
            rows.append((match.group(2), int(match.group(1))))
    return rows


def require(condition: bool, message: str, errors: list[str]) -> None:
    if not condition:
        errors.append(message)


def check_values(flat: dict[str, str], errors: list[str]) -> dict[str, int]:
    numbers = {}
    expected = dict(OLD_SCALARS)
    expected.update(OLD_DISCOUNT)
    for key, want in expected.items():
        if key not in flat:
            errors.append("missing %s" % key)
            continue
        raw = flat[key]
        if not re.fullmatch(r"-?\d+", raw):
            errors.append("%s is not an integer: %s" % (key, raw))
            continue
        got = int(raw)
        numbers[key] = got
        require(got == want, "%s is %s, old behavior is %s" % (key, got, want), errors)
    return numbers


def check_sp(errors: list[str]) -> None:
    text = SP.read_text(encoding="utf-8")
    scalars = parse_sp_block(text, "RS_BAL_DEFAULTS_BEGIN", "RS_BAL_DEFAULTS_END")
    discounts = parse_sp_block(text, "RS_BAL_DISCOUNT_BEGIN", "RS_BAL_DISCOUNT_END")
    seen = {}
    for name, value in scalars:
        require(name not in seen, "duplicate fallback %s" % name, errors)
        seen[name] = value
        require(name in OLD_SCALARS, "unexpected fallback %s" % name, errors)
        if name in OLD_SCALARS:
            require(value == OLD_SCALARS[name], "SP fallback %s=%s, old=%s" % (name, value, OLD_SCALARS[name]), errors)
    for name in OLD_SCALARS:
        require(name in seen, "SP fallback missing %s" % name, errors)
    seen_d = {}
    for name, value in discounts:
        if name.startswith("item "):
            require(value == 0, "%s fallback must stay 0" % name, errors)
            continue
        seen_d[name] = value
        require(name in OLD_DISCOUNT, "unexpected discount fallback %s" % name, errors)
        if name in OLD_DISCOUNT:
            require(value == OLD_DISCOUNT[name], "SP discount %s=%s, old=%s" % (name, value, OLD_DISCOUNT[name]), errors)
    for name in OLD_DISCOUNT:
        require(name in seen_d, "SP discount fallback missing %s" % name, errors)


def sample_table(numbers: dict[str, int]) -> list[str]:
    base = numbers["shop.level_up.base"]
    per_level = numbers["shop.level_up.per_level"]
    ammo_base = numbers["shop.ammo_upgrade.base"]
    step = numbers["shop.ammo_upgrade.stage_step"]
    rebirth_base = numbers["shop.reincarnation.base"]
    per_rebirth = numbers["shop.reincarnation.per_rebirth"]
    percent = numbers["shop.discount.percent_per_level"]
    lines = [
        "| 항목 | 표본 | 예전 공식 | 파일 공식 |",
        "| --- | --- | ---: | ---: |",
    ]
    for level in (1, 30, 50, 70, 80):
        old = old_level_up(level)
        new = base + (level * per_level)
        lines.append("| 레벨업 | Lv %d | %d | %d |" % (level, old, new))
        require_same(old, new, "level %d" % level)
    for stage in (0, 1, 9, 39):
        old = old_ammo_up(stage)
        new = ammo_base * (stage + step)
        lines.append("| 탄약 강화 | 단계 %d | %d | %d |" % (stage, old, new))
        require_same(old, new, "ammo stage %d" % stage)
    for count in (0, 1, 10, 25, 100):
        old = old_rebirth(count)
        new = rebirth_base + (count * per_rebirth)
        lines.append("| 환생 | %d회 | %d | %d |" % (count, old, new))
        require_same(old, new, "rebirth %d" % count)
    for item_base in (5, 15, 40, 100):
        for meister in (0, 1, 10, 20):
            old = discounted(item_base, meister, 2, True)
            new = discounted(item_base, meister, percent, True)
            lines.append("| 할인 전 %d | 마이스터 %d | %d | %d |" % (item_base, meister, old, new))
            require_same(old, new, "discount base %d lv %d" % (item_base, meister))
    lines.append("| 점프 강화 | 정가 | 3000 | %d |" % numbers["shop.jump_upgrade.price"])
    lines.append("| 전체 재분배 | 정가 | 200 | %d |" % numbers["shop.full_reset.price"])
    lines.append("| 환생 특전 재분배 | 정가 | 50 | %d |" % numbers["shop.perk_reset.price"])
    lines.append("| 환생 코인 스킬 | 코인 | 1 | %d |" % numbers["shop.rebirth_coin_shop.skill_point_cost"])
    lines.append("| 환생 코인 스탯 | 코인 | 1 | %d |" % numbers["shop.rebirth_coin_shop.stat_point_cost"])
    require_same(3000, numbers["shop.jump_upgrade.price"], "jump")
    require_same(200, numbers["shop.full_reset.price"], "reset")
    require_same(50, numbers["shop.perk_reset.price"], "perk reset")
    require_same(1, numbers["shop.rebirth_coin_shop.skill_point_cost"], "skill coin")
    require_same(1, numbers["shop.rebirth_coin_shop.stat_point_cost"], "stat coin")
    require_same(10, numbers["shop.rebirth_coin_shop.skill_point_amount"], "skill amount")
    require_same(60, numbers["shop.rebirth_coin_shop.stat_point_amount"], "stat amount")
    return lines


def require_same(old: int, new: int, label: str) -> None:
    if old != new:
        raise SystemExit("price mismatch %s: old %s new %s" % (label, old, new))


def main() -> int:
    errors: list[str] = []
    flat: dict[str, str] = {}
    if not CFG.is_file():
        errors.append("missing %s" % CFG)
    else:
        body = load_tree()
        for reserved in ("shop", "skills", "level"):
            if reserved not in body or not isinstance(body[reserved], dict):
                errors.append("reserved section %s is missing" % reserved)
        flat = flatten(body)
        check_values(flat, errors)
    if not SP.is_file():
        errors.append("missing %s" % SP)
    else:
        check_sp(errors)
    if errors:
        print("FAILED")
        for error in errors:
            print(" -", error)
        return 1
    print("OK: %d scalars and %d discount flags match the old shop formulas." % (len(OLD_SCALARS), len(OLD_DISCOUNT)))
    print()
    for line in sample_table({key: int(flat[key]) for key in OLD_SCALARS}):
        print(line)
    return 0


if __name__ == "__main__":
    sys.exit(main())
