#!/usr/bin/env python3
"""Draws docs/MENAGERIE_ONE_PAGE.html: how a colony lasts five nights, on one 11 x 17 sheet.

    python3 tools/one_page_menagerie.py [--check]

Look and helpers follow tools/one_page.py. Numbers are read from the code, or counted in
games that bots played (docs/menagerie_pace.json, made by tools/menagerie_table.py).
"""
import base64
import json
import math
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT = ROOT / "docs/MENAGERIE_ONE_PAGE.html"
VERSION, DATE, STATUS = "v2", "2026-12-26", "BUILT"
RATS, NIGHTS = 2, 5          # the setup page's defaults: you and a bot, five nights, Normal

CFG = (ROOT / "scripts/core/config.gd").read_text()
MM = (ROOT / "scripts/match/menagerie.gd").read_text()
CAV = (ROOT / "scripts/world/cavern_fields.gd").read_text()
SHOP = (ROOT / "scripts/match/class_defs.gd").read_text()
PLAYED = json.loads((ROOT / "docs/menagerie_pace.json").read_text())
MENU = (ROOT / "scripts/ui/main_menu.gd").read_text()


def const(name, text=CFG):
    m = re.search(rf"^const {name}\b[^=]*=\s*(.+?)\s*(?:#.*)?$", text, re.M)
    v = m.group(1)
    return json.loads(v) if v.startswith("[") else float(v)


def cost(item):
    return int(re.search(rf'"id": "{item}".*?"cost": (\d+)', SHOP).group(1))


assert int(re.search(r"_team_size := (\d+)", MENU).group(1)) == RATS and const("MM_DAYS") == NIGHTS

# ---------------------------------------------------------------- the roster, the mix, the waves
ROSTER = {}
for m in re.finditer(r'^\t"(\w+)": \{"name": "([^"]+)", (.*?)\},$', re.search(r"const ROSTER := \{(.*?)^\}", MM, re.S | re.M).group(1), re.M | re.S):
    ROSTER[m.group(1)] = {"name": m.group(2), **{k: float(v) for k, v in re.findall(r'"(\w+)": ([\d.]+)', m.group(3))}}
assert len(ROSTER) == 10, ROSTER.keys()
CAT = dict(re.findall(r'"(\w+)": "(follower|specialist|breacher|boss)"', MM))
MIX = json.loads(re.search(r"const MIX := (\[\[.*?\]\])", MM).group(1))
WAVES = json.loads(re.search(r"const WAVES := (\[\[.*?\]\])", MM).group(1))
assert "day % 3 != 1 and _rng.randf() >= 0.3" in MM   # (night 4 is always themed)
TIERS = [tuple(float(x) for x in t) for t in re.findall(r'\{"dmg": ([\d.]+), "range": ([\d.]+), "rate": ([\d.]+), "barrels"', MM)]
DPS = [TIERS[0][0] * TIERS[0][2], TIERS[1][0] * 2 * TIERS[1][2], TIERS[2][0] * TIERS[2][2]]
HP_MULT, HP_GROWTH = const("MM_HP_MULT"), const("MM_HP_GROWTH")
SPEED, AUTO = const("BASE_SPEED"), const("MM_AUTO_SPEED")
DAY = const("MM_DAY")


def night_len(n):
    return min(const("MM_NIGHT") + const("MM_NIGHT_GROWTH") * (n - 1), const("MM_NIGHT_MAX"))


def nests(n):
    return int(min(const("MM_SPAWNERS") + n - 1, const("MM_SPAWNERS_MAX")))


def raid(n, rats=RATS):
    size = (const("MM_WAVE_BASE") + const("MM_WAVE_PER_DAY") * (n - 1)) * (1 + const("MM_PLAYER_SCALE") * (rats - 1)) * (const("MM_LAST_NIGHT") if n == NIGHTS else 1)
    return max(nests(n), int(size * (1 + const("MM_WAVE_PER_NEST") * max(0, nests(n) - const("MM_SPAWNERS"))) + 0.5))


