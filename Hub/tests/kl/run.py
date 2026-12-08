#!/usr/bin/env python3
"""Offline tests for Scripts/KingLegacy.lua.

Pulls the real function bodies out of KingLegacy.lua (no copies to keep in sync), joins them with
mocks.luau (fake Roblox types / hub tables) and cases.luau (the checks), then runs the result with
the `luau` CLI.

Usage: python3 Hub/tests/kl/run.py [path/to/KingLegacy.lua]
Exit code 0 = every case passed.
"""
import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
SCRIPT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "..", "..", "Scripts", "KingLegacy.lua")

FUNCTIONS = [
    "Pvp.IsStaff",
    "Pvp.Eligible",
    "Pvp.Sort",
    "Pvp.Predict",
    "Pvp.AimPick",
    "Pvp.IgnoreSet",
    "Pvp.Threat",
    "Esp.Meters",
    "Esp.Short",
    "Esp.Text",
    "Esp.Allowed",
    "Stats.Plan",
    "Farm.LevelReached",
    "Farm.SwitchNext",
    "Boss.RareIn",
    "Boss.RareNext",
    "Boss.RareWaitHere",
    "Boss.RareKeep",
    "Dungeon.BiggestHit",
    "Dungeon.Hurry",
    "Dungeon.LowHp",
    "Dungeon.ResumeHp",
    "Dungeon.BusyLeft",
    "Dungeon.RunDifficulty",
    "Dungeon.TimeLeft",
    "Travel.Names",
    "Codes.Pending",
    "Move.GeppoSafe",
    "Move.IsKnockback",
    "Reward.GiftIds",
    "Reward.DailyReady",
    "Reward.Unclaimed",
    "Reward.IsPack",
    "Reward.NextExp",
    "Look.ColorsFor",
    "Privacy.Mask",
    "Boss.RewardGained",
    "Fish.BestRod",
    "Fish.SellTiers",
    "Fish.MissingFor",
    "Shop.DealerStacks",
    "Daily.IsKill",
    "Daily.Skipped",
    "Pity.Unpack",
    "Pity.Max",
    "Pity.Rows",
    "Fruit.Display",
    "ServerAge.Text",
    "ServerAge.Wrong",
    "Webhook.Valid",
    "RaceRoll.Done",
    "PassiveRoll.Hit",
]

STATEMENTS = ["Items.Ranks = ", "Pvp.StaffGroup = ", "Pvp.StaffRank = ", "Stats.Names = ", "Move.OwnMovers = ", "Reward.Exp = ", "Farm.SwitchSeq, Farm.SwitchCount = ", "Boss.RareLead, Boss.RareAhead, Boss.RareGrace = "]
BLOCKS = ["Codes.List = {"]


def grab_function(lines, name):
    start = next((i for i, line in enumerate(lines) if line.startswith(f"function {name}(")), None)
    if start is None:
        sys.exit(f"missing function {name}")
    for end in range(start + 1, len(lines)):
        if lines[end] == "end":
            return "\n".join(lines[start:end + 1])
    sys.exit(f"unterminated function {name}")


def grab_statement(lines, head):
    line = next((line for line in lines if line.startswith(head)), None)
    if line is None:
        sys.exit(f"missing statement {head}")
    return line


def grab_block(lines, head):
    start = next((i for i, line in enumerate(lines) if line.startswith(head)), None)
    if start is None:
        sys.exit(f"missing block {head}")
    for end in range(start + 1, len(lines)):
        if lines[end] == "}":
            return "\n".join(lines[start:end + 1])
    sys.exit(f"unterminated block {head}")


def main():
    with open(SCRIPT, encoding="utf-8") as f:
        lines = f.read().split("\n")
    parts = [open(os.path.join(HERE, "mocks.luau"), encoding="utf-8").read()]
    parts += [grab_statement(lines, head) for head in STATEMENTS]
    parts += [grab_block(lines, head) for head in BLOCKS]
    parts += [grab_function(lines, name) for name in FUNCTIONS]
    parts.append(open(os.path.join(HERE, "cases.luau"), encoding="utf-8").read())
    with tempfile.NamedTemporaryFile("w", suffix=".luau", delete=False, encoding="utf-8") as out:
        out.write("\n".join(parts))
        path = out.name
    try:
        result = subprocess.run(["luau", path], capture_output=True, text=True)
    finally:
        os.unlink(path)
    sys.stdout.write(result.stdout)
    sys.stderr.write(result.stderr)
    sys.exit(result.returncode or (1 if "FAIL" in result.stdout else 0))


if __name__ == "__main__":
    main()
