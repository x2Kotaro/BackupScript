#!/usr/bin/env python3
"""Offline tests for Scripts/AA.luau.

Pulls the real function bodies out of AA.luau (no copies to keep in sync), joins them with
mocks.luau (fake Roblox types / game tables) and cases.luau (the checks), then runs the
result with the `luau` CLI.

Usage: python3 Hub/tests/aa/run.py [path/to/AA.luau]
Exit code 0 = every case passed.
"""
import os
import re
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
SCRIPT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "..", "..", "Scripts", "AA.luau")

FUNCTIONS = [
    "OneClick.Settings",
    "OneClick.Preset",
    "OneClick.RestoreLegacy",
    "OneClick.Initialize",
    "OneClick.Set",
    "OneClick.Refresh",
    "OneClick.Apply",
    "Join.AnyOn",
    "Join.Try",
    "Match.Finish",
    "Match.Refresh",
    "Match.RefreshLeave",
    "Event.PlayOn",
    "Macro.Playing",
    "UnitsConfig.Types",
    "Match.IsBuffUnit",
    "Match.BuffUpgradePick",
    "Match.BuffUpgradeTick",
    "Webhook.Language",
    "Webhook.Tr",
    "Webhook.Send",
    "Webhook.Test",
    "Dungeon.Screen",
    "Dungeon.OpenChests",
    "Dungeon.Handle",
    "Dungeon.EnterNext",
    "Event.MapUnpack",
    "Event.MapCell",
    "Event.MapAliases",
    "Event.MapFits",
    "Hologram.InArea",
    "Hologram.FootprintFree",
    "Hologram.RejectedAt",
    "Hologram.IsSkipped",
    "Hologram.PlacementRetry",
    "Hologram.Learn",
    "Hologram.FindWorker",
    "Hologram.Find",
    "Hologram.PlacementSpot",
    "Event.ZoneSpot",
    "Hologram.MapGrid",
    "Hologram.MapFind",
    "Hologram.MapScanned",
    "Hologram.AoeBonus",
    "Match.JsonSafe",
    "Match.UnitDataMissing",
    "Match.UnitCacheRead",
    "Match.UnitCacheApply",
    "Match.UnitCacheCapture",
    "Match.AbilityInfo",
    "Hologram.SlotOf",
    "Hologram.UpgradeSlot",
    "Hologram.UpgradePick",
    "Hologram.UpgradeStep",
    "Event.FusionUnlock",
    "Event.FusionTick",
    "Event.MahoragaOrder",
    "Event.MahoragaUnlock",
    "Event.MahoragaTick",
]

LOOPS = ["Event.MahoragaOrders = { }"]

TABLES = ["OneClick.Modes", "OneClick.Joins", "Webhook.Thai", "Match.AbilityKinds", "Match.KindWhen", "Match.UnitCacheKeys", "Event.FusionPairs", "Event.MahoragaPaths"]


def grab_function(lines, name):
    pattern = re.compile(r"^(\s*)function " + re.escape(name) + r"\(")
    start = next((i for i, line in enumerate(lines) if pattern.match(line)), None)
    if start is None:
        sys.exit(f"missing function {name}")
    indent = pattern.match(lines[start]).group(1)
    if lines[start].rstrip().endswith(" end"):
        return lines[start]
    for end in range(start + 1, len(lines)):
        if lines[end] == indent + "end":
            return "\n".join(lines[start:end + 1])
    sys.exit(f"unterminated function {name}")


BLOCKS = ["Event.LearnWorker"]


def grab_block(lines, name):
    start = next((i for i, line in enumerate(lines) if line.startswith(f"{name} = loadstring([==[")), None)
    if start is None:
        sys.exit(f"missing loadstring block {name}")
    for end in range(start + 1, len(lines)):
        if lines[end].startswith("]==])"):
            return "\n".join(lines[start:end + 1])
    sys.exit(f"unterminated loadstring block {name}")


def grab_loop(lines, head):
    start = next((i for i, line in enumerate(lines) if line == head), None)
    if start is None:
        sys.exit(f"missing statement {head}")
    for end in range(start + 1, len(lines)):
        if lines[end] == "end":
            return "\n".join(lines[start:end + 1])
    sys.exit(f"unterminated statement {head}")


def grab_table(lines, name):
    start = next((i for i, line in enumerate(lines) if line.startswith(f"{name} = ")), None)
    if start is None:
        sys.exit(f"missing table {name}")
    if lines[start].rstrip().endswith("}"):
        return lines[start]
    for end in range(start + 1, len(lines)):
        if lines[end] == "}":
            return "\n".join(lines[start:end + 1])
    sys.exit(f"unterminated table {name}")


def main():
    with open(SCRIPT, encoding="utf-8") as f:
        source = f.read()
    lines = source.split("\n")
    pack = re.search(r"-- MAPPACK BEGIN\n(.*?)\n-- MAPPACK END", source, re.S)
    if not pack:
        sys.exit("missing MAPPACK block")
    parts = [open(os.path.join(HERE, "mocks.luau"), encoding="utf-8").read()]
    parts.append('Dungeon = {} Webhook = {} UnitsConfig = {} Units = {} OneClick = {} GameData = { Worlds = { Infinite = { "Planet Greenie" } } }')
    parts.append(pack.group(1))
    parts += [grab_table(lines, name) for name in TABLES]
    parts += [grab_loop(lines, head) for head in LOOPS]
    parts += [grab_function(lines, name) for name in FUNCTIONS]
    parts += [grab_block(lines, name) for name in BLOCKS]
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
