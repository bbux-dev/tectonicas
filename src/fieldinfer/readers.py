"""Local UTF-8 input. CSV and JSONL are consumed one record at a time."""

import csv
import json
from decimal import Decimal
from typing import TextIO

from .errors import InferenceError

MAX_DOCUMENT = 32 * 1024 * 1024
MAX_CELL = 1024 * 1024
MAX_FIELDS = 1024


def check_size(text: str, limit: int):
    if len(text) > limit or len(text.encode("utf-8")) > limit:
        raise InferenceError("LIMIT_EXCEEDED")


def _object(pairs):
    result = dict(pairs)
    if len(result) != len(pairs):
        raise InferenceError("INVALID_INPUT")
    return result


def _reject_constant(_):
    raise InferenceError("INVALID_INPUT")


def load_json(raw):
    return json.loads(
        raw,
        object_pairs_hook=_object,
        parse_float=Decimal,
        parse_constant=_reject_constant,
    )


def _lines(stream: TextIO):
    while line := stream.readline(MAX_DOCUMENT + 1):
        check_size(line, MAX_DOCUMENT)
        yield line


def _csv(stream: TextIO, delimiter):
    rows = csv.reader(_lines(stream), delimiter=delimiter, strict=True)
    try:
        header = next(rows, None)
        if header is None:
            return
        if len(header) > MAX_FIELDS:
            raise InferenceError("LIMIT_EXCEEDED")
        if not header or "" in header or len(set(header)) != len(header):
            raise InferenceError("INVALID_INPUT")
        for key in header:
            check_size(key, MAX_CELL)
        for row in rows:
            if len(row) != len(header):
                raise InferenceError("INVALID_INPUT")
            yield dict(zip(header, row))
    except csv.Error as error:
        # Respect the host's csv limit without mutating process-wide settings.
        if str(error).startswith("field larger than field limit"):
            raise InferenceError("LIMIT_EXCEEDED") from None
        raise InferenceError("INVALID_INPUT") from None


def read_records(stream: TextIO, format: str, delimiter: str):
    if format == "csv":
        yield from _csv(stream, delimiter)
    elif format == "jsonl":
        for line in _lines(stream):
            if line.strip(" \t\r\n"):
                yield load_json(line)
    elif format == "json":
        raw = stream.read(MAX_DOCUMENT + 1)
        check_size(raw, MAX_DOCUMENT)
        if raw.strip(" \t\r\n"):
            value = load_json(raw)
            if isinstance(value, list):
                yield from value
            else:
                yield value
    else:
        raise InferenceError("INVALID_OPTIONS")
