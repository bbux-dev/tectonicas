"""Reproduce the paper's aggregate results on a pinned local corpus. Never export examples."""

import hashlib
import importlib
import json
import random
import sys
from collections import Counter, defaultdict
from pathlib import Path
from uuid import UUID

import datacraft
import datacraft.infer
from datacraft._infer.geo_analyzers import SimpleLatLongAnalyzer
from fieldinfer_datacraft import to_spec

from fieldinfer import Engine

HERE = Path(__file__).resolve().parent
SPIKE = Path(sys.argv[1]).resolve()
DIGEST = "beadf746e50e9caf306717b768e8f13b64aa78e296d9b78b4e7e8bb5eac988a4"
raw = (SPIKE / "data/columns.jsonl").read_bytes()
assert hashlib.sha256(raw).hexdigest() == DIGEST
columns = [json.loads(line) for line in raw.splitlines()]
sys.path.insert(0, str(SPIKE))
scoring = importlib.import_module("approaches")
sys.path.pop(0)
archive = json.loads((SPIKE / "results_independent.json").read_bytes())
report = {"sha256": DIGEST}
supported = [i for i, c in enumerate(columns) if c["label"] != "none"]
unsupported = [i for i, c in enumerate(columns) if c["label"] == "none"]


def hit(i, answer):
    return int(answer in columns[i]["accepted"])


def total(answers, indexes):
    return sum(hit(i, answers[i]) for i in indexes)


predictions = []
for name, method in scoring.APPROACHES.items():
    answers = [method(c["name"], c["values"]) for c in columns]
    assert not any(answer.startswith("error") for answer in answers)
    for group, subset in (("answerable", supported), ("all", range(len(columns)))):
        assert [total(answers, subset), len(subset)] == archive["accuracy"][name][group]
    predictions.append(answers)
base, _, _, values, named = predictions
assert len(columns) == 300 and len(supported) == 265
report["archived"] = {
    key: [item["answerable"][0], item["all"][0] - item["answerable"][0], item["all"][0]]
    for key, item in archive["accuracy"].items()
}
report["subsets"] = {}
groups = {
    "All supported": lambda c: True,
    "Everyday": lambda c: c["group"] == "realistic",
    "Tricky": lambda c: c["group"] == "tricky",
    "Public excerpts": lambda c: c["source"] != "generated",
    "Generated": lambda c: c["source"] == "generated",
    "Decimal ranges": lambda c: c["label"] == "float_range",
    "Weighted choices": lambda c: c["label"] == "weighted",
    "Coordinates": lambda c: c["label"].startswith("geo."),
    "Text or opaque IDs": lambda c: c["label"] == "list",
    "Integer ranges": lambda c: c["label"] == "int_range",
    "Digit strings": lambda c: c["label"] == "int_string",
    "Dates and times": lambda c: c["label"].startswith("date"),
    "UUID, IPv4, MAC": lambda c: c["label"] in ("uuid", "ip", "net.mac"),
}
for title, select in groups.items():
    idx = [i for i in supported if select(columns[i])]
    report["subsets"][title] = [
        len(idx),
        *(total(a, idx) for a in (base, values, named)),
    ]
report["paired"] = {}
for title, method in (("base", base), ("values", values)):
    report["paired"][title] = dict(
        Counter(f"{hit(i, method[i])}{hit(i, named[i])}" for i in supported)
    )
report["exact"] = [
    sum(a[i] == columns[i]["label"] for i in supported) for a in (base, values, named)
]
report["unsupported_predictions"] = dict(Counter(named[i] for i in unsupported))
report["regressions"] = dict(
    Counter(
        columns[i]["label"] + " to " + named[i]
        for i in supported
        if hit(i, base[i]) and not hit(i, named[i])
    )
)
report["changed"] = dict(
    Counter(columns[i]["label"] for i in range(len(columns)) if values[i] != named[i])
)

