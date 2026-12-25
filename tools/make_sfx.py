#!/usr/bin/env python3
"""Placeholder sounds, synthesised so the effects have something to play:
splash (into or out of water), sizzle (lava), squeak (Squeaker Pad), pop
(Bubble Shoes bubbles), toot (a Cheese Decoy going off), alarm (a vault
raid: a soft two-tone chime), windup (a clockwork key being wound) and
teleport (a teleporter sending someone), impulse (an Impulse Grenade
going off), and for the Setup Phase: tick (the last ten seconds), buzzer
(the wall comes down) and scout_alarm (an enemy Scout crossed onto your side),
and win_fanfare / lose_tune (the end of a match, both modes), step_<surface>_1..3 (paw pats: dirt,
grass, stone, wood, metal, crystal, card and squish, three of each), ui_click (any button pressed) and the
Mechanical Menagerie's own sounds (mm_*: nightfall, sunrise, spawns, thefts,
the Pump Gun, sentries, wrecks, knockouts, decoys...), all in assets/sfx/.
Drop your own recordings over them (mono or stereo WAV, any rate) any time.

    python3 tools/make_sfx.py                 # all of them
    python3 tools/make_sfx.py tick buzzer     # only these (leaves the rest alone)
"""
import math
import os
import random
import wave

import numpy as np

RATE = 22050
ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
OUT = os.path.join(ROOT, "assets", "sfx")


def lowpass(x: np.ndarray, cutoff: float) -> np.ndarray:
    a = math.exp(-2.0 * math.pi * cutoff / RATE)
    y = np.zeros_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc = (1 - a) * v + a * acc
        y[i] = acc
    return y


def highpass(x: np.ndarray, cutoff: float) -> np.ndarray:
    return x - lowpass(x, cutoff)


def chirp(t: np.ndarray, f0: float, f1: float, length: float) -> np.ndarray:
    """A sine sliding from f0 to f1 over `length` seconds, then fading out."""
    f = f0 + (f1 - f0) * np.clip(t / length, 0, 1)
    phase = 2 * math.pi * np.cumsum(f) / RATE
    env = np.clip(1 - t / length, 0, 1) ** 2
    return np.sin(phase) * env


def place(buf: np.ndarray, snd: np.ndarray, at: float, gain: float) -> None:
    i = int(at * RATE)
    n = min(len(snd), len(buf) - i)
    if n > 0:
        buf[i:i + n] += snd[:n] * gain


def splash(rng: random.Random) -> np.ndarray:
    n = int(0.55 * RATE)
    t = np.arange(n) / RATE
    noise = np.array([rng.uniform(-1, 1) for _ in range(n)])
    body = lowpass(noise, 1800) * np.exp(-t / 0.09) * np.clip(t / 0.004, 0, 1)
    hiss = highpass(noise, 3000) * np.exp(-t / 0.05) * 0.35
    out = body * 1.6 + hiss
    tt = np.arange(int(0.12 * RATE)) / RATE
    place(out, chirp(tt, 260, 520, 0.12), 0.0, 0.55)          # the plunk: a bubble's rising note
    for _ in range(7):                                         # droplets landing after
        tt = np.arange(int(0.04 * RATE)) / RATE
        f0 = rng.uniform(700, 1300)
        place(out, chirp(tt, f0, f0 * 1.9, 0.04), rng.uniform(0.08, 0.42), rng.uniform(0.08, 0.2))
    return out


def sizzle(rng: random.Random) -> np.ndarray:
    n = int(0.7 * RATE)
    t = np.arange(n) / RATE
    noise = np.array([rng.uniform(-1, 1) for _ in range(n)])
    hiss = highpass(noise, 2500) * np.exp(-t / 0.22) * np.clip(t / 0.01, 0, 1)
    crackle = np.zeros(n)
    for _ in range(60):                                        # pops of bursting bubbles
        i = int(rng.uniform(0, 0.6) * RATE)
        crackle[i] += rng.uniform(-1, 1) * math.exp(-i / RATE / 0.3)
    crackle = highpass(lowpass(crackle, 5000), 800) * 3.0
    tt = np.arange(int(0.18 * RATE)) / RATE
    out = hiss * 0.7 + crackle
    place(out, chirp(tt, 140, 70, 0.18), 0.0, 0.7)             # the thick glorp of going in
    return out


def squeak(rng: random.Random) -> np.ndarray:
    """A rubber toy squeezed: a nasal note that bends up, then sags."""
    n = int(0.36 * RATE)
    t = np.arange(n) / RATE
    f = np.interp(t, [0.0, 0.06, 0.2, 0.36], [720.0, 1380.0, 1240.0, 980.0])
    f = f * (1.0 + 0.015 * np.sin(2 * math.pi * 31 * t))
    phase = 2 * math.pi * np.cumsum(f) / RATE
    tone = np.sin(phase) + 0.45 * np.sin(2 * phase) + 0.3 * np.sin(3 * phase) + 0.15 * np.sin(5 * phase)
    env = np.clip(t / 0.02, 0, 1) * np.clip((0.36 - t) / 0.08, 0, 1)
    air = lowpass(np.array([rng.uniform(-1, 1) for _ in range(n)]), 3000) * 0.15
    return (tone + air) * env


def pop(rng: random.Random) -> np.ndarray:
    """A bubble popping: a tiny click and a quick rising plink."""
    n = int(0.12 * RATE)
    t = np.arange(n) / RATE
    click = np.array([rng.uniform(-1, 1) for _ in range(n)]) * np.exp(-t / 0.004)
    out = highpass(click, 1500) * 0.8
    tt = np.arange(int(0.06 * RATE)) / RATE
    place(out, chirp(tt, 900, 2200, 0.06), 0.004, 0.9)
    return out


def toot(rng: random.Random) -> np.ndarray:
    """A Cheese Decoy going off: a sagging, fluttering raspberry."""
    n = int(0.75 * RATE)
    t = np.arange(n) / RATE
    f = np.interp(t, [0.0, 0.1, 0.75], [150.0, 128.0, 70.0])
    phase = np.cumsum(f) / RATE
    saw = 2.0 * (phase % 1.0) - 1.0
    flutter = 0.6 + 0.4 * np.sign(np.sin(2 * math.pi * np.cumsum(28.0 + 9.0 * np.sin(2 * math.pi * 3.0 * t)) / RATE))
    breath = lowpass(np.array([rng.uniform(-1, 1) for _ in range(n)]), 900) * 0.6
    body = lowpass(saw * flutter, 1400) + breath
    env = np.clip(t / 0.03, 0, 1) * np.clip((0.75 - t) / 0.25, 0, 1)
    return body * env


def bell(f: float, length: float) -> np.ndarray:
    """A small bell: a few inharmonic partials, each fading at its own pace."""
    t = np.arange(int(length * RATE)) / RATE
    out = np.zeros_like(t)
    for ratio, amp, decay in ((1.0, 1.0, 0.55), (2.0, 0.45, 0.3), (2.76, 0.25, 0.2), (5.4, 0.1, 0.08)):
        out += amp * np.sin(2 * math.pi * f * ratio * t) * np.exp(-t / decay)
    return out * np.clip(t / 0.004, 0, 1)


def alarm(_rng: random.Random) -> np.ndarray:
    """A vault raid: ding-dong, ding-dong - noticeable, not a klaxon."""
    out = np.zeros(int(1.6 * RATE))
    for k, (f, at) in enumerate(((784.0, 0.0), (622.0, 0.32), (784.0, 0.74), (622.0, 1.06))):
        place(out, bell(f, 0.5), at, 1.0 if k % 2 == 0 else 0.85)
    return out


