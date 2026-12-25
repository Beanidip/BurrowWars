#!/usr/bin/env python3
"""Adds up the matches that tests/dev/pace_probe.tscn printed.

    godot --headless --path . res://tests/dev/pace_probe.tscn | grep '^PACE' > race.txt
    python3 tools/pace_table.py race.txt [--save docs/pace.json now]

Prints the pace of a Cheese Race; --save keeps it under a name for tools/one_page.py.
"""
import json
import pathlib
import statistics as st
import sys


def clock(s):
    return f"{int(s) // 60}:{int(s) % 60:02d}"


def summary(rows):
    """One dict of the numbers docs/ONE_PAGE.html shows. Unfinished matches are counted, not timed."""
    done = [r for r in rows if r["over"]]
    goal = done[0]["goal"]
    end = [r["t"] for r in done]
    minutes = sum(end) / 60.0
    lead_at, trail_at = [], []
    for n in range(1, goal + 1):
        at = [next(t for t, a, b in r["log"] if max(a, b) >= n) for r in done]
        behind = []
        for r, t in zip(done, at):
            a, b = [x[1:] for x in r["log"] if x[0] <= t][-1]
            behind.append(min(a, b))
        lead_at.append(round(st.median(at), 1))
        trail_at.append(round(st.mean(behind), 1))

    def near(k):
        return [r["t"] - next(t for t, a, b in r["log"] if goal - max(a, b) <= k) for r in done]

    def flips(r):
        side, n = 0, 0
        for _, a, b in r["log"]:
            now = (a > b) - (a < b)
            if now and side and now != side:
                n += 1
            side = now or side
        return n

    fell = sum(r["n"].get("moon_fall", 0) for r in done)
    return {
        "matches": len(done), "unfinished": len(rows) - len(done), "goal": goal,
        "length": round(st.median(end), 1), "shortest": min(end), "longest": max(end),
        "first": round(st.median(r["log"][0][0] for r in done), 1),
        "lead_at": lead_at, "trail_at": trail_at,
        "last3": round(st.median(near(3)), 1), "last2": round(st.median(near(2)), 1), "last1": round(st.median(near(1)), 1),
        "share3": round(sum(near(3)) / sum(end), 2), "share2": round(sum(near(2)) / sum(end), 2), "share1": round(sum(near(1)) / sum(end), 2),
        "moon_fell": fell,
        "moon_banked": sum(r["src"].get("moon_bank", 0) for r in done),
        "moon_crumbled": sum(r["n"].get("moon_fade", 0) for r in done),
        "middle_fell": sum(r.get("middles", 0) for r in done),
        "middle_banked": sum(r["src"].get("middle_bank", 0) for r in done),
        "bonks_a_minute": round(sum(r["n"].get("bonk", 0) for r in done) / minutes, 2),
        "bonks": round(st.median(r["n"].get("bonk", 0) for r in done), 1),
        "no_bonk": sum(1 for r in done if not r["n"].get("bonk")),
        "raided": sum(1 for r in done if r["tally"].get("stolen")),
        "flips": round(st.mean(flips(r) for r in done), 1),
        "margin": round(st.mean(abs(r["score"][0] - r["score"][1]) for r in done), 1),
    }


def main():
    args = sys.argv[1:]
    save = None
    if "--save" in args:
        i = args.index("--save")
        save = (args[i + 1], args[i + 2])
        del args[i:i + 3]
    rows = [json.loads(line[5:]) for f in args for line in open(f) if line.startswith("PACE ")]
    s = summary(rows)
    for k, v in s.items():
        print(f"{k:16} {v}")
    if save:
        path = pathlib.Path(save[0])
        kept = json.loads(path.read_text()) if path.exists() else {}
        kept[save[1]] = s
        path.write_text(json.dumps(kept, indent=1) + "\n")


if __name__ == "__main__":
    main()
