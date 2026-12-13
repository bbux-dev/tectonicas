import json
import subprocess
import sys
import tempfile
import unittest
from importlib.resources import files
from pathlib import Path
from uuid import UUID

import jsonschema
from fieldinfer_datacraft import AdapterError, to_spec
from fixture import EXPECTED, records
from test_roundtrip import cli

from fieldinfer import Engine, Options


class ConsumerContract(unittest.TestCase):
    def test_schema(self):
        folder = files("fieldinfer").joinpath("v1")
        schema = json.loads(folder.joinpath("schema.json").read_text("utf-8"))
        jsonschema.Draft202012Validator.check_schema(schema)
        validate = jsonschema.Draft202012Validator(schema).validate
        validate(json.loads(folder.joinpath("valid.json").read_text("utf-8")))
        for explain in (False, True):
            validate(
                Engine()
                .infer(records("col_7"), options=Options(explain=explain))
                .to_dict()
            )
        with self.assertRaises(jsonschema.ValidationError):
            validate(json.loads(folder.joinpath("invalid.json").read_text("utf-8")))

    def test_untrusted_metadata_never_reaches_spec(self):
        first = EXPECTED["fields"][0]
        annotated = dict(
            first, config={"variant": 1}, data=["PrivateCanary"], type="csv"
        )
        self.assertEqual(
            to_spec(dict(EXPECTED, fields=[annotated])),
            {"f1": {"type": "uuid", "config": {"variant": 4}}},
        )
        for patch in ({"action": "reuse"}, {"kind": "csv"}, {"ref": "PrivateCanary"}):
            with self.assertRaises(AdapterError):
                to_spec(dict(EXPECTED, fields=[dict(first, **patch)]))

    def test_installed_commands(self):
        raw = json.dumps(records("col_7")).encode()
        profile = cli("--json", "-", "--explain", data=raw)
        with tempfile.TemporaryDirectory() as cwd:

            def command(name, *args, data):
                return subprocess.run(
                    [Path(sys.executable).with_name(name), *args],
                    input=data,
                    cwd=cwd,
                    capture_output=True,
                    check=False,
                    timeout=20,
                )

            result = command("fieldinfer-datacraft", data=profile.stdout)
            self.assertEqual((result.returncode, result.stderr), (0, b""))
            self.assertEqual(json.loads(result.stdout), to_spec(EXPECTED))
            run = command(
                "datacraft",
                "--inline",
                result.stdout.decode(),
                "--strict",
                "-i",
                "100",
                "-l",
                "off",
                data=b"",
            )
            self.assertEqual((run.returncode, run.stderr), (0, b""))
            # Datacraft prints bare values for a single field by default.
            values = [UUID(line) for line in run.stdout.decode().splitlines()]
            self.assertEqual(len(values), 100)
            self.assertEqual(len(set(values)), 100)
            self.assertTrue(all(value.version == 4 for value in values))
            self.assertTrue(
                set(values).isdisjoint(UUID(row["event"]) for row in records("col_7"))
            )
            for bad in (
                b'{"PrivateCanary":',
                profile.stdout.replace(
                    b'"action":', b'"action":"PrivateCanary","action":'
                ),
            ):
                failed = command("fieldinfer-datacraft", data=bad)
                self.assertEqual((failed.returncode, failed.stdout), (3, b""))
                self.assertEqual(json.loads(failed.stderr), {"code": "INVALID_PROFILE"})

    @unittest.skipUnless(Path("/dev/full").exists(), "requires /dev/full")
    def test_full_output_device(self):
        for program, args, raw in (
            ("fieldinfer", ["--json", "-"], json.dumps(records("PrivateCanary"))),
            ("fieldinfer-datacraft", [], json.dumps(EXPECTED)),
        ):
            with self.subTest(program=program), open("/dev/full", "wb") as full:
                failed = subprocess.run(
                    [Path(sys.executable).with_name(program), *args],
                    input=raw.encode(),
                    stdout=full,
                    stderr=subprocess.PIPE,
                    check=False,
                    timeout=15,
                )
                self.assertEqual(failed.returncode, 5)
                self.assertEqual(json.loads(failed.stderr), {"code": "OUTPUT_ERROR"})
