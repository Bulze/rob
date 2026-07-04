# Roblox Codex Bridge Project

This repository contains the local Codex-to-Roblox Studio bridge, Studio plugin,
reusable simulator UI baseline, generated visual assets, Blender source assets,
and the current pirate simulator game scripts/tasks.

The active project is in `outputs/roblox-codex-bridge`.

## Continue In Another Codex Workspace

1. Clone this repository and open the cloned folder as the Codex workspace.
2. Read `HANDOFF.md` for the current architecture, active files, and next work.
3. Copy `outputs/roblox-codex-bridge/bridge_config.example.json` to
   `outputs/roblox-codex-bridge/bridge_config.json`, then enter the API key in the
   local dashboard or use the `OPENAI_API_KEY` environment variable.
4. Install the included Roblox Studio plugin and enable HTTP requests in Studio.
5. Start the bridge from `outputs/roblox-codex-bridge`.

```bash
python3 bin/rbcodex.py start
```

Local API keys, bridge queue/history state, the Blender installer, and packaging
archives are intentionally excluded from Git.
