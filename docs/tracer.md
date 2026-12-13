# English tracer review

The 13 December 2026 inference draft and verification plan define the requirement
IDs below. The first delivery gate is the protected round trip (V6). The working
name is `fieldinfer` in this checkout. Package naming and publication remain open.

* I1, I3–I5, P1, D1, X2. Install a wheel outside the checkout. Compare the CLI
  and one-pass SDK on both versions of the three-row V6 fixture in CSV and JSON.
  Assert the entire approved document, reject malformed input without overwriting
  a result, and load the translated spec with Datacraft. Require 100 distinct
  fresh UUIDs per case and no withheld keys. Reject an empty generation plan.
* I1–I3, L2, R3. Extend the same proof to streams and JSONL. Challenge quoting,
  duplicate keys, non-finite numbers, invalid options, limits and failed writes.
  English only. An unsupported convention must fail explicitly.
* I5, P1, D1, X2. Check v1 with independent readers and hostile profiles, then
  repeat the installed proof on supported Python versions. Include the source
  distribution. Check whether changes to private values affect approved output.

## Decisions affecting the proof

* The draft allows safe generation without source parameters. Only canonical
  hyphenated UUIDs qualify initially. Use explicit variant 4 in Datacraft.
  Withhold everything else under synthetic IDs, including unfamiliar headers,
  repeated names and SSNs. Empty strings and nulls provide no evidence. Until
  scoring lands, a conflicting observation vetoes UUID generation.
* Keep the adapter in a separate distribution here while its eventual home
  and the legacy default transition (D2) are undecided. Do not claim the
  existing infer-spec command. Consumers must construct a fresh spec and ignore
  descriptive metadata, never merge it into generator configuration.
* The draft permits optional descriptive keys but forbids unapproved disclosure.
  Treat producer output as a strict allowlist. On input accept compatible
  annotations without propagating them. Reject incompatible or unsupported
  authority. The exact path grammar for arrays, mixed shapes, references and
  field overrides needs agreement before adding those capabilities.
* V1/V3 ask for exact counts and parameters that V5 forbids by default.
  Test private scoring separately on cleared fixtures. Leave relaxations,
  replacement IDs and thresholds unpublished pending the V5 experiment.
  Shape, order and coarse kinds still reveal information.
* Q1–Q4 require a comparison with the frozen spike. Its missing markers conflict
  with the CSV default, Python equality conflates false and zero, timestamps
  depend on host time, and the old misses report includes samples. Preserve
  the comparator separately. The 300-column local file matches the V3 SHA-256.
  Resolve priors, ambiguity, exception costs and held-out testing before
  promising accuracy. A correct type alone does not prove safe generation.
* R1–R3 budgets and automatic worker selection depend on measurement. A serial
  proof cannot settle either. English here covers the interface, with localized
  numeric/date interpretation, translated messages and plugin contracts deferred.

## Verified on Linux x86-64, 13 December 2026

Wave 1 (I1, I3–I5, P1, D1, X2, flat subset). `scripts/verify.sh` passed
with uv 0.11.21, development CPython 3.14.6 and isolated CPython 3.12.3.
V6 fixture module SHA-256
`8c72d3271f23ab340d8558f9d78f51bcde143a8e448344b4b2d52137558c6fc0`.
The wheel built from the source distribution had zero runtime requirements.
Two core tests passed in both environments, including stdout, named output
and a late invalid row. Two integration tests passed with Datacraft 0.14.0
at `a97e05c63fdd9c555827f7a20f4210d75beefb16`. Each of four runs produced
100 distinct fresh UUID4 values and zero withheld keys. The empty plan raised
the specified error. This proof covers flat inputs and the specified canaries.

Wave 2 (I1–I4, P1, L2 and R3 subset). Same environment and command,
fixture module SHA-256
`240d4c702f7ac76d8c67ad525e4313b6789d37b94c837c057fbfeb39b35c12dc`.
The new 1,025-field check first returned success. After adding the cap,
nine core tests passed in each environment plus both integration tests.
JSONL added two more 100-row generation cases. Verified BOM, quoted newlines,
equivalent streams, invalid final records, hard links, symlinks and a real
partial write forced with Linux RLIMIT_FSIZE. The previous file survived and
no temporary file remained. The host CSV limit is lower than the proposed
1 MiB threshold. Changing it globally could affect unrelated SDK callers.
No aggregate memory, worker, or abrupt process-kill guarantee was measured.

Wave 3 (I4, I5, P1, D1, X2). Same fixture hash and Datacraft checkout as
wave 2. `scripts/verify.sh` installed only fieldinfer from the wheel offline
in each core environment. All 14 tests and the standalone kind summary passed
on CPython 3.10.20, 3.11.15, 3.12.3, 3.13.14 and 3.14.6. The measured wheel
was 11,032 bytes before the README update. Single import observations were
39.47, 40.38, 6.02, 17.73 and 6.87 ms respectively after metadata inspection.
These are smoke measurements, not performance budgets.

Five integration checks passed on 3.12.3 with jsonschema 4.26.0, including
schema validation, hostile metadata, malformed profile input, the API and
the installed command chain. The first chain check incorrectly expected JSONL
from Datacraft. Inspection showed bare single-field values by default. The
corrected check parses all 100 UUIDs while the SDK check verifies record keys.
Concurrent twin inputs returned identical approved descriptions per option.
The schema permits descriptive additions. Sequential IDs, audit consistency
and duplicate JSON keys require the reader's semantic checks.

Wave 4 (I3, P1, D1). Redirecting adapter stdout to Linux /dev/full exposed
a traceback containing installation paths and exit 120. The regression failed
before the fix. Both commands now report only OUTPUT_ERROR and exit 5.
A seed-413 case with two UUIDs separated by private fields generated 10,000
records, 20,000 distinct fresh UUID4 values and zero other keys. It verifies
ID gaps and withheld fields. It does not measure linkage or other policies.

The full `scripts/verify.sh` rerun passed all 14 core tests on each of the five
interpreters and all seven integration tests on 3.12.3 with the same fixtures
and environment as wave 3. Final core wheel size was 11,670 bytes. Single
import observations in ascending Python order were 8.40, 13.53, 6.05, 5.35
and 7.09 ms. The README installation and command example also generated
100 lines on 3.14.6.

### Serial stream check (I1, P1, R3 subset)

Ran `python scripts/check_streams.py` on Linux x86-64 with GNU time, CPython
3.12.3 and the installed wave 4 wheel. All four eight-field fixtures produced
the exact expected 450-byte profile. The first column contained distinct UUIDs.
A final-row conflict caused the second column to be withheld. Each measurement
covers one CLI process, excluding fixture creation. The results cover this
flat UUID tracer only. They establish neither release parity nor parallel memory
usage.

| Format | Rows | Seconds | Peak RSS KiB | SHA-256 |
|---|---:|---:|---:|---|
| CSV | 100,000 | 0.75 | 17,752 | `b91b18d9b3bbe1a5274ce0513bcb695aca76e12b4624cbc3bc30bb919978c6c6` |
| JSONL | 100,000 | 0.78 | 17,640 | `37c7e96b9fe2ee954895328ae89e02d890060e2f8a0fde1583ce2f4ad5cb4126` |
| CSV | 1,000,000 | 5.50 | 17,492 | `832fd85ac950926a0d7b5ecfd22eecd189718f1bfac92ea386f61491f3032ba9` |
| JSONL | 1,000,000 | 7.18 | 17,428 | `60cacc453139b29a546280646d4a41fb099f55f6896555e87b74e720eb381317` |