def windup(rng: random.Random) -> np.ndarray:
    """A Wind-up Decoy being wound: a ratchet's clicks, quickening."""
    out = np.zeros(int(0.62 * RATE))
    at = 0.0
    for k in range(9):
        n = int(0.03 * RATE)
        t = np.arange(n) / RATE
        tick = highpass(np.array([rng.uniform(-1, 1) for _ in range(n)]), 2500) * np.exp(-t / 0.003)
        ping = np.sin(2 * math.pi * (3100.0 if k % 2 == 0 else 2700.0) * t) * np.exp(-t / 0.009) * 0.6
        place(out, tick + ping, at, 1.0 if k % 3 == 2 else 0.75)
        at += 0.085 - 0.004 * k
    return out


def teleport(rng: random.Random) -> np.ndarray:
    """A teleporter sending someone: a rising shimmer that pops shut."""
    n = int(0.7 * RATE)
    t = np.arange(n) / RATE
    out = np.zeros(n)
    for k, ratio in enumerate((1.0, 1.5, 2.01, 3.02)):
        f = (320.0 + 1500.0 * (t / 0.7) ** 1.6) * ratio
        phase = 2 * math.pi * np.cumsum(f) / RATE
        out += np.sin(phase) * (0.9 / (k + 1)) * (0.6 + 0.4 * np.sin(2 * math.pi * 23 * t + k))
    env = np.clip(t / 0.05, 0, 1) * np.clip((0.7 - t) / 0.08, 0, 1)
    air = highpass(np.array([rng.uniform(-1, 1) for _ in range(n)]), 4000) * 0.25 * env
    out = out * env + air
    tt = np.arange(int(0.08 * RATE)) / RATE
    place(out, chirp(tt, 2400, 900, 0.08), 0.62, 0.8)
    return out


def impulse(rng: random.Random) -> np.ndarray:
    """An Impulse Grenade: a deep electric whump and a rushing push of air."""
    n = int(0.75 * RATE)
    t = np.arange(n) / RATE
    f = 110.0 * np.exp(-t / 0.12) + 38.0
    thump = np.sin(2 * math.pi * np.cumsum(f) / RATE) * np.exp(-t / 0.18)
    noise = np.array([rng.uniform(-1, 1) for _ in range(n)])
    rush = lowpass(noise, 1400) * np.exp(-t / 0.22) * np.clip(t / 0.01, 0, 1) * 1.2
    zap = np.sin(2 * math.pi * np.cumsum(900.0 + 2600.0 * np.exp(-t / 0.05)) / RATE) * np.exp(-t / 0.06) * 0.35
    return thump * 1.4 + rush + zap


def tick(_rng: random.Random) -> np.ndarray:
    """A countdown tick: a short, dry wooden click with a little pitch."""
    n = int(0.09 * RATE)
    t = np.arange(n) / RATE
    click = np.sin(2 * math.pi * 1900.0 * t) * np.exp(-t / 0.012)
    body = np.sin(2 * math.pi * 820.0 * t) * np.exp(-t / 0.03) * 0.6
    return click + body


def buzzer(_rng: random.Random) -> np.ndarray:
    """The end of the setup phase: a big, buzzy game-show horn."""
    n = int(1.1 * RATE)
    t = np.arange(n) / RATE
    env = np.clip(t / 0.02, 0, 1) * np.clip((1.1 - t) / 0.15, 0, 1)
    tone = np.zeros(n)
    for f in (146.8, 220.0, 293.7):           # a fat chord, square-ish
        ph = 2 * math.pi * f * t
        tone += np.sign(np.sin(ph)) * 0.35 + np.sin(ph) * 0.4
    return lowpass(tone, 2600) * env


def scout_alarm(_rng: random.Random) -> np.ndarray:
    """An enemy Scout crossed onto our side: three quick, rising beeps."""
    out = np.zeros(int(0.75 * RATE))
    for k, f in enumerate((880.0, 1046.5, 1318.5)):
        n = int(0.16 * RATE)
        t = np.arange(n) / RATE
        beep = np.sign(np.sin(2 * math.pi * f * t)) * 0.4 * np.clip(t / 0.005, 0, 1) * np.clip((0.16 - t) / 0.03, 0, 1)
        place(out, lowpass(beep, 4000), k * 0.22, 1.0)
    return out


# ---------------------------------------------------------------- Mechanical Menagerie, and the end of a match

def noise(rng: random.Random, n: int) -> np.ndarray:
    return np.array([rng.uniform(-1, 1) for _ in range(n)])


def tone(f, length: float, wave_kind: str = "sine") -> np.ndarray:
    """A plain note (f may be an array: a slide)."""
    t = np.arange(int(length * RATE)) / RATE
    ff = f if isinstance(f, np.ndarray) else np.full_like(t, f)
    ph = 2 * math.pi * np.cumsum(ff[:len(t)]) / RATE
    if wave_kind == "saw":
        return 2.0 * ((ph / (2 * math.pi)) % 1.0) - 1.0
    if wave_kind == "square":
        return np.sign(np.sin(ph))
    return np.sin(ph)


def env_ad(length: float, attack: float, release: float) -> np.ndarray:
    t = np.arange(int(length * RATE)) / RATE
    return np.clip(t / max(attack, 1e-4), 0, 1) * np.clip((length - t) / max(release, 1e-4), 0, 1)


def pencil_tick(rng: random.Random) -> np.ndarray:
    """One pencil stroke on card: a short dry scratch that lifts off."""
    n = int(0.13 * RATE)
    t = np.arange(n) / RATE
    grain = lowpass(highpass(noise(rng, n), 2200.0), 6500.0) * (0.75 + 0.25 * np.sin(2 * math.pi * 90.0 * t))
    return grain * np.clip(t / 0.012, 0, 1) * np.exp(-t / 0.045)


def metal(f: float, length: float, decay: float) -> np.ndarray:
    """A struck piece of tin: strongly inharmonic partials, quick to die."""
    t = np.arange(int(length * RATE)) / RATE
    out = np.zeros_like(t)
    for ratio, amp in ((1.0, 1.0), (1.47, 0.7), (2.09, 0.5), (2.56, 0.4), (3.98, 0.25)):
        out += amp * np.sin(2 * math.pi * f * ratio * t) * np.exp(-t / (decay / ratio ** 0.5))
    return out * np.clip(t / 0.002, 0, 1)


def brass(f: float, length: float, bright: float = 2400.0) -> np.ndarray:
    """A brassy note: a filtered saw with a quick swell."""
    x = tone(f * (1.0 + 0.004 * np.sin(2 * math.pi * 5.5 * np.arange(int(length * RATE)) / RATE)), length, "saw")
    x = x + 0.5 * tone(f * 2.0, length, "saw")
    return lowpass(x, bright) * env_ad(length, 0.03, min(0.2, length * 0.4))


def win_fanfare(rng: random.Random) -> np.ndarray:
    """Winning: a bright brass arpeggio up to a held major chord, with bells."""
    out = np.zeros(int(2.6 * RATE))
    for k, f in enumerate((523.3, 659.3, 784.0)):
        place(out, brass(f, 0.18), k * 0.14, 0.8)
    for f in (523.3, 659.3, 784.0, 1046.5):
        place(out, brass(f, 1.9, 3000.0), 0.45, 0.45)
    for k, f in enumerate((1568.0, 2093.0, 2637.0, 3136.0)):
        place(out, bell(f, 0.6), 0.5 + k * 0.09, 0.35)
    return out


