#!/usr/bin/env python3
import argparse
import json
import os
import shutil
import threading
import time
import urllib.error
import urllib.request
import uuid
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlparse


ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STATE_FILE = os.path.join(ROOT, "bridge_state.json")
CONFIG_FILE = os.path.join(ROOT, "bridge_config.json")
OPENAI_API_URL = "https://api.openai.com/v1/responses"
DEFAULT_OPENAI_MODEL = "gpt-5.5"
OPENAI_MODEL = os.environ.get("OPENAI_MODEL", DEFAULT_OPENAI_MODEL)
OPENAI_TIMEOUT_SECONDS = int(os.environ.get("OPENAI_TIMEOUT_SECONDS", "180"))
SENT_TASK_TIMEOUT_SECONDS = int(os.environ.get("SENT_TASK_TIMEOUT_SECONDS", "45"))
STATE_LOCK = threading.RLock()


DEFAULT_STATE = {
    "tasks": [],
    "results": [],
    "messages": [],
    "studio": {
        "connected": False,
        "lastSeenAt": None,
        "snapshot": {},
        "logs": [],
    },
    "activity": {
        "status": "idle",
        "label": "Idle",
        "detail": "Ready",
        "progress": 0,
        "updatedAt": None,
    },
}


def new_state():
    return json.loads(json.dumps(DEFAULT_STATE))


def load_state():
    with STATE_LOCK:
        if not os.path.exists(STATE_FILE):
            return new_state()
        with open(STATE_FILE, "r", encoding="utf-8") as handle:
            raw = handle.read()
        try:
            state = json.loads(raw)
        except json.JSONDecodeError:
            decoder = json.JSONDecoder()
            try:
                state, end = decoder.raw_decode(raw)
            except json.JSONDecodeError:
                backup = STATE_FILE + ".broken.%d.bak" % int(time.time())
                shutil.copyfile(STATE_FILE, backup)
                state = new_state()
                save_state(state)
            else:
                backup = STATE_FILE + ".corrupt.%d.bak" % int(time.time())
                shutil.copyfile(STATE_FILE, backup)
                with open(STATE_FILE, "w", encoding="utf-8") as handle:
                    handle.write(raw[:end])
    for key, value in new_state().items():
        state.setdefault(key, value)
    state["studio"].setdefault("logs", [])
    return state


def save_state(state):
    with STATE_LOCK:
        tmp = STATE_FILE + ".tmp"
        with open(tmp, "w", encoding="utf-8") as handle:
            json.dump(state, handle, indent=2)
            handle.flush()
            os.fsync(handle.fileno())
        os.replace(tmp, STATE_FILE)


def load_config():
    if not os.path.exists(CONFIG_FILE):
        return {"openaiApiKey": "", "model": OPENAI_MODEL}
    with open(CONFIG_FILE, "r", encoding="utf-8") as handle:
        config = json.load(handle)
    config.setdefault("openaiApiKey", "")
    config.setdefault("model", OPENAI_MODEL)
    return config


def save_config(config):
    tmp = CONFIG_FILE + ".tmp"
    with open(tmp, "w", encoding="utf-8") as handle:
        json.dump(config, handle, indent=2)
    os.replace(tmp, CONFIG_FILE)
    try:
        os.chmod(CONFIG_FILE, 0o600)
    except OSError:
        pass


def get_api_key():
    return os.environ.get("OPENAI_API_KEY") or load_config().get("openaiApiKey") or ""


def get_model():
    return os.environ.get("OPENAI_MODEL") or load_config().get("model") or DEFAULT_OPENAI_MODEL


def mask_secret(value):
    if not value:
        return ""
    if len(value) <= 10:
        return "set"
    return value[:7] + "..." + value[-4:]


def set_activity(state, status, label, detail, progress):
    state["activity"] = {
        "status": status,
        "label": label,
        "detail": detail,
        "progress": max(0, min(100, int(progress))),
        "updatedAt": time.time(),
    }
    save_state(state)


def add_message(state, role, text, kind="chat", data=None):
    message = {
        "id": str(uuid.uuid4()),
        "role": role,
        "kind": kind,
        "text": text,
        "data": data or {},
        "createdAt": time.time(),
    }
    state["messages"].append(message)
    state["messages"] = state["messages"][-80:]
    return message


def add_task(state, payload):
    task = {
        "id": payload.get("id") or str(uuid.uuid4()),
        "title": payload.get("title") or "Codex task",
        "createdAt": time.time(),
        "status": "pending",
        "ops": payload.get("ops") or [],
        "notes": payload.get("notes") or "",
    }
    if not isinstance(task["ops"], list):
        raise ValueError("tasks require an ops array")
    state["tasks"].append(task)
    return task


def requeue_stale_sent_tasks(state):
    now = time.time()
    changed = 0
    for task in state["tasks"]:
        if task.get("status") != "sent":
            continue
        sent_at = task.get("sentAt") or now
        if now - sent_at >= SENT_TASK_TIMEOUT_SECONDS:
            task["status"] = "pending"
            task["requeuedAt"] = now
            task["requeueCount"] = int(task.get("requeueCount") or 0) + 1
            changed += 1
    return changed


