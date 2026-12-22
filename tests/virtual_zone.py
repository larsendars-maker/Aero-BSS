from pathlib import Path
import re
import sys

source = Path("Aero.lua").read_text(encoding="utf-8")
errors = []

def require(condition, message):
    if not condition:
        errors.append(message)

tabs = re.findall(r'ui\.AddTab\(\s*["\']([^"\']+)["\']', source)
expected_tabs = [
    "Home", "Farming", "Combat", "Quests", "Planters",
    "Toys", "RBC", "Webhook", "Settings", "Calculator",
]
require(tabs == expected_tabs, f"Unexpected Neverlose tab list: {tabs}")
require("getLegacyTab" not in source, "Legacy tab lazy-loader still exists")
require("legacyAddTab(" not in source, "Legacy tab factory is still invoked")
require("return createBeeModalOpener(configKey, value)" in source,
        "Bee selector is not routed through the standalone modal opener")
require("beeSelection[selectionKey] = i .." in source,
        "Bee selector no longer writes the chosen hive cell")
require('ReplicatedStorage:FindFirstChild("BeeModels")' in source and
        'type(hiveCells) ~= "table"' in source,
        "Bee selector does not guard missing hive data")
require('local faceTexture = beeModel and beeModel:FindFirstChild("FaceTexture")' in source,
        "Bee selector does not guard missing bee face assets")
bee_helper_start = source.find("local function createBeeModalOpener(configKey, selectionKey)")
bee_helper_end = source.find("\n\t\tlocal nextNativeFlag", bee_helper_start)
bee_helper = source[bee_helper_start:bee_helper_end] if bee_helper_start >= 0 and bee_helper_end >= 0 else ""
require('ReplicatedStorage:FindFirstChild("BeeModels")' in bee_helper and
        'local hiveCells = state and state.hive and state.hive.Cells' in bee_helper,
        "Live Bee modal helper is missing its hive readiness guards")
require("calcScanIconRoot" not in source and "calcIconIds" not in source,
        "Calculator still contains the removed icon scanner")
require('return "https://raw.githubusercontent.com/larsendars-maker/Aero-BSS/fix/neverlose-adapter-audit/Aero.lua"' in source,
        "Script reload URL does not point to this Aero branch")
require('connections:Add(dropdownConnectionKey .. "_Added"' in source,
        "PlayerAdded connection is not managed by the cleanup registry")
require('connections:Add(dropdownConnectionKey .. "_Removing"' in source,
        "PlayerRemoving connection is not managed by the cleanup registry")
require("local function finishTransition()" in source and
        "task.delay(0.35, finishTransition)" in source,
        "Page switch debounce has no timeout recovery")
page_turn_start = source.find("function Page:Turn(Bool)")
page_turn_end = source.find("Items[\"Inactive\"]:Connect", page_turn_start)
page_turn = source[page_turn_start:page_turn_end] if page_turn_start >= 0 and page_turn_end >= 0 else ""
require("if Debounce then" not in page_turn,
        "Rapid tab clicks can still be discarded while a page tween is active")
require("workspace.Decorations:GetDescendants()" not in source and
        "raycastParams.FilterDescendantsInstances = filterList" in source,
        "Pathfinding still rescans all decorations or passes a nested raycast filter")

if errors:
    print("VIRTUAL ZONE: FAIL")
    for error in errors:
        print(" - " + error)
    sys.exit(1)

print("VIRTUAL ZONE: PASS")
print(f"Checked {len(expected_tabs)} Neverlose tabs, Bee modal isolation, calculator scan removal, reload URL, connection cleanup, and page debounce recovery.")