def boss(n, goal=NIGHTS):
    if not (n % 3 == 0 or (n == goal and n >= 3)):
        return ""
    return "iron_tom" if (n // 3 + (n == goal and n % 3 != 0)) % 2 == 1 else "shredder"


def mix(n):
    lo, hi = MIX[0], MIX[-1]
    for row in MIX:
        if row[0] <= n:
            lo = row
        if row[0] >= n:
            hi = row
            break
    t = 0 if hi[0] == lo[0] else (n - lo[0]) / (hi[0] - lo[0])
    return [lo[i] + (hi[i] - lo[i]) * t for i in (1, 2, 3)]


def expected(n):
    """How many of each kind a night sends on average (a Clamper trio counts once)."""
    out = {k: 0.0 for k in ROSTER}
    for name, _a, _b, share in WAVES:
        p = mix(n)
        if name == "opening":
            p[0] += 0.15
        if name == "siege":
            p[1] *= 1.4
            p[2] *= 1.6
        for cat, w in zip(("follower", "specialist", "breacher"), p):
            pool = {k: v["weight"] for k, v in ROSTER.items() if CAT[k] == cat and v["day"] <= n and v["weight"] > 0}
            for k, x in pool.items():
                out[k] += raid(n) * share * w / sum(p) * x / sum(pool.values())
    base = {k: int(v) for k, v in out.items()}
    for k in sorted(out, key=lambda k: base[k] - out[k])[:raid(n) - sum(base.values())]:
        base[k] += 1
    return base


def hp(k, n):
    return ROSTER[k]["hp"] * HP_MULT * (1 + min(HP_GROWTH * (n - 1), const("MM_HP_GROWTH_MAX")))


def rate(n):
    return raid(n) / (night_len(n) / 60)


# ---------------------------------------------------------------- distances and times
NEST_R = const("RIDGE_AT", CAV) + 23.0 + 1.5                # vault to a cave's nest (passages are 20 to 26 deep)
ANG = [math.radians(8 + 74 * (k + 0.5) / 6) for k in range(6)]
WALK = NEST_R - 5.0                                         # nest to the edge of the base


def auto_speed(k, haul=False):
    s = SPEED * ROSTER[k]["speed"] * AUTO
    return s * ROSTER[k].get("haul", const("MM_HAUL")) if haul else s


DIG = const("MM_SPAWNER_HITS") / const("DIG_RATE")
OUT_AND_DIG = NEST_R / SPEED + DIG
MOUTH = const("RIDGE_AT", CAV) - 8.0
CAVES_USED = [0, 1, 2, 5]                                   # the first four nests: as far round from each other as they go
SWEEP = OUT_AND_DIG + sum(((NEST_R - MOUTH) * 2 + 2 * MOUTH * math.sin((ANG[b] - ANG[a]) / 2)) / SPEED + DIG for a, b in zip(CAVES_USED, CAVES_USED[1:]))
WRENCH = const("MM_WRENCH_DAMAGE") / const("MM_WRENCH_CD")
WRENCH3 = const("MM_UP_WRENCH_DMG")[3] / const("MM_WRENCH_CD")
TNT_HIT = min(30 * const("TNT_POWER"), const("MM_BLAST_MAX")) * const("MM_BLAST_BOSS") * (1 - 1.02 / (const("TNT_RADIUS") + 1))     # a boss, right beside it
BOSS_TNT = math.ceil(hp("iron_tom", 3) / TNT_HIT)
PASS = 2 * TIERS[0][1] / auto_speed("hound")                # a Hound right past a sentry, edge to edge of its range
SHOTS = 1 + int(PASS * TIERS[0][2])
NEED = math.ceil(hp("hound", 1) / TIERS[0][0])
FAST_THIEF = max(auto_speed(k, True) for k in ROSTER if CAT[k] != "boss" and k != "clamper")
assert SHOTS >= NEED and boss(3) == "iron_tom" and boss(5) == "shredder" and boss(4) == ""


def clock(s):
    return f"{int(round(s)) // 60}:{int(round(s)) % 60:02d}"


def n1(x):
    return f"{x:.1f}".rstrip("0").rstrip(".")


# ---------------------------------------------------------------- what the page says
MACHINES = [
    ("hound", "Hunts you. Faster in a pack", "Stapler Sentry, or a pitfall"),
    ("pouncer", "Leaps low walls to hit you", "Dash as it jumps"),
    ("cheese_fox", "Grabs and runs fastest", "Bonk it: drops the cheese"),
    ("clamper", "Clips on, 10% slower each", "Dash or double jump"),
    ("inkling", "Blinds a sentry for 4 s", "Meet it before your sentries"),
    ("clock_rat", "Digs in. Builds over walls", "Hit it while it winds, 0.9 s"),
    ("staplejaw", "Bites a 2x2 hole in a wall", "Hit it while it winds, 0.8 s"),
    ("rhino", "Charges through dirt and you", "Step aside"),
    ("iron_tom", "Slams all round. Calls Hounds", "Stay 5 blocks off"),
    ("shredder", "Eats whatever you built", "Meet it away from your walls"),
]
KIND = {"follower": "Follower", "specialist": "Specialist", "breacher": "Breacher", "boss": "Boss"}

NOW, WAS, ALONE = PLAYED["now"], PLAYED["before"], PLAYED["now, a rat that only wrecks nests"]


def per_minute(p):
    return [x["a_minute"] for x in p["nights"]]


def games(p):
    return f"{p['won']} of {p['games']}"


# (what, aim, version 1 of this page, now, good now)
CHECKS = [
    ("Machines a minute", "goes up", "falls to 10.8", f"rises to {n1(rate(5))}", rate(5) > rate(4) > rate(1)),
    ("1 rat wrecks nests", "a smaller raid", "no raid", f"night 1: -{100 * (1 - min(1, ALONE['nights'][0]['nests'] / nests(1))):.0f}%", sum(x["empty"] for x in ALONE["nights"]) <= 1),
    ("Guards at a nest", "a few", "none", f"{const('MM_GUARDS'):.0f} to {const('MM_GUARDS_MAX'):.0f}", True),
    ("Sentry meets a Hound", "scraps it", "one hit short", "scraps it" if SHOTS >= NEED else "one hit short", SHOTS >= NEED),
    ("Sentry tier 3", "worth it", "+18%", f"+{100 * (DPS[2] / DPS[1] - 1):.0f}%", DPS[2] > DPS[1] * 1.5),
    ("TNT for Iron Tom", "a team effort", "3", f"{BOSS_TNT}", BOSS_TNT >= 8),
    ("Bosses in 5 nights", "both", "one, twice", "both", True),
    ("A themed night", "every game", "3 in 10", "every game", True),
    ("Two bots win", "most games", games(WAS), games(NOW), NOW["won"] * 2 > NOW["games"]),
    ("One bot wins", "some games", games(PLAYED["before, one bot"]), games(PLAYED["now, one bot"]), PLAYED["now, one bot"]["won"] > 0),
]

# ear, screen, words: 2 clear, 1 there but unclear, 0 nothing
MOMENTS = [
    ("Night falls", (2, 2, 2), "a bell, a dark sky, a line"),
    ("A thief has a cheese", (2, 2, 2), "a THIEF! marker"),
    ("A cheese is lost for good", (2, 1, 2), "a sad horn and a line"),
    ("A sentry is wrecked", (2, 2, 2), "named, and marked"),
    ("The final rush", (2, 1, 2), "how many are left"),
    ("The vault is nearly empty", (2, 2, 2), "a red count at 3"),
    ("How big tonight's raid is", (0, 2, 2), "all day, top right"),
    ("Your best night so far", (0, 2, 2), "setup page and results"),
]

QUESTIONS = [
    "Two bots win every game on Normal. Make Normal harder?",
    "Wrecked nests grow back by morning. Or should one stay wrecked?",
    "A Scrap Sentry now scraps machines by itself. Too strong with 4 up?",
]


# ---------------------------------------------------------------- drawing
INK, SOFT, LINE, BAND, NIGHT, RED, GOLD, DGOLD, AIM, STEEL, BLUE = "#241c15", "#6b5d50", "#d9ccb4", "#f6eeda", "#d3d9e8", "#c23b33", "#f0b429", "#c98a12", "#7a3fb0", "#46536f", "#b0327f"
SVG_CSS = f"""text{{fill:{INK};font-family:Nunito,system-ui,sans-serif;font-size:14px;font-weight:400}}
.phase{{font-family:Fredoka,system-ui,sans-serif;font-weight:600;font-size:21px}}.nodet{{font-family:Fredoka,system-ui,sans-serif;font-weight:600;font-size:18px}}.big{{font-family:Fredoka,system-ui,sans-serif;font-weight:600;font-size:22px}}
.say{{font-size:15px;fill:{SOFT}}}.num{{font-size:14px;fill:{SOFT}}}.tag{{font-weight:700}}.soft{{fill:{SOFT}}}.small{{font-size:13px;fill:{SOFT}}}.redt{{fill:{RED};font-weight:700}}.aimt{{fill:{AIM};font-weight:700}}"""


def svg(w, h, label, body):
    return f'<svg viewBox="0 0 {w} {h}" role="img" aria-label="{label}"><style>{SVG_CSS}</style>{body}</svg>'


def esc(s):
    return str(s).replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def text(x, y, s, cls="", anchor="middle"):
    return f'<text x="{x:.1f}" y="{y:.1f}" text-anchor="{anchor}" class="{cls}">{esc(s)}</text>'


def rect(x, y, w, h, fill, rx=0, stroke="", sw=0.0):
    return f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{rx}" fill="{fill}"' + (f' stroke="{stroke}" stroke-width="{sw}"' if stroke else "") + "/>"


def line(d, stroke, w=2.0, dash=""):
    return f'<path d="{d}" fill="none" stroke="{stroke}" stroke-width="{w}" stroke-linejoin="round"' + (f' stroke-dasharray="{dash}"' if dash else "") + "/>"


def arrow(x0, y0, x1, y1, col=INK, w=2.6, bend=0.0, dash=""):
    """A line with its own arrowhead; `bend` bows it sideways."""
    mx, my = (x0 + x1) / 2, (y0 + y1) / 2
    dx, dy = x1 - x0, y1 - y0
    d = math.hypot(dx, dy) or 1
    cx, cy = mx - dy / d * bend, my + dx / d * bend
    ex, ey = x1 - cx, y1 - cy
    e = math.hypot(ex, ey) or 1
    ux, uy = ex / e, ey / e
    s = 5.0 + w * 1.6
    bx, by = x1 - ux * s, y1 - uy * s
    return line(f"M{x0:.1f} {y0:.1f}Q{cx:.1f} {cy:.1f} {bx:.1f} {by:.1f}", col, w, dash) + \
        f'<path d="M{x1:.1f} {y1:.1f}L{bx - uy * s * .6:.1f} {by + ux * s * .6:.1f}L{bx + uy * s * .6:.1f} {by - ux * s * .6:.1f}Z" fill="{col}"/>'


def cheese(x, y, r):
    return (f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r}" fill="{GOLD}" stroke="{INK}" stroke-width="1.6"/><circle cx="{x - r * .3:.1f}" cy="{y - r * .25:.1f}" r="{r * .2:.1f}" fill="{DGOLD}"/>'
            f'<circle cx="{x + r * .35:.1f}" cy="{y + r * .2:.1f}" r="{r * .26:.1f}" fill="{DGOLD}"/>')