def json_response(handler, status, payload):
    body = json.dumps(payload).encode("utf-8")
    handler.send_response(status)
    handler.send_header("Content-Type", "application/json")
    handler.send_header("Access-Control-Allow-Origin", "*")
    handler.send_header("Access-Control-Allow-Methods", "GET,POST,OPTIONS")
    handler.send_header("Access-Control-Allow-Headers", "Content-Type")
    handler.send_header("Content-Length", str(len(body)))
    handler.end_headers()
    handler.wfile.write(body)


def html_response(handler, status, body):
    encoded = body.encode("utf-8")
    handler.send_response(status)
    handler.send_header("Content-Type", "text/html; charset=utf-8")
    handler.send_header("Content-Length", str(len(encoded)))
    handler.end_headers()
    handler.wfile.write(encoded)


def read_json(handler):
    size = int(handler.headers.get("Content-Length", "0"))
    if size == 0:
        return {}
    raw = handler.rfile.read(size).decode("utf-8")
    return json.loads(raw)


def response_text(payload):
    chunks = []
    for item in payload.get("output", []):
        if item.get("type") == "message":
            for content in item.get("content", []):
                if content.get("type") == "output_text":
                    chunks.append(content.get("text", ""))
    return "\n".join(chunks).strip()


def op_schema():
    return {
        "type": "object",
        "additionalProperties": False,
        "properties": {
            "answer": {"type": "string"},
            "task": {
                "type": "object",
                "additionalProperties": False,
                "properties": {
                    "title": {"type": "string"},
                    "notes": {"type": "string"},
                    "ops": {
                        "type": "array",
                        "items": {
                            "type": "object",
                            "additionalProperties": True,
                            "properties": {
                                "op": {"type": "string"},
                            },
                            "required": ["op"],
                        },
                    },
                },
                "required": ["title", "notes", "ops"],
            },
        },
        "required": ["answer", "task"],
    }


def call_openai(prompt, studio):
    api_key = get_api_key()
    if not api_key:
        return None

    system = """You are Roblox Codex Bridge, an expert Roblox Studio builder.
Convert the user request into safe Roblox Studio operations.
Return JSON only. Use available ops:
message, clearWorkspace, createFolder, createModel, createPart, createSpawn,
createScript, createLocalScript, insertAsset, setProperty, createEditableMesh.
createPart supports name, parent, shape Block/Ball/Cylinder, position [x,y,z],
size [x,y,z], color "#RRGGBB", anchored boolean, material string.
createEditableMesh supports name, parent, vertices [[x,y,z]], faces [[a,b,c] or
[a,b,c,d]] using 1-based vertex indexes, position, size, color, material.
createScript supports name, parent, source. Prefer ServerScriptService for server scripts.
For full gameplay systems, create Lua scripts and GUI LocalScripts where needed.
Do not claim Part-based geometry is a Blender/custom mesh model. If the user asks
for real custom models and no manual import, prefer createEditableMesh procedural
models. Use inserted Roblox asset ids only when the user provides/approves them.
Keep Part-only output labeled as a prototype/blockout.
Do not invent unsupported operations."""
    user = {
        "request": prompt,
        "studio_snapshot": studio.get("snapshot", {}),
        "recent_logs": studio.get("logs", [])[-20:],
    }
    body = {
        "model": get_model(),
        "input": [
            {"role": "developer", "content": system},
            {"role": "user", "content": json.dumps(user)},
        ],
        "text": {
            "format": {
                "type": "json_schema",
                "name": "roblox_codex_plan",
                "strict": False,
                "schema": op_schema(),
            }
        },
    }
    req = urllib.request.Request(
        OPENAI_API_URL,
        data=json.dumps(body).encode("utf-8"),
        headers={
            "Content-Type": "application/json",
            "Authorization": "Bearer %s" % api_key,
        },
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=OPENAI_TIMEOUT_SECONDS) as response:
        payload = json.loads(response.read().decode("utf-8"))
    text = response_text(payload)
    return json.loads(text)


