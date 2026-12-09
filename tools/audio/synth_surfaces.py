#!/usr/bin/env python3
"""TASK_34 row 9: footstep / landing / run sounds for each surface, synthesised from scratch (numpy + scipy + ffmpeg, our own work, no
recording, no third-party licence; logged in docs/audio/sound_sources.json). Written to game_v4/audio/sfx:

    step_<surface>_<0..2>.ogg   land_<surface>.ogg      surface = grass, stone, wood, dirt, mud, snow, water
    swim_<0..2>.ogg (a stroke)  splash.ogg (into deep water)

    python3 tools/audio/synth_surfaces.py

Placeholder quality: a recording with the same file name replaces any of them (docs/audio/V5_SURFACE_SOUNDS.md lists what to look for).
"""
import sys
from pathlib import Path
import numpy as np
from scipy import signal
sys.path.insert(0, str(Path(__file__).resolve().parent))
from synth_game_audio import SR, t_, noise, mix, save  # noqa: E402

rng = np.random.default_rng(34)


def dec(d, k):
    return np.exp(-t_(d) * k)


def bp(x, lo, hi, order=2):
    return signal.sosfilt(signal.butter(order, [lo, hi], "band", fs=SR, output="sos"), x)


def crackles(d, n, lo, hi, k=260.0):
    """n tiny random clicks (leaves, snow crystals, gravel)"""
    o = np.zeros(int(SR * d))
    for _ in range(n):
        at = rng.uniform(0.0, d * 0.7)
        c = bp(rng.normal(size=int(SR * 0.012)), lo, hi) * dec(0.012, k) * rng.uniform(0.3, 1.0)
        s = int(at * SR)
        o[s:s + len(c)] += c[:len(o) - s]
    return o


def grass(i, land=False):
    d = 0.32 if land else 0.2
    body = noise(d, 400, 3800) * dec(d, 18 if land else 26)
    swish = noise(d, 2500, 7000) * dec(d, 30) * 0.5
    thud = np.sin(2 * np.pi * (70 + 8 * i) * t_(d)) * dec(d, 30) * (0.9 if land else 0.35)
    return body + swish + crackles(d, 6, 2000, 6000) * 0.6 + thud


def stone(i, land=False):
    d = 0.3 if land else 0.16
    click = noise(d, 1500, 6000) * dec(d, 70)
    knock = sum(np.sin(2 * np.pi * f * t_(d)) * dec(d, k) for f, k in [(420 + 30 * i, 45), (980 + 50 * i, 70), (1900, 110)])
    grit = crackles(d, 5, 3000, 8000, 400) * 0.4
    thud = np.sin(2 * np.pi * 85 * t_(d)) * dec(d, 25) * (0.9 if land else 0.2)
    return click * 0.8 + knock * 0.35 + grit + thud


def wood(i, land=False):
    d = 0.4 if land else 0.24
    tone = sum(a * np.sin(2 * np.pi * f * t_(d)) * dec(d, k) for f, a, k in [(180 + 12 * i, 1.0, 16), (360 + 20 * i, 0.5, 22), (610, 0.3, 30)])
    knock = noise(d, 300, 2500) * dec(d, 55)
    creak = np.sin(2 * np.pi * (240 + 40 * np.sin(t_(d) * 9)) * t_(d)) * dec(d, 9) * (0.12 if land else 0.0)
    return tone * 0.7 + knock * 0.6 + creak


def dirt(i, land=False):
    d = 0.28 if land else 0.18
    body = noise(d, 150, 1800) * dec(d, 24)
    thud = np.sin(2 * np.pi * (75 + 6 * i) * t_(d)) * dec(d, 22) * (1.0 if land else 0.5)
    return body + crackles(d, 4, 900, 3500, 300) * 0.4 + thud


def mud(i, land=False):
    d = 0.42 if land else 0.3
    t = t_(d)
    squelch = noise(d, 200, 1200) * dec(d, 10) * (0.6 + 0.4 * np.sin(2 * np.pi * 7 * t))
    suck = np.sin(2 * np.pi * (220 + 400 * t / d) * t) * np.exp(-((t - d * 0.55) ** 2) / 0.003) * 0.35     # the foot pulled out
    thud = np.sin(2 * np.pi * 60 * t) * dec(d, 18) * (0.9 if land else 0.4)
    return squelch + suck + thud


def snow(i, land=False):
    d = 0.36 if land else 0.26
    crunch = crackles(d, 40 if land else 26, 1500, 7000, 200) * 1.2
    body = noise(d, 300, 2500) * dec(d, 14) * 0.5
    return crunch + body + np.sin(2 * np.pi * 70 * t_(d)) * dec(d, 25) * (0.6 if land else 0.15)


def water(i, land=False):
    d = 0.45 if land else 0.3
    t = t_(d)
    splash = noise(d, 600, 6000) * dec(d, 12 if land else 16)
    drops = np.zeros(len(t))
    for _ in range(9 if land else 5):                            # small bubbles / drops falling back: rising chirps
        at = rng.uniform(0.04, d * 0.8)
        dd = 0.03
        tt = t_(dd)
        f0 = rng.uniform(600, 1600)
        c = np.sin(2 * np.pi * (f0 + 2500 * tt / dd) * tt) * np.exp(-tt * 90) * rng.uniform(0.2, 0.6)
        s = int(at * SR)
        drops[s:s + len(c)] += c[:len(drops) - s]
    return splash * 0.8 + drops + np.sin(2 * np.pi * 90 * t) * dec(d, 20) * (0.5 if land else 0.1)


def swim(i):
    d = 0.6
    t = t_(d)
    sweep = noise(d, 300, 2500) * np.exp(-((t - 0.22) ** 2) / 0.012) * 0.8         # the arm through the water
    drip = water(i)[:len(t)] * 0.35
    return sweep + mix((drip, 0.25), n=len(t))


def main():
    for name, fn in [("grass", grass), ("stone", stone), ("wood", wood), ("dirt", dirt), ("mud", mud), ("snow", snow), ("water", water)]:
        for i in range(3):
            save("step_%s_%d" % (name, i), fn(i), peak=0.42)
        save("land_%s" % name, fn(0, True), peak=0.6)
    for i in range(3):
        save("swim_%d" % i, swim(i), peak=0.4)
    save("splash", water(1, True) + water(2, True) * 0.6, peak=0.65)


if __name__ == "__main__":
    main()