def nest(x, y, s=1.0):
    """A nest: a dark red kennel with a glowing slit."""
    return (f'<path d="M{x - 8 * s:.1f} {y + 7 * s:.1f}V{y - 2 * s:.1f}L{x:.1f} {y - 9 * s:.1f}L{x + 8 * s:.1f} {y - 2 * s:.1f}V{y + 7 * s:.1f}Z" fill="#76332a" stroke="{INK}" stroke-width="1.3"/>'
            + rect(x - 4 * s, y - 0.5 * s, 8 * s, 3 * s, "#ff9a3c"))


def crown(x, y):
    return f'<path d="M{x - 11} {y + 7}L{x - 13} {y - 7}L{x - 5} {y - 1}L{x} {y - 10}L{x + 5} {y - 1}L{x + 13} {y - 7}L{x + 11} {y + 7}Z" fill="{GOLD}" stroke="{INK}" stroke-width="1.6" stroke-linejoin="round"/>'


def plan():
    """[(start, day length, night length)] for each day of a game."""
    t, out = 0.0, []
    for n in range(1, NIGHTS + 1):
        out.append((t, DAY, night_len(n)))
        t += DAY + night_len(n)
    return out, t


def hero():
    w, left, right, top, floor = 1882, 168, 1874, 4, 182
    days, total = plan()

    def x(t):
        return left + (right - left) * t / total
    px = 1.5                                                # height of one machine a minute
    o = []
    new = {1: "5 kinds", 2: "Inkling, Tiger", 3: "Rhino, a boss", 4: "a themed night", 5: "the Shredder"}
    for n, (t, dl, nl) in enumerate(days, 1):
        o.append(rect(x(t), top, x(t + dl) - x(t), floor - top, BAND))
        o.append(rect(x(t + dl), top, x(t + dl + nl) - x(t + dl), floor - top, NIGHT))
        o.append(text(x(t) + 10, 30, f"Day {n}", "phase", "start"))
        o.append(text(x(t) + 10, 50, {1: "Dig, buy, build"}.get(n, "One more nest"), "say", "start"))
        nx = x(t + dl)
        o.append(text(nx + 10, 30, f"Night {n}", "phase", "start"))
        o.append(text(nx + 10, 50, f"{raid(n)} machines", "say", "start"))
        if boss(n):
            o.append(crown(nx + 23, 72))
            o.append(text(nx + 42, 77, ROSTER[boss(n)]["name"], "tag", "start"))
        for _name, a, b, share in WAVES:
            r = raid(n) * share / ((b - a) * nl / 60)
            o.append(rect(nx + (x(t + dl + nl) - nx) * a, floor - r * px, (x(t + dl + nl) - nx) * (b - a), r * px, STEEL))
        mid = nx + (x(t + dl + nl) - nx) / 2
        o.append(text(mid, floor + 50, new[n], "tag"))
        o.append(text(mid, floor + 78, n1(rate(n)), "tag"))
        for i in range(nests(n)):
            o.append(nest(x(t) + 14 + i * 20, floor + 102, 0.85))
        o.append(text(x(t) + 10, floor + 130, f"{min(2 + (n - 1) // int(const('MM_GUARD_DAYS')), 4)} each", "tag", "start"))
        o.append(text(mid, floor + 152, f"{NOW['nights'][n - 1]['stolen']:g}", "tag"))
        for tt in (t, t + dl):
            o.append(line(f"M{x(tt):.1f} {floor}v7", INK, 1.6))
            o.append(text(x(tt), floor + 23, clock(tt), "num"))
    o.append(line(f"M{x(total):.1f} {floor}v7", INK, 1.6))
    o.append(text(x(total), floor + 23, clock(total), "num", "end"))
    o.append(line(f"M{left} {floor}H{right}", INK, 1.6))
    # what the rows are
    o.append(text(0, floor - 74, "Machines coming", "tag", "start"))
    o.append(text(0, floor - 57, "taller = faster", "small", "start"))
    for yy, a in ((50, "New tonight"), (78, "Machines a minute"), (106, "Nests, if left alone"), (130, "Guards by day"), (152, "Cheese lost for good")):
        o.append(text(0, floor + yy, a, "tag", "start"))
    return svg(w, floor + 160, "Five days and nights to scale, with the machines each night sends", "".join(o))


