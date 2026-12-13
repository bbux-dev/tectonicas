# fieldinfer

English tracer for local, protected inference. Python 3.10+, no core runtime dependencies.

From this checkout, run `uv sync --locked`. The profile has ordered field IDs,
coarse kinds and actions. Source keys, examples and bounds stay private. The
flat tracer generates fresh UUIDs and withholds other fields.

```sh
printf '%s\n' '{"event":"4bcd17e0-7a30-4d1c-8781-662fc3fccc57","name":"Example"}' |
  uv run --locked fieldinfer --json -
uv run --locked fieldinfer --csv records.csv --output profile.json
```

```python
from fieldinfer import Engine

profile = Engine().infer([{"event": "4bcd17e0-7a30-4d1c-8781-662fc3fccc57"}])
print(profile.to_dict())
```

To generate records, install the separate adapter and Datacraft in the
environment that consumes the profile, for example with
`uv pip install ./adapters/datacraft ../datacraft` after syncing the core.

```python
import datacraft
from fieldinfer_datacraft import to_spec

spec = to_spec(profile.to_dict())
rows = datacraft.entries(spec, 100, enforce_schema=True)
```

If all fields are withheld, `to_spec` raises `AdapterError` with code
`NO_GENERATABLE_FIELDS`. Existing Datacraft inference is unchanged.

Run `uv run --locked python -m unittest discover -s tests` for core checks.
Run `scripts/verify.sh` for isolated wheel tests and real generation. Set
`DATACRAFT` if the checkout is elsewhere. See [scope and evidence](docs/tracer.md).

## Input and failures

Use exactly one of `--csv`, `--json` or `--jsonl`, with a UTF-8 filename or
`-` for stdin. CSV accepts a header and an optional one-character `--delimiter`.
JSON accepts one object or an array of objects. JSONL accepts one object per
nonblank line. Only flat records are supported. In Python use
`Engine().infer_file(path, format="csv", options=Options(delimiter=";"))`
or pass an open, decoded text stream to `infer_stream`.

This tracer supports `--locale en` or `en-US`, `--lang en`, `--workers 1`
and `--protection full`. It has no locale-specific classification yet. The
tracer caps unique fields at 1,024 and string cells at 1 MiB in UTF-8.
The host CSV parser's separate field limit also applies (typically 131,072
characters). JSON documents and individual physical CSV/JSONL lines are
limited to 32 MiB. These guards do not guarantee a peak memory bound.

Handled errors produce a JSON code on stderr. Exit 2 means invalid options,
3 invalid input, 4 a limit and 5 output failure. The SDK raises
`InferenceError` with `code` and `exit_status`. A named file is replaced
atomically after analysis. A pipe cannot retract bytes already delivered.

## End-to-end command example

With the adapter and generator installed, run this in Bash from the project root.

```sh
set -eo pipefail
source .venv/bin/activate
spec=$(printf '%s\n' '{"event":"4bcd17e0-7a30-4d1c-8781-662fc3fccc57","col_7":"Example","ssn":"000-00-0001"}' |
  fieldinfer --jsonl - --explain | fieldinfer-datacraft)
datacraft --inline "$spec" --strict -i 100 -l off
```

Datacraft prints one fresh UUID per line in this single-field example. The
adapter reads only an approved profile from stdin. It rejects duplicate keys
and unsupported authority, and ignores descriptive metadata. Use
`python examples/summarize.py < profile.json` for a standard-library consumer.

## Protected v1 subset

The [schema and fixtures](src/fieldinfer/v1/) ship in the core wheel.
`Profile.from_json` and `Profile.from_dict` also check sequential IDs and
audit consistency. Fields are ordered by first appearance. A column with
at least one observed value and only hyphenated UUIDs gets kind `uuid` and
action `generate`. All others get `unknown` and `withhold`. A reader also
accepts a withheld UUID. Missing keys, nulls and empty strings provide no
evidence. `--explain` or `Options(explain=True)` adds a controlled reason for
each action. Field order, coarse kinds and the number of fields remain visible.
This is an experimental disclosure boundary with no formal privacy guarantee.
