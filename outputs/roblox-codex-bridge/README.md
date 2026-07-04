# Roblox Codex Bridge

Local software for connecting Codex/terminal commands with Roblox Studio.

This first version has three pieces:

- `server/bridge_server.py` - local HTTP server and task queue.
- `bin/rbcodex.py` - command prompt CLI for Codex or you.
- `roblox-plugin/RobloxCodexBridge.plugin.lua` - Roblox Studio plugin.

## Prompt Mode

The dashboard has a prompt box. You can type things like:

```text
Napravi mi obby sa checkpointima, coins, kill brick i finish zonom.
```

The bridge will turn the prompt into Roblox Studio tasks. For real AI planning, add an OpenAI API key in the dashboard `AI Settings` panel. The key is saved locally in `bridge_config.json` and is never shown back in plain text.

You can also start the bridge with an environment variable:

```bash
export OPENAI_API_KEY='your_api_key_here'
python3 bin/rbcodex.py start
```

Optional model override:

```bash
export OPENAI_MODEL='gpt-5.5'
```

Without `OPENAI_API_KEY`, prompt mode still works with a small local fallback planner for simple requests.

The dashboard also shows an activity/progress bar while it reads your prompt, generates Roblox operations, queues the task, and waits for the Studio plugin to execute it.

## Custom Models / Mesh Assets

Roblox `Part` objects are useful for blockouts, but they do not look like real Blender models. For publish-quality custom models, use a mesh pipeline:

1. Open `asset-kit/sushi-rush-meshes`.
2. In Roblox Studio, open View > Asset Manager.
3. Use Bulk Import and select the `.obj` files.
4. After Roblox creates the MeshParts/assets, place them in the map or copy their asset ids into a bridge prompt.

Included starter mesh files:

- `sushi_roll_custom.obj`
- `salmon_nigiri_custom.obj`
- `chef_counter_custom.obj`
- `sushi_cat_mascot_custom.obj`
- `paper_lantern_custom.obj`

Until meshes are imported/uploaded, the bridge can only create Roblox primitives, scripts, GUI, and insert existing Roblox assets by id.

## Install The Plugin

1. Open Roblox Studio.
2. Open the Plugins tab, then Plugin Folder.
3. Copy `roblox-plugin/RobloxCodexBridge.plugin.lua` into that folder.
4. Restart Roblox Studio.
5. In Roblox Studio, enable HTTP requests for the place: Game Settings > Security > Allow HTTP Requests.

## Start The Bridge

From this folder:

```bash
python3 bin/rbcodex.py start
```

Leave that terminal running.

Then in Roblox Studio, click the `Codex Bridge` button in the Codex toolbar.

## Send Commands

In another terminal:

```bash
python3 bin/rbcodex.py status
python3 bin/rbcodex.py prompt "napravi mi jednostavan obby"
python3 bin/rbcodex.py part --name CodexPlatform --x 0 --y 5 --z 0 --sx 12 --sy 1 --sz 12 --color '#22c55e'
python3 bin/rbcodex.py send examples/obby.json
python3 bin/rbcodex.py results
```

Codex can generate JSON task files and run:

```bash
python3 bin/rbcodex.py send path/to/task.json
```

## Supported Ops

Tasks are JSON objects with an `ops` array.

```json
{
  "title": "My Roblox edit",
  "ops": [
    {
      "op": "createPart",
      "name": "Platform",
      "position": [0, 5, 0],
      "size": [12, 1, 12],
      "color": "#22c55e",
      "anchored": true
    }
  ]
}
```

Available ops:

- `message`
- `clearWorkspace`
- `createFolder`
- `createModel`
- `createPart`
- `createSpawn`
- `createScript`
- `createLocalScript`
- `insertAsset`
- `setProperty`

The plugin also sends a Studio snapshot back to the dashboard, including Workspace objects, selected properties, recent bridge logs, and service counts. That lets prompt mode plan from what is currently in Studio.

## Notes

Roblox Studio plugins cannot directly let an external app control Studio without a bridge. This project uses localhost HTTP: Codex writes tasks to the bridge server, and the Roblox plugin fetches and executes those tasks inside Studio.

Keep this bridge local. It listens on `127.0.0.1` by default and should not be exposed to the internet.