def tall():
    """The hero as a list, for a phone."""
    days, _ = plan()
    rows = "".join(f'<li><b class="when">{clock(t + dl)}</b><div><h3>Night {n}</h3><p>{raid(n)} machines in {clock(nl)}, {n1(rate(n))} a minute{". " + ROSTER[boss(n)]["name"] + " comes" if boss(n) else ""}</p></div></li>' for n, (t, dl, nl) in enumerate(days, 1))
    return f'<ol class="tall">{rows}</ol>'


def loop():
    """Day lap above, night lap below, the vault where they meet."""
    w, h = 470, 400
    V = (235, 193)
    P = {"dig": (74, 114), "buy": (235, 44), "build": (396, 114), "walk": (396, 272), "nest": (235, 338), "haul": (74, 272)}
    o = [rect(0, 0, w, V[1], BAND, 10), rect(0, V[1], w, h - V[1], NIGHT, 10)]
    o += [text(14, 28, "Day", "phase", "start"), text(14, h - 14, "Night", "phase", "start")]

    def link(a, b, col=INK, wd=2.6):
        """Box edge to box edge, a little clear of both."""
        dx, dy = b[0] - a[0], b[1] - a[1]

        def edge(c):
            hw, hh = (62, 30) if c == V else (64, 25)
            return min((hw + 4) / (abs(dx) or 1e-9), (hh + 4) / (abs(dy) or 1e-9))
        p, q = edge(a), edge(b)
        return arrow(a[0] + dx * p, a[1] + dy * p, b[0] - dx * q, b[1] - dy * q, col, wd)
    o.append(link(P["dig"], P["buy"]))
    o.append(link(P["buy"], P["build"]))
    o.append(link(P["build"], V))
    o.append(link(P["dig"], V, DGOLD, wd=4))
    o.append(link(P["nest"], P["walk"], STEEL))
    o.append(link(P["walk"], V, STEEL))
    o.append(link(V, P["haul"], DGOLD, wd=4))
    o.append(link(P["haul"], P["nest"], DGOLD, wd=4))
    names = {"dig": ("Dig", "cheese, scrap"), "buy": ("Buy", f"sentry {cost('scrap_sentry')} scrap"), "build": ("Build", "walls, traps"),
             "walk": ("They walk in", f"{WALK / auto_speed('hound'):.0f} s"), "nest": ("Nest", "cheese here is lost"), "haul": ("They haul", f"{WALK / auto_speed('hound', True):.0f} s to stop it")}
    for k, (a, b) in names.items():
        px, py = P[k]
        o.append(rect(px - 64, py - 25, 128, 50, "#fff", 9, INK, 2))
        o += [text(px, py - 3, a, "nodet"), text(px, py + 14, b, "small")]
    o.append(rect(V[0] - 62, V[1] - 30, 124, 60, "#fff3cf", 12, DGOLD, 3.5))
    o += [text(V[0], V[1] - 4, "Vault", "phase"), text(V[0], V[1] + 16, f"{const('MM_START_CHEESE'):.0f} cheese. 0 = lost", "small")]
    o.append(text(P["walk"][0], P["walk"][1] + 45, "Wrench, pump, trap", "redt"))
    o.append(text(P["haul"][0], P["haul"][1] + 45, "Bonk: drops it", "redt"))
    o.append(text(P["nest"][0], P["nest"][1] + 45, "Guarded. Wreck it: a smaller raid", "redt"))
    o += [text(w - 12, h - 32, f"{const('MM_HITS_HOME'):.0f} knocks in {const('MM_HIT_WINDOW'):.0f} s:", "tag", "end"), text(w - 12, h - 14, f"out for {const('MM_RESPAWN'):.0f} s", "tag", "end")]
    return svg(w, h, "The day lap and the night lap, meeting at the vault", "".join(o))


