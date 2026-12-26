#!/usr/bin/env python3
"""Adds up the games that tests/dev/menagerie_probe.tscn printed.

    godot --headless --path . res://tests/dev/menagerie_probe.tscn | grep '^MENAGERIE' > games.txt
    python3 tools/menagerie_table.py games.txt [--save docs/menagerie_pace.json now]
"""
import json
import pathlib
import statistics as st
import sys


def load(path):
    return [json.loads(l.split(" ", 1)[1]) for l in open(path) if l.startswith("MENAGERIE ")]


def summary(games):
    """One dict of the numbers docs/MENAGERIE_ONE_PAGE.html shows."""
    out = {"games": len(games), "won": sum(g["won"] for g in games), "vault_end": round(st.mean(g["vault"] for g in games), 1),
           "minutes": round(st.mean(g["t"] for g in games) / 60, 1), "nights": []}
    for n in range(1, 1 + max(r["day"] for g in games for r in g["log"])):
        d = [r for g in games for r in g["log"] if r["day"] == n and not r["night"]]
        w = [r for g in games for r in g["log"] if r["day"] == n and r["night"]]
        if not w:
            break
        def mean(rows, k):
            return round(st.mean(r.get(k, 0) for r in rows), 1)
        out["nights"].append({
            "night": n, "games": len(w), "lost_here": sum(1 for g in games if not g["won"] and g["nights"] == n - 1),
            "secs": st.median(r["secs"] for r in w), "raid": mean(w, "raid"), "came": mean(w, "mm_spawn"),
            "a_minute": round(st.mean(r.get("mm_spawn", 0) / max(1, r["secs"]) * 60 for r in w), 1),
            "peak": mean(w, "peak"), "scrapped": round(st.mean(r.get("scrapped", r.get("killed", 0)) for r in w), 1), "stolen": mean(w, "lost"), "grabbed": mean(w, "mm_steal"),
            "sent_home": mean(w, "mm_down"), "vault": mean(w, "vault"), "nests": mean(w, "nests"), "sentries": mean(w, "sentries"),
            "nests_wrecked": mean(d, "mm_nest_down"), "empty": sum(1 for r in w if r["raid"] <= 0),
            "themed": sum(1 for r in w if r.get("theme")), "iron_tom": sum("boss_iron_tom" in r for r in w), "shredder": sum("boss_shredder" in r for r in w),
            "boss_down": sum(any(k.startswith("boss_down") for k in r) for r in w)})
    return out


def main():
    s = summary(load(sys.argv[1]))
    print({k: v for k, v in s.items() if k != "nights"})
    keys = list(s["nights"][0])
    for k in keys:
        print(f"{k:14}" + "".join(f"{str(n[k]):>9}" for n in s["nights"]))
    if "--save" in sys.argv:
        at = sys.argv.index("--save")
        f = pathlib.Path(sys.argv[at + 1])
        kept = json.loads(f.read_text()) if f.exists() else {}
        kept[sys.argv[at + 2]] = s
        f.write_text(json.dumps(kept, indent=1) + "\n")


if __name__ == "__main__":
    main()
