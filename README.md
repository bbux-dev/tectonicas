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