def local_plan(prompt, studio):
    lower = prompt.lower()
    ops = []
    answer = "Napravio sam osnovni plan lokalno. Za pravi AI nivo dodaj OpenAI API key u Settings panelu."

    if "clear" in lower or "ocisti" in lower or "očisti" in lower:
        ops.append({"op": "clearWorkspace", "confirm": True})

    if "simulator" in lower or "rebirth" in lower or "coin" in lower or "coins" in lower:
        ops.extend([
            {"op": "createFolder", "name": "SimulatorMap", "parent": "Workspace"},
            {"op": "createSpawn", "name": "Spawn", "parent": "SimulatorMap", "position": [0, 3, 0], "size": [10, 1, 10], "color": "#22c55e"},
            {"op": "createPart", "name": "MainPlaza", "parent": "SimulatorMap", "position": [0, 0, 0], "size": [80, 1, 80], "color": "#60a5fa", "anchored": True, "material": "Grass"},
            {"op": "createPart", "name": "CoinPad", "parent": "SimulatorMap", "position": [0, 2, -18], "size": [12, 1, 12], "color": "#facc15", "anchored": True, "material": "Neon"},
            {"op": "createPart", "name": "RebirthPad", "parent": "SimulatorMap", "position": [22, 2, 0], "size": [12, 1, 12], "color": "#a855f7", "anchored": True, "material": "Neon"},
            {"op": "createPart", "name": "ShopPad", "parent": "SimulatorMap", "position": [-22, 2, 0], "size": [12, 1, 12], "color": "#38bdf8", "anchored": True, "material": "Neon"},
            {"op": "createScript", "name": "SimulatorServer", "parent": "ServerScriptService", "source": "local Players = game:GetService('Players')\n\nlocal function setup(player)\n    local leaderstats = Instance.new('Folder')\n    leaderstats.Name = 'leaderstats'\n    leaderstats.Parent = player\n\n    local coins = Instance.new('IntValue')\n    coins.Name = 'Coins'\n    coins.Value = 0\n    coins.Parent = leaderstats\n\n    local rebirths = Instance.new('IntValue')\n    rebirths.Name = 'Rebirths'\n    rebirths.Value = 0\n    rebirths.Parent = leaderstats\nend\n\nPlayers.PlayerAdded:Connect(setup)\n\nlocal function touchPad(partName, callback)\n    local part = workspace:FindFirstChild(partName, true)\n    if not part then return end\n    local debounce = {}\n    part.Touched:Connect(function(hit)\n        local player = Players:GetPlayerFromCharacter(hit.Parent)\n        if not player or debounce[player] then return end\n        debounce[player] = true\n        callback(player)\n        task.delay(0.5, function() debounce[player] = nil end)\n    end)\nend\n\ntouchPad('CoinPad', function(player)\n    local stats = player:FindFirstChild('leaderstats')\n    if stats then\n        stats.Coins.Value += 1 + (stats.Rebirths.Value * 2)\n    end\nend)\n\ntouchPad('RebirthPad', function(player)\n    local stats = player:FindFirstChild('leaderstats')\n    if stats and stats.Coins.Value >= 25 then\n        stats.Coins.Value = 0\n        stats.Rebirths.Value += 1\n    end\nend)\n\nprint('Codex simulator game systems loaded')"},
            {"op": "createLocalScript", "name": "SimulatorGui", "parent": "StarterGui", "source": "local Players = game:GetService('Players')\nlocal player = Players.LocalPlayer\nlocal gui = Instance.new('ScreenGui')\ngui.Name = 'SimulatorGui'\ngui.ResetOnSpawn = false\ngui.Parent = player:WaitForChild('PlayerGui')\n\nlocal label = Instance.new('TextLabel')\nlabel.Size = UDim2.new(0, 320, 0, 70)\nlabel.Position = UDim2.new(0, 20, 0, 20)\nlabel.BackgroundColor3 = Color3.fromRGB(17, 24, 39)\nlabel.TextColor3 = Color3.fromRGB(255, 255, 255)\nlabel.TextScaled = true\nlabel.Font = Enum.Font.GothamBold\nlabel.Parent = gui\n\nlocal function update()\n    local stats = player:FindFirstChild('leaderstats')\n    if not stats then return end\n    label.Text = 'Coins: ' .. stats.Coins.Value .. ' | Rebirths: ' .. stats.Rebirths.Value\nend\n\nplayer:WaitForChild('leaderstats'):WaitForChild('Coins').Changed:Connect(update)\nplayer.leaderstats:WaitForChild('Rebirths').Changed:Connect(update)\nupdate()"},
        ])
    elif "obby" in lower or "parkour" in lower:
        ops.extend([
            {"op": "createPart", "name": "StartPlatform", "position": [0, 1, 0], "size": [16, 1, 16], "color": "#22c55e", "anchored": True},
            {"op": "createPart", "name": "JumpPlatform1", "position": [0, 3, -18], "size": [10, 1, 10], "color": "#38bdf8", "anchored": True},
            {"op": "createPart", "name": "JumpPlatform2", "position": [12, 5, -34], "size": [8, 1, 8], "color": "#facc15", "anchored": True},
            {"op": "createPart", "name": "FinishPlatform", "position": [0, 7, -52], "size": [18, 1, 18], "color": "#a855f7", "anchored": True},
            {"op": "createPart", "name": "Hazard", "position": [0, 2, -34], "size": [20, 1, 4], "color": "#ef4444", "anchored": True},
        ])
    elif "model" in lower or "kuca" in lower or "kuća" in lower or "house" in lower:
        ops.extend([
            {"op": "createFolder", "name": "CodexHouse", "parent": "Workspace"},
            {"op": "createPart", "name": "HouseFloor", "parent": "CodexHouse", "position": [0, 1, 0], "size": [18, 1, 14], "color": "#6b7280", "anchored": True},
            {"op": "createPart", "name": "FrontWall", "parent": "CodexHouse", "position": [0, 5, -7], "size": [18, 8, 1], "color": "#d6d3d1", "anchored": True},
            {"op": "createPart", "name": "BackWall", "parent": "CodexHouse", "position": [0, 5, 7], "size": [18, 8, 1], "color": "#d6d3d1", "anchored": True},
            {"op": "createPart", "name": "Roof", "parent": "CodexHouse", "position": [0, 10, 0], "size": [20, 2, 16], "color": "#ef4444", "anchored": True},
        ])
    else:
        ops.append({"op": "message", "text": prompt})

    if studio.get("snapshot", {}).get("workspaceCount") is not None:
        answer += " Vidim Studio snapshot: Workspace ima %s objekata." % studio["snapshot"].get("workspaceCount")

    return {
        "answer": answer,
        "task": {
            "title": "Prompt: " + prompt[:60],
            "notes": prompt,
            "ops": ops,
        },
    }