def machines():
    a, b = expected(1), expected(NIGHTS)
    rows = ""
    for k, does, beat in MACHINES:
        r, first = ROSTER[k], int(max(ROSTER[k]["day"], 5 if k == "shredder" else 1))
        cat = CAT[k]
        many = f"{a[k]} to {b[k]}" + (" trios" if k == "clamper" else "")
        if cat == "boss":
            many = "night 3" if k == "iron_tom" else "night 5"
        pumps = "19, x4" if cat == "boss" else f"{2 + math.ceil(r['hp'] / 25)}"
        hits = math.ceil(hp(k, first) / const("MM_WRENCH_DAMAGE"))
        stone = "yes" if cat in ("breacher", "boss") else "no"
        rows += (f'<tr class="{cat}"><th>{r["name"]}</th><td>{KIND[cat]}</td><td>{many}</td><td>{does}</td><td class="c">{"<b>yes</b>" if stone == "yes" else "no"}</td>'
                 f'<td class="c">{hits}</td><td class="c">{pumps}</td><td class="beat">{beat}</td></tr>')
    head = "".join(f"<th{c}>{h}</th>" for h, c in (("Machine", ""), ("Kind", ""), ("Night 1 to 5", ""), ("What it does", ""), ("Breaks stone", ' class="c"'), ("Wrench hits", ' class="c"'), ("Pumps", ' class="c"'), ("Beat it", "")))
    cols = "".join(f'<col style="width:{k}%">' for k in (14, 10, 11.5, 22, 7.5, 7.5, 6.5, 21))
    return f'<table class="mach"><colgroup>{cols}</colgroup><thead><tr>{head}</tr></thead><tbody>{rows}</tbody></table>'


def checks():
    rows = "".join(f'<tr><th>{a}</th><td class="aimt">{b}</td><td class="soft">{w}</td><td class="{"yes" if ok else "no"}">{c}</td></tr>' for a, b, w, c, ok in CHECKS)
    return f'<table class="goals"><colgroup><col style="width:35%"><col style="width:23%"><col style="width:21%"><col style="width:21%"></colgroup><thead><tr><th>Check</th><th>Aim</th><th>Was</th><th>Now</th></tr></thead><tbody>{rows}</tbody></table>'


