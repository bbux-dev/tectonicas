"""Translate a protected v1 profile into a fresh Datacraft spec."""

import json
import sys
from collections.abc import Mapping

from fieldinfer import InferenceError, Profile


class AdapterError(Exception):
    def __init__(self, code: str):
        self.code = code
        super().__init__(code)


def _render(profile: Profile) -> dict:
    spec = {}
    for field in profile.fields:
        if field.action == "withhold":
            continue
        if field.action != "generate" or field.kind != "uuid":
            raise AdapterError("UNSUPPORTED_FIELD")
        spec[field.id] = {"type": "uuid", "config": {"variant": 4}}
    if not spec:
        raise AdapterError("NO_GENERATABLE_FIELDS")
    return spec


def to_spec(document: Mapping) -> dict:
    try:
        return _render(Profile.from_dict(document))
    except InferenceError:
        raise AdapterError("INVALID_PROFILE") from None


def main() -> int:
    """Accept one profile on stdin. No raw examples or plugin configuration."""
    if len(sys.argv) != 1:
        print(json.dumps({"code": "INVALID_OPTIONS"}), file=sys.stderr)
        return 2
    try:
        limit = 16 * 1024 * 1024
        data = sys.stdin.buffer.read(limit + 1)
        if len(data) > limit:
            raise InferenceError("LIMIT_EXCEEDED")
        spec = _render(Profile.from_json(data))
        print(json.dumps(spec), flush=True)
        return 0
    except InferenceError as error:
        print(json.dumps({"code": error.code}), file=sys.stderr)
        return error.exit_status
    except AdapterError as error:
        print(json.dumps({"code": error.code}), file=sys.stderr)
        return 5
