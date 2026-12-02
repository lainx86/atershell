import QtQuick
import Quickshell
import Quickshell.Io

WallpaperGallery {
    id: root
    property string outputName: ""

    readonly property string home: Quickshell.env("HOME")
    readonly property string configDir: Quickshell.env("XDG_CONFIG_HOME") || home + "/.config"

    signal closed()

    folderPath: (Quickshell.env("XDG_PICTURES_DIR") || home + "/Pictures") + "/wallpapers"
    loading: true
    applying: applyProc.running

    Component.onCompleted: forceActiveFocus()
    onDismissed: if (!applying) root.closed()
    onApplyRequested: (path, target) => {
        root.applyError = ""
        applyProc.exec([root.configDir + "/atershell/scripts/apply-wallpaper.sh", path, target])
    }

    Process {
        command: ["python3", "-c", `
import json
import os
import subprocess
import sys
from pathlib import Path

try:
    files = sorted(Path(sys.argv[1]).expanduser().absolute().iterdir(), key=lambda path: path.name.casefold())
except (FileNotFoundError, NotADirectoryError):
    files = []
wallpapers = [
    {"name": path.name, "path": str(path), "url": path.as_uri()}
    for path in files
    if not path.name.startswith(".") and path.suffix.lower() in {".jpg", ".jpeg", ".png", ".webp"}
    and path.is_file()
]
current = ""
try:
    query = subprocess.run(["awww", "query"], capture_output=True, text=True, timeout=1, check=True)
    for line in query.stdout.splitlines():
        header, marker, image = line.partition("currently displaying: image:")
        if marker and header.lstrip(": ").split(":", 1)[0] == sys.argv[2]:
            current = os.path.realpath(image.lstrip())
            break
except (OSError, subprocess.SubprocessError):
    pass
index = next((i for i, entry in enumerate(wallpapers) if current and os.path.realpath(entry["path"]) == current), 0)
print(json.dumps({"wallpapers": wallpapers, "index": index}))
`, root.folderPath, root.outputName]
        running: true

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const result = JSON.parse(text)
                    root.initialIndex = result.index
                    root.wallpapers = result.wallpapers
                } catch (error) {
                    root.loadError = "Could not read wallpaper folder"
                }
                root.loading = false
            }
        }
    }

    Process {
        id: applyProc

        onExited: code => {
            if (code === 0)
                root.closed()
            else
                root.applyError = "Could not apply wallpaper"
        }
    }
}