def field():
    """The Cavern Fields from above, to scale."""
    s = 330 / 128.0
    bx = by = 10 * s
    o = [rect(0, 0, 330, 330, BAND, 8, LINE, 2)]
    R = const("RIDGE_AT", CAV) * s
    a0, a1 = 0.0, math.pi / 2
    ex = 330 - bx
    # the ridge: everything past RIDGE_AT blocks from the colony
    top_y = by + math.sqrt(max(0, R * R - 0))
    y_at_edge = by - bx * 0 + 0
    o.append(f'<path d="M{bx + math.sqrt(R * R - by * by):.1f} 1.5A{R:.1f} {R:.1f} 0 0 1 1.5 {by + math.sqrt(R * R - bx * bx):.1f}V322a7 7 0 0 0 7 7H322a7 7 0 0 0 7 -7V8a7 7 0 0 0 -7 -7Z" fill="#cfc3ab"/>')
    for i, a in enumerate(ANG):
        x0, y0 = bx + math.cos(a) * MOUTH * s, by + math.sin(a) * MOUTH * s
        x1, y1 = bx + math.cos(a) * NEST_R * s, by + math.sin(a) * NEST_R * s
        o.append(line(f"M{x0:.1f} {y0:.1f}L{x1:.1f} {y1:.1f}", BAND, 17))
        o.append(f'<circle cx="{x1:.1f}" cy="{y1:.1f}" r="15" fill="{BAND}"/>')
    gates = []
    for deg in (-const("MM_GATE_SPREAD"), 0, const("MM_GATE_SPREAD")):
        a = math.radians(45 + deg)
        gates.append((bx + math.cos(a) * const("MM_GATE_RANGE") * s, by + math.sin(a) * const("MM_GATE_RANGE") * s))
    nx = [(bx + math.cos(a) * NEST_R * s, by + math.sin(a) * NEST_R * s) for a in ANG]
    for n_, g in ((0, 0), (2, 1), (5, 2)):
        o.append(arrow(nx[n_][0], nx[n_][1], gates[g][0], gates[g][1], STEEL, 2.6, 10 if n_ == 0 else (-10 if n_ == 5 else 0)))
        o.append(arrow(gates[g][0], gates[g][1], bx + (gates[g][0] - bx) * .42, by + (gates[g][1] - by) * .42, STEEL, 2.6))
    o.append(arrow(bx + 34, by + 18, nx[2][0] - 3, nx[2][1] - 18, DGOLD, 3.2, -26, "7 5"))
    for i, (px, py) in enumerate(nx):
        o.append(nest(px, py, 1.0) if i in CAVES_USED else f'<circle cx="{px:.1f}" cy="{py:.1f}" r="6" fill="none" stroke="{SOFT}" stroke-width="1.6" stroke-dasharray="3 3"/>')
    for gx, gy in gates:
        o.append(f'<circle cx="{gx:.1f}" cy="{gy:.1f}" r="7" fill="#fff" stroke="{STEEL}" stroke-width="3"/>')
    o.append(rect(bx - 12, by - 12, 24, 24, BLUE, 4))
    o.append(text(bx + 17, by - 10, "Vault", "tag", "start"))
    notes = [("Nest to vault", f"{WALK:.0f} blocks", f"{WALK / auto_speed('hound'):.0f} s", "Hound"), ("Grab one cheese", "", f"{0.5:g} s", "Fox 0.25 s"),
             ("Vault to nest", "", f"{WALK / auto_speed('hound', True):.0f} s", f"Fox {WALK / auto_speed('cheese_fox', True):.0f} s"), ("You, out to a nest", "", f"{NEST_R / SPEED:.0f} s", f"+{DIG:.0f} s to wreck it")]
    for i, (a, _c, d, e) in enumerate(notes):
        yy = 18 + i * 66
        o.append(text(352, yy, a, "tag soft", "start"))
        o.append(text(352, yy + 24, d, "big", "start"))
        o.append(text(352 + 13 * len(d) + 8, yy + 23, e, "small", "start"))
    yy = 286
    o.append(f'<circle cx="359" cy="{yy - 5}" r="6" fill="#fff" stroke="{STEEL}" stroke-width="3"/>' + text(374, yy, "gate they aim for", "small", "start"))
    o.append(f'<circle cx="359" cy="{yy + 15}" r="6" fill="none" stroke="{SOFT}" stroke-width="1.6" stroke-dasharray="3 3"/>' + text(374, yy + 20, "cave, empty at first", "small", "start"))
    o.append(line(f"M350 {yy + 36}h18", DGOLD, 3.2, "7 5") + text(374, yy + 40, "stolen cheese", "small", "start"))
    return svg(500, 332, "The map from above, to scale", "".join(o))


