#!/usr/bin/env python3
import json
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
BASELINE = ROOT / "baselines" / "glossy-simulator-ui"
SOURCE = BASELINE / "PirateWorldBuilder.lua"
TUTORIAL_SOURCE = BASELINE / "PirateTutorialClient.lua"
OUTPUT = BASELINE / "pirate_world_task.json"


def main():
    task = {
        "title": "Tidebound Harbor pirate simulator world",
        "notes": "Builds a modern low-poly harbor lobby, safe spawn, four level-gated portals, themed combat islands, docks, a galleon, props, lighting, and Toolbox-pack nature.",
        "ops": [
            {"op": "deleteByName", "name": "InspectLowPolyPack"},
            {"op": "deleteByName", "name": "PirateWorldBuilder"},
            {"op": "deleteByName", "name": "PirateTutorialClient"},
            {"op": "deleteByName", "name": "PirateWorld"},
            {
                "op": "createScript",
                "name": "PirateWorldBuilder",
                "parent": "ServerScriptService",
                "source": SOURCE.read_text(encoding="utf-8"),
            },
            {
                "op": "createLocalScript",
                "name": "PirateTutorialClient",
                "parent": "StarterGui",
                "source": TUTORIAL_SOURCE.read_text(encoding="utf-8"),
            },
            {"op": "message", "text": "Tidebound Harbor and all four pirate zones were installed."},
        ],
    }
    OUTPUT.write_text(json.dumps(task, indent=2), encoding="utf-8")
    print(OUTPUT)


if __name__ == "__main__":
    main()