def build_prompt_task(prompt, state):
    if not get_api_key():
        plan = local_plan(prompt, state["studio"])
        plan["source"] = "local-fallback"
        return plan

    try:
        plan = call_openai(prompt, state["studio"])
        plan["answer"] = plan.get("answer") or "Spremio sam Roblox task iz prompta."
        plan["source"] = "openai"
        return plan
    except urllib.error.HTTPError as exc:
        detail = exc.read().decode("utf-8", errors="replace")
        plan = local_plan(prompt, state["studio"])
        plan["answer"] = "OpenAI API nije uspeo (%s). %s" % (exc.code, plan["answer"])
        plan["source"] = "local-fallback"
        plan["error"] = detail[:800]
        return plan
    except TimeoutError as exc:
        plan = local_plan(prompt, state["studio"])
        plan["answer"] = "OpenAI API je presporo odgovorio, pa sam prebacio na lokalni fallback. Pokušaj ponovo ili koristi manji prompt."
        plan["source"] = "local-fallback"
        plan["error"] = str(exc)
        return plan
    except Exception as exc:
        plan = local_plan(prompt, state["studio"])
        if "timed out" in str(exc).lower():
            plan["answer"] = "OpenAI API je timeout-ovao, pa sam prebacio na lokalni fallback. Prompt nije izgubljen."
        plan["source"] = "local-fallback"
        plan["error"] = str(exc)
        return plan


