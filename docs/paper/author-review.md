# Author review before submission

These notes accompany the disclosure dated 17 December 2026. They are separate
from the manuscript. Codex prepared the assessment from project records.
The author has not signed off on it in the available record.

## Attribution and approval

- **Origin of the method.** The 12 December Datacraft conversation records
  the author’s objection to the weights and suggestion of a support vector
  machine. The first recorded proposal to combine MDL with a field name came
  from Claude. Datacraft commit `4297c1b` includes both the two-bit penalty
  and the ten-bit adjustment. Earlier work on MDL and column structure appears
  in references 1–3. The evidence does not establish priority for the combination.
- **Contributions outside the record.** Confirm any earlier design work,
  manual labeling, source checks or independent analyses before accepting
  Table 4. The author directed the work and approved the abstract. The record
  does not establish approval of the full paper or of the Level 5 assessment.
  The byline still names the fieldinfer project. Confirm who will take
  responsibility for the submitted version.
- **Scope of the review.** Codex used the local Claude Code and Codex
  conversations, the benchmark and boosted-tree prompts, the research report,
  the specification and verification plan, and Git history. The local model
  identifiers describe the sessions. They do not guarantee that another
  researcher can reproduce a model response. The repository contains neither
  the transcripts nor the raw benchmark.

## Claims that merit a human check

- **Benchmark labels.** In Section 4, “we assigned” includes judgments by
  Codex. Claude supplied the allowed labels and suggested difficult cases.
  A different agent built the test set, but no independent human adjudication
  appears in the record. Review the eight columns with alternative labels and
  the 35 with primary label `none`. The choice of denominator matters.
  MDL with names scored 229 of 265 on supported types and 230 of 300 overall.
  The five-fold forest scored 215 of 265 and 237 of 300, respectively.
- **Interpretation of the scores.** Section 3.1 describes a ranking rule.
  Check that the paper adequately explains the hand-set adjustments, the
  omitted cost of encoding exact limits and the alphabetical tie rule.
  All 18 improvements from field names involved coordinates. The experiment
  with `long` deliberately introduced misleading names. It cannot estimate
  how often that happens in production.
- **Reproduction.** The analysis script reruns five methods and uses archived
  forest counts. Datacraft’s five-fold evaluation split columns by label.
  It did not reserve whole data sources for testing. Check those choices
  before interpreting the forest comparison as evidence about new sources.
- **Scope of Q2.** The UUID test used fictional records. It checked the absence
  of six literal values and the properties of fresh UUIDs. It cannot establish
  that entire records resemble production data or that other disclosures are
  impossible. The prototype did not use the MDL predictions.
- **Literature.** Codex checked the four disclosure sources against the
  publications and guidance linked in references 12–15. The earlier review
  selected related work by topic. Check that each comparison in Section 2
  has support in its cited work before accepting the manuscript.

## Revision trail

The Datacraft commits `4297c1b`, `4192ea4`, `7dff9cf` and `a97e05c` cover the
initial comparison, the new benchmark, boosted trees and the privacy proposal.
This repository contains the first paper at `22f6ed1`, the revised wording at
`49b70e5`, the approved abstract at `3d587b0` and the last pre-disclosure
manuscript at `1a34f9d`. Commit metadata identifies the account that saved
a revision. The conversations and changes to the files support the attribution.
