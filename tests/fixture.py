"""Fabricated V6 records. The SSNs intentionally have an invalid prefix."""

import csv
import io
import json


def records(header):
    return [
        {
            "event": f"4bcd17e0-7a30-4d1c-8781-662fc3fccc5{i}",
            header: f"FixturePerson_{i}",
            "ssn": f"000-00-000{i}",
        }
        for i in (1, 2, 3)
    ]


def encode(rows, fmt):
    if fmt == "jsonl":
        return b"\n".join(json.dumps(row).encode() for row in rows)
    if fmt == "json":
        return json.dumps(rows).encode()
    stream = io.StringIO(newline="")
    writer = csv.DictWriter(stream, fieldnames=rows[0])
    writer.writeheader()
    writer.writerows(rows)
    return stream.getvalue().encode()


EXPECTED = {
    "version": 1,
    "protection": "full",
    "complete": True,
    "fields": [
        {"id": "f1", "kind": "uuid", "action": "generate"},
        {"id": "f2", "kind": "unknown", "action": "withhold"},
        {"id": "f3", "kind": "unknown", "action": "withhold"},
    ],
}
