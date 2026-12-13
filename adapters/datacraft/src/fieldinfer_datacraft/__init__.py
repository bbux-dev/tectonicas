"""Translate only the protected subset supported by this adapter."""

from collections.abc import Mapping


class AdapterError(Exception):
    def __init__(self, code):
        self.code = code
        super().__init__(code)


def to_spec(document: Mapping) -> dict:
    if (
        not isinstance(document, Mapping)
        or type(document.get("version")) is not int
        or document["version"] != 1
        or document.get("complete") is not True
        or document.get("protection") != "full"
        or not isinstance(document.get("fields"), list)
    ):
        raise AdapterError("INVALID_PROFILE")
    spec = {}
    for index, field in enumerate(document["fields"], 1):
        # Rebuild identifiers and configuration. Never forward user-supplied settings.
        key = f"f{index}"
        if not isinstance(field, Mapping) or field.get("id") != key:
            raise AdapterError("INVALID_PROFILE")
        if field.get("action") == "withhold" and field.get("kind") in (
            "unknown",
            "uuid",
        ):
            continue
        if field.get("action") != "generate" or field.get("kind") != "uuid":
            raise AdapterError("UNSUPPORTED_FIELD")
        spec[key] = {"type": "uuid", "config": {"variant": 4}}
    if not spec:
        raise AdapterError("NO_GENERATABLE_FIELDS")
    return spec
