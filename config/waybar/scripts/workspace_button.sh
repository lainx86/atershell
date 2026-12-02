#!/usr/bin/env bash
set -u

valid_workspace_id() {
    [[ "${1:-}" =~ ^([1-9]|10)$ ]]
}

show_status() {
    python3 - "$1" <<'PY'
import json
import subprocess
import sys

try:
    active = json.loads(subprocess.check_output(["hyprctl", "-j", "activeworkspace"]))
    workspaces = json.loads(subprocess.check_output(["hyprctl", "-j", "workspaces"]))
except (OSError, subprocess.CalledProcessError, json.JSONDecodeError) as error:
    print(f"workspace status: {error}", file=sys.stderr)
    sys.exit(1)

workspace_id = int(sys.argv[1])
exists = any(workspace.get("id") == workspace_id for workspace in workspaces)
state = "hidden" if not exists else "active" if active.get("id") == workspace_id else "inactive"
print(json.dumps({"text": str(workspace_id) if exists else "", "class": state}))
PY
}

case "${1:-}" in
    status)
        valid_workspace_id "${2:-}" || exit 2
        show_status "$2"
        ;;
    activate)
        valid_workspace_id "${2:-}" || exit 2
        exec hyprctl dispatch "hl.dsp.focus({ workspace = $2 })"
        ;;
    previous)
        exec hyprctl dispatch 'hl.dsp.focus({ workspace = "e-1" })'
        ;;
    next)
        exec hyprctl dispatch 'hl.dsp.focus({ workspace = "e+1" })'
        ;;
    *)
        exit 2
        ;;
esac
