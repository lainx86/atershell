import contextlib
import importlib.util
import io
from pathlib import Path
import tempfile
import unittest


SCRIPT = Path(__file__).resolve().parents[1] / "config/atershell/scripts/quickshare.py"
SPEC = importlib.util.spec_from_file_location("atershell_quickshare", SCRIPT)
qshare = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(qshare)


class QuickshareEventsTest(unittest.TestCase):
    def test_streams_events_to_stdout(self):
        output = io.StringIO()
        with tempfile.TemporaryDirectory() as directory, contextlib.chdir(directory):
            with contextlib.redirect_stdout(output):
                log = qshare.EventLog("-")
                log.emit("URL http://localhost/example")
                log.emit("READY")
            self.assertFalse(Path("-").exists())
        self.assertEqual(output.getvalue().splitlines(), [
            "URL http://localhost/example", "READY"
        ])

    def test_keeps_file_events_available(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "events"
            log = qshare.EventLog(str(path))
            log.emit("DONE")
            self.assertEqual(path.read_text(), "DONE\n")