def dashboard_html():
    return """<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Roblox Codex Bridge</title>
  <style>
    :root {
      color-scheme: dark;
      --bg: #101114; --side: #15171b; --panel: #1b1f25; --panel-2: #242a32;
      --line: #343a45; --text: #f3f5f7; --muted: #aab3c0; --green: #42d392;
      --blue: #58a6ff; --yellow: #f2cc60; --red: #ff6b6b;
    }
    * { box-sizing: border-box; }
    body { margin: 0; background: var(--bg); color: var(--text); font-family: ui-sans-serif, system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif; }
    header { border-bottom: 1px solid var(--line); padding: 16px 22px; display: flex; align-items: center; justify-content: space-between; gap: 14px; }
    h1 { margin: 0; font-size: 20px; font-weight: 750; letter-spacing: 0; }
    h2 { margin: 0 0 10px; color: var(--muted); font-size: 13px; text-transform: uppercase; letter-spacing: 0; }
    main { display: grid; grid-template-columns: minmax(300px, 380px) 1fr minmax(260px, 340px); min-height: calc(100vh - 65px); }
    aside, .right { background: var(--side); padding: 18px; }
    aside { border-right: 1px solid var(--line); }
    .right { border-left: 1px solid var(--line); }
    section { padding: 18px; }
    .status { display: inline-flex; gap: 8px; align-items: center; color: var(--muted); font-size: 14px; }
    .dot { width: 9px; height: 9px; border-radius: 999px; background: var(--yellow); }
    .dot.ok { background: var(--green); }
    .panel, .metric, .msg, .item { background: var(--panel); border: 1px solid var(--line); border-radius: 8px; }
    .panel { padding: 14px; margin-bottom: 14px; }
    .metric-grid { display: grid; grid-template-columns: repeat(3, 1fr); gap: 8px; margin-bottom: 14px; }
    .metric { padding: 12px; min-width: 0; }
    .metric b { display: block; font-size: 22px; margin-bottom: 3px; }
    .metric span { color: var(--muted); font-size: 12px; }
    textarea, input {
      width: 100%; border: 1px solid var(--line); border-radius: 8px; background: #0d0f12;
      color: var(--text); padding: 11px; font: 13px ui-monospace, SFMono-Regular, Menlo, Consolas, monospace;
    }
    textarea { min-height: 150px; resize: vertical; line-height: 1.45; margin-bottom: 10px; }
    .prompt { min-height: 95px; font-family: inherit; font-size: 15px; }
    button {
      border: 1px solid var(--line); border-radius: 7px; background: var(--panel-2); color: var(--text);
      height: 36px; padding: 0 12px; cursor: pointer; font-weight: 700;
    }
    button:hover { border-color: var(--blue); }
    .primary { background: #1d4ed8; border-color: #2563eb; }
    .button-row { display: flex; gap: 8px; flex-wrap: wrap; }
    .progress-wrap { height: 10px; border: 1px solid var(--line); background: #0d0f12; border-radius: 999px; overflow: hidden; margin: 8px 0 10px; }
    .progress-bar { width: 0%; height: 100%; background: var(--blue); transition: width 180ms ease; }
    .small { color: var(--muted); font-size: 12px; line-height: 1.35; }
    .key-row { display: grid; grid-template-columns: 1fr; gap: 8px; }
    .chat { display: grid; gap: 10px; align-content: start; }
    .msg { padding: 13px; }
    .msg.user { border-color: #365f9c; }
    .msg.assistant { border-color: #2f6b50; }
    .msg .meta { color: var(--muted); font-size: 12px; margin-bottom: 7px; display: flex; justify-content: space-between; gap: 10px; }
    .msg .text { white-space: pre-wrap; line-height: 1.45; }
    .list { display: grid; gap: 10px; }
    .item { padding: 12px; }
    .top { display: flex; justify-content: space-between; gap: 10px; align-items: flex-start; margin-bottom: 8px; }
    .title { font-weight: 730; }
    .badge { border: 1px solid var(--line); border-radius: 999px; padding: 3px 8px; font-size: 12px; color: var(--muted); white-space: nowrap; }
    .badge.pending { color: var(--yellow); } .badge.sent { color: var(--blue); } .badge.done { color: var(--green); } .badge.failed { color: var(--red); }
    pre { overflow: auto; margin: 0; color: var(--muted); font-size: 12px; line-height: 1.45; white-space: pre-wrap; word-break: break-word; }
    .empty { color: var(--muted); border: 1px dashed var(--line); border-radius: 8px; padding: 16px; text-align: center; }
    @media (max-width: 1000px) { main { grid-template-columns: 1fr; } aside, .right { border: 0; border-bottom: 1px solid var(--line); } }
  </style>
</head>
<body>
  <header>
    <h1>Roblox Codex Bridge</h1>
    <div class="status"><span id="dot" class="dot"></span><span id="statusText">Connecting...</span></div>
  </header>
  <main>
    <aside>
      <div class="metric-grid">
        <div class="metric"><b id="pendingCount">0</b><span>Pending</span></div>
        <div class="metric"><b id="resultCount">0</b><span>Results</span></div>
        <div class="metric"><b id="studioCount">0</b><span>Studio</span></div>
      </div>
      <div class="panel">
        <h2>Activity</h2>
        <div class="progress-wrap"><div id="progressBar" class="progress-bar"></div></div>
        <pre id="activityBox">Idle</pre>
      </div>
      <div class="panel">
        <h2>Prompt</h2>
        <textarea id="promptBox" class="prompt" placeholder="Npr. napravi mi kompletan obby sa checkpointima, coins, kill brick i finish zonu"></textarea>
        <div class="button-row">
          <button id="promptBtn" class="primary">Run Prompt</button>
          <button id="debugBtn">Debug Studio</button>
        </div>
      </div>
      <div class="panel">
        <h2>AI Settings</h2>
        <div class="key-row">
          <input id="apiKeyInput" type="password" placeholder="OpenAI API key">
          <input id="modelInput" type="text" placeholder="Model, npr. gpt-5.5">
          <div class="button-row">
            <button id="saveKeyBtn">Save Key</button>
            <button id="clearKeyBtn">Clear Key</button>
          </div>
          <div id="keyStatus" class="small">Key not set</div>
        </div>
      </div>
      <div class="panel">
        <h2>Raw Task</h2>
        <textarea id="taskBox">{ "title": "Create part", "ops": [{ "op": "createPart", "name": "DashboardPlatform", "position": [0, 5, 0], "size": [12, 1, 12], "color": "#58a6ff", "anchored": true }] }</textarea>
        <div class="button-row">
          <button id="sendBtn">Send JSON</button>
          <button id="obbyBtn">Load Obby</button>
          <button id="resetBtn">Reset</button>
        </div>
      </div>
      <div class="panel">
        <h2>Install Plugin</h2>
        <pre>Roblox Studio > Plugins > Plugin Folder.
Copy roblox-plugin/RobloxCodexBridge.plugin.lua there.
Restart Studio. Enable Game Settings > Security > Allow HTTP Requests.
Click Codex Bridge.</pre>
      </div>
    </aside>
    <section>
      <div class="chat" id="chat"></div>
    </section>
    <div class="right">
      <div class="panel">
        <h2>Studio Snapshot</h2>
        <pre id="studioBox">No Studio data yet</pre>
      </div>
      <div class="panel">
        <h2>Tasks</h2>
        <div id="tasks" class="list"></div>
      </div>
      <div class="panel">
        <h2>Results</h2>
        <div id="results" class="list"></div>
      </div>
    </div>
  </main>
  <script>
    const obbyTask = {
      title: "Create simple obby starter",
      ops: [
        { op: "clearWorkspace", confirm: true },
        { op: "createPart", name: "StartPlatform", position: [0, 1, 0], size: [16, 1, 16], color: "#22c55e", anchored: true },
        { op: "createPart", name: "JumpPad1", position: [0, 3, -18], size: [10, 1, 10], color: "#38bdf8", anchored: true },
        { op: "createPart", name: "JumpPad2", position: [12, 5, -34], size: [8, 1, 8], color: "#facc15", anchored: true },
        { op: "createPart", name: "FinishPlatform", position: [0, 7, -52], size: [18, 1, 18], color: "#a855f7", anchored: true },
        { op: "createPart", name: "Hazard", position: [0, 2, -34], size: [20, 1, 4], color: "#ef4444", anchored: true }
      ]
    };
    async function api(path, options = {}) {
      const response = await fetch(path, options);
      if (!response.ok) throw new Error(await response.text());
      return response.json();
    }
    function renderList(el, items, emptyText) {
      el.innerHTML = "";
      if (!items.length) {
        const empty = document.createElement("div");
        empty.className = "empty";
        empty.textContent = emptyText;
        el.appendChild(empty);
        return;
      }
      for (const item of items.slice().reverse().slice(0, 10)) {
        const card = document.createElement("div");
        card.className = "item";
        const top = document.createElement("div");
        top.className = "top";
        const title = document.createElement("div");
        title.className = "title";
        title.textContent = item.title || item.taskId || item.id;
        const badge = document.createElement("div");
        badge.className = "badge " + (item.status || (item.ok ? "done" : "failed"));
        badge.textContent = item.status || (item.ok ? "ok" : "failed");
        top.append(title, badge);
        const pre = document.createElement("pre");
        pre.textContent = JSON.stringify(item, null, 2);
        card.append(top, pre);
        el.appendChild(card);
      }
    }
    function renderChat(messages) {
      const chat = document.getElementById("chat");
      chat.innerHTML = "";
      if (!messages.length) {
        const empty = document.createElement("div");
        empty.className = "empty";
        empty.textContent = "Kucaj prompt levo. Bridge ce ga pretvoriti u Roblox Studio task.";
        chat.appendChild(empty);
        return;
      }
      for (const message of messages.slice().reverse()) {
        const div = document.createElement("div");
        div.className = "msg " + message.role;
        const meta = document.createElement("div");
        meta.className = "meta";
        meta.innerHTML = `<span>${message.role}</span><span>${message.kind}</span>`;
        const text = document.createElement("div");
        text.className = "text";
        text.textContent = message.text;
        div.append(meta, text);
        chat.appendChild(div);
      }
    }
    async function refresh() {
      try {
        const [health, tasks, results, messages, studio, settings, activity] = await Promise.all([
          api("/health"), api("/tasks"), api("/results"), api("/messages"), api("/studio"), api("/settings"), api("/activity")
        ]);
        document.getElementById("dot").className = "dot ok";
        document.getElementById("statusText").textContent = health.aiEnabled ? "Bridge online + AI enabled" : "Bridge online, AI key not set";
        document.getElementById("pendingCount").textContent = health.pending;
        document.getElementById("resultCount").textContent = health.results;
        document.getElementById("studioCount").textContent = studio.studio.snapshot.workspaceCount || 0;
        document.getElementById("progressBar").style.width = (activity.activity.progress || 0) + "%";
        document.getElementById("activityBox").textContent = `${activity.activity.label || "Idle"}\n${activity.activity.detail || ""}`;
        document.getElementById("keyStatus").textContent = settings.settings.aiEnabled ? `Saved: ${settings.settings.maskedKey} | Model: ${settings.settings.model}` : "Key not set";
        if (!document.getElementById("modelInput").value) document.getElementById("modelInput").value = settings.settings.model || "gpt-5.5";
        document.getElementById("studioBox").textContent = JSON.stringify(studio.studio, null, 2);
        renderChat(messages.messages || []);
        renderList(document.getElementById("tasks"), tasks.tasks || [], "No tasks yet");
        renderList(document.getElementById("results"), results.results || [], "No results yet");
      } catch (err) {
        document.getElementById("dot").className = "dot";
        document.getElementById("statusText").textContent = "Bridge offline";
      }
    }
    async function postJson(path, payload) {
      return api(path, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(payload) });
    }
    document.getElementById("promptBtn").addEventListener("click", async () => {
      const prompt = document.getElementById("promptBox").value.trim();
      if (!prompt) return;
      document.getElementById("promptBtn").disabled = true;
      try {
        await postJson("/prompt", { prompt });
        document.getElementById("promptBox").value = "";
      } finally {
        document.getElementById("promptBtn").disabled = false;
        refresh();
      }
    });
    document.getElementById("debugBtn").addEventListener("click", async () => {
      await postJson("/prompt", { prompt: "Pregledaj Studio snapshot i logove. Reci sta treba popraviti i napravi task ako vidis problem." });
      refresh();
    });
    document.getElementById("saveKeyBtn").addEventListener("click", async () => {
      const openaiApiKey = document.getElementById("apiKeyInput").value.trim();
      const model = document.getElementById("modelInput").value.trim();
      await postJson("/settings", { openaiApiKey, model });
      document.getElementById("apiKeyInput").value = "";
      refresh();
    });
    document.getElementById("clearKeyBtn").addEventListener("click", async () => {
      await postJson("/settings", { openaiApiKey: "", clearKey: true, model: document.getElementById("modelInput").value.trim() });
      document.getElementById("apiKeyInput").value = "";
      refresh();
    });
    document.getElementById("sendBtn").addEventListener("click", async () => {
      await postJson("/tasks", JSON.parse(document.getElementById("taskBox").value));
      refresh();
    });
    document.getElementById("obbyBtn").addEventListener("click", () => {
      document.getElementById("taskBox").value = JSON.stringify(obbyTask, null, 2);
    });
    document.getElementById("resetBtn").addEventListener("click", async () => {
      await postJson("/reset", {});
      refresh();
    });
    refresh();
    setInterval(refresh, 1500);
  </script>
</body>
</html>"""