def lose_tune(rng: random.Random) -> np.ndarray:
    """Losing: a sad trombone - three falling notes and a long wobbling sag."""
    out = np.zeros(int(2.8 * RATE))
    notes = ((233.1, 0.0, 0.36), (220.0, 0.42, 0.36), (207.7, 0.84, 0.36))
    for f, at, ln in notes:
        place(out, brass(f, ln, 1100.0), at, 0.9)
    t = np.arange(int(1.5 * RATE)) / RATE
    f = 196.0 * (1.0 - 0.06 * t) * (1.0 + 0.035 * np.sin(2 * math.pi * 6.0 * t))
    last = lowpass(tone(f, 1.5, "saw") + 0.5 * tone(f * 2.0, 1.5, "saw"), 1000.0) * env_ad(1.5, 0.04, 0.5)
    place(out, last, 1.28, 0.9)
    return out


def mm_dusk(rng: random.Random) -> np.ndarray:
    """Nightfall in the Menagerie: a deep clock bell tolls twice over grinding gears."""
    out = np.zeros(int(2.8 * RATE))
    for at in (0.0, 1.1):
        place(out, bell(110.0, 1.6), at, 1.0)
        place(out, bell(165.0, 1.2), at, 0.5)
    at = 0.2
    while at < 2.5:
        n = int(0.025 * RATE)
        tt = np.arange(n) / RATE
        place(out, highpass(noise(rng, n), 1800) * np.exp(-tt / 0.004), at, 0.25)
        at += 0.11
    return out


def mm_dawn(rng: random.Random) -> np.ndarray:
    """Sunrise: the machines wind down - soft rising bells and a long sigh of steam."""
    out = np.zeros(int(2.0 * RATE))
    for k, f in enumerate((587.3, 740.0, 880.0, 1174.7)):
        place(out, bell(f, 0.9), k * 0.16, 0.8)
    n = int(1.4 * RATE)
    tt = np.arange(n) / RATE
    place(out, highpass(noise(rng, n), 2500) * np.clip(tt / 0.2, 0, 1) * np.exp(-tt / 0.5) * 0.4, 0.3, 1.0)
    return out


def mm_spawn(rng: random.Random) -> np.ndarray:
    """A machine climbs out of its nest: a clank and a sproingy spring."""
    out = np.zeros(int(0.6 * RATE))
    place(out, metal(380.0, 0.3, 0.12), 0.0, 1.0)
    t = np.arange(int(0.45 * RATE)) / RATE
    f = 220.0 + 90.0 * np.sin(2 * math.pi * 14.0 * t) * np.exp(-t / 0.15)
    place(out, tone(f, 0.45) * np.exp(-t / 0.18) * 0.6, 0.05, 1.0)
    return out


def mm_steal(rng: random.Random) -> np.ndarray:
    """A machine snatches cheese: a sneaky 'nyoink' up a slide whistle."""
    t = np.arange(int(0.42 * RATE)) / RATE
    f = np.interp(t, [0, 0.08, 0.3, 0.42], [500.0, 520.0, 1500.0, 1600.0])
    whistle = tone(f, 0.42) + 0.2 * tone(f * 2.0, 0.42)
    air = lowpass(noise(rng, len(t)), 3000) * 0.12
    return (whistle + air) * env_ad(0.42, 0.02, 0.08)


def mm_stolen(rng: random.Random) -> np.ndarray:
    """Cheese gone for good into a nest: a falling minor horn, low and glum."""
    out = np.zeros(int(1.4 * RATE))
    for k, f in enumerate((392.0, 311.1, 261.6)):
        place(out, brass(f, 0.5 if k == 2 else 0.3, 1400.0), k * 0.3, 0.9)
    return out


def mm_pump(rng: random.Random) -> np.ndarray:
    """A pump of the Pump Gun: a breathy 'pfff' of air with a squeak of rubber."""
    n = int(0.26 * RATE)
    t = np.arange(n) / RATE
    puff = lowpass(highpass(noise(rng, n), 600), 3500) * np.clip(t / 0.02, 0, 1) * np.exp(-t / 0.08)
    sq = tone(np.interp(t, [0, 0.26], [700.0, 1000.0]), 0.26) * np.exp(-t / 0.05) * 0.3
    return puff + sq


def mm_pop(rng: random.Random) -> np.ndarray:
    """A machine pumped till it bursts: a sharp crack, a boom, and bits raining down."""
    out = np.zeros(int(1.1 * RATE))
    n = int(0.08 * RATE)
    tt = np.arange(n) / RATE
    place(out, noise(rng, n) * np.exp(-tt / 0.012), 0.0, 1.3)
    t = np.arange(int(0.6 * RATE)) / RATE
    boom = tone(70.0 * np.exp(-t / 0.2) + 35.0, 0.6) * np.exp(-t / 0.2)
    place(out, boom, 0.0, 1.4)
    for _ in range(10):
        place(out, metal(rng.uniform(900, 2200), 0.12, 0.04), rng.uniform(0.15, 0.85), rng.uniform(0.1, 0.25))
    return out


def mm_scrapped(rng: random.Random) -> np.ndarray:
    """A machine wrecked: it falls apart in a clatter of bolts and springs."""
    out = np.zeros(int(0.9 * RATE))
    place(out, metal(260.0, 0.4, 0.15), 0.0, 0.9)
    for _ in range(16):
        place(out, metal(rng.uniform(1200, 3400), 0.08, 0.025), rng.uniform(0.04, 0.75), rng.uniform(0.15, 0.4))
    return out


def mm_hurt(rng: random.Random) -> np.ndarray:
    """A machine's blow lands on a rat: a tinny thwack."""
    n = int(0.3 * RATE)
    t = np.arange(n) / RATE
    thump = tone(160.0 * np.exp(-t / 0.05) + 90.0, 0.3) * np.exp(-t / 0.07)
    return thump * 1.2 + metal(620.0, 0.3, 0.06) * 0.5 + lowpass(noise(rng, n), 2000) * np.exp(-t / 0.02) * 0.6


def mm_down(rng: random.Random) -> np.ndarray:
    """A rat knocked out: a falling slide whistle and a 'bwong'."""
    out = np.zeros(int(1.1 * RATE))
    t = np.arange(int(0.6 * RATE)) / RATE
    place(out, tone(np.interp(t, [0, 0.6], [1400.0, 300.0]), 0.6) * env_ad(0.6, 0.02, 0.05) * 0.7, 0.0, 1.0)
    t2 = np.arange(int(0.45 * RATE)) / RATE
    place(out, tone(150.0 * (1 + 0.3 * np.exp(-t2 / 0.05)), 0.45) * np.exp(-t2 / 0.16), 0.6, 1.0)
    return out


def mm_shot(rng: random.Random) -> np.ndarray:
    """A sentry fires: a clockwork 'chk' and a springy 'pew'."""
    out = np.zeros(int(0.3 * RATE))
    n = int(0.03 * RATE)
    tt = np.arange(n) / RATE
    place(out, highpass(noise(rng, n), 2000) * np.exp(-tt / 0.005), 0.0, 0.8)
    t = np.arange(int(0.2 * RATE)) / RATE
    place(out, tone(np.interp(t, [0, 0.2], [1800.0, 500.0]), 0.2, "square") * np.exp(-t / 0.06) * 0.35, 0.02, 1.0)
    return out


def mm_nest_down(rng: random.Random) -> np.ndarray:
    """A nest wrecked: a crunch of tin and a long, falling rumble."""
    out = np.zeros(int(1.4 * RATE))
    n = int(1.2 * RATE)
    t = np.arange(n) / RATE
    place(out, lowpass(noise(rng, n), 400) * np.exp(-t / 0.4) * 2.0, 0.0, 1.0)
    for _ in range(8):
        place(out, metal(rng.uniform(200, 700), 0.3, 0.1), rng.uniform(0.0, 0.5), rng.uniform(0.3, 0.6))
    return out


