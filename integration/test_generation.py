import json
import unittest
from uuid import UUID

import datacraft
from fieldinfer_datacraft import AdapterError, to_spec
from fixture import encode, records
from test_roundtrip import cli

from fieldinfer import Engine


class Generation(unittest.TestCase):
    def test_real_generation(self):
        for header in ("col_7", "full_name"):
            source = records(header)
            originals = {UUID(row["event"]) for row in source}
            for fmt in ("csv", "json", "jsonl"):
                with self.subTest(header=header, fmt=fmt):
                    run = cli("--" + fmt, "-", data=encode(source, fmt))
                    self.assertEqual((run.returncode, run.stderr), (0, b""))
                    document = json.loads(run.stdout)
                    self.assertEqual(document, Engine().infer(source).to_dict())
                    spec = to_spec(document)
                    self.assertEqual(
                        spec, {"f1": {"type": "uuid", "config": {"variant": 4}}}
                    )
                    loaded = datacraft.parse_spec(spec)
                    generated = list(loaded.generator(100, enforce_schema=True))
                    self.assertEqual(len(generated), 100)
                    self.assertTrue(all(set(row) == {"f1"} for row in generated))
                    fresh = {UUID(row["f1"]) for row in generated}
                    self.assertEqual(len(fresh), 100)
                    self.assertTrue(all(value.version == 4 for value in fresh))
                    self.assertTrue(fresh.isdisjoint(originals))

    def test_nothing_to_generate(self):
        profile = Engine().infer([{"id": "FixturePerson_1"}])
        with self.assertRaises(AdapterError) as caught:
            to_spec(profile.to_dict())
        self.assertEqual(caught.exception.code, "NO_GENERATABLE_FIELDS")
        self.assertEqual(profile.fields[0].action, "withhold")
