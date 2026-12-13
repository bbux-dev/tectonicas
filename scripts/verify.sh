#!/usr/bin/env bash
# Run from any directory. DATACRAFT points to the separate generator checkout.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
datacraft=$(realpath "${DATACRAFT:-$root/../datacraft}")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$root"
uv --version
uv lock --check
uv sync --locked
uv run --locked python -m unittest discover -s tests
uv build --out-dir "$work"
uv build adapters/datacraft --wheel --out-dir "$work"
sha256sum tests/fixture.py
git -C "$datacraft" rev-parse HEAD

cd "$work"
wc -c fieldinfer-*.whl
for py in ${PYTHONS:-3.10 3.11 3.12 3.13 3.14}; do
    core="$work/core-$py"
    uv venv --python "$py" "$core"
    uv pip install --python "$core/bin/python" --offline --no-deps fieldinfer-*.whl
    "$core/bin/python" -I -c 'import importlib.metadata as m, time
assert not m.requires("fieldinfer")
assert [d.name for d in m.distributions()] == ["fieldinfer"]
start = time.perf_counter()
import fieldinfer
print(f"fieldinfer import {1000*(time.perf_counter()-start):.2f} ms")'
    "$core/bin/python" -I -m unittest discover -s "$root/tests"
    summary=$(printf '%s' '{"event":"4bcd17e0-7a30-4d1c-8781-662fc3fccc57","name":"Example"}' |
        "$core/bin/fieldinfer" --json - |
        "$core/bin/python" -I "$root/examples/summarize.py")
    test "$summary" = '{"unknown": 1, "uuid": 1}'
done

uv venv --python 3.12 generation
uv pip install --python generation/bin/python "$datacraft"
uv pip install --python generation/bin/python --offline --no-deps ./*.whl
PYTHONPATH="$root/tests" generation/bin/python -m unittest discover -s "$root/integration" -v
