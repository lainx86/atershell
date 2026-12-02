import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest


SCRIPT = Path(__file__).resolve().parents[1] / "config/waybar/scripts/workspace_button.sh"


class WorkspaceButtonTest(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        mock = Path(directory.name) / "hyprctl"
        mock.write_text('''#!/bin/sh
case "$*" in
    "-j activeworkspace") printf '%s\\n' "$UNIT3_TEST_ACTIVE" ;;
    "-j workspaces") printf '%s\\n' "$UNIT3_TEST_WORKSPACES" ;;
    "activeworkspace") printf 'workspace 3 (3) on monitor eDP-1:\\n' ;;
    "workspaces") printf 'workspace 1 (1) on monitor eDP-1:\\nworkspace 3 (3) on monitor eDP-1:\\nworkspace 10 (10) on monitor eDP-1:\\n' ;;
    dispatch*) printf '%s\\n' "$@" ;;
    *) exit 1 ;;
esac
''')
        mock.chmod(0o755)
        self.env = dict(os.environ, PATH=directory.name + os.pathsep + os.environ["PATH"],
                        UNIT3_TEST_ACTIVE='{"id":3}',
                        UNIT3_TEST_WORKSPACES='[{"id":1},{"type":"special","name":"special:spotify"},{"id":3},{"id":10},{"id":-98}]')

    def run_script(self, *args):
        return subprocess.run(["bash", str(SCRIPT), *args], env=self.env,
                              capture_output=True, text=True)

    def test_workspace_states(self):
        for workspace, text, state in [("3", "3", "active"), ("1", "1", "inactive"),
                                       ("10", "10", "inactive"), ("2", "", "hidden")]:
            with self.subTest(workspace=workspace):
                result = self.run_script("status", workspace)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(json.loads(result.stdout), {"text": text, "class": state})

    def test_invalid_ids(self):
        for workspace in ["0", "11", "-98", "1; echo unexpected"]:
            with self.subTest(workspace=workspace):
                self.assertEqual(self.run_script("status", workspace).returncode, 2)
                self.assertEqual(self.run_script("activate", workspace).returncode, 2)

    def test_active_workspace_without_numeric_id(self):
        self.env["UNIT3_TEST_ACTIVE"] = '{"type":"special","name":"special:spotify"}'
        result = self.run_script("status", "3")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(json.loads(result.stdout), {"text": "3", "class": "inactive"})

    def test_invalid_ipc_response_fails(self):
        self.env["UNIT3_TEST_WORKSPACES"] = "IPC unavailable"
        self.assertNotEqual(self.run_script("status", "3").returncode, 0)

    def test_click_and_scroll_dispatchers(self):
        for args, target in [(('activate', '3'), '3'),
                             (('previous',), '"e-1"'), (('next',), '"e+1"')]:
            with self.subTest(args=args):
                result = self.run_script(*args)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(result.stdout, f'dispatch\nhl.dsp.focus({{ workspace = {target} }})\n')


if __name__ == "__main__":
    unittest.main()
