"""Bake every animated dealer's timing.json (art/arcade/dealers/<id>/) into scripts/glimmer_dealer_timing.gd.

The packs' timing.json files are the source; the game reads the baked copy (an export leaves .json files out).
Run from the repo root after adding or replacing a dealer pack:  python3 tools/dev/glimmer_dealer_timing.py
"""
import json, os

ROOT = "art/arcade/dealers"
out = ["# Baked from art/arcade/dealers/<id>/timing.json by tools/dev/glimmer_dealer_timing.py: don't edit by hand.",
       "# dealer id -> {\"cell\": [w, h], \"cols\": n, \"clips\": {name: [first row, loops, [seconds per frame]]}}",
       "# A clip runs left to right from its first row, onto the next row after `cols` cells.",
       "", "const DEALERS := {"]
for d in sorted(os.listdir(ROOT)):
    p = os.path.join(ROOT, d, "timing.json")
    if not os.path.exists(p):
        continue
    j = json.load(open(p))
    out.append('\t"%s": {"cell": [%d, %d], "cols": %d, "clips": {' % (d, j["cell"][0], j["cell"][1], j.get("columns", 16)))
    for r in j["rows"]:
        out.append('\t\t"%s": [%d, %s, [%s]],' % (r["name"], r["row"], "true" if r["loop"] else "false",
                   ", ".join("%g" % (x / 1000.0) for x in r["duration_ms"])))
    out.append("\t}},")
out.append("}")
open("scripts/glimmer_dealer_timing.gd", "w").write("\n".join(out) + "\n")
print("baked", sum(1 for l in out if l.startswith('\t"')), "dealers")
