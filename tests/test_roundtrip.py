import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from fixture import EXPECTED, encode, records

from fieldinfer import Engine, InferenceError


def cli(*args, data=b""):
    with tempfile.TemporaryDirectory() as cwd:
        return subprocess.run(
            [Path(sys.executable).with_name("fieldinfer"), *args],
            cwd=cwd,
            check=False,
            input=data,
            capture_output=True,
            timeout=15,
        )


class RoundTrip(unittest.TestCase):
    def test_protected_profile(self):
        engine = Engine()
        for header in ("col_7", "full_name"):
            rows = records(header)
            self.assertEqual(engine.infer(iter(rows)).to_dict(), EXPECTED)
            for fmt in ("csv", "json", "jsonl"):
                with (
                    self.subTest(header=header, fmt=fmt),
                    tempfile.TemporaryDirectory() as tmp,
                ):
                    source = Path(tmp) / "secret-input"
                    source.write_bytes(encode(rows, fmt))
                    output = Path(tmp) / "profile"
                    profile = engine.infer_file(source, format=fmt)
                    self.assertEqual(profile.to_dict(), EXPECTED)
                    for args in ([], ["--output", output]):
                        run = cli("--" + fmt, source, *args)
                        self.assertEqual((run.returncode, run.stderr), (0, b""))
                        if args:
                            self.assertEqual(run.stdout, b"")
                        document = output.read_bytes() if args else run.stdout
                        self.assertEqual(json.loads(document), EXPECTED)

    def test_bad_row_is_private_and_atomic(self):
        with tempfile.TemporaryDirectory() as tmp:
            source = Path(tmp) / "PrivateCanary"
            source.write_bytes(b'[{"PrivateCanary":"PrivateCanary"},false]')
            output = Path(tmp) / "profile"
            output.write_bytes(b"{}")
            for args in ([], ["--output", output]):
                run = cli("--json", source, *args)
                self.assertEqual((run.returncode, run.stdout), (3, b""))
                self.assertNotIn(b"PrivateCanary", run.stderr)
                self.assertEqual(json.loads(run.stderr)["code"], "INVALID_INPUT")
                self.assertEqual(output.read_bytes(), b"{}")
            with self.assertRaises(InferenceError) as caught:
                Engine().infer_file(source, format="json")
            self.assertEqual(caught.exception.code, "INVALID_INPUT")
            self.assertNotIn("PrivateCanary", str(caught.exception))
