import json
import unittest
from concurrent.futures import ThreadPoolExecutor
from importlib.resources import files

from fixture import EXPECTED, records
from test_roundtrip import cli

from fieldinfer import Engine, InferenceError, Options, Profile

FIXTURES = files("fieldinfer").joinpath("v1")


class ProfileContract(unittest.TestCase):
    def test_read_compatible_strip_annotations(self):
        raw = FIXTURES.joinpath("valid.json").read_text("utf-8")
        profile = Profile.from_json(raw)
        self.assertEqual(
            profile.to_dict(), dict(EXPECTED, fields=EXPECTED["fields"][:1])
        )
        with self.assertRaises(InferenceError):
            Profile.from_json(FIXTURES.joinpath("invalid.json").read_text("utf-8"))

    def test_reject_invalid_authority(self):
        first = EXPECTED["fields"][0]
        for change in (
            {"version": 2},
            {"version": True},
            {"complete": 1},
            {"protection": "none"},
            {"refs": {}},
            {"fields": [first, first]},
            {"fields": [{"kind": "uuid", "action": "generate"}]},
            *(
                {"fields": [dict(first, **patch)]}
                for patch in [
                    {"id": "PrivateCanary"},
                    {"kind": "csv"},
                    {"action": "reuse"},
                    {"action": "PrivateCanary"},
                    {"protection": "none"},
                    {"ref": "f3"},
                    {"children": []},
                ]
            ),
            {"audit": [{"id": "f7", "reason": "fresh_uuid"}]},
        ):
            with (
                self.subTest(change=change),
                self.assertRaises(InferenceError) as caught,
            ):
                Profile.from_dict(dict(EXPECTED, **change))
            self.assertEqual(caught.exception.code, "INVALID_PROFILE")

    def test_twin_tables_and_concurrent_requests(self):
        engine = Engine()

        def request(index):
            rows = records("PrivateHeader" + str(index))
            for row in rows:
                row["PrivateHeader" + str(index)] = "Canary_É" + str(index)
                row["ssn"] = f"00000{index:04}"
            return engine.infer(rows, options=Options(explain=index % 2 == 0)).to_dict()

        explained = dict(
            EXPECTED,
            audit=[
                {"id": "f1", "reason": "fresh_uuid"},
                {"id": "f2", "reason": "literal_reuse_blocked"},
                {"id": "f3", "reason": "literal_reuse_blocked"},
            ],
        )
        with ThreadPoolExecutor(max_workers=4) as pool:
            self.assertEqual(
                list(pool.map(request, range(20))), [explained, EXPECTED] * 10
            )
        run = cli(
            "--json",
            "-",
            "--explain",
            data=json.dumps(records("PrivateHeader")).encode(),
        )
        self.assertEqual((run.returncode, run.stderr), (0, b""))
        self.assertEqual(json.loads(run.stdout), explained)
        self.assertEqual(Profile.from_json(run.stdout).to_dict(), explained)

    def test_one_pass_failure_and_recovery(self):
        class Once:
            used = False

            def __iter__(self):
                if self.used:
                    raise RuntimeError("PrivateCanary")
                self.used = True
                yield from records("col_7")

        stream = Once()
        engine = Engine()
        self.assertEqual(engine.infer(stream).to_dict(), EXPECTED)
        with self.assertRaises(InferenceError) as caught:
            engine.infer(stream)
        self.assertNotIn("PrivateCanary", repr(caught.exception))
        self.assertEqual(engine.infer(Once()).to_dict(), EXPECTED)

    def test_help_and_version(self):
        self.assertIn(b"--jsonl", cli("--help").stdout)
        self.assertRegex(cli("--version").stdout, rb"^\d+\.\d+\.\d+")
