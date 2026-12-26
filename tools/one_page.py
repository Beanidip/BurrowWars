#!/usr/bin/env python3
"""Draws docs/ONE_PAGE.html: how a Cheese Race is won, on one sheet of paper.

    python3 tools/one_page.py            write it
    python3 tools/one_page.py --check    fail if the page no longer matches the code

Every number comes from the code (N below) or from timed bot matches
(docs/pace.json, made by tools/pace_table.py). Change the game, run this, print it.
What the page marks as AIM is what the game doesn't do yet.
"""
import base64
import json
import math
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "docs/ONE_PAGE.html"
VERSION = "v3"
DATE = "2026-12-26"
CHANGE = "the teams meet now: nearly every match has a bonk, most have a raid"


# ---------------------------------------------------------------- numbers from the code

def const(name, rel="scripts/core/config.gd"):
    text = (ROOT / rel).read_text()
    m = re.search(rf"^const {name}\b[^=]*=\s*(.+?)\s*(?:#.*)?$", text, re.M)
    if not m:
        raise SystemExit(f"one_page: {name} is gone from {rel}: update this page")
    v = m.group(1)
    return json.loads(v) if v.startswith("[") else float(v)


def shop(item):
    text = (ROOT / "scripts/match/class_defs.gd").read_text()
    return int(re.search(rf'"id": "{item}".*?"cost": (\d+)', text).group(1))


def cls(name, key):
    text = (ROOT / "scripts/match/class_defs.gd").read_text()
    block = re.search(rf'^\t"{name}": \{{(.*?)^\t\}},', text, re.M | re.S).group(1)
    return float(re.search(rf'"{key}": ([\d.]+)', block).group(1))


MAP = "scripts/world/map_generator.gd"
SPEED = const("BASE_SPEED")
CARRY = const("CARRY_SPEED")
BASE_MID = const("BASE_MIN", MAP) + const("BASE_SIZE", MAP) / 2.0
MID = 63.5
TO_MIDDLE = math.dist((BASE_MID, BASE_MID), (MID, MID))
TO_ENEMY = 2.0 * math.dist((BASE_MID, BASE_MID), (64, 64))
MOON_FIRST = const("MOON_FIRST")
MOON_EVERY = const("MOON_EVERY")
PACE = json.loads((ROOT / "docs/pace.json").read_text())
WAS = PACE["before"]
NOW = PACE.get("after", WAS)


def n(x):
    return f"{x:g}"


def clock(s):
    return f"{int(round(s)) // 60}:{int(round(s)) % 60:02d}"


def trip(blocks, cheese, speed=1.0):
    """Seconds there with empty paws and back with this much cheese, on the flat."""
    return blocks / (SPEED * speed) + blocks / (SPEED * speed * CARRY[min(cheese, 3)])


# ---------------------------------------------------------------- what the page says

# what a match should feel like, and when (seconds)
PHASES = [
    (0, 45, "Grab", "Dig by your door"),
    (45, 150, "Build", "Buy a spring. Send Moon Cheese home"),
    (150, 300, "Fight", "Bonk carriers. Raid the vault"),
    (300, 360, "Last cheese", "Everyone knows who needs what"),
]

# (what, aim, how it is measured, better when)
TARGETS = [
    ("First cheese banked", "by 0:30", lambda p: clock(p["first"]), lambda p: p["first"] <= 30),
    ("A match lasts", "5 to 7 min", lambda p: clock(p["length"]), lambda p: 300 <= p["length"] <= 420),
    ("Middle Moon Cheese that gets home", "1 in 3", lambda p: f"{100 * p['middle_banked'] / p['middle_fell']:.0f}%", lambda p: p["middle_banked"] / p["middle_fell"] >= 0.33),
    ("Bonks a minute", "2 or more", lambda p: f"{p['bonks_a_minute']:.1f}", lambda p: p["bonks_a_minute"] >= 2.0),
    ("Matches with no bonk at all", "none", lambda p: f"{p['no_bonk']} of {p['matches']}", lambda p: p["no_bonk"] <= 1),
    ("Matches with a stolen cheese", "over half", lambda p: f"{p['raided']} of {p['matches']}", lambda p: p["raided"] * 2 > p["matches"]),
    ("The last cheese takes", "about 1 min", lambda p: clock(p["last1"]), lambda p: 30 <= p["last1"] <= 90),
    ("Final-stretch music plays for", "1 to 2 min", lambda p: clock(p[STRETCH[p is NOW and NOW is not WAS]]), lambda p: p[STRETCH[p is NOW and NOW is not WAS]] <= 120),
]
STRETCH = {False: "last3", True: "last2"}

