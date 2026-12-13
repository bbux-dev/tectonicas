import io
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from fixture import records
from test_roundtrip import cli

from fieldinfer import Engine, InferenceError, Options


class InputOutput(unittest.TestCase):
    def test_equivalent_streams(self):
        event = records("name")[0]["event"]
        expected = Engine().infer([{"event": event}]).to_dict()
        for fmt, source in [
            ("json", json.dumps({"event": event})),
            ("json", json.dumps([{"event": event}])),
            ("jsonl", '\r\n{"event":"' + event + '"}\r\n  \n'),
            ("csv", 'event\r\n"' + event + '"\r\n'),
        ]:
            run = cli(
                "--" + fmt,
                "-",
                "--locale",
                "en-US",
                "--lang",
                "EN",
                "--workers",
                "1",
                data=source.encode("utf-8-sig"),
            )
            self.assertEqual((run.returncode, run.stderr), (0, b""))
            self.assertEqual(json.loads(run.stdout), expected)
        for fmt, source in [
            ("csv", ""),
            ("json", ""),
            ("jsonl", " \n"),
            ("json", "[]"),
            ("csv", "event,name\n"),
        ]:
            self.assertEqual(
                Engine().infer_stream(io.StringIO(source), format=fmt).fields, ()
            )

    def test_quoted_csv(self):
        event = records("name")[0]["event"]
        raw = (
            f'key;comment;event\r\n00123;"Ñ, ""x"";\r\ny";{event}\r\nfalse;;{event}\r\n'
        )
        run = cli("--csv", "-", "--delimiter", ";", data=raw.encode("utf-8-sig"))
        self.assertEqual((run.returncode, run.stderr), (0, b""))
        fields = json.loads(run.stdout)["fields"]
        self.assertEqual(
            [field["action"] for field in fields], ["withhold", "withhold", "generate"]
        )

    def test_invalid_options(self):
        for args in [
            [],
            ["--json", "-", "--csv", "-"],
            ["--csv", "-", "--csv", "-"],
            ["--csv", "-", "--delimiter", "::"],
            ["--json", "-", "--locale", "en-GB"],
            ["--json", "-", "--lang", "fr"],
            ["--json", "-", "--workers", "0"],
            ["--PrivateCanary"],
            ["--json", "-", "--protection", "none"],
        ]:
            with self.subTest(args=args):
                run = cli(*args)
                self.assertEqual((run.returncode, run.stdout), (2, b""))
                self.assertEqual(json.loads(run.stderr)["code"], "INVALID_OPTIONS")
                self.assertNotIn(b"PrivateCanary", run.stderr)
        with self.assertRaises(InferenceError):
            Options(locale="en-GB")

    def test_invalid_records_preserve_previous_result(self):
        for fmt, source in [
            ("json", b'{"secret":{"k":1,"k":2}}'),
            ("json", b'{"secret":NaN}'),
            ("json", b'{"secret":Infinity}'),
            ("json", b'{"secret":1} []'),
            ("json", b'{"secret":"\xff"}'),
            ("jsonl", b'{"secret":1}\n[]'),
            ("jsonl", b'{"secret":1}\n{"secret":'),
            ("csv", b"secret,secret\n1,2"),
            ("csv", b"secret,\n1,2"),
            ("csv", b'secret\n"unclosed'),
            ("csv", b'secret\n"x"tail'),
            ("csv", b"secret\n1\n2,3"),
        ]:
            with (
                self.subTest(fmt=fmt, source=source),
                tempfile.TemporaryDirectory() as tmp,
            ):
                path, out = Path(tmp) / "PrivateCanary", Path(tmp) / "result"
                path.write_bytes(source.replace(b"secret", b"PrivateCanary"))
                out.write_bytes(b'{"prior":true}')
                run = cli("--" + fmt, path, "--output", out)
                self.assertEqual((run.returncode, run.stdout), (3, b""))
                self.assertEqual(json.loads(run.stderr)["code"], "INVALID_INPUT")
                self.assertNotIn(b"PrivateCanary", run.stderr)
                self.assertEqual(out.read_bytes(), b'{"prior":true}')
                with self.assertRaises(InferenceError) as caught:
                    Engine().infer_file(path, format=fmt)
                self.assertNotIn("PrivateCanary", repr(caught.exception))

    def test_aliases_and_recovery(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "PrivateCanary"
            path.write_bytes(b'{"PrivateCanary":1}')
            link, hardlink = Path(tmp) / "link", Path(tmp) / "hardlink"
            link.symlink_to(path)
            os.link(path, hardlink)
            for dest in (path, link, hardlink, path / "missing", Path(tmp)):
                run = cli("--json", path, "--output", dest)
                self.assertEqual((run.returncode, run.stdout), (5, b""))
                self.assertEqual(json.loads(run.stderr)["code"], "OUTPUT_ERROR")
                self.assertNotIn(b"PrivateCanary", run.stderr)
                self.assertEqual(path.read_bytes(), b'{"PrivateCanary":1}')
            self.assertEqual(len(list(Path(tmp).iterdir())), 3)
            self.assertEqual(
                cli("--json", path, "--output", Path(tmp) / "good").returncode, 0
            )

    @unittest.skipUnless(sys.platform.startswith("linux"), "Linux file size limits")
    def test_failed_write_leaves_no_partial_file(self):
        import resource
        import signal

        def restrict_write():
            signal.signal(signal.SIGXFSZ, signal.SIG_IGN)
            resource.setrlimit(resource.RLIMIT_FSIZE, (16, 16))

        with tempfile.TemporaryDirectory() as tmp:
            target = Path(tmp) / "PrivateCanary"
            target.write_bytes(b'{"prior":true}')
            run = subprocess.run(
                [
                    Path(sys.executable).with_name("fieldinfer"),
                    "--json",
                    "-",
                    "--output",
                    target,
                ],
                input=b'{"PrivateCanary":1}',
                capture_output=True,
                check=False,
                cwd=tmp,
                preexec_fn=restrict_write,
            )
            self.assertEqual((run.returncode, run.stdout), (5, b""))
            self.assertEqual(json.loads(run.stderr)["code"], "OUTPUT_ERROR")
            self.assertNotIn(b"PrivateCanary", run.stderr)
            self.assertEqual(target.read_bytes(), b'{"prior":true}')
            self.assertEqual(list(Path(tmp).iterdir()), [target])

    def test_limits_and_late_conflict(self):
        rows = [{"private" + str(i): i for i in range(1024)}]
        self.assertEqual(len(Engine().infer(rows).fields), 1024)
        rows.append({"PrivateCanary": "late"})
        run = cli("--json", "-", data=json.dumps(rows).encode())
        self.assertEqual((run.returncode, run.stdout), (4, b""))
        self.assertEqual(json.loads(run.stderr)["code"], "LIMIT_EXCEEDED")
        self.assertNotIn(b"PrivateCanary", run.stderr)
        value = "é" * (1 << 19)
        self.assertEqual(len(Engine().infer([{"x": value}]).fields), 1)
        with self.assertRaises(InferenceError) as caught:
            Engine().infer([{"x": value + "!"}])
        self.assertEqual(caught.exception.exit_status, 4)
        event = records("name")[0]["event"]
        stream = ({"x": event if i < 9999 else "PrivateCanary"} for i in range(10000))
        self.assertEqual(Engine().infer(stream).fields[0].action, "withhold")
