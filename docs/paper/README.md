# Inferring data types from examples

[Read the seven-page paper](fieldinfer.pdf). It distinguishes the Datacraft scoring
experiment from fieldinfer's UUID-only release test. The PDF and the three
vector plots can be built without any input records.

From the repository root, with Noto Sans and DejaVu Sans Mono installed, run

```sh
uv run --no-project docs/paper/build.py
```

The script runs with isolated dependencies. The Typst manuscript imports
`plots.typ` and `results.json`. If you edit the study or layout, review the
text and tables alongside the figures and check the page and link counts.

## Repeating the measurements

The input is the local Datacraft research checkout at
`a97e05c63fdd9c555827f7a20f4210d75beefb16`, including the untracked
`.planning/spikes/infer_scoring/data/columns.jsonl`. The corpus and original
misses file contain raw samples. Do not distribute them with this paper.
Dataset attribution and sampling notes are in that checkout's `data/README.md`.
Use fieldinfer at `463ba7d` or the equivalent code from this paper's commit.

```sh
uv venv --python 3.12 .venv-paper
uv pip install --python .venv-paper/bin/python . ./adapters/datacraft ../datacraft
TZ=UTC .venv-paper/bin/python docs/paper/analyze.py ../datacraft/.planning/spikes/infer_scoring
git diff -- docs/paper/results.json
```

The script verifies the input SHA-256 and checks all five rerun methods
against archived totals. It does not retrain the forest models. It resamples
cases 10,000 times within stratum and uses the nearest-rank 2.5th and 97.5th
percentiles. The release test checks planted literals in the two specs and
profile, then checks the keys and UUIDs in generated rows.

## Aggregate file conventions

- `subsets` gives the denominator and accepted counts in Datacraft, values-only
  MDL and header-aware MDL order. `exact` gives primary hits in the same order.
- `archived` gives accepted counts on supported, unsupported and all columns.
- `paired` keys encode first-method and header-aware hits as two binary digits.
- `prices` rows give observation count, range, dictionary, regional latitude
  and global latitude scores. Scores are in approximate bits.
- `sweep` rows give the discount and accepted counts for all supported columns,
  coordinates, decimals and renamed decimals.
- `release` rows give literal hits in the original spec, literal hits in
  the protected artifacts and distinct UUIDs within each run.