# the five ways to score: worth, how long, what each class brings, what stops it
WAYS = [
    ("Dig and haul", "1 each", f"{trip(TO_MIDDLE, 1):.0f} s from the middle", f"digs {cls('digger', 'dig'):g}x, hauls {cls('digger', 'carry'):g}", f"runs {cls('scout', 'speed'):g}x", "", "", "Bonk: drops 1. Traps: drop 1"),
    ("Snatch a loose one", "1 each", f"free after {n(const('BONK_PICKUP_LOCK'))} s", "", "air catch: speed burst", "", "traps shake it loose", "Get there first"),
    ("Raid their vault", "1, theirs loses 1", f"{n(const('RAID_TIME'))} s inside, {trip(TO_ENEMY, 1):.0f} s round trip", f"carries {cls('digger', 'carry'):g} home", "in and out fastest", "", "free TNT to get in", f"A rat at home. {n(const('EVICT_BONKS'))} bonks: out"),
    ("Cheese Express", f"1, and {n(const('EXPRESS_MIN'))} to {n(const('EXPRESS_MAX'))} scrap", "seconds, once it's built", "", "", "belts and elbows, shops anywhere", "", "Jam it, or pick it up"),
    ("Moon Cheese", f"middle {n(const('MOON_BIG_POINTS'))}, sides {n(const('MOON_SIDE_POINTS'))}", f"crumbles after {n(const('MOON_IDLE'))} s", "", "starts with an Angle Spring", "starts with 3 belts", "grenades push it", "Hijack: steer it into your base"),
]

# can you tell what just happened? (ear, scoreboard, words): 2 clear, 1 there but unclear, 0 nothing
MOMENTS = [
    ("You bank one", (2, 2, 2), ""),
    ("They bank one", (2, 2, 1), "its own low sound"),
    ("Your vault loses one", (2, 2, 2), "a red -1 on the score"),
    ("The lead changes", (2, 2, 2), "\"Red takes the lead!\""),
    ("Moon Cheese is on its way", (2, 2, 2), f"a clock; a marker {n(const('MOON_SOON'))} s before"),
    ("One trip from winning", (2, 2, 2), "\"RED NEEDS 2\", and the music"),
    ("The winning cheese is moving", (2, 2, 2), "a marker on whoever has it"),
    ("How the match went", (2, 2, 2), "both scores, drawn over time"),
]

QUESTIONS = [
    "Matches on small arenas end in 3 minutes. Raise the goal there?",
    "Should the middle always be the fight?",
    "Most side Moon Cheese still crumbles. Fewer of them, or worth 2?",
]


# ---------------------------------------------------------------- drawing

def esc(s):
    return str(s).replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def text(x, y, s, cls_="", anchor="middle"):
    return f'<text x="{x:.1f}" y="{y:.1f}" text-anchor="{anchor}" class="{cls_}">{esc(s)}</text>'


def moon(x, y, r):
    """A Moon Cheese: a gold disc with holes."""
    return (f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r}" class="moon"/><circle cx="{x - r * .3:.1f}" cy="{y - r * .25:.1f}" r="{r * .2:.1f}" class="hole"/>'
            f'<circle cx="{x + r * .35:.1f}" cy="{y + r * .2:.1f}" r="{r * .26:.1f}" class="hole"/>')


def steps(points, x, y, end):
    """A step line through (time, score) points."""
    d = f"M{x(0):.1f} {y(0):.1f}"
    for t, s in points:
        d += f"H{x(t):.1f}V{y(s):.1f}"
    return d + f"H{x(end):.1f}"