# Resample whole cases within stratum. A case can contribute zero supported examples.
rng = random.Random(413)
strata = defaultdict(lambda: defaultdict(list))
for i, c in enumerate(columns):
    case = strata[c["group"]][c["case"]]
    if c["label"] != "none":
        case.append(hit(i, named[i]) - hit(i, base[i]))
blocks = [[(len(v), sum(v)) for v in cases.values()] for cases in strata.values()]
effects = []
for _ in range(10000):
    size = diff = 0
    for group in blocks:
        for n, d in rng.choices(group, k=len(group)):
            size += n
            diff += d
    effects.append(100 * diff / size)
effects.sort()
report["bootstrap"] = {
    "cases": [len(b) for b in blocks],
    "interval": [effects[249], effects[9749]],
}

# Use the spike's own ranking and tie-breaker. Only change the hint weight or name.
floats = [i for i in supported if columns[i]["label"] == "float_range"]
geo = [i for i in supported if columns[i]["label"].startswith("geo.")]
report["sweep"] = []
original = scoring.NAME_HINT_BITS
try:
    for weight in (0, 1, 2, 3, 5, 10, 20, 40):
        scoring.NAME_HINT_BITS = weight
        trial = [scoring.mdl_with_name(c["name"], c["values"]) for c in columns]
        adversarial = sum(
            hit(i, scoring.mdl_with_name("long", columns[i]["values"])) for i in floats
        )
        report["sweep"].append(
            [
                weight,
                total(trial, supported),
                total(trial, geo),
                total(trial, floats),
                adversarial,
            ]
        )
finally:
    scoring.NAME_HINT_BITS = original

report["renamed_decimal_predictions"] = dict(
    Counter(scoring.mdl_with_name("long", columns[i]["values"]) for i in floats)
)
assert report["renamed_decimal_predictions"] == {"geo.long": 41, "float_range": 5}
assert report["changed"] == {"geo.lat": 10, "geo.long": 8}
prices = [12.41, 12.46, 12.54]
# Section 1 uses Datacraft's compatibility scores. Figure 1 uses MDL costs in bits.
coordinates = SimpleLatLongAnalyzer()
assert coordinates.compatibility_score(iter(prices)) == 0.25
assert coordinates.compatibility_score(iter(prices * 4)) == 0.51
report["prices"] = []
for copies in (1, 2, 3, 4, 5, 6):
    scores = scoring.description_lengths("price", prices * copies, True)
    report["prices"].append(
        [
            copies * 3,
            *(
                round(next(x for x, k in scores if k == kind), 3)
                for kind in ("float_range", "weighted", "geo.lat")
            ),
            round(max(x for x, k in scores if k == "geo.lat"), 3),
        ]
    )

# Separate end-to-end experiment. No MDL decision is passed to the tracer.
report["release"] = {}
for header in ("full_name", "col_7"):
    rows = [
        {
            "event": f"4bcd17e0-7a30-4d1c-8781-662fc3fccc5{i}",
            header: f"FixturePerson_{i}",
            "ssn": f"000-00-000{i}",
        }
        for i in (1, 2, 3)
    ]
    planted = {r[key] for r in rows for key in (header, "ssn")}
    original_spec = datacraft.infer.from_examples(rows)
    profile = Engine().infer(rows).to_dict()
    spec = to_spec(profile)
    assert spec == {"f1": {"type": "uuid", "config": {"variant": 4}}}
    fresh = datacraft.entries(spec, 10000, seed=413, enforce_schema=True)
    assert len(fresh) == 10000 and all(set(row) == {"f1"} for row in fresh)
    ids = {UUID(row["f1"]) for row in fresh}
    assert len(ids) == 10000 and all(x.version == 4 for x in ids)
    assert ids.isdisjoint(UUID(r["event"]) for r in rows)
    report["release"][header] = [
        sum(x in json.dumps(original_spec) for x in planted),
        sum(x in json.dumps([profile, spec]) for x in planted),
        len(ids),
    ]
    assert report["release"][header] == [6, 0, 10000]
(HERE / "results.json").write_text(
    json.dumps(report, indent=2) + "\n", encoding="utf-8"
)
