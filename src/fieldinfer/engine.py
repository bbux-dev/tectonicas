import math
import re
from collections.abc import Iterable, Mapping
from dataclasses import dataclass
from decimal import Decimal
from os import PathLike
from typing import TextIO

from .errors import InferenceError
from .profile import Field, Profile
from .readers import MAX_CELL, MAX_FIELDS, check_size, read_records

_UUID = re.compile(r"[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}")


@dataclass(frozen=True)
class Options:
    delimiter: str = ","
    locale: str | None = None
    workers: int = 1
    explain: bool = False

    def __post_init__(self):
        if (
            self.locale not in (None, "en", "en-US")
            or type(self.workers) is not int
            or self.workers != 1
            or type(self.explain) is not bool
        ):
            raise InferenceError("INVALID_OPTIONS")
        if (
            not isinstance(self.delimiter, str)
            or len(self.delimiter) != 1
            or self.delimiter in '\r\n\0"'
        ):
            raise InferenceError("INVALID_OPTIONS")


@dataclass
class _Column:
    seen: bool = False
    compatible: bool = True

    def add(self, value):
        if value is None or (isinstance(value, str) and value == ""):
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
        if isinstance(value, str):
            check_size(value, MAX_CELL)
        self.seen = True
        if not isinstance(value, str) or not _UUID.fullmatch(value):
            self.compatible = False

    def disclose(self, index: int) -> Field:
        if self.seen and self.compatible:
            return Field(f"f{index}", "uuid", "generate")
        return Field(f"f{index}", "unknown", "withhold")


class Engine:
    def infer(
        self, records: Iterable[Mapping], *, options: Options = Options()
    ) -> Profile:
        if not isinstance(options, Options):
            raise InferenceError("INVALID_OPTIONS")
        columns: dict[str, _Column] = {}
        try:
            for row in records:
                if not isinstance(row, Mapping):
                    raise InferenceError("INVALID_INPUT")
                for key, value in row.items():
                    if not isinstance(key, str):
                        raise InferenceError("INVALID_INPUT")
                    if key not in columns:
                        check_size(key, MAX_CELL)
                        if len(columns) >= MAX_FIELDS:
                            raise InferenceError("LIMIT_EXCEEDED")
                        columns[key] = _Column()
                    columns[key].add(value)
        except (RecursionError, MemoryError):
            raise InferenceError("LIMIT_EXCEEDED") from None
        except InferenceError:
            raise
        except Exception:  # noqa: BLE001
            # Mapping and iterator implementations may raise with private text.
            raise InferenceError("INVALID_INPUT") from None
        return Profile(
            tuple(col.disclose(i) for i, col in enumerate(columns.values(), 1)),
            explain=options.explain,
        )

    def infer_stream(
        self, stream: TextIO, *, format: str, options: Options = Options()
    ) -> Profile:
        if not isinstance(options, Options):
            raise InferenceError("INVALID_OPTIONS")
        return self.infer(
            read_records(stream, format, options.delimiter), options=options
        )

    def infer_file(
        self, path: str | PathLike, *, format: str, options: Options = Options()
    ) -> Profile:
        try:
            with open(path, encoding="utf-8-sig", newline="") as stream:
                return self.infer_stream(stream, format=format, options=options)
        except (OSError, ValueError):
            raise InferenceError("INVALID_INPUT") from None
