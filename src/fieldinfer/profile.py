"""Public, source-independent descriptors for the protected v1 tracer."""

from collections.abc import Mapping
from dataclasses import asdict, dataclass
from typing import Literal

from .errors import InferenceError
from .readers import MAX_FIELDS, load_json

_UNSUPPORTED = {"ref", "refs", "children"}


@dataclass(frozen=True)
class Field:
    id: str
    kind: Literal["uuid", "unknown"]
    action: Literal["generate", "withhold"]


@dataclass(frozen=True)
class Profile:
    fields: tuple[Field, ...]
    explain: bool = False

    def _audit(self) -> list[dict]:
        return [
            {
                "id": field.id,
                "reason": "fresh_uuid"
                if field.action == "generate"
                else "literal_reuse_blocked",
            }
            for field in self.fields
        ]

    def to_dict(self) -> dict:
        result = {
            "version": 1,
            "protection": "full",
            "complete": True,
            "fields": [asdict(field) for field in self.fields],
        }
        if self.explain:
            result["audit"] = self._audit()
        return result

    @classmethod
    def from_json(cls, raw: str | bytes) -> "Profile":
        try:
            if isinstance(raw, bytes):
                raw = raw.decode("utf-8-sig")
            return cls.from_dict(load_json(raw))
        except (InferenceError, ValueError, TypeError, ArithmeticError, RecursionError):
            raise InferenceError("INVALID_PROFILE") from None

    @classmethod
    def from_dict(cls, document: Mapping) -> "Profile":
        """Read only known authority and drop all unrecognized annotations."""
        if (
            not isinstance(document, Mapping)
            or type(document.get("version")) is not int
            or document["version"] != 1
            or document.get("complete") is not True
            or document.get("protection") != "full"
            or not isinstance(document.get("fields"), list)
            or len(document["fields"]) > MAX_FIELDS
            or _UNSUPPORTED.intersection(document)
        ):
            raise InferenceError("INVALID_PROFILE")
        fields = []
        for index, item in enumerate(document["fields"], 1):
            key = f"f{index}"
            if (
                not isinstance(item, Mapping)
                or item.get("id") != key
                or item.get("protection", "full") != "full"
                or _UNSUPPORTED.intersection(item)
            ):
                raise InferenceError("INVALID_PROFILE")
            kind, action = item.get("kind"), item.get("action")
            if (
                kind not in ("uuid", "unknown")
                or action not in ("generate", "withhold")
                or (action == "generate" and kind != "uuid")
            ):
                raise InferenceError("INVALID_PROFILE")
            fields.append(Field(key, kind, action))
        result = cls(tuple(fields), explain="audit" in document)
        if result.explain and document["audit"] != result._audit():
            raise InferenceError("INVALID_PROFILE")
        return result