def mm_upgrade(rng: random.Random) -> np.ndarray:
    """A sentry upgraded: a ratchet tightening, then a bright ding."""
    out = np.zeros(int(1.0 * RATE))
    for k in range(5):
        n = int(0.03 * RATE)
        tt = np.arange(n) / RATE
        place(out, highpass(noise(rng, n), 2500) * np.exp(-tt / 0.004) + tone(2600.0, 0.03) * np.exp(-tt / 0.008) * 0.5, k * 0.07, 0.8)
    place(out, bell(1318.5, 0.7), 0.38, 1.0)
    place(out, bell(1975.5, 0.6), 0.44, 0.6)
    return out


def mm_repair(rng: random.Random) -> np.ndarray:
    """A sentry mended: two quick wrench clinks."""
    out = np.zeros(int(0.4 * RATE))
    place(out, metal(1500.0, 0.15, 0.05), 0.0, 1.0)
    place(out, metal(1700.0, 0.15, 0.05), 0.12, 0.8)
    return out


def mm_decoyed(rng: random.Random) -> np.ndarray:
    """A machine fooled by a decoy: a dizzy 'boi-oi-oing'."""
    t = np.arange(int(0.8 * RATE)) / RATE
    f = 330.0 + 160.0 * np.sin(2 * math.pi * 9.0 * t) * np.exp(-t / 0.35) - 80.0 * t
    return (tone(f, 0.8) + 0.3 * tone(f * 2.0, 0.8)) * env_ad(0.8, 0.01, 0.3)


def mm_bonked(rng: random.Random) -> np.ndarray:
    """A rat bonks a machine: a hollow tin 'clonk'."""
    n = int(0.35 * RATE)
    t = np.arange(n) / RATE
    return metal(240.0, 0.35, 0.12) + tone(120.0, 0.35) * np.exp(-t / 0.05) * 0.8 + lowpass(noise(rng, n), 1500) * np.exp(-t / 0.01) * 0.4


def mm_wave(rng: random.Random) -> np.ndarray:
    """A raid's next phase: three war-drum beats."""
    out = np.zeros(int(1.1 * RATE))
    for k, at in enumerate((0.0, 0.28, 0.56)):
        n = int(0.4 * RATE)
        t = np.arange(n) / RATE
        drum = tone(90.0 * (1 + 0.8 * np.exp(-t / 0.02)), 0.4) * np.exp(-t / 0.14)
        drum += lowpass(noise(rng, n), 800) * np.exp(-t / 0.03) * 0.5
        place(out, drum, at, 1.0 if k == 2 else 0.8)
    return out


def mm_slam(rng: random.Random) -> np.ndarray:
    """Iron Tom's slam: a deep thud that shakes the ground."""
    n = int(0.9 * RATE)
    t = np.arange(n) / RATE
    thud = tone(55.0 * (1 + 1.2 * np.exp(-t / 0.03)), 0.9) * np.exp(-t / 0.3)
    return thud * 1.5 + lowpass(noise(rng, n), 300) * np.exp(-t / 0.35) * 1.2 + metal(300.0, 0.9, 0.1) * 0.4


# ---------------------------------------------------------------- the office-printer teleporter

def _crease(rng: random.Random, dur: float = 0.06) -> np.ndarray:
    """One crisp paper fold: a short bright crinkle with a soft thump."""
    m = int(dur * RATE)
    tt = np.arange(m) / RATE
    crinkle = highpass(noise(rng, m), 3000) * np.exp(-tt / 0.012) * 0.7
    thump = lowpass(noise(rng, m), 400) * np.exp(-tt / 0.02) * 0.5
    return crinkle + thump


def printer_scan(rng: random.Random) -> np.ndarray:
    """The entrance printer takes the rat: three crisp paper folds, two fax
    beeps, then the paper-feed whir as the envelope slips into the slot."""
    n = int(0.85 * RATE)
    t = np.arange(n) / RATE
    out = np.zeros(n)
    for at in (0.11, 0.26, 0.39):
        place(out, _crease(rng), at, 1.0)
    for at, f in ((0.3, 1400.0), (0.39, 2100.0)):
        b = tone(f, 0.07, "square") * env_ad(0.07, 0.004, 0.02) * 0.3
        place(out, lowpass(b, 5000), at, 1.0)
    whir = lowpass(noise(rng, n), 900) * (0.6 + 0.4 * np.sin(2 * math.pi * 38 * t)) * 0.9
    motor = tone(140.0 + 60.0 * np.clip((t - 0.5) / 0.2, 0, 1), 0.85, "saw") * 0.18
    env = np.clip((t - 0.48) / 0.05, 0, 1) * np.clip((0.85 - t) / 0.1, 0, 1)
    return out + (lowpass(motor, 1200) + whir) * env


def printer_out(rng: random.Random) -> np.ndarray:
    """The exit printer hands the rat out: a motor chug, a zip of paper and a
    tray clack, then the envelope unfolds (two creases) with a springy pop."""
    n = int(0.75 * RATE)
    t = np.arange(n) / RATE
    out = np.zeros(n)
    chug = lowpass(noise(rng, n), 700) * (0.5 + 0.5 * np.sign(np.sin(2 * math.pi * 14 * t))) * 0.5
    out += chug * np.clip(t / 0.02, 0, 1) * np.clip((0.22 - t) / 0.04, 0, 1)
    zip_env = np.clip((t - 0.1) / 0.01, 0, 1) * np.clip((0.24 - t) / 0.04, 0, 1)
    out += highpass(noise(rng, n), 2500) * (0.5 + 0.5 * np.sin(2 * math.pi * (60 + 240 * t) * t)) * zip_env * 0.8
    clack = metal(900.0, 0.12, 0.03) * 0.5 + lowpass(noise(rng, int(0.12 * RATE)), 2000) * np.exp(-np.arange(int(0.12 * RATE)) / RATE / 0.012)
    place(out, clack, 0.22, 1.0)
    for at in (0.27, 0.37):
        place(out, _crease(rng) * 0.8, at, 1.0)
    tt = np.arange(int(0.2 * RATE)) / RATE
    pop = tone(330.0 + 260.0 * np.exp(-tt / 0.03), 0.2) * np.exp(-tt / 0.06) * 0.5
    place(out, pop, 0.46, 1.0)
    return out


def printer_jam(rng: random.Random) -> np.ndarray:
    """PAPER JAM: a cross little buzzer and a rubbery boing."""
    n = int(0.6 * RATE)
    out = np.zeros(n)
    for at in (0.0, 0.16):
        b = tone(180.0, 0.12, "square") * env_ad(0.12, 0.004, 0.03) * 0.45
        place(out, lowpass(b, 2400), at, 1.0)
    tt = np.arange(int(0.3 * RATE)) / RATE
    boing = tone(220.0 + 140.0 * np.sin(2 * math.pi * 9 * tt) * np.exp(-tt / 0.12), 0.3) * np.exp(-tt / 0.14) * 0.7
    place(out, boing, 0.3, 1.0)
    return out



# ---------------------------------------------------------------- gizmo juice (docs/STYLE_GUIDE.md)