def hero():
    w, h, last = 1760, 312, 420.0
    left, right, top, floor = 34, 1744, 72, 200

    def x(t):
        return left + (right - left) * t / last

    def y(s):
        return floor - (floor - top) * s / 8.0
    p = NOW
    out = [f'<svg viewBox="0 0 {w} {h}" role="img" aria-label="Score and events over one match">']
    for i, (a, b, name, what) in enumerate(PHASES):
        out.append(f'<rect x="{x(a):.1f}" y="8" width="{x(b) - x(a):.1f}" height="{floor - 8}" class="band{i % 2}"/>')
        out.append(text(x(a) + 10, 30, name, "phase", "start"))
        out.append(text(x(a) + 10, 50, what, "say", "start"))
    out.append(text(x(360) + 10, 30, "Win", "phase", "start"))
    out.append(text(x(360) + 10, 50, "between 5:00 and 7:00", "say", "start"))
    # the goal and the two teams
    out.append(f'<path d="M{x(0):.1f} {y(8):.1f}H{x(last):.1f}" class="goal"/>')
    for s in (0, 4, 8):
        out.append(text(left - 12, y(s) + 5, s, "num", "end"))
    lead = list(zip(p["lead_at"], range(1, 9)))
    trail = list(zip(p["lead_at"], p["trail_at"]))
    out.append(f'<path d="{steps(trail, x, y, p["length"])}" class="trail"/>')
    out.append(f'<path d="{steps(lead, x, y, p["length"])}" class="lead"/>')
    ex = x(p["length"])
    out.append(f'<circle cx="{ex:.1f}" cy="{y(8):.1f}" r="7" class="win"/>')
    out.append(text(ex + 14, y(8) + 21, f"won at {clock(p['length'])}", "tag", "start"))
    out.append(text(ex + 14, y(p["trail_at"][-1]) + 5, f"the other team: {p['trail_at'][-1]:g}", "tag soft", "start"))
    out.append(text(x(NOW["lead_at"][1]) + 5, y(2) - 9, "the leader", "tag", "start"))
    # time
    out.append(f'<path d="M{left} {floor}H{right}" class="axis"/>')
    for t in range(0, int(last) + 1, 60):
        out.append(f'<path d="M{x(t):.1f} {floor}v7" class="axis"/>')
        out.append(text(x(t), floor + 23, clock(t), "num"))
    # the Moon Cheese beat
    t = MOON_FIRST
    while t < p["length"]:
        out.append(moon(x(t), floor + 48, 9))
        out.append(moon(x(t) - 17, floor + 50, 5))
        out.append(moon(x(t) + 17, floor + 50, 5))
        t += MOON_EVERY
    out.append(text(x(p["length"]) + 34, floor + 53, f"Moon Cheese: {clock(MOON_FIRST)}, then every {n(MOON_EVERY)} s", "tag", "start"))
    # the final stretch
    yy = floor + 82
    out.append(text(left, yy + 5, "Final-stretch music", "tag", "start"))
    a = WAS["length"] - WAS["last3"]
    if NOW is WAS:
        out.append(f'<path d="M{x(a):.1f} {yy}H{x(WAS["length"]):.1f}" class="bar now"/>')
        out.append(text(x(a) - 10, yy + 5, f"today: the last {clock(WAS['last3'])}", "tag", "end"))
        out.append(f'<path d="M{x(300):.1f} {yy + 22}H{x(360):.1f}" class="bar aim"/>')
        out.append(text(x(300) - 10, yy + 27, "aim: the last minute", "tag aimt", "end"))
    else:
        a = NOW["length"] - NOW["last2"]
        out.append(f'<path d="M{x(a):.1f} {yy}H{x(NOW["length"]):.1f}" class="bar now"/>')
        out.append(text(x(a) - 10, yy + 5, f"the last {clock(NOW['last2'])}", "tag", "end"))
    out.append("</svg>")
    return "".join(out)


# the arrowheads, in a drawing of their own: a phone hides the big chart, and would hide them with it
ARROWS = ('<svg width="0" height="0" style="position:absolute;width:0" aria-hidden="true"><defs><marker id="tip" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse"><path d="M0 0L10 5L0 10z"/></marker>'
           '<marker id="tipr" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="6" markerHeight="6" orient="auto"><path d="M0 0L10 5L0 10z" fill="#c23b33"/></marker>'
           '<marker id="tipg" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="5" markerHeight="5" orient="auto"><path d="M0 0L10 5L0 10z" fill="#c98a12"/></marker></defs>'
           '</svg>')


