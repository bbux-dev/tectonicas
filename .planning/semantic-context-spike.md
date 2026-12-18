# Spike plan for inferring field types from names and neighboring fields

**Decision.** Should fieldinfer offer an optional, offline mode that uses the
meaning of field names and the structure of a record to resolve ambiguous types?
Start with English decimal fields that might represent latitude or longitude.
Keep the simplest method that works on unfamiliar sources, including the
possibility that the existing methods work just as well.

## First experiment

Keep the values of `long` identical across three tables. Change only its
neighbor. Can we tell when `long` means longitude and when it means length?

| Fields in the table | What the source describes | What to check |
|---|---|---|
| `lat`, `long` | A point on Earth | Identify both axes in the correct order. |
| `short`, `long` | Two lengths in centimeters | Keep both as decimal ranges. |
| `col_7`, `long` | No definition available | Report the alternatives and the lack of supporting context. |

Use these three rows in each table. Rename only the first field.

```csv
lat,long
12.41,42.15
12.46,42.18
12.54,42.21
```

Give the evaluator the source definitions separately. Exclude the ambiguous
control from accuracy. The runner must preserve the numeric types across cases.

**Baseline check.** On the parsed floats at Datacraft commit `a97e05c`,
both Datacraft and values-only MDL returned `float_range` for `long`.
MDL with the name returned `geo.long`. The name lowered the regional
longitude score from 14.01 to 4.01 bits, below the decimal range at 12.01.
These methods cannot see the neighbor. A useful extension must distinguish
the first two tables without assigning a confident meaning to the third.

## Why this comparison matters

The [paper](../docs/paper/fieldinfer.pdf) and [results](../docs/paper/results.json)
give us two controls. Minimum description length (MDL) with values alone
identified 211 of 265 supported columns, including 1 of 24 coordinates.
The ten-bit name adjustment raised those counts to 229 and 19. All 18 gains
involved coordinates. Renaming 46 decimal fields `long` caused 40 errors.
Every tested adjustment from three to forty bits tied on the original names.

A shorter path through a graph might suggest an interpretation. It does
not tell us how many bits to subtract. The experiment must separate the
benefit of recognizing more names from the benefit of reasoning about
relationships between fields.

## Questions and tests

| ID | Question | Evidence that would answer it |
|---|---|---|
| C1 | Can we recognize unfamiliar names? | Hold out spelling families. Compare exact aliases, character similarity, graph neighbors and embeddings on the same fields. |
| C2 | Does the surrounding record add evidence? | Keep target values and names fixed. Change, remove or shuffle siblings and parent paths. Count corrections and new errors. |
| C3 | Can we replace the ten-bit rule? | Compare held-out accuracy and predictive cost against a learned model with the same inputs. Remove the two-bit regional penalty in a separate run. |
| C4 | Can we explain and contain a wrong prediction? | Check a private breakdown of each decision, invalid ranges, missing context, ambiguous axes and misleading names. |
| C5 | Is the improvement worth an optional mode? | Check accuracy on new sources, runtime, memory, installation size and the existing protected output. |

## Verified slices

Build a research runner outside the installed library. For each slice, write
the checks first, run the same fixtures on both sides, review every changed
prediction and commit the evidence before moving on. The proposed outputs
below are research artifacts. This plan adds no public API or CLI option.

### 1. Reproduce the controls and run the three tables (C2, C4)

Follow the [reproduction instructions](../docs/paper/README.md) for Datacraft
at `a97e05c`. Verify the corpus digest and compare all aggregates with
`results.json`. Preserve the original candidate rules and tie handling.
Report Datacraft, values-only MDL and MDL with its existing ten-bit hint.

Add an experiment that reads a table, ranks candidates and reports the result
by synthetic field ID. Run the first experiment and a reversed column order.
Verify that the values alone give identical scores for each corresponding
field. Save the expected predictions, score components and fixture hashes.

### 2. Build the evaluation sets before fitting anything (C1–C4)

The 300 historical columns are regression tests. They lack reliable record
boundaries. Never infer neighbors from file order or a shared case label.

Collect intact, reusable tables with source documentation. Include locations,
prices, dimensions, temperatures and projected coordinates. Assign labels
from units, schemas or documented meaning independently of the predictions.
Record the source, license, transformations and rationale. Have a second
reviewer check ambiguous labels. Keep unresolved cases in a separate set.

Split by source before training. Keep related exports, templates, renamed
copies and synthetic variants together. Reserve validation sources for
choosing settings and separate sources for one final evaluation. Check
for duplicate schemas and overlapping rows across splits. Hold out entire
alias families in a second test and flag terms already in external vocabularies.
Report synthetic challenges separately from real tables.

Freeze a manifest with hashes, labels, splits, seeds, resource versions,
metrics and decision rules. Verify that changing hidden labels cannot
change predictions. If independent sources are scarce, report the result
as exploratory.

### 3. Compare ways to interpret a name (C1, C3)

Use the same tokenizer for case changes, separators and dotted paths.
Retain the original spelling and distinguish a literal key `geo.loc` from
a nested path. Start with a small list of aliases. Record its origin.

| Candidate | What to vary |
|---|---|
| Token lookup | Compare the existing aliases with the expanded list using the same scoring rule. |
| Character neighbors | Retrieve similar training names using character trigrams. Test abbreviations and misspellings separately. |
| Semantic graph | Link words to senses and concepts. Distinguish aliases, broader concepts, parts and related terms. Compare direct lookup with traversal over the same vocabulary. |
| Embedding neighbors | Retrieve nearby labeled names with a pinned local model. Compare with character neighbors on the same index. |

