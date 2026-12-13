import argparse
import io
import json
import os
import sys
import tempfile
from pathlib import Path

from . import Engine, InferenceError, Options


class _Parser(argparse.ArgumentParser):
    def error(self, message):
        raise InferenceError("INVALID_OPTIONS")


def _arguments():
    parser = _Parser(description="Infer a protected field profile.", allow_abbrev=False)
    inputs = parser.add_mutually_exclusive_group(required=True)
    for fmt in ("csv", "json"):
        inputs.add_argument("--" + fmt, action="append", metavar="PATH", help="Use - for stdin")
    parser.add_argument("--delimiter", default=",")
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    paths = args.csv or args.json
    if len(paths) != 1:
        raise InferenceError("INVALID_OPTIONS")
    return paths[0], "csv" if args.csv else "json", Options(args.delimiter), args.output


def _write(path: Path, data: bytes):
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as stream:
        temporary = Path(stream.name)
        try:
            stream.write(data)
            stream.close()
            os.replace(temporary, path)
        finally:
            temporary.unlink(missing_ok=True)


def _run():
    source, fmt, options, output = _arguments()
    engine = Engine()
    if source == "-":
        stream = io.TextIOWrapper(sys.stdin.buffer, encoding="utf-8-sig", newline="")
        profile = engine.infer_stream(stream, format=fmt, options=options)
    else:
        profile = engine.infer_file(source, format=fmt, options=options)
    data = (json.dumps(profile.to_dict(), separators=(",", ":")) + "\n").encode()
    try:
        if output is None:
            sys.stdout.buffer.write(data)
            sys.stdout.buffer.flush()
        else:
            if source != "-" and output.exists() and output.samefile(source):
                raise InferenceError("OUTPUT_ERROR")
            _write(output, data)
    except (OSError, ValueError):
        raise InferenceError("OUTPUT_ERROR") from None


def main() -> int:
    try:
        _run()
        return 0
    except InferenceError as error:
        print(json.dumps({"code": error.code}), file=sys.stderr)
        return error.exit_status