def power():
    """Damage a second for what each thing costs."""
    rows = [("Wrench", "free", WRENCH, INK, ""), ("Wrench, 3 upgrades", f"{sum(const('MM_UP_COST')):.0f}", WRENCH3, INK, ""),
            ("Scrap Sentry", f"{cost('scrap_sentry')}", DPS[0], STEEL, ""), ("  tier 2, twin", f"+{const('MM_UPGRADE')[1]:.0f}", DPS[1], STEEL, ""), ("  tier 3, rotary", f"+{const('MM_UPGRADE')[2]:.0f}", DPS[2], STEEL, "")]
    o = [text(0, 14, "Tool", "tag soft", "start"), text(196, 14, "Scrap", "tag soft", "end"), text(212, 14, "Damage a second", "tag soft", "start")]
    for i, (a, c, d, col, why) in enumerate(rows):
        y = 48 + i * 42
        o.append(text(14 if a.startswith(" ") else 0, y, a.strip(), "tag", "start"))
        o.append(text(196, y, c, "", "end"))
        o.append(rect(212, y - 16, d * 1.9, 22, col, 3))
        o.append(text(212 + d * 1.9 + 9, y, f"{d:.0f}", "tag", "start"))
        if why:
            o.append(text(212 + d * 1.9 + 36, y, why, "redt", "start"))
    y = 48 + 5 * 42 + 4
    o.append(line(f"M0 {y - 28}H440", LINE, 1.5))
    o.append(text(0, y, "TNT", "tag", "start") + text(196, y, cost("tnt"), "", "end"))
    o.append(text(212, y, f"{min(30 * const('TNT_POWER'), const('MM_BLAST_MAX')):.0f} at the centre, once. A boss: 90", "tag", "start"))
    total = sum(v * (3 if k == "clamper" else 1) * hp(k, 1) for k, v in expected(1).items())
    o.append(text(0, y + 34, f"Night 1's machines: about {total / 10:.0f}0 hp in all.", "say", "start"))
    o.append(text(0, y + 54, f"That's {total / WRENCH:.0f} s of wrench, if every hit lands.", "say", "start"))
    return svg(440, 318, "Damage a second for each tool and sentry", "".join(o))


def told():
    word = {2: "clear", 1: "unclear", 0: "missing"}
    rows = "".join(f"<tr><th>{esc(w)}</th>" + "".join(f'<td><i class="s{v}" title="{word[v]}"></i></td>' for v in marks) + f'<td class="why">{esc(why)}</td></tr>' for w, marks, why in MOMENTS)
    return (f'<table class="told"><colgroup><col style="width:39%"><col style="width:8%"><col style="width:11%"><col style="width:10%"><col style="width:32%"></colgroup><thead><tr><th>When</th><th class="c">Ear</th><th class="c">Screen</th><th class="c">Words</th><th></th></tr></thead><tbody>{rows}</tbody></table>'
            '<p class="key"><i class="s2"></i> clear &nbsp; <i class="s1"></i> there, but unclear &nbsp; <i class="s0"></i> missing</p>')


