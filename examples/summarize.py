"""Count field kinds from a protected profile using only the standard library."""

import json
import sys
from collections import Counter

profile = json.load(sys.stdin)
if profile["version"] != 1 or profile["complete"] is not True:
    sys.exit("Unsupported profile")
print(json.dumps(Counter(field["kind"] for field in profile["fields"]), sort_keys=True))