class BridgeHandler(BaseHTTPRequestHandler):
    server_version = "RobloxCodexBridge/0.3"

    def log_message(self, fmt, *args):
        print("[%s] %s" % (self.log_date_time_string(), fmt % args))

    def do_OPTIONS(self):
        json_response(self, 200, {"ok": True})

    def do_GET(self):
        parsed = urlparse(self.path)
        state = load_state()

        if parsed.path == "/":
            html_response(self, 200, dashboard_html())
            return

        if parsed.path == "/health":
            requeued = requeue_stale_sent_tasks(state)
            if requeued:
                state["activity"] = {
                    "status": "queued",
                    "label": "Requeued stale task",
                    "detail": "%s task(s) were sent but no Studio result arrived, so they were moved back to pending." % requeued,
                    "progress": 75,
                    "updatedAt": time.time(),
                }
                save_state(state)
            pending = len([task for task in state["tasks"] if task["status"] == "pending"])
            json_response(self, 200, {
                "ok": True,
                "name": "roblox-codex-bridge",
                "version": "0.3",
                "aiEnabled": bool(get_api_key()),
                "model": get_model(),
                "pending": pending,
                "results": len(state["results"]),
                "studioConnected": bool(state["studio"].get("connected")),
            })
            return

        if parsed.path == "/tasks":
            changed = requeue_stale_sent_tasks(state)
            if changed:
                save_state(state)
            json_response(self, 200, {"ok": True, "tasks": state["tasks"]})
            return

        if parsed.path == "/tasks/pending":
            requeue_stale_sent_tasks(state)
            query = parse_qs(parsed.query)
            limit = int(query.get("limit", ["5"])[0])
            pending = [task for task in state["tasks"] if task["status"] == "pending"][:limit]
            now = time.time()
            for task in pending:
                task["status"] = "sent"
                task["sentAt"] = now
            save_state(state)
            json_response(self, 200, {"ok": True, "tasks": pending})
            return

        if parsed.path == "/results":
            json_response(self, 200, {"ok": True, "results": state["results"]})
            return

        if parsed.path == "/messages":
            json_response(self, 200, {"ok": True, "messages": state["messages"]})
            return

        if parsed.path == "/studio":
            json_response(self, 200, {"ok": True, "studio": state["studio"]})
            return

        if parsed.path == "/activity":
            json_response(self, 200, {"ok": True, "activity": state["activity"]})
            return

        if parsed.path == "/settings":
            config = load_config()
            active_key = get_api_key()
            json_response(self, 200, {
                "ok": True,
                "settings": {
                    "aiEnabled": bool(active_key),
                    "maskedKey": mask_secret(active_key),
                    "model": get_model(),
                    "keySource": "env" if os.environ.get("OPENAI_API_KEY") else ("saved" if config.get("openaiApiKey") else "none"),
                },
            })
            return

        json_response(self, 404, {"ok": False, "error": "Unknown endpoint"})

    def do_POST(self):
        parsed = urlparse(self.path)
        state = load_state()

        try:
            payload = read_json(self)
        except Exception as exc:
            json_response(self, 400, {"ok": False, "error": "Invalid JSON: %s" % exc})
            return

        if parsed.path == "/prompt":
            prompt = (payload.get("prompt") or "").strip()
            if not prompt:
                json_response(self, 400, {"ok": False, "error": "prompt is required"})
                return
            set_activity(state, "running", "Reading prompt", "Capturing current request and Studio context.", 8)
            state = load_state()
            add_message(state, "user", prompt, "prompt")
            set_activity(state, "running", "Planning Roblox changes", "Generating operations from your prompt.", 28)
            state = load_state()
            plan = build_prompt_task(prompt, state)
            set_activity(state, "running", "Queueing Studio task", "Saving generated Roblox operations for the Studio plugin.", 72)
            state = load_state()
            task = add_task(state, plan["task"])
            add_message(state, "assistant", plan["answer"], plan.get("source", "planner"), {"taskId": task["id"], "error": plan.get("error")})
            state["activity"] = {
                "status": "queued",
                "label": "Waiting for Roblox Studio",
                "detail": "Task queued. Click Codex Bridge in Roblox Studio if it is not connected.",
                "progress": 90,
                "updatedAt": time.time(),
            }
            save_state(state)
            json_response(self, 201, {"ok": True, "plan": plan, "task": task})
            return

        if parsed.path == "/settings":
            config = load_config()
            if payload.get("clearKey"):
                config["openaiApiKey"] = ""
            elif "openaiApiKey" in payload and (payload.get("openaiApiKey") or "").strip():
                config["openaiApiKey"] = (payload.get("openaiApiKey") or "").strip()
            if "model" in payload and (payload.get("model") or "").strip():
                config["model"] = (payload.get("model") or "").strip()
            save_config(config)
            state["activity"] = {
                "status": "idle",
                "label": "Settings saved",
                "detail": "AI key is saved locally." if config.get("openaiApiKey") else "AI key is cleared.",
                "progress": 0,
                "updatedAt": time.time(),
            }
            save_state(state)
            json_response(self, 200, {
                "ok": True,
                "settings": {
                    "aiEnabled": bool(get_api_key()),
                    "maskedKey": mask_secret(get_api_key()),
                    "model": get_model(),
                    "keySource": "env" if os.environ.get("OPENAI_API_KEY") else ("saved" if config.get("openaiApiKey") else "none"),
                },
            })
            return

        if parsed.path == "/tasks":
            try:
                task = add_task(state, payload)
            except ValueError as exc:
                json_response(self, 400, {"ok": False, "error": str(exc)})
                return
            state["activity"] = {
                "status": "queued",
                "label": "Raw task queued",
                "detail": "Waiting for Roblox Studio plugin to pull the task.",
                "progress": 90,
                "updatedAt": time.time(),
            }
            save_state(state)
            json_response(self, 201, {"ok": True, "task": task})
            return

        if parsed.path.startswith("/tasks/") and parsed.path.endswith("/result"):
            task_id = parsed.path.split("/")[2]
            matched = None
            for task in state["tasks"]:
                if task["id"] == task_id:
                    matched = task
                    task["status"] = "done" if payload.get("ok") else "failed"
                    task["finishedAt"] = time.time()
                    break
            result = {
                "taskId": task_id,
                "ok": bool(payload.get("ok")),
                "message": payload.get("message") or "",
                "details": payload.get("details") or {},
                "createdAt": time.time(),
            }
            state["results"].append(result)
            add_message(state, "assistant", result["message"], "studio-result", {"taskId": task_id, "details": result["details"]})
            state["activity"] = {
                "status": "done" if payload.get("ok") else "failed",
                "label": "Studio finished" if payload.get("ok") else "Studio task failed",
                "detail": result["message"],
                "progress": 100,
                "updatedAt": time.time(),
            }
            save_state(state)
            json_response(self, 200, {"ok": True, "task": matched, "result": result})
            return

        if parsed.path == "/studio/snapshot":
            state["studio"]["connected"] = True
            state["studio"]["lastSeenAt"] = time.time()
            state["studio"]["snapshot"] = payload.get("snapshot") or {}
            logs = payload.get("logs") or []
            if isinstance(logs, list):
                state["studio"]["logs"].extend(logs)
                state["studio"]["logs"] = state["studio"]["logs"][-100:]
            save_state(state)
            json_response(self, 200, {"ok": True})
            return

        if parsed.path == "/reset":
            save_state(new_state())
            json_response(self, 200, {"ok": True})
            return

        if parsed.path == "/tasks/requeue-stale":
            changed = requeue_stale_sent_tasks(state)
            if changed:
                state["activity"] = {
                    "status": "queued",
                    "label": "Requeued stale task",
                    "detail": "%s stale task(s) moved back to pending." % changed,
                    "progress": 75,
                    "updatedAt": time.time(),
                }
                save_state(state)
            json_response(self, 200, {"ok": True, "requeued": changed})
            return

        json_response(self, 404, {"ok": False, "error": "Unknown endpoint"})


def main():
    parser = argparse.ArgumentParser(description="Local bridge between Codex CLI and Roblox Studio.")
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", default=8734, type=int)
    args = parser.parse_args()

    if not os.path.exists(STATE_FILE):
        save_state(new_state())

    server = ThreadingHTTPServer((args.host, args.port), BridgeHandler)
    print("Roblox Codex Bridge listening on http://%s:%s" % (args.host, args.port))
    print("AI enabled: %s (model %s)" % (bool(get_api_key()), get_model()))
    print("State file: %s" % STATE_FILE)
    server.serve_forever()


if __name__ == "__main__":
    main()
