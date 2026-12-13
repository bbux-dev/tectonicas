"""Only fixed codes can enter public diagnostics."""

from typing import Literal


class InferenceError(Exception):
    def __init__(
        self,
        code: Literal[
            "INVALID_OPTIONS",
            "INVALID_INPUT",
            "INVALID_PROFILE",
            "LIMIT_EXCEEDED",
            "OUTPUT_ERROR",
        ],
    ):
        self.code = code
        self.exit_status = {
            "INVALID_OPTIONS": 2,
            "INVALID_INPUT": 3,
            "INVALID_PROFILE": 3,
            "LIMIT_EXCEEDED": 4,
            "OUTPUT_ERROR": 5,
        }[code]
        super().__init__(code)
