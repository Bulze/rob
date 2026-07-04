# Project Handoff

## Goal

Build a polished Roblox pirate simulator through a local bridge that lets Codex
inspect and modify a live Roblox Studio place. The current game includes a glossy
simulator UI, custom bag/sword inventory, progression, upgrades, combat, pirate
mobs and bosses, portals, sprint/dash, and a low-poly pirate world.

## Important Paths

- `outputs/roblox-codex-bridge/server/bridge_server.py`: localhost bridge and web UI.
- `outputs/roblox-codex-bridge/bin/rbcodex.py`: bridge CLI.
- `outputs/roblox-codex-bridge/roblox-plugin/RobloxCodexBridge.plugin.lua`: Studio plugin.
- `outputs/roblox-codex-bridge/baselines/glossy-simulator-ui/`: active game/UI sources.
- `outputs/roblox-codex-bridge/tools/`: task and Blender asset generators.
- `outputs/roblox-codex-bridge/blender-assets/`: reusable Blender/mesh sources.

## Active Roblox Sources

- `BaselineGuiClient.lua` and `BaselineGuiServer.lua`: glossy navigation, windows,
  currencies, upgrades, bag UI, sword previews, Equip Best, and settings.
- `ProgressionInventoryClient.lua` and `ProgressionServer.lua`: XP/health HUD,
  combat feedback, rewards, private sword-drop banner, sprint, and dash.
- `PirateWorldBuilder.lua`: lobby, islands, gates, portals, signs, and world props.
- `PirateMobRuntime.lua`: mob AI, damage, bosses, rewards, drops, and scaling.
- `PirateTutorialClient.lua`: tutorial UI; currently opt-in with the player
  `ShowPirateTutorial` attribute so it does not reopen on every test.

The matching `*_task.json` files are payloads sent to Studio. After changing Lua
sources, rerun the appropriate generator in `outputs/roblox-codex-bridge/tools`
before sending the task.

## Local Setup

```bash
cd outputs/roblox-codex-bridge
cp bridge_config.example.json bridge_config.json
python3 bin/rbcodex.py start
python3 bin/rbcodex.py status
```

Install `roblox-plugin/RobloxCodexBridge.plugin.lua` into the Roblox Studio plugin
folder, restart Studio, enable `Game Settings > Security > Allow HTTP Requests`,
then click `Codex Bridge` in the Plugins toolbar.

The dashboard and bridge listen on `http://127.0.0.1:8734/`.

## Sending Current Tasks

Stop Play mode before applying tasks, then send them sequentially and wait for a
successful result after each one:

```bash
python3 bin/rbcodex.py send baselines/glossy-simulator-ui/pirate_world_task.json
python3 bin/rbcodex.py send baselines/glossy-simulator-ui/pirate_mobs_task.json
python3 bin/rbcodex.py send baselines/glossy-simulator-ui/progression_inventory_task.json
python3 bin/rbcodex.py send baselines/glossy-simulator-ui/baseline_task.json
python3 bin/rbcodex.py results
```

## Current Work State

The latest source changes make portal level requirements clearer with physical 3D
signs, keep the tutorial from reopening automatically, add a private top-screen
sword notification with damage, and add `EQUIP BEST` to the Bag window.

Before further visual expansion, play-test the current task set in Studio and
check the Studio log for Lua runtime errors. Keep GUI work responsive at multiple
viewport sizes and preserve the established glossy icon/button system.

## Security

`bridge_config.json` contains the local OpenAI API key and is ignored. Never commit
it, `.env` files, or `bridge_state.json`. Use the example config or environment
variables in a new workspace.
