import json
import os
from pathlib import Path
import re
import subprocess
import tempfile
import unittest


CONTROL_CENTER = Path(__file__).resolve().parents[1] / "config/quickshell/widgets/ControlCenter.qml"


class BluetoothStatusTest(unittest.TestCase):
    def test_one_record_per_device(self):
        block = CONTROL_CENTER.read_text().split("id: pollBt", 1)[1]
        block = block.split("command:", 1)[1].split("stdout:", 1)[0]
        strings = [json.loads(value) for value in re.findall(r'"(?:[^"\\]|\\.)*"', block)]
        command = strings[:2] + ["".join(strings[2:])]
        with tempfile.TemporaryDirectory() as directory:
            mock = Path(directory) / "bluetoothctl"
            mock.write_text('''#!/bin/sh
case "$1" in
    show) printf 'Controller AA:BB:CC:DD:EE:FF\\n\\tPowered: yes\\n' ;;
    devices) printf 'Device 11:22:33:44:55:66 Example Headset\\n' ;;
    info) printf '%s\\n' "$UNIT3_TEST_BT_INFO" ;;
    *) exit 1 ;;
esac
''')
            mock.chmod(0o755)
            common = "\tConnected: no\n\tPaired: yes\n\tTrusted: yes\n"
            for details in [common, common + "DBG: cs_proxies is empty\n\tBREDR.Connected: no\n\tBREDR.Paired: yes\n"]:
                with self.subTest(details=details):
                    env = dict(os.environ, PATH=directory + os.pathsep + os.environ["PATH"],
                               UNIT3_TEST_BT_INFO=details)
                    result = subprocess.run(command, env=env, capture_output=True, text=True)
                    self.assertEqual(result.returncode, 0, result.stderr)
                    self.assertEqual(result.stdout.splitlines(), [
                        "yes", "11:22:33:44:55:66|Example Headset|no|yes|yes"
                    ])


if __name__ == "__main__":
    unittest.main()
