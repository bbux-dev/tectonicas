"""Public, source-independent descriptors for the protected v1 tracer."""

from dataclasses import asdict, dataclass
from typing import Literal


@dataclass(frozen=True)
class Field:
    id: str
    kind: Literal["uuid", "unknown"]
    action: Literal["generate", "withhold"]


@dataclass(frozen=True)
class Profile:
    fields: tuple[Field, ...]

    def to_dict(self) -> dict:
        return {
            "version": 1,
            "protection": "full",
            "complete": True,
            "fields": [asdict(field) for field in self.fields],
        }