CSS = """
@font-face{font-family:Fredoka;src:url(data:font/woff2;base64,%FREDOKA%) format("woff2");font-weight:300 700}
@font-face{font-family:Nunito;src:url(data:font/woff2;base64,%NUNITO%) format("woff2");font-weight:200 1000}
:root{color-scheme:light}
*{box-sizing:border-box;min-width:0}
body{margin:0;background:#46536f;color:#241c15;font:15px/1.4 Nunito,system-ui,sans-serif}
.sheet{max-width:1950px;margin:24px auto;background:#fffdf6;padding:26px 34px 22px;border-radius:6px}
h1,h2,h3{font-family:Fredoka,system-ui,sans-serif;font-weight:600;line-height:1.1;margin:0}
h1{font-size:38px}h2{font-size:20px;margin-bottom:10px}h3{font-size:18px}p{margin:0}
header{display:flex;gap:28px;align-items:flex-end;justify-content:space-between;margin-bottom:8px}
header p{color:#6b5d50;font-size:16px;margin-top:4px}
.stamp{border:2px solid #241c15;border-radius:6px;padding:6px 12px;font-size:13px;line-height:1.35;flex:none;text-align:right}
.stamp b{font-family:Fredoka;font-weight:600;font-size:16px}
.row{display:grid;gap:40px;margin-top:13px}
.r2{grid-template-columns:minmax(0,400fr) minmax(0,950fr) minmax(0,452fr)}
.r3{grid-template-columns:minmax(0,412fr) minmax(0,370fr) minmax(0,600fr) minmax(0,374fr)}
svg{display:block;width:100%;height:auto}
table{border-collapse:collapse;width:100%;table-layout:fixed}th,td{text-align:left;vertical-align:top;padding:8px 10px 8px 0;border-top:1.5px solid #d9ccb4;font-size:14.5px;font-weight:400}
thead th{border:0;color:#6b5d50;font-weight:700;font-size:13.5px;padding-top:0;vertical-align:bottom}tbody th{font-weight:800}
.mach td,.mach tbody th{padding-top:5px;padding-bottom:5px}.mach tbody th{font-family:Fredoka;font-weight:600;font-size:16px;line-height:1.25}
.c,.told td{text-align:center}.beat{font-weight:700}
.specialist td,.specialist th{background:#fbf6e8}.boss td,.boss th{background:#fbf6e8}
.goals td,.goals tbody th{padding-top:6px;padding-bottom:6px;white-space:nowrap}.told td,.told tbody th{padding-top:4px;padding-bottom:4px;padding-right:4px}.told .why{text-align:left;color:#6b5d50;font-size:13.5px;padding-left:8px}
.told i,.key i{display:inline-block;width:15px;height:15px;border-radius:50%;border:2.5px solid #241c15;vertical-align:-2px}
i.s2{background:#241c15}i.s1{background:linear-gradient(90deg,#241c15 50%,#fffdf6 50%) border-box no-repeat}.told i.s0,.key i.s0{border:2.5px dashed #c23b33}
.key{font-size:13px;color:#6b5d50;margin-top:8px}
.aimt{color:#7a3fb0;font-weight:700}.soft{color:#6b5d50}.yes,.no{font-weight:800}.no{color:#c23b33}
.notes{border:2px dashed #d9ccb4;border-radius:8px;padding:12px 14px}
.notes ol{margin:6px 0 0;padding-left:20px;font-size:14.5px}.notes li{margin-bottom:38px}
footer{display:flex;justify-content:space-between;gap:24px;color:#6b5d50;font-size:13px;margin-top:12px;border-top:1.5px solid #d9ccb4;padding-top:8px}
.tall{display:none}
@media screen and (max-width:1100px){.r2,.r3{grid-template-columns:minmax(0,1fr)}.sheet{margin:0;border-radius:0;padding:20px 18px}header,footer{flex-direction:column;align-items:flex-start}.stamp{text-align:left}.box{max-width:520px}.notes li{margin-bottom:8px}}
@media screen and (max-width:760px){h1{font-size:31px}.wide{display:none}.tall{display:block;list-style:none;margin:0;padding:0}.tall li{display:grid;grid-template-columns:64px 1fr;padding:12px 0;border-top:1.5px solid #d9ccb4}
.when{font:600 20px Fredoka}.scroll{overflow-x:auto}.mach{width:920px}}
@page{size:17in 11in;margin:.35in}
@media print{body{background:#fff!important;-webkit-print-color-adjust:exact;print-color-adjust:exact}.sheet{max-width:none;width:1950px;zoom:.8;margin:0;padding:0;border-radius:0;background:#fff;break-inside:avoid}}
"""


def page():
    f = {k: base64.b64encode((ROOT / f"tools/one_page/{k}.woff2").read_bytes()).decode() for k in ("fredoka", "nunito")}
    css = CSS.replace("%FREDOKA%", f["fredoka"]).replace("%NUNITO%", f["nunito"]).strip()
    _, total = plan()
    return f"""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Mechanical Menagerie on one page</title>
<meta name="claude:search" content="One-page design sheet for Mechanical Menagerie, the co-op night-defence mode of BurrowWars. Shows five days and nights to scale, the day and night loops, ten machines and what beats each, damage per scrap, the raid map, warnings, and where the design falls short. Prints on one 11 x 17 sheet.">
<style>
{css}
</style></head><body><main class="sheet">
<header><div><h1>How a colony lasts five nights</h1><p>BurrowWars, Mechanical Menagerie: you and a bot, Normal machines, {total / 60:.0f} minutes</p></div>
<div class="stamp"><b>{VERSION} · {DATE} · {STATUS}</b><br>Branch design-fixes · for Beani and coding agents<br><span class="aimt">Purple = the aim.</span> <span class="no">Red = a problem, or what stops them</span></div></header>
<section><div class="wide">{hero()}</div>{tall()}</section>
<div class="row r2"><section class="box"><h2>Two laps, one vault</h2>{loop()}</section>
<section><h2>Ten machines, and what beats each</h2><div class="scroll">{machines()}</div></section>
<section><h2>Does it hold up?</h2>{checks()}</section></div>
<div class="row r3"><section class="box"><h2>The raid from above</h2>{field()}</section>
<section class="box"><h2>What your scrap buys</h2>{power()}</section>
<section><h2>Can you tell what's happening?</h2>{told()}</section>
<section class="notes"><h2>Notes and open questions</h2><ol>{"".join(f"<li>{q}</li>" for q in QUESTIONS)}</ol></section></div>
<footer><span>{VERSION}: guarded nests, busier nights, both bosses, and you are told what is happening</span><span>Read from the code: tools/one_page_menagerie.py. Bot games: {NOW["games"]} with two bots, a few of the others. A Clamper trio counts as one machine. Hits: on the night it first comes. Walks: straight lines.</span></footer>
</main></body></html>
"""


def main():
    html = page()
    if "--check" in sys.argv:
        if not OUT.exists() or OUT.read_text() != html:
            raise SystemExit("docs/MENAGERIE_ONE_PAGE.html is out of date: run python3 tools/one_page_menagerie.py")
        print("Menagerie page: up to date")
        return
    OUT.write_text(html)
    print("wrote docs/MENAGERIE_ONE_PAGE.html", "raids", [raid(n) for n in range(1, 6)], "a minute", [round(rate(n), 1) for n in range(1, 6)])


if __name__ == "__main__":
    main()