def belt_snap(rng: random.Random) -> np.ndarray:
    """A conveyor snaps onto the line: masking tape torn and pressed, THWIP."""
    n = int(0.28 * RATE)
    t = np.arange(n) / RATE
    rip = highpass(noise(rng, n), 1800) * (0.55 + 0.45 * np.sin(2 * math.pi * (90 + 500 * t) * t))
    rip *= np.clip(t / 0.01, 0, 1) * np.clip((0.16 - t) / 0.05, 0, 1)
    out = rip * 0.8
    tt = np.arange(int(0.1 * RATE)) / RATE
    press = lowpass(noise(rng, len(tt)), 600) * np.exp(-tt / 0.02) * 0.9 + tone(180.0, 0.1) * np.exp(-tt / 0.03) * 0.4
    place(out, press, 0.16, 1.0)
    return out


def belt_roll(rng: random.Random) -> np.ndarray:
    """Wooden rollers turning under a load: a soft, rhythmic knock and rumble."""
    n = int(0.34 * RATE)
    t = np.arange(n) / RATE
    rumble = lowpass(noise(rng, n), 260) * 0.7 * np.clip(t / 0.03, 0, 1) * np.clip((0.34 - t) / 0.08, 0, 1)
    out = rumble
    for at in (0.02, 0.17):
        tt = np.arange(int(0.07 * RATE)) / RATE
        knock = tone(310.0, 0.07) * np.exp(-tt / 0.018) * 0.6 + lowpass(noise(rng, len(tt)), 1200) * np.exp(-tt / 0.01) * 0.4
        place(out, knock, at, 1.0)
    return out


def boing(rng: random.Random) -> np.ndarray:
    """A spring pad going off: BOI-OI-OING, a twang whose pitch wobbles down."""
    n = int(0.6 * RATE)
    t = np.arange(n) / RATE
    f = 260.0 + 170.0 * np.exp(-t / 0.25) + 60.0 * np.sin(2 * math.pi * 11.0 * t) * np.exp(-t / 0.2)
    ph = 2 * math.pi * np.cumsum(f) / RATE
    twang = (np.sin(ph) + 0.4 * np.sin(2 * ph) + 0.15 * np.sin(3 * ph)) * np.exp(-t / 0.22)
    tt = np.arange(int(0.05 * RATE)) / RATE
    out = twang * np.clip(t / 0.004, 0, 1)
    place(out, lowpass(noise(rng, len(tt)), 900) * np.exp(-tt / 0.01), 0.0, 0.8)   # (the coil squashing)
    return out


def cannon_load(rng: random.Random) -> np.ndarray:
    """Something dropped down a cardboard barrel: a heavy, hollow THUNK."""
    n = int(0.35 * RATE)
    t = np.arange(n) / RATE
    f = 120.0 * np.exp(-t / 0.05) + 70.0
    thunk = np.sin(2 * math.pi * np.cumsum(f) / RATE) * np.exp(-t / 0.09)
    box = lowpass(noise(rng, n), 700) * np.exp(-t / 0.04) * 0.7
    return thunk * 1.2 + box


def cannon_fuse(rng: random.Random) -> np.ndarray:
    """A paper fuse catching: a quick crackling sizzle."""
    n = int(0.22 * RATE)
    t = np.arange(n) / RATE
    hiss = highpass(noise(rng, n), 3500) * (0.5 + 0.5 * (np.array([rng.random() for _ in range(n)]) > 0.93))
    return hiss * np.clip(t / 0.01, 0, 1) * np.clip((0.22 - t) / 0.05, 0, 1)


def trap_clack(rng: random.Random) -> np.ndarray:
    """A balsa snap trap going off: a hard, dry wooden CLACK and a wire buzz."""
    n = int(0.3 * RATE)
    t = np.arange(n) / RATE
    clack = (tone(1150.0, 0.3) * 0.7 + tone(640.0, 0.3) * 0.5) * np.exp(-t / 0.018)
    crack = highpass(noise(rng, n), 2000) * np.exp(-t / 0.006)
    buzz = tone(95.0, 0.3, "saw") * np.exp(-t / 0.09) * 0.25
    return clack + crack + lowpass(buzz, 900)


def thud_squish(rng: random.Random) -> np.ndarray:
    """A paperweight lands on someone: a heavy THUD and a squelchy squish."""
    n = int(0.55 * RATE)
    t = np.arange(n) / RATE
    f = 85.0 * np.exp(-t / 0.08) + 45.0
    thud = np.sin(2 * math.pi * np.cumsum(f) / RATE) * np.exp(-t / 0.14) * 1.3
    sq_env = np.clip((t - 0.08) / 0.03, 0, 1) * np.clip((0.45 - t) / 0.15, 0, 1)
    fs = 420.0 - 260.0 * np.clip((t - 0.08) / 0.35, 0, 1)
    squish = lowpass(np.sin(2 * math.pi * np.cumsum(fs) / RATE) * (0.6 + 0.4 * noise(rng, n)), 1500) * sq_env * 0.5
    return thud + squish


def splat(rng: random.Random) -> np.ndarray:
    """White-Out landing: a wet, glossy SPLAT with a little drip."""
    n = int(0.4 * RATE)
    t = np.arange(n) / RATE
    wet = lowpass(noise(rng, n), 2200) * np.exp(-t / 0.05) * np.clip(t / 0.003, 0, 1)
    tt = np.arange(int(0.08 * RATE)) / RATE
    out = wet
    place(out, chirp(tt, 700, 1500, 0.08) * 0.35, 0.22, 1.0)   # (a drip)
    return out


def shell_tink(_rng: random.Random) -> np.ndarray:
    """A paperclip casing landing: a tiny bright metal tink."""
    return metal(4200.0, 0.12, 0.025) * 0.6 + metal(6100.0, 0.12, 0.015) * 0.3


def marimba(_rng: random.Random) -> np.ndarray:
    """One marimba bar (C5): a warm wooden note; the game pitches it up a scale."""
    t = np.arange(int(0.6 * RATE)) / RATE
    f = 523.25
    body = np.sin(2 * math.pi * f * t) * np.exp(-t / 0.28) + 0.35 * np.sin(2 * math.pi * f * 4.0 * t) * np.exp(-t / 0.05)
    return body * np.clip(t / 0.002, 0, 1)


def desk_bell(_rng: random.Random) -> np.ndarray:
    """A brass desk bell: DING!"""
    t = np.arange(int(1.2 * RATE)) / RATE
    out = np.zeros_like(t)
    for ratio, amp, decay in ((1.0, 1.0, 0.9), (2.32, 0.5, 0.5), (4.25, 0.3, 0.25), (6.8, 0.15, 0.12)):
        out += amp * np.sin(2 * math.pi * 1760.0 * ratio * t) * np.exp(-t / decay)
    return out * np.clip(t / 0.002, 0, 1)


def card_thock(rng: random.Random) -> np.ndarray:
    """A gizmo or block dropping into place: a hollow cardboard THOCK (a low box thump
    with a short boxy resonance and a dry paper scuff), not a click."""
    n = int(0.22 * RATE)
    t = np.arange(n) / RATE
    body = np.sin(2 * math.pi * (95.0 + 60.0 * np.exp(-t / 0.02)) * t) * np.exp(-t / 0.045)
    box = 0.45 * np.sin(2 * math.pi * 230.0 * t) * np.exp(-t / 0.03)   # (the hollow box ringing)
    scuff = lowpass(noise(rng, n), 1800) * np.exp(-t / 0.012) * 0.5
    return (body + box + scuff) * np.clip(t / 0.0015, 0, 1)