def tall():
    """The hero again as a list, for a phone."""
    rows = []
    for a, b, name, what in PHASES:
        score = sum(1 for t in NOW["lead_at"] if t <= b)
        k = [t for t in range(int(MOON_FIRST), int(b) + 1, int(MOON_EVERY)) if a <= t < b]
        rows.append(f'<li><b class="when">{clock(a)}</b><div><h3>{name}</h3><p>{what}</p>'
                    f'<p class="soft">Leader has {min(score, 8)} by {clock(b)}' + (f' · Moon Cheese at {", ".join(clock(t) for t in k)}' if k else "") + '</p></div></li>')
    return f'<ol class="tall">{"".join(rows)}</ol>'


def loop():
    """Find, dig, haul, bank, spend, build: the lap every rat runs, and where the enemy cuts in."""
    cx, cy, r = 220, 182, 116
    names = [("Find", "gold blocks"), ("Dig", f"{n(3)} hits"), ("Haul", f"{CARRY[1]:.0%} speed"), ("Bank", "+1 at home"), ("Spend", "scrap at home"), ("Build", "belts, springs")]
    pos = [(cx + r * 1.36 * math.sin(math.tau * i / 6), cy - r * math.cos(math.tau * i / 6)) for i in range(6)]
    out = ['<svg viewBox="0 0 440 372" role="img" aria-label="The lap every rat runs">']
    for i in range(6):
        (ax, ay), (bx, by) = pos[i], pos[(i + 1) % 6]
        dx, dy = bx - ax, by - ay
        d = math.hypot(dx, dy)
        k = 56 if abs(dx) > 20 else 31
        out.append(f'<path d="M{ax + dx / d * k:.1f} {ay + dy / d * k:.1f}L{bx - dx / d * k:.1f} {by - dy / d * k:.1f}" class="arrow"/>')
    # the short cut: what you build carries cheese for you
    (ax, ay), (bx, by) = pos[5], pos[3]
    out.append(f'<path d="M{ax + 40:.1f} {ay + 22:.1f}Q{cx + 6} {cy + 6} {bx + 4:.1f} {by - 30:.1f}" class="arrow gold"/>')
    out.append(text(cx + 34, cy - 22, "Cheese Express:", "tag"))
    out.append(text(cx + 34, cy - 5, "gizmos haul it for you", "tag"))
    for (px, py), (a, b) in zip(pos, names):
        out.append(f'<rect x="{px - 48:.1f}" y="{py - 25:.1f}" width="96" height="50" rx="9" class="node"/>')
        out.append(text(px, py - 3, a, "nodet"))
        out.append(text(px, py + 14, b, "small"))
    for px, py, s, tx, ty in [(pos[2][0], pos[2][1], ["Bonk, trap:", "drop 1"], pos[2][0] + 10, pos[2][1] + 62), (pos[1][0], pos[1][1], ["Cheese Decoy"], pos[1][0] + 4, pos[1][1] - 50), (pos[3][0], pos[3][1], ["Raid: 3 s steals one back"], pos[3][0], pos[3][1] + 60)]:
        up = -1 if ty < py else 1
        out.append(f'<path d="M{tx:.1f} {ty - 14 * up:.1f}L{px + (tx - px) * .3:.1f} {py + 28 * up:.1f}" class="arrow red"/>')
        for k, line in enumerate(s):
            out.append(text(tx, ty + (0 if up < 0 else 4) + 15 * k, line, "tag redt"))
    out.append("</svg>")
    return "".join(out)


