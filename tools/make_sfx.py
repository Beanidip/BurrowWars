#!/usr/bin/env python3
"""Placeholder sounds, synthesised so the effects have something to play:
splash (into or out of water), sizzle (lava), squeak (Squeaker Pad), pop
(Bubble Shoes bubbles), toot (a Cheese Decoy going off), alarm (a vault
raid: a soft two-tone chime), windup (a clockwork key being wound) and
teleport (a teleporter sending someone), impulse (an Impulse Grenade
going off), and for the Setup Phase: tick (the last ten seconds), buzzer
(the wall comes down) and scout_alarm (an enemy Scout crossed onto your side),
all in assets/sfx/.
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


def save(name: str, x: np.ndarray) -> None:
    x = x / max(1e-6, float(np.max(np.abs(x)))) * 0.8
    fade = min(len(x), int(0.01 * RATE))
    x[-fade:] *= np.linspace(1, 0, fade)
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    print("wrote", os.path.relpath(path, ROOT))


SOUNDS = {"splash": (splash, 7), "sizzle": (sizzle, 11), "squeak": (squeak, 3), "pop": (pop, 5),
          "toot": (toot, 9), "alarm": (alarm, 1), "windup": (windup, 13), "teleport": (teleport, 17),
          "impulse": (impulse, 19), "tick": (tick, 23), "buzzer": (buzzer, 29), "scout_alarm": (scout_alarm, 31)}

if __name__ == "__main__":
    import sys
    for name in (sys.argv[1:] or list(SOUNDS)):
        fn, seed = SOUNDS[name]
        save(name, fn(random.Random(seed)))