def kaching(rng: random.Random) -> np.ndarray:
    """A shop till: the drawer's clack, then a bright two-bell KA-CHING (a scrap refund)."""
    n = int(0.7 * RATE)
    t = np.arange(n) / RATE
    out = np.zeros(n)
    clack = lowpass(noise(rng, int(0.05 * RATE)), 2600) * np.exp(-np.arange(int(0.05 * RATE)) / RATE / 0.012)
    place(out, clack, 0.0, 0.7)
    for at, f in ((0.07, 2093.0), (0.16, 2637.0)):
        tt = np.arange(n - int(at * RATE)) / RATE
        ring = np.zeros_like(tt)
        for ratio, amp, decay in ((1.0, 1.0, 0.22), (2.76, 0.35, 0.1), (5.4, 0.15, 0.05)):
            ring += amp * np.sin(2 * math.pi * f * ratio * tt) * np.exp(-tt / decay)
        place(out, ring * np.clip(tt / 0.002, 0, 1), at, 0.6)
    return out


def rival_bank(_rng: random.Random) -> np.ndarray:
    """The OTHER team banks: two low notes stepping down on a muted paper horn. Short,
    dull and quite unlike your own team's bright deposit jingle."""
    out = np.zeros(int(0.75 * RATE))
    place(out, brass(261.6, 0.2, 900.0), 0.0, 0.8)
    place(out, brass(207.7, 0.42, 750.0), 0.2, 0.9)
    return out


def vault_loss(rng: random.Random) -> np.ndarray:
    """A cheese leaves a vault: a cork pop, then a slide down like something being pulled away."""
    n = int(0.7 * RATE)
    t = np.arange(n) / RATE
    slide = np.sin(2 * math.pi * np.cumsum(620.0 * np.exp(-t / 0.42)) / RATE) * np.clip(t / 0.02, 0, 1) * np.exp(-t / 0.22)
    out = 0.7 * slide + 0.2 * tone(310.0 * np.exp(-t / 0.42), 0.7, "saw") * np.exp(-t / 0.15)
    place(out, pop(rng), 0.0, 0.5)
    return lowpass(out, 2600.0)


def lead_change(_rng: random.Random) -> np.ndarray:
    """The lead changes hands: two marimba bars, a step up (the game turns it down for the team that lost it)."""
    out = np.zeros(int(0.8 * RATE))
    for at, f in ((0.0, 392.0), (0.13, 587.3)):
        t = np.arange(int(0.6 * RATE)) / RATE
        bar = np.sin(2 * math.pi * f * t) * np.exp(-t / 0.2) + 0.35 * np.sin(2 * math.pi * f * 4.0 * t) * np.exp(-t / 0.04)
        place(out, bar * np.clip(t / 0.002, 0, 1), at, 0.8)
    return out


def last_trip(_rng: random.Random) -> np.ndarray:
    """One trip from winning: three quick brass notes climbing to a held one, over a desk bell."""
    out = np.zeros(int(1.6 * RATE))
    for k, f in enumerate((392.0, 392.0, 523.3)):
        place(out, brass(f, 0.14, 2600.0), k * 0.15, 0.8)
    place(out, brass(659.3, 0.8, 2800.0), 0.45, 0.8)
    place(out, brass(392.0, 0.8, 1800.0), 0.45, 0.4)
    place(out, desk_bell(_rng), 0.45, 0.25)
    return out


def winner_up(rng: random.Random) -> np.ndarray:
    """The winning cheese is picked up: a low drum tap-tap, then a rising horn: run!"""
    out = np.zeros(int(1.1 * RATE))
    for at in (0.0, 0.14):
        place(out, card_thock(rng), at, 0.9)
    t = np.arange(int(0.6 * RATE)) / RATE
    rise = lowpass(tone(293.7 * (1.0 + 0.5 * np.clip(t / 0.4, 0, 1)), 0.6, "saw"), 1700.0) * env_ad(0.6, 0.05, 0.2)
    place(out, rise, 0.28, 0.8)
    return out


def _pat(t: np.ndarray) -> np.ndarray:
    return np.clip(t / 0.0015, 0, 1)


def step_dirt(rng: random.Random) -> np.ndarray:
    """A paw pat on dirt: a muffled earthy thump with a crumbly brush, the plain
    pitter-patter the others are told apart from."""
    n = int(0.09 * RATE)
    t = np.arange(n) / RATE
    thump = np.sin(2 * math.pi * rng.uniform(115.0, 145.0) * t) * np.exp(-t / 0.016)
    brush = lowpass(noise(rng, n), rng.uniform(900.0, 1300.0)) * np.exp(-t / 0.02) * 0.9
    crumble = np.zeros(n)
    for _ in range(4):   # (a few grains settling after the pat)
        place(crumble, lowpass(noise(rng, 60), 2200.0) * np.hanning(60), rng.uniform(0.012, 0.05), 0.35)
    return (thump * 0.6 + brush + crumble) * _pat(t)


def step_grass(rng: random.Random) -> np.ndarray:
    """A paw on grass or leaves: a soft blade swish, airy and higher than dirt,
    with only a whisper of thump under it."""
    n = int(0.1 * RATE)
    t = np.arange(n) / RATE
    swish = highpass(lowpass(noise(rng, n), rng.uniform(3200.0, 4200.0)), 900.0)
    env = np.clip(t / 0.008, 0, 1) * np.exp(-t / 0.028)
    thump = np.sin(2 * math.pi * rng.uniform(140.0, 170.0) * t) * np.exp(-t / 0.01) * 0.25
    return swish * env * 1.4 + thump


def step_stone(rng: random.Random) -> np.ndarray:
    """A claw tick on stone, brick or obsidian: a hard dry click on a dense floor,
    no hollow, short."""
    n = int(0.06 * RATE)
    t = np.arange(n) / RATE
    click = lowpass(highpass(noise(rng, n), 1500.0), 5000.0) * np.exp(-t / 0.004)
    knock = np.sin(2 * math.pi * rng.uniform(300.0, 360.0) * t) * np.exp(-t / 0.007) * 0.5
    grit = lowpass(noise(rng, n), 2500.0) * np.exp(-t / 0.012) * 0.25
    return (click + knock + grit) * np.clip(t / 0.0006, 0, 1)


def step_wood(rng: random.Random) -> np.ndarray:
    """A paw on planks, ladders or highways: a warm hollow knock with a short
    boxy ring."""
    n = int(0.11 * RATE)
    t = np.arange(n) / RATE
    f0 = rng.uniform(190.0, 230.0)
    knock = np.sin(2 * math.pi * f0 * t) * np.exp(-t / 0.03)
    ring = np.sin(2 * math.pi * f0 * 2.4 * t) * np.exp(-t / 0.014) * 0.4
    tap = lowpass(highpass(noise(rng, n), 600.0), 2800.0) * np.exp(-t / 0.005) * 0.6
    return (knock * 0.8 + ring + tap) * _pat(t)


def step_metal(rng: random.Random) -> np.ndarray:
    """A paw on scrap, springs, belts and machines: a tiny tinny clink with a
    short metallic ring (inharmonic partials)."""
    n = int(0.14 * RATE)
    t = np.arange(n) / RATE
    f = rng.uniform(1100.0, 1400.0)
    ring = np.zeros(n)
    for ratio, amp, decay in ((1.0, 1.0, 0.05), (2.32, 0.5, 0.03), (3.91, 0.3, 0.018)):
        ring += amp * np.sin(2 * math.pi * f * ratio * t) * np.exp(-t / decay)
    tick = highpass(noise(rng, n), 2000.0) * np.exp(-t / 0.003) * 0.7
    body = np.sin(2 * math.pi * 260.0 * t) * np.exp(-t / 0.01) * 0.5
    return (ring * 0.45 + tick + body) * np.clip(t / 0.0005, 0, 1)


