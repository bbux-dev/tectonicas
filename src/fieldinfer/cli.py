import argparse
import json
import os
import sys
import tempfile
from importlib.metadata import version
from pathlib import Path

from . import Engine, InferenceError, Options


class _Parser(argparse.ArgumentParser):
    def error(self, message):
        raise InferenceError("INVALID_OPTIONS")


def _arguments():
    parser = _Parser(description="Infer a protected field profile.", allow_abbrev=False)
    inputs = parser.add_mutually_exclusive_group(required=True)
    formats = ("csv", "json", "jsonl")
    for fmt in formats:
        inputs.add_argument(
            "--" + fmt, action="append", metavar="PATH", help="Use - for stdin"
        )
    parser.add_argument("--delimiter", default=",")
    parser.add_argument("--locale", choices=["en", "en-US"])
    parser.add_argument("--lang", type=str.lower, choices=["en"], default="en")
    parser.add_argument("--workers", type=int, choices=[1], default=1)
    parser.add_argument("--protection", choices=["full"], default="full")
    parser.add_argument("--output", type=Path)
    parser.add_argument(
        "--explain", action="store_true", help="Include protected decision reasons"
    )
    parser.add_argument("--version", action="version", version=version("fieldinfer"))
    args = parser.parse_args()
    fmt = next(fmt for fmt in formats if getattr(args, fmt))
    paths = getattr(args, fmt)
    if len(paths) != 1:
        raise InferenceError("INVALID_OPTIONS")
    options = Options(
        delimiter=args.delimiter,
        locale=args.locale,
        workers=args.workers,
        explain=args.explain,
    )
    return paths[0], fmt, options, args.output


def _write(path: Path, data: bytes):
    temporary = None
    try:
        with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as stream:
            temporary = Path(stream.name)
            stream.write(data)
        os.replace(temporary, path)
    finally:
        if temporary is not None:
            temporary.unlink(missing_ok=True)


def write_stdout(data: bytes) -> None:
    """Write an approved document without buffering a failed write for shutdown."""
    remaining = memoryview(data)
    try:
        while remaining:
            sent = os.write(sys.stdout.fileno(), remaining)
            if sent == 0:
                raise InferenceError("OUTPUT_ERROR")
            remaining = remaining[sent:]
    except OSError:
        raise InferenceError("OUTPUT_ERROR") from None


def _run():
    source, fmt, options, output = _arguments()
    engine = Engine()
    if source == "-":
        sys.stdin.reconfigure(encoding="utf-8-sig", errors="strict", newline="")
        profile = engine.infer_stream(sys.stdin, format=fmt, options=options)
    else:
        profile = engine.infer_file(source, format=fmt, options=options)
    data = (json.dumps(profile.to_dict(), separators=(",", ":")) + "\n").encode()
    if output is None:
        write_stdout(data)
        return
    try:
        if output.exists():
            original = sys.stdin.fileno() if source == "-" else source
            if not output.is_file() or os.path.samefile(output, original):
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
    except KeyboardInterrupt:
        print(json.dumps({"code": "CANCELLED"}), file=sys.stderr)
        return 130
