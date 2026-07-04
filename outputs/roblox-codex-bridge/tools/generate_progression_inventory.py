#!/usr/bin/env python3
import json
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
BASELINE = ROOT / "baselines" / "glossy-simulator-ui"
OUTPUT = BASELINE / "progression_inventory_task.json"


def main():
    task = {
        "title": "Progression v4 - boss sword loot and mobility",
        "notes": "Adds boss sword tables, private drops, Insane live announcements, Shift sprint, Q dash cooldown controls, and keeps boss-only swords out of starter inventory.",
        "ops": [
            {"op": "deleteByName", "name": "ProgressionServer"},
            {"op": "deleteByName", "name": "ProgressionInventoryClient"},
            {"op": "deleteByName", "name": "CodexInventoryGui"},
            {"op": "deleteByName", "name": "CodexProgression"},
            {"op": "deleteByName", "name": "CodexProgressionAPI"},
            {"op": "deleteByName", "name": "InspectSyntyWeapons"},
            {
                "op": "createScript",
                "name": "ProgressionServer",
                "parent": "ServerScriptService",
                "source": (BASELINE / "ProgressionServer.lua").read_text(encoding="utf-8"),
            },
            {
                "op": "createLocalScript",
                "name": "ProgressionInventoryClient",
                "parent": "StarterGui",
                "source": (BASELINE / "ProgressionInventoryClient.lua").read_text(encoding="utf-8"),
            },
            {"op": "message", "text": "Boss sword loot, live Insane drops, sprint, and dash controls installed."},
        ],
    }
    OUTPUT.write_text(json.dumps(task, indent=2), encoding="utf-8")
    print(OUTPUT)


if __name__ == "__main__":
    main()