def step_crystal(rng: random.Random) -> np.ndarray:
    """A claw on ice, glow crystal or glass: a bright glassy tink that rings a
    little longer than anything else."""
    n = int(0.2 * RATE)
    t = np.arange(n) / RATE
    f = rng.uniform(2300.0, 2900.0)
    ring = np.zeros(n)
    for ratio, amp, decay in ((1.0, 1.0, 0.07), (2.76, 0.35, 0.035), (5.4, 0.12, 0.02)):
        ring += amp * np.sin(2 * math.pi * f * ratio * t) * np.exp(-t / decay)
    tick = highpass(noise(rng, n), 3000.0) * np.exp(-t / 0.002) * 0.6
    return (ring * 0.5 + tick) * np.clip(t / 0.0005, 0, 1)


def step_card(rng: random.Random) -> np.ndarray:
    """A paw on card stock (the bases, gates, team and paint blocks, paper gizmos):
    a light papery tap with a thin cardboard flex under it."""
    n = int(0.08 * RATE)
    t = np.arange(n) / RATE
    tap = lowpass(highpass(noise(rng, n), 1200.0), 6000.0) * np.exp(-t / 0.006)
    flex = np.sin(2 * math.pi * rng.uniform(420.0, 520.0) * t) * np.exp(-t / 0.01) * 0.5
    box = np.sin(2 * math.pi * rng.uniform(160.0, 190.0) * t) * np.exp(-t / 0.016) * 0.4
    return (tap + flex + box) * np.clip(t / 0.001, 0, 1)


def step_squish(rng: random.Random) -> np.ndarray:
    """A paw on cheese, mushroom caps, glue or bubbles: a soft wet squelch, a low
    pat that bends upward as the paw lifts."""
    n = int(0.13 * RATE)
    t = np.arange(n) / RATE
    f0 = rng.uniform(90.0, 120.0)
    f = f0 * (1.0 + 1.6 * np.clip(t / 0.1, 0, 1))
    squelch = np.sin(2 * math.pi * np.cumsum(f) / RATE) * np.exp(-t / 0.04)
    wet = lowpass(noise(rng, n), 700.0) * np.exp(-t / 0.03) * 0.8
    return (squelch * 0.8 + wet) * np.clip(t / 0.004, 0, 1)


STEP_SURFACES = {"dirt": (step_dirt, 223), "grass": (step_grass, 227), "stone": (step_stone, 229),
                 "wood": (step_wood, 233), "metal": (step_metal, 239), "crystal": (step_crystal, 241),
                 "card": (step_card, 277), "squish": (step_squish, 281)}


def ui_click(rng: random.Random) -> np.ndarray:
    """A button pressed: an index card flicked with a fingernail, a crisp little
    paper tick with a soft card knock under it. Very short and soft."""
    n = int(0.06 * RATE)
    t = np.arange(n) / RATE
    tick = lowpass(highpass(noise(rng, n), 1800.0), 6000.0) * np.exp(-t / 0.004)
    knock = np.sin(2 * math.pi * 820.0 * t) * np.exp(-t / 0.007) * 0.45
    thump = np.sin(2 * math.pi * 210.0 * t) * np.exp(-t / 0.012) * 0.3
    return (tick + knock + thump) * np.clip(t / 0.0008, 0, 1)


def stamina_empty(rng: random.Random) -> np.ndarray:
    """Out of puff: a small breathy huff through the nose, a soft falling
    whoosh of air with a tiny paper flutter. Gentle, it plays on a fail."""
    n = int(0.28 * RATE)
    t = np.arange(n) / RATE
    air = noise(rng, n)
    huff = (lowpass(air, 1400.0) - lowpass(air, 350.0)) * np.exp(-t / 0.07) * np.clip(t / 0.02, 0, 1)
    tone_f = 300.0 - 120.0 * t / 0.28
    sigh = np.sin(2 * math.pi * np.cumsum(tone_f) / RATE) * np.exp(-t / 0.06) * 0.12
    flutter = lowpass(highpass(noise(rng, n), 2000.0), 5000.0) * np.exp(-t / 0.03) * 0.15
    return huff + sigh + flutter


def cheese_drop(rng: random.Random) -> np.ndarray:
    """Loose cheese landing: a soft rubbery PLOP (a quick falling pitch, like a
    wedge of cheese dropped on a card table) with a dull thud under it."""
    n = int(0.2 * RATE)
    t = np.arange(n) / RATE
    f = 420.0 * np.exp(-t / 0.03) + 140.0
    plop = np.sin(2 * math.pi * np.cumsum(f) / RATE) * np.exp(-t / 0.05)
    thud = np.sin(2 * math.pi * 90.0 * t) * np.exp(-t / 0.035) * 0.6
    tap = lowpass(noise(rng, n), 1500.0) * np.exp(-t / 0.008) * 0.4
    return (plop + thud + tap) * np.clip(t / 0.0015, 0, 1)


def wall_creak(rng: random.Random) -> np.ndarray:
    """The Setup Phase wall starting to go: a big sheet of cardboard flexing, a
    slow stick-slip creak that quickens as it tips."""
    n = int(0.75 * RATE)
    t = np.arange(n) / RATE
    out = np.zeros(n)
    at = 0.0
    gap = 0.062
    while at < 0.68:   # (each slip: a tiny woody tick with the sheet ringing under it)
        tt = np.arange(int(0.05 * RATE)) / RATE
        f = rng.uniform(250.0, 300.0) + 160.0 * at
        slip = (np.sin(2 * math.pi * f * tt) * 0.7 + np.sin(2 * math.pi * f * 2.4 * tt) * 0.25) * np.exp(-tt / 0.011)
        slip += lowpass(noise(rng, len(tt)), 2400.0) * np.exp(-tt / 0.004) * 0.5
        place(out, slip, at, 0.45 + 0.75 * at)
        at += gap * rng.uniform(0.8, 1.2)
        gap = max(0.016, gap * 0.88)
    flex = (lowpass(noise(rng, n), 420.0) - lowpass(noise(rng, n), 90.0)) * np.sin(math.pi * np.clip(t / 0.75, 0, 1)) ** 2 * 0.8
    return (out + flex) * np.clip(t / 0.01, 0, 1)


def wall_thump(rng: random.Random) -> np.ndarray:
    """...and landing flat: a broad hollow cardboard WHUMP, the air pushed out
    from under it, and a loose flap settling after."""
    n = int(0.9 * RATE)
    t = np.arange(n) / RATE
    f = 52.0 + 60.0 * np.exp(-t / 0.03)
    body = np.sin(2 * math.pi * np.cumsum(f) / RATE) * np.exp(-t / 0.13)
    box = (np.sin(2 * math.pi * 148.0 * t) * 0.4 + np.sin(2 * math.pi * 231.0 * t) * 0.2) * np.exp(-t / 0.06)
    slap = lowpass(noise(rng, n), 1500.0) * np.exp(-t / 0.018) * 0.9
    air = (lowpass(noise(rng, n), 900.0) - lowpass(noise(rng, n), 200.0)) * np.exp(-t / 0.16) * np.clip(t / 0.03, 0, 1) * 0.7
    out = body + box + slap + air
    tt = np.arange(int(0.18 * RATE)) / RATE
    flap = np.sin(2 * math.pi * 120.0 * tt) * np.exp(-tt / 0.03) + lowpass(noise(rng, len(tt)), 1300.0) * np.exp(-tt / 0.01) * 0.6
    place(out, flap, 0.24, 0.35)
    return out * np.clip(t / 0.0015, 0, 1)


