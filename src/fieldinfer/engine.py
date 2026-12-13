import csv
import json
import math
import re
from collections.abc import Iterable, Mapping
from dataclasses import dataclass
from decimal import Decimal
from os import PathLike
from typing import TextIO

from .errors import InferenceError
from .profile import Field, Profile

_UUID = re.compile(r"[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}")


@dataclass(frozen=True)
class Options:
    delimiter: str = ","

    def __post_init__(self):
        if (not isinstance(self.delimiter, str) or len(self.delimiter) != 1
                or self.delimiter in '\r\n\0"'):
            raise InferenceError("INVALID_OPTIONS")


def _object(pairs):
    result = dict(pairs)
    if len(result) != len(pairs):
        raise InferenceError("INVALID_INPUT")
    return result


def _reject_constant(_):
    raise InferenceError("INVALID_INPUT")


def _records(stream: TextIO, format: str, options: Options):
    if format == "csv":
        rows = csv.reader(stream, delimiter=options.delimiter, strict=True)
        header = next(rows, None)
        if header is None:
            return
        if not header or "" in header or len(set(header)) != len(header):
            raise InferenceError("INVALID_INPUT")
        for row in rows:
            if len(row) != len(header):
                raise InferenceError("INVALID_INPUT")
            yield dict(zip(header, row))
    elif format == "json":
        raw = stream.read()
        if raw.strip():
            value = json.loads(raw, object_pairs_hook=_object, parse_float=Decimal,
                               parse_constant=_reject_constant)
            if isinstance(value, list):
                yield from value
            else:
                yield value
    else:
        raise InferenceError("INVALID_OPTIONS")


@dataclass
class _Column:
    seen: bool = False
    compatible: bool = True

    def add(self, value):
        if value is None or value == "":
            return
        if isinstance(value, (dict, list)):
            # Nested shape has no representation in the flat tracer.
            raise InferenceError("INVALID_INPUT")
        if not isinstance(value, (str, int, float, Decimal)):
            raise InferenceError("INVALID_INPUT")
        if isinstance(value, float) and not math.isfinite(value):
            raise InferenceError("INVALID_INPUT")
        if isinstance(value, Decimal) and not value.is_finite():
            raise InferenceError("INVALID_INPUT")
        self.seen = True
        if not isinstance(value, str) or not _UUID.fullmatch(value):
            self.compatible = False

    def disclose(self, index: int) -> Field:
        if self.seen and self.compatible:
            return Field(f"f{index}", "uuid", "generate")
        return Field(f"f{index}", "unknown", "withhold")


class Engine:
    def infer(self, records: Iterable[Mapping], *, options: Options = Options()) -> Profile:
        columns: dict[str, _Column] = {}
        try:
            for row in records:
                if not isinstance(row, Mapping):
                    raise InferenceError("INVALID_INPUT")
                for key, value in row.items():
                    if not isinstance(key, str):
                        raise InferenceError("INVALID_INPUT")
                    if key not in columns:
                        columns[key] = _Column()
                    columns[key].add(value)
        except (RecursionError, MemoryError):
            raise InferenceError("LIMIT_EXCEEDED") from None
        except (OSError, ValueError, TypeError, csv.Error, ArithmeticError):
            raise InferenceError("INVALID_INPUT") from None
        return Profile(tuple(col.disclose(i) for i, col in enumerate(columns.values(), 1)))

    def infer_stream(self, stream: TextIO, *, format: str, options: Options = Options()) -> Profile:
        return self.infer(_records(stream, format, options), options=options)

    def infer_file(self, path: str | PathLike, *, format: str, options: Options = Options()) -> Profile:
        try:
            with open(path, encoding="utf-8-sig", newline="") as stream:
                return self.infer_stream(stream, format=format, options=options)
        except (OSError, ValueError):
            raise InferenceError("INVALID_INPUT") from None
