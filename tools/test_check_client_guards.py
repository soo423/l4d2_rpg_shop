#!/usr/bin/env python3
"""Behavior tests for check_client_guards: what it flags and what it lets through."""
from __future__ import annotations

import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import check_client_guards as guards  # noqa: E402


def findings(source: str) -> list[tuple[int, str, str]]:
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "sample.sp"
        path.write_text(source, encoding="utf-8")
        return list(guards.check_file(path))


class ClientGuardTests(unittest.TestCase):
    def test_flags_second_client_that_was_never_checked(self):
        source = """
public Event_Heal(Handle:event, String:name[], bool:dontBroadcast)
{
	new client = GetClientOfUserId(GetEventInt(event, "userid"));
	new target = GetClientOfUserId(GetEventInt(event, "subject"));
	if(client > 0 && client <= MaxClients)
	{
		if(GetClientTeam(client) != 2 || GetClientTeam(target) != 2) return;
	}
}
"""
        self.assertEqual([(8, "target", "GetClientTeam")], findings(source))

    def test_allows_range_and_in_game_guard(self):
        source = """
public Event_A(Handle:event, String:name[], bool:dontBroadcast)
{
	new client = GetClientOfUserId(GetEventInt(event, "userid"));
	if(client < 1 || client > MaxClients || !IsClientInGame(client)) return;
	GetClientTeam(client);
}
"""
        self.assertEqual([], findings(source))

    def test_allows_predicate_helper_guard(self):
        source = """
public Event_B(Handle:event, String:name[], bool:dontBroadcast)
{
	int tank = GetClientOfUserId(GetEventInt(event, "userid"));
	if (!RS_IsTank(tank)) return;
	GetClientAbsOrigin(tank, pos);
}
"""
        self.assertEqual([], findings(source))

    def test_native_is_not_a_guard(self):
        source = """
public Event_C(Handle:event, String:name[], bool:dontBroadcast)
{
	int victim = GetClientOfUserId(GetEventInt(event, "userid"));
	if (!IsPlayerAlive(victim)) return;
}
"""
        self.assertEqual([(5, "victim", "IsPlayerAlive")], findings(source))

    def test_ignores_commented_out_guard(self):
        source = """
public Event_D(Handle:event, String:name[], bool:dontBroadcast)
{
	int victim = GetClientOfUserId(GetEventInt(event, "userid"));
	// if (victim < 1) return;
	GetClientTeam(victim);
}
"""
        self.assertEqual([(6, "victim", "GetClientTeam")], findings(source))


if __name__ == "__main__":
    unittest.main()
