#!/usr/bin/env python3
import argparse
import json
import os
import subprocess
import sys
import urllib.error
import urllib.request


ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SERVER = os.environ.get("RBCODEX_SERVER", "http://127.0.0.1:8734")


def request(method, path, payload=None):
    data = None
    headers = {}
    if payload is not None:
        data = json.dumps(payload).encode("utf-8")
        headers["Content-Type"] = "application/json"
    req = urllib.request.Request(SERVER + path, data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=5) as response:
            return json.loads(response.read().decode("utf-8"))
    except urllib.error.URLError as exc:
        raise SystemExit("Bridge is not reachable at %s. Start it with: python3 server/bridge_server.py\n%s" % (SERVER, exc))


def print_json(payload):
    print(json.dumps(payload, indent=2))


def cmd_start(args):
    server_path = os.path.join(ROOT, "server", "bridge_server.py")
    subprocess.run([sys.executable, server_path, "--host", args.host, "--port", str(args.port)], check=True)


def cmd_status(_args):
    print_json(request("GET", "/health"))


def cmd_tasks(_args):
    print_json(request("GET", "/tasks"))


def cmd_results(_args):
    print_json(request("GET", "/results"))


def cmd_reset(_args):
    print_json(request("POST", "/reset", {}))


def cmd_requeue(_args):
    print_json(request("POST", "/tasks/requeue-stale", {}))


def cmd_send(args):
    with open(args.file, "r", encoding="utf-8") as handle:
        payload = json.load(handle)
    print_json(request("POST", "/tasks", payload))


def cmd_prompt(args):
    print_json(request("POST", "/prompt", {"prompt": args.text, "title": args.title}))


def cmd_part(args):
    task = {
        "title": "Create part: %s" % args.name,
        "ops": [
            {
                "op": "createPart",
                "name": args.name,
                "shape": args.shape,
                "anchored": True,
                "position": [args.x, args.y, args.z],
                "size": [args.sx, args.sy, args.sz],
                "color": args.color,
            }
        ],
    }
    print_json(request("POST", "/tasks", task))


def cmd_clear(args):
    task = {
        "title": "Clear Workspace",
        "ops": [{"op": "clearWorkspace", "confirm": bool(args.yes)}],
    }
    print_json(request("POST", "/tasks", task))


def main():
    parser = argparse.ArgumentParser(prog="rbcodex", description="CLI for the Roblox Codex Bridge.")
    sub = parser.add_subparsers(required=True)

    start = sub.add_parser("start", help="Start the local bridge server")
    start.add_argument("--host", default="127.0.0.1")
    start.add_argument("--port", default=8734, type=int)
    start.set_defaults(func=cmd_start)

    status = sub.add_parser("status", help="Show bridge status")
    status.set_defaults(func=cmd_status)

    tasks = sub.add_parser("tasks", help="List queued tasks")
    tasks.set_defaults(func=cmd_tasks)

    results = sub.add_parser("results", help="List plugin results")
    results.set_defaults(func=cmd_results)

    reset = sub.add_parser("reset", help="Clear tasks and results")
    reset.set_defaults(func=cmd_reset)

    requeue = sub.add_parser("requeue", help="Move stale sent tasks back to pending")
    requeue.set_defaults(func=cmd_requeue)

    send = sub.add_parser("send", help="Send a JSON task file")
    send.add_argument("file")
    send.set_defaults(func=cmd_send)

    prompt = sub.add_parser("prompt", help="Send a text note to the plugin")
    prompt.add_argument("text")
    prompt.add_argument("--title", default="Codex prompt")
    prompt.set_defaults(func=cmd_prompt)

    part = sub.add_parser("part", help="Create one part in Roblox Studio")
    part.add_argument("--name", default="CodexPart")
    part.add_argument("--shape", default="Block", choices=["Block", "Ball", "Cylinder"])
    part.add_argument("--x", type=float, default=0)
    part.add_argument("--y", type=float, default=5)
    part.add_argument("--z", type=float, default=0)
    part.add_argument("--sx", type=float, default=6)
    part.add_argument("--sy", type=float, default=1)
    part.add_argument("--sz", type=float, default=6)
    part.add_argument("--color", default="#22c55e")
    part.set_defaults(func=cmd_part)

    clear = sub.add_parser("clear", help="Clear non-terrain Workspace instances")
    clear.add_argument("--yes", action="store_true")
    clear.set_defaults(func=cmd_clear)

    args = parser.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
