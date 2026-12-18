# Inferring data types from examples

[Read the paper and its disclosure addendum](fieldinfer.pdf). The paper compares MDL with
Datacraft’s existing method for inferring field types. A separate experiment
uses fieldinfer to generate new UUIDs through Datacraft. You can rebuild the
PDF and all three figures without the original records.

Pages 8–10 document human and AI contributions. The assessment uses the
available records through 17 December 2026. The ratings apply to this paper.
The [author review notes](author-review.md) list checks before submission.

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
against archived totals. It also checks Datacraft’s scores for the three prices
in Section 1. It does not retrain the random forests. It resamples everyday and
difficult cases separately 10,000 times and uses the nearest-rank 2.5th and
97.5th percentiles. The UUID test checks both specifications and the profile
for the original names and numbers. It then checks the fields and UUIDs in the
new records.

## Aggregate file conventions

- `subsets` gives the denominator and accepted counts in this order. Datacraft
  comes first, then MDL without field names, then MDL with field names.
  `exact` counts matches to the primary label in the same order.
- `archived` gives accepted counts on supported, unsupported and all columns.
- `paired` uses two digits to indicate correct predictions. The first digit
  covers the comparison method and the second covers MDL with field names.
- `prices` rows give observation count, range, dictionary, regional latitude
  and global latitude scores. Scores are in approximate bits.
- `sweep` rows give the adjustment for a field name and correct predictions for all supported columns,
  coordinates, decimals and renamed decimals.
- `release` rows give literal hits in the original spec, literal hits in
  the protected artifacts and distinct UUIDs within each run.