Use [WordNet](https://wordnet.princeton.edu/) for word senses and the
[Basic Geo vocabulary](https://www.w3.org/2003/01/geo/) for geographic
properties. Record the source of each edge. Test WordNet alone before
adding domain aliases. A match for `geo.loc` or `coordinates` may suggest
a location without identifying an axis. Treat northing and easting as
distinct from latitude and longitude. Test `lat`, `lon`, `lng`, `long`,
`warehouseGPSLatitude`, `latency` and `long_description`.

For each method, record candidate recall, unknown names and wrong matches
before scoring. Fit lookup tables and neighbor indexes on training data
only. Select neighbor count, search depth and rejection rules on validation
sources. Keep a list of every manually chosen setting.

### 4. Test joint inference and scoring (C2–C4)

Compare the same candidate types in three conditions. Use the target name
alone, add its parent path, then add sibling names. Test sibling values
through their own MDL costs. Represent nested paths in the runner only.
Start with pairs. Enumerate both axis assignments, independent decimal
ranges and mixed assignments. Include the option to leave a field unpaired.
Never supply true sibling labels. Test two locations in one record, such as
pickup and delivery, to catch pairs that cross parent paths.

Use the following experiments to distinguish similarity from evidence.

1. Keep the original value cost fixed. Replace the geographic name hint
   instead of adding to it. Fit a regularized multinomial logistic model
   on the training split. Predict decimal range, latitude or longitude
   from names and context. For a pair, predict the ordered combination.
   Compare token features alone with the addition of graph or neighbor features.
2. For a type or joint assignment `T` and context `C`, try
   `S(T) = value_cost(T) - log2(q(T | C) / q(T))`. Sum the value costs for
   a pair. Estimate the prior `q(T)` from the same training population.
   Smooth both distributions and check calibration on validation data.
   Uninformative context must contribute zero. A fourfold increase must
   subtract two bits. A fourfold decrease must add two.
3. Count the evidence for a pair once. If the context model uses the same
   values as MDL, test it separately as a classifier to avoid counting the
   values twice. Compare with and without the existing regional penalty.
4. As a separate MDL experiment, encode the proposed structure, names given
   that structure, and values given the structure. Include the cost of selecting
   pairs, unknown tokens and any learned codebook that the reader lacks.
   Verify reconstruction on the small fixtures before claiming compression.
   Compare encoded lengths with separate field encodings that use the
   same precision, vocabulary and fallback for unknown names.

The ratio is a proposed ranking adjustment. It does not establish a complete
encoding of a record. Never convert graph distance or cosine similarity
directly into bits. Compare against random forests with values alone and
with the same name and context features, using identical source splits.
The archived five-fold forest used values alone.

For negative controls, remove context, shuffle neighbors, rename prices
`long` and pair two temperatures. Check ±90 and ±180 and values just outside
each limit. Context must never restore an ineligible axis. When all context
is missing, preserve the value ranking. Show ties and reasons for abstention.
Tune any abstention threshold on validation sources.
Test missing resources explicitly and prohibit silent downloads.

### 5. Decide whether to pursue a mode (C1–C5)

Freeze one candidate and the best simpler comparator on validation data.
Run them once on untouched sources. Compare exact axis accuracy on coordinates,
false coordinates on other numeric fields and accuracy across all fields.
Report both axes correct per pair, abstentions, accuracy among answered
fields and coverage. Count abstentions as misses on supported fields.

Publish paired wins and losses, source-level results and 95% intervals
from 10,000 paired bootstrap draws of whole sources. Give each source
equal weight within each metric. Exclude sources without eligible examples
for that metric and report how many remain. Report held-out log loss in bits
for models that produce probabilities. Keep raw MDL scores separate. Repeat the
historical test with names and without them. Preserve the V3 floors of
229/265 overall, 144/149 everyday and 85/116 difficult with names. Report
all 35 unsupported cases separately, including exact `none` predictions.

Run offline. Measure cold startup, warm inference, median and p95 latency,
peak memory and asset size against the simpler method. Apply the draft V5
privacy checks and V7 resource budgets in
`~/temp/datacraft-inference-spec/verification.md`. Keep names, graph paths,
neighbors, vectors and examples out of exports and logs. Verify the
[protected UUID round trip](../docs/tracer.md) with the mode disabled and
enabled in the harness. Only the existing UUID rule may authorize generation.
Keep the core dependency-free.

**Proposed decision rule.** Recommend an optional mode for integration
only if the lower bound for the gain in exact axis accuracy exceeds zero.
Require no observed increase in false coordinates or loss of overall accuracy
or coverage. Require the regression, privacy and resource checks above.
Prefer lookup alone if graph traversal adds no measurable benefit. If
evidence is inconclusive, keep the current behavior and identify which
sources would resolve the uncertainty.

Deliver the runner, fixture builder, manifest, aggregate scorecard and a
short recommendation with failure examples on invented data. Include a
plot of coordinate accuracy against false positives. Defer dates, identifiers,
money and additional languages until the coordinate experiment shows a benefit.

[**Cupid**](https://www.microsoft.com/en-us/research/publication/generic-schema-matching-with-cupid/)
motivates comparing lexical and structural evidence.
[**Sato**](https://www.vldb.org/pvldb/vol13/p1835-zhang.pdf) motivates the
test with neighboring fields. Neither comparison requires reproducing those systems.
