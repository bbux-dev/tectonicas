"""Measure the installed serial tracer on fabricated eight-field inputs with GNU time."""

import hashlib
import json
import subprocess
import sys
import tempfile
from pathlib import Path


def write_source(path: Path, count: int) -> str:
    digest = hashlib.sha256()
    csv = path.suffix == ".csv"
    with path.open("wb") as output:
        if csv:
            header = b"event,conflict,name,ssn,zip,code,amount,flag\n"
            output.write(header)
            digest.update(header)
        for index in range(count):
            event = f"4bcd17e0-7a30-4d1c-8781-{index:012x}"
            conflict = event if index + 1 < count else "LatePrivateCanary"
            if csv:
                row = (
                    f"{event},{conflict},FixturePerson,000-00-0001,00123,AB,42,false\n"
                )
            else:
                row = (
                    f'{{"event":"{event}","conflict":"{conflict}","name":"FixturePerson",'
                    '"ssn":"000-00-0001","zip":"00123","code":"AB","amount":42,"flag":false}\n'
                )
            data = row.encode()
            output.write(data)
            digest.update(data)
    return digest.hexdigest()


def measure(root: Path, fmt: str, count: int):
    source = root / f"input.{fmt}"
    stats = root / "time"
    digest = write_source(source, count)
    run = subprocess.run(
        [
            "/usr/bin/time",
            "-o",
            stats,
            "-f",
            "%e %M",
            Path(sys.executable).with_name("fieldinfer"),
            "--" + fmt,
            source,
        ],
        check=True,
        capture_output=True,
        cwd=root,
        timeout=180,
    )
    # The second field would also generate if the final record were skipped.
    fields = [{"id": "f1", "action": "generate", "kind": "uuid"}]
    fields.extend(
        {"id": f"f{i}", "action": "withhold", "kind": "unknown"} for i in range(2, 9)
    )
    expected = {"version": 1, "complete": True, "protection": "full", "fields": fields}
    if run.stderr or json.loads(run.stdout) != expected:
        raise ValueError("Unexpected protected stream result")
    print(fmt, count, stats.read_text().strip(), len(run.stdout), digest, flush=True)
    source.unlink()


if __name__ == "__main__":
    print("format rows elapsed_s max_rss_kib output_bytes fixture_sha256")
    with tempfile.TemporaryDirectory() as folder:
        for size in (100_000, 1_000_000):
            for kind in ("csv", "jsonl"):
                measure(Path(folder), kind, size)