def field():
    """The map from above, to scale: two bases, three drop spots, how long the walk is."""
    s = 300 / 128.0
    b = BASE_MID * s
    m = MID * s
    e = (128 - BASE_MID) * s
    out = ['<svg viewBox="-4 -4 460 312" role="img" aria-label="The map from above">',
           '<rect x="0" y="0" width="300" height="300" rx="8" class="ground"/>']
    out.append(f'<path d="M{b:.1f} {b:.1f}L{e:.1f} {e:.1f}" class="road"/>')
    out.append(f'<rect x="{b - 13:.1f}" y="{b - 13:.1f}" width="26" height="26" rx="4" class="blue"/><rect x="{e - 13:.1f}" y="{e - 13:.1f}" width="26" height="26" rx="4" class="redb"/>')
    out.append(f'<circle cx="{m:.1f}" cy="{m:.1f}" r="30" class="ring"/>')
    out.append(moon(m, m, 11))
    out.append(moon(m * .5, m * 1.3, 7))
    out.append(moon(300 - m * .5, 300 - m * 1.3, 7))
    out.append(text(b + 20, b + 5, "Your base", "tag", "start"))
    out.append(text(e - 20, e + 5, "Their base", "tag", "end"))
    out.append(text(m + 38, m + 5, "Middle: 2 points", "tag", "start"))
    notes = [("To the middle", f"{TO_MIDDLE:.0f} blocks", f"{TO_MIDDLE / SPEED:.0f} s empty"), ("Home with 1 cheese", "", f"{TO_MIDDLE / SPEED / CARRY[1]:.0f} s"), ("Home with 2", "", f"{TO_MIDDLE / SPEED / CARRY[2]:.0f} s"), ("Base to base", f"{TO_ENEMY:.0f} blocks", f"{TO_ENEMY / SPEED:.0f} s empty")]
    for i, (a, c, d) in enumerate(notes):
        yy = 26 + i * 72
        out.append(text(318, yy, a, "tag soft", "start"))
        out.append(text(318, yy + 24, d, "big", "start"))
        if c:
            out.append(text(318, yy + 42, c, "small", "start"))
    out.append("</svg>")
    return "".join(out)


def ways():
    head = ["Way to score", "Worth", "Takes", "Digger", "Scout", "Builder", "Saboteur", "Stopped by"]
    rows = "".join("<tr>" + "".join(
        f'<{"th" if i == 0 else "td"} data-l="{head[i]}" class="{"none" if not c else ("stop" if i == 7 else "")}">{esc(c)}</{"th" if i == 0 else "td"}>' for i, c in enumerate(r)) + "</tr>" for r in WAYS)
    return f'<table class="ways"><colgroup>{"".join(f"<col style=width:{k}%>" for k in (13, 10, 13, 12, 13, 14, 12, 13))}</colgroup><thead><tr>{"".join(f"<th>{h}</th>" for h in head)}</tr></thead><tbody>{rows}</tbody></table>'


def told():
    word = {2: "clear", 1: "unclear", 0: "missing"}
    rows = "".join(f'<tr><th>{esc(what)}</th>' + "".join(f'<td><i class="s{v}" title="{word[v]}" aria-label="{word[v]}"></i></td>' for v in marks) + f'<td class="why">{esc(why)}</td></tr>' for what, marks, why in MOMENTS)
    return (f'<table class="told"><thead><tr><th>When</th><th>Ear</th><th>Score</th><th>Words</th><th></th></tr></thead><tbody>{rows}</tbody></table>'
            '<p class="key"><i class="s2"></i> clear <i class="s1"></i> there, but unclear <i class="s0"></i> missing</p>')


def targets():
    two = NOW is not WAS
    rows = ""
    for what, aim, show, good in TARGETS:
        rows += f'<tr><th>{what}</th><td class="aimt">{aim}</td>' + (f'<td class="soft">{show(WAS)}</td>' if two else "") + f'<td class="{"yes" if good(NOW) else "no"}">{show(NOW)}</td></tr>'
    return f'<table class="goals"><thead><tr><th>Pace</th><th>Aim</th>{"<th>Was</th>" if two else ""}<th>Now</th></tr></thead><tbody>{rows}</tbody></table>'