def pocket_flick(rng: random.Random) -> np.ndarray:
    """Switching pockets: the corner of one index card let go by a thumb. Drier,
    shorter and lower than ui_click, soft enough to run a whole wheel of them."""
    n = int(0.05 * RATE)
    t = np.arange(n) / RATE
    slip = lowpass(highpass(noise(rng, n), 1100.0), 4200.0) * np.exp(-t / 0.0035) * 0.8
    card = np.sin(2 * math.pi * (560.0 - 1800.0 * t) * t) * np.exp(-t / 0.008) * 0.55
    body = np.sin(2 * math.pi * 240.0 * t) * np.exp(-t / 0.011) * 0.35
    return (slip + card + body) * np.clip(t / 0.0015, 0, 1)


def ant_patter(rng: random.Random) -> np.ndarray:
    """An ant bolting over card: a dozen tiny feet, quicker and quieter."""
    n = int(0.3 * RATE)
    out = np.zeros(n)
    at = 0.0
    for k in range(13):
        m = int(0.012 * RATE)
        t = np.arange(m) / RATE
        tick = highpass(noise(rng, m), 2600.0) * np.exp(-t / 0.0016) + np.sin(2 * math.pi * rng.uniform(1900, 2700) * t) * np.exp(-t / 0.002) * 0.5
        i = int(at * RATE)
        out[i:i + m] += tick[:max(0, min(m, n - i))] * (1.0 - 0.06 * k)
        at += 0.026 - 0.0007 * k + rng.uniform(-0.004, 0.004)
    return out


LOOP_S = 8.0   # ambience loops: this long, seamless (Ambience sets them looping)


def _seamless(x: np.ndarray, tail: int) -> np.ndarray:
    """x is LOOP_S + tail long: fold the tail back over the head so the end
    runs straight into the start."""
    body = x[:-tail].copy()
    ramp = np.linspace(0.0, 1.0, tail)
    body[:tail] = body[:tail] * ramp + x[-tail:] * (1.0 - ramp)
    return body


def amb_surface(rng: random.Random) -> np.ndarray:
    """Out in the open on the craft table: a soft breeze that rises and falls in
    slow gusts, with now and then the rustle of a paper leaf. No birds (a
    synthetic bird sounds cheap). Very quiet in game."""
    tail = int(1.0 * RATE)
    n = int(LOOP_S * RATE) + tail
    t = np.arange(n) / RATE
    wind = lowpass(noise(rng, n), 520.0)
    wind = wind - lowpass(wind, 60.0)
    gust = 0.55 + 0.3 * np.sin(2 * math.pi * t / LOOP_S + 0.6) + 0.15 * np.sin(2 * math.pi * 3.0 * t / LOOP_S + 2.0)
    out = wind * gust
    for at in (1.3, 3.9, 6.2):
        m = int(rng.uniform(0.25, 0.4) * RATE)
        tt = np.arange(m) / RATE
        rustle = lowpass(highpass(noise(rng, m), 1800.0), 5200.0) * np.sin(math.pi * tt / tt[-1]) ** 2 * 0.35
        place(out, rustle, at, 1.0)
    return _seamless(out, tail)


def amb_cave(rng: random.Random) -> np.ndarray:
    """Underground in the tunnels: a low hollow room tone and a few slow drips,
    each with a little echo off the tunnel walls. Very quiet in game."""
    tail = int(1.0 * RATE)
    n = int(LOOP_S * RATE) + tail
    t = np.arange(n) / RATE
    rumble = lowpass(noise(rng, n), 160.0)
    rumble = rumble - lowpass(rumble, 30.0)
    out = rumble * (0.8 + 0.2 * np.sin(2 * math.pi * 2.0 * t / LOOP_S))
    for at, f0 in ((0.9, 1650.0), (3.4, 1320.0), (5.8, 1900.0)):
        m = int(0.12 * RATE)
        tt = np.arange(m) / RATE
        f = f0 * (1.0 + 0.6 * np.exp(-tt / 0.01))
        drip = np.sin(2 * math.pi * np.cumsum(f) / RATE) * np.exp(-tt / 0.025) * 0.5
        for k, g in ((0.0, 1.0), (0.11, 0.35), (0.23, 0.15)):   # (the echoes)
            place(out, drip, at + k, g)
    return _seamless(out, tail)


def save(name: str, x: np.ndarray, loop: bool = False) -> None:
    x = x / max(1e-6, float(np.max(np.abs(x)))) * 0.8
    if not loop:   # (a loop runs its end into its start: no fade-out)
        fade = min(len(x), int(0.01 * RATE))
        x[-fade:] *= np.linspace(1, 0, fade)
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    print("wrote", os.path.relpath(path, ROOT))


SOUNDS = {"ant_patter": (ant_patter, 311),
          "splash": (splash, 7), "sizzle": (sizzle, 11), "squeak": (squeak, 3), "pop": (pop, 5),
          "toot": (toot, 9), "alarm": (alarm, 1), "windup": (windup, 13), "teleport": (teleport, 17),
          "impulse": (impulse, 19), "tick": (tick, 23), "buzzer": (buzzer, 29), "scout_alarm": (scout_alarm, 31),
          "win_fanfare": (win_fanfare, 37), "lose_tune": (lose_tune, 41),
          "mm_dusk": (mm_dusk, 43), "mm_dawn": (mm_dawn, 47), "mm_spawn": (mm_spawn, 53), "mm_steal": (mm_steal, 59),
          "mm_stolen": (mm_stolen, 61), "mm_pump": (mm_pump, 67), "mm_pop": (mm_pop, 71), "mm_scrapped": (mm_scrapped, 73),
          "mm_hurt": (mm_hurt, 79), "mm_down": (mm_down, 83), "mm_shot": (mm_shot, 89), "mm_nest_down": (mm_nest_down, 97),
          "mm_upgrade": (mm_upgrade, 101), "mm_repair": (mm_repair, 103), "mm_decoyed": (mm_decoyed, 107),
          "mm_bonked": (mm_bonked, 109), "mm_wave": (mm_wave, 113), "mm_slam": (mm_slam, 127),
          "printer_scan": (printer_scan, 131), "printer_out": (printer_out, 137), "printer_jam": (printer_jam, 139),
          "belt_snap": (belt_snap, 149), "belt_roll": (belt_roll, 151), "boing": (boing, 157),
          "cannon_load": (cannon_load, 163), "cannon_fuse": (cannon_fuse, 167), "trap_clack": (trap_clack, 173),
          "thud_squish": (thud_squish, 179), "splat": (splat, 181), "shell_tink": (shell_tink, 191),
          "marimba": (marimba, 193), "desk_bell": (desk_bell, 197), "card_thock": (card_thock, 199),
          "kaching": (kaching, 211),
          "rival_bank": (rival_bank, 317), "vault_loss": (vault_loss, 331), "lead_change": (lead_change, 337),
          "last_trip": (last_trip, 347), "winner_up": (winner_up, 349),
          "pencil_tick": (pencil_tick, 313),
          "ui_click": (ui_click, 251), "stamina_empty": (stamina_empty, 257),
          "cheese_drop": (cheese_drop, 263),
          "wall_creak": (wall_creak, 283), "wall_thump": (wall_thump, 293), "pocket_flick": (pocket_flick, 307),
          "amb_surface": (amb_surface, 269), "amb_cave": (amb_cave, 271)}
for _surf, (_fn, _seed) in STEP_SURFACES.items():   # (paw pats: three takes of each surface)
    for _k in (1, 2, 3):
        SOUNDS["step_%s_%d" % (_surf, _k)] = (_fn, _seed * 10 + _k)
LOOPS = {"amb_surface", "amb_cave"}

if __name__ == "__main__":
    import sys
    for name in (sys.argv[1:] or list(SOUNDS)):
        fn, seed = SOUNDS[name]
        save(name, fn(random.Random(seed)), name in LOOPS)
