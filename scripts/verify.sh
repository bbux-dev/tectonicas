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
uv venv --python 3.12 core
uv pip install --python core/bin/python --offline --no-deps fieldinfer-*.whl
core/bin/python -I -c 'import importlib.metadata as m
assert not m.requires("fieldinfer")
assert [d.name for d in m.distributions()] == ["fieldinfer"]'
core/bin/python -I -m unittest discover -s "$root/tests" -v

uv venv --python 3.12 generation
uv pip install --python generation/bin/python "$datacraft"
uv pip install --python generation/bin/python --offline --no-deps ./*.whl
PYTHONPATH="$root/tests" generation/bin/python -m unittest discover -s "$root/integration" -v