CSS = """
@font-face{font-family:Fredoka;src:url(data:font/woff2;base64,%FREDOKA%) format("woff2");font-weight:300 700}
@font-face{font-family:Nunito;src:url(data:font/woff2;base64,%NUNITO%) format("woff2");font-weight:200 1000}
:root{color-scheme:light;--paper:#fffdf6;--desk:#2a7e78;--ink:#241c15;--soft:#6b5d50;--line:#d9ccb4;--band:#f6eeda;--blue:#2c6da3;--red:#c23b33;--gold:#f0b429;--aim:#7a3fb0}
*{box-sizing:border-box;min-width:0}
body{margin:0;background:var(--desk);color:var(--ink);font:15px/1.4 Nunito,system-ui,sans-serif}
.sheet{max-width:1830px;margin:24px auto;background:var(--paper);padding:26px 34px 22px;border-radius:6px}
h1,h2,h3{font-family:Fredoka,system-ui,sans-serif;font-weight:600;line-height:1.1;margin:0}
h1{font-size:38px}h2{font-size:20px;margin-bottom:8px}h3{font-size:18px}p{margin:0}
header{display:flex;gap:28px;align-items:end;justify-content:space-between;margin-bottom:8px}
header p{color:var(--soft);font-size:16px;margin-top:4px}
.stamp{border:2px solid var(--ink);border-radius:6px;padding:6px 12px;font-size:13px;line-height:1.35;flex:none;text-align:right}
.stamp b{font-family:Fredoka;font-size:16px}
.row{display:grid;gap:36px;margin-top:14px}
.r2{grid-template-columns:minmax(0,370fr) minmax(0,930fr) minmax(0,400fr)}
.r3{grid-template-columns:minmax(0,700fr) minmax(0,410fr) minmax(0,590fr)}
svg{display:block;width:100%;height:auto;font-family:Nunito,system-ui,sans-serif}
svg text{fill:var(--ink);font-size:14px}
.phase{font-family:Fredoka;font-weight:600;font-size:21px}.say{font-size:15px;fill:var(--soft)}
.num{font-size:14px;fill:var(--soft)}.tag{font-weight:700;font-size:14px}svg .soft{fill:var(--soft)}svg .small{font-size:12.5px;fill:var(--soft)}
.big{font-family:Fredoka;font-weight:600;font-size:22px}
.nodet{font-family:Fredoka;font-weight:600;font-size:18px}
.band0{fill:var(--band)}.band1{fill:#fbf6e8}
.goal{stroke:var(--gold);stroke-width:4;fill:none}.lead{stroke:var(--ink);stroke-width:4;fill:none;stroke-linejoin:round}
.trail{stroke:#a4968a;stroke-width:3;fill:none;stroke-linejoin:round}.win{fill:var(--gold);stroke:var(--ink);stroke-width:2.5}
.axis{stroke:var(--ink);stroke-width:1.6;fill:none}.moon{fill:var(--gold);stroke:var(--ink);stroke-width:1.6}.hole{fill:#c98a12}
.bar{stroke-width:11;stroke-linecap:round;fill:none}.now{stroke:var(--ink)}.aim{stroke:var(--aim);stroke-dasharray:1 16}
svg .aimt,.aimt{fill:var(--aim);color:var(--aim);font-weight:700}
.arrow{stroke:var(--ink);stroke-width:2.6;fill:none;marker-end:url(#tip)}
.arrow.gold{stroke:#c98a12;stroke-width:4;marker-end:url(#tipg)}.arrow.red{stroke:var(--red);marker-end:url(#tipr)}svg .redt{fill:var(--red)}
.node{fill:#fff;stroke:var(--ink);stroke-width:2}
.ground{fill:var(--band);stroke:var(--line);stroke-width:2}.road{stroke:var(--soft);stroke-width:2;stroke-dasharray:5 6}
.ring{fill:none;stroke:var(--red);stroke-width:2.5}.blue{fill:var(--blue)}.redb{fill:var(--red)}
table{border-collapse:collapse;width:100%}th,td{text-align:left;vertical-align:top;padding:7px 10px 7px 0;border-top:1.5px solid var(--line);font-size:14.5px}
thead th{border:0;color:var(--soft);font-weight:700;font-size:13.5px;padding-top:0}tbody th{font-weight:800}
.ways td,.ways th{padding:9px 14px 9px 0}.ways{table-layout:fixed}.ways th:first-child{font-family:Fredoka;font-weight:600;font-size:16.5px}
.ways thead th:first-child{font:700 13.5px Nunito}
.ways td.none{background:repeating-linear-gradient(135deg,transparent 0 7px,#efe5cf 7px 8.5px)}.stop{color:var(--red);font-weight:700}
.told td{text-align:center;padding-right:6px}.told td,.told th{padding-top:5px;padding-bottom:5px}.told .why{text-align:left;color:var(--soft);font-size:13.5px}
.told i,.key i{display:inline-block;width:15px;height:15px;border-radius:50%;border:2.5px solid var(--ink);vertical-align:-2px}
i.s2{background:var(--ink)}i.s1{background:linear-gradient(90deg,var(--ink) 50%,transparent 50%)}i.s0{border-color:var(--aim)!important;border-style:dashed!important}
.key{font-size:13px;color:var(--soft);margin-top:8px}.key i{margin-left:8px}.key i:first-child{margin-left:0}
.stamp .no{color:var(--red)}
.goals td{white-space:nowrap}.goals .soft{color:var(--soft)}.yes,.no{font-weight:800}.no{color:var(--red)}
.notes{border:2px dashed var(--line);border-radius:8px;padding:12px 14px;display:flex;flex-direction:column}
.notes ol{margin:6px 0 0;padding-left:20px;font-size:14.5px}.notes li{margin-bottom:34px}
footer{display:flex;justify-content:space-between;gap:24px;color:var(--soft);font-size:13px;margin-top:14px;border-top:1.5px solid var(--line);padding-top:8px}
.tall{display:none}
@media screen and (max-width:1100px){.r2,.r3{grid-template-columns:minmax(0,1fr)}.sheet{margin:0;border-radius:0;padding:20px 18px}header,footer{flex-direction:column;align-items:start}.stamp{text-align:left}.loopbox,.fieldbox{max-width:520px}.notes li{margin-bottom:8px}}
@media screen and (max-width:760px){h1{font-size:31px}.wide{display:none}.tall{display:block;list-style:none;margin:0;padding:0}.tall li{display:grid;grid-template-columns:58px 1fr;padding:12px 0;border-top:1.5px solid var(--line)}
.when{font:600 20px Fredoka}.tall .soft{color:var(--soft);font-size:14px;margin-top:2px}
.ways,.ways tbody{display:block}.ways thead,.ways colgroup{display:none}.ways tr{display:block;border-top:1.5px solid var(--line);padding:10px 0}.ways th:first-child,.ways td{display:block;border:0;padding:2px 0;width:auto}.ways td{padding-left:92px}.ways td::before{content:attr(data-l);float:left;margin-left:-92px;color:var(--soft)}.ways td.none{display:none}
.told .why{display:none}.goals td{white-space:normal}}
@page{size:17in 11in;margin:.35in}
@media print{body{background:#fff!important;-webkit-print-color-adjust:exact;print-color-adjust:exact}.sheet{max-width:none;width:1950px;zoom:.8;margin:0;padding:0;border-radius:0;background:#fff;break-inside:avoid}}
"""


def page():
    fonts = {k: base64.b64encode((ROOT / f"tools/one_page/{k}.woff2").read_bytes()).decode() for k in ("fredoka", "nunito")}
    css = CSS.replace("%FREDOKA%", fonts["fredoka"]).replace("%NUNITO%", fonts["nunito"]).strip()
    return f"""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>BurrowWars on one page</title>
<meta name="claude:search" content="One-page design sheet for BurrowWars, a voxel digging game where two rat teams race for cheese. Shows one match minute by minute, the core loop, five ways to score by class, what the player is told, pace targets and the map. Prints on one 11 x 17 sheet.">
<style>
{css}
</style></head><body>{ARROWS}<main class="sheet">
<header><div><h1>How a Cheese Race is won</h1><p>BurrowWars, one match: first to {WAS["goal"]} cheese, 2 against 2, 6 minutes</p></div>
<div class="stamp"><b>{VERSION} · {DATE}</b><br>Branch design-fixes · for Beani and coding agents<br><span class="aimt">Purple = the aim.</span> <span class="no">Red = not there yet</span></div></header>
<section><div class="wide">{hero()}</div>{tall()}</section>
<div class="row r2"><section class="loopbox"><h2>The lap you run</h2>{loop()}</section>
<section><h2>Five ways to score, and what each class brings</h2>{ways()}<p class="key">Striped = this class brings nothing special</p></section>
<section><h2>Is the pace right?</h2>{targets()}</section></div>
<div class="row r3"><section><h2>Can you tell what just happened?</h2>{told()}</section>
<section class="fieldbox"><h2>The walk</h2>{field()}</section>
<section class="notes"><h2>Notes and open questions</h2><ol>{"".join(f"<li>{q}</li>" for q in QUESTIONS)}</ol></section></div>
<footer><span>{VERSION}: {CHANGE}</span><span>Lines and pace: {NOW["matches"]} matches of Normal bots, middle values. Every other number is read from the code: tools/one_page.py</span></footer>
</main></body></html>
"""


def main():
    html = page()
    if "--check" in sys.argv:
        if not OUT.exists() or OUT.read_text() != html:
            raise SystemExit("docs/ONE_PAGE.html is out of date: run python3 tools/one_page.py")
        print("one page: up to date")
        return
    OUT.write_text(html)
    print(f"wrote {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
