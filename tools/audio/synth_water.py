#!/usr/bin/env python3
"""TASK_41 row 3: water sounds (waterfall near/far loops, mist drip, splash in/out, swim at the surface / under water, the underwater
ambience, bubbles, gasp, drowning pulse, reed pulled out, air pocket refilling). Synthesised from scratch (numpy + scipy + ffmpeg): own work,
no third-party material, PLACEHOLDER quality — a studio recording with the same file name replaces each file (docs/audio/L1_SFX_NEEDED.md).
Loops are built in the frequency domain (random phase, shaped spectrum), so they are periodic and have no seam at all.

    python3 tools/audio/synth_water.py        -> game_v4/audio/sfx/<name>.ogg
"""
import sys
from pathlib import Path
import numpy as np
from scipy import signal
sys.path.insert(0, str(Path(__file__).resolve().parent))
from synth_game_audio import SR, t_, save  # noqa: E402

rng = np.random.default_rng(41)


def loop_noise(d, shape, mod=()):
    """periodic coloured noise of exactly d seconds: shape(f_hz) = amplitude per frequency; mod = ((cycles, depth), ...) periodic tremolo"""
    n = int(SR * d)
    f = np.fft.rfftfreq(n, 1.0 / SR)
    spec = shape(f) * np.exp(1j * rng.uniform(0, 2 * np.pi, len(f)))
    spec[0] = 0
    x = np.fft.irfft(spec, n)
    x /= np.abs(x).max() + 1e-9
    t = np.arange(n) / n
    for cyc, depth in mod:
        x *= 1.0 + depth * np.sin(2 * np.pi * cyc * t + rng.uniform(0, 6.28))
    return x


def bp(x, lo, hi, order=2):
    return signal.sosfilt(signal.butter(order, [lo, hi], "band", fs=SR, output="sos"), x)


def lp(x, hz, order=2):
    return signal.sosfilt(signal.butter(order, hz, "low", fs=SR, output="sos"), x)


def noise(d):
    return rng.normal(size=int(SR * d))


def dec(d, k):
    return np.exp(-t_(d) * k)


def drops(d, n, lo, hi, amp=0.5):
    o = np.zeros(int(SR * d))
    for _ in range(n):
        at = rng.uniform(0.0, d * 0.9)
        dd = 0.05
        tt = t_(dd)
        f0 = rng.uniform(lo, hi)
        c = np.sin(2 * np.pi * (f0 + 1800 * tt / dd) * tt) * np.exp(-tt * 70) * rng.uniform(0.3, 1.0) * amp
        s = int(at * SR)
        e = min(len(o), s + len(c))
        o[s:e] += c[:e - s]
    return o


# ------------------------------------------------------------------------------------------------ the falls
def waterfall_near():
    d = 10.0
    sh = lambda f: np.where(f < 60, 0.0, 1.0 / (1.0 + (f / 700.0) ** 1.2)) * np.where(f > 40, 1.0, 0.0)          # a broad roar, strongest below 1 kHz
    body = loop_noise(d, sh, ((3, 0.12), (7, 0.07), (13, 0.04)))
    hiss = loop_noise(d, lambda f: np.where((f > 2500) & (f < 9000), 1.0 / (1 + (f / 6000.0) ** 2), 0.0), ((5, 0.15),)) * 0.35
    thud = loop_noise(d, lambda f: np.where((f > 35) & (f < 140), 1.0, 0.0), ((2, 0.25),)) * 0.5
    return body + hiss + thud


def waterfall_far():
    d = 10.0
    sh = lambda f: np.where(f < 80, 0.0, 1.0 / (1.0 + (f / 350.0) ** 2))                                            # distance: the highs are gone
    return loop_noise(d, sh, ((2, 0.1), (5, 0.06)))


def mist_drip():
    d = 4.0
    return drops(d, 26, 900, 3200, 0.7) + bp(noise(d), 4000, 9000) * 0.05 * (1 + np.sin(2 * np.pi * t_(d) * 1.5) * 0.4)


# ------------------------------------------------------------------------------------------------ into / out of the water
def splash_enter(kind):
    d = [0.55, 0.8, 1.3][kind]
    big = kind / 2.0
    t = t_(d)
    burst = bp(noise(d), 500, 6500) * np.exp(-t * (12 - 5 * big))
    plunk = np.sin(2 * np.pi * (220 - 90 * big) * t * np.exp(-t * 3)) * np.exp(-t * (14 - 6 * big)) * (0.5 + 0.7 * big)
    bub = drops(d, 6 + 9 * kind, 300, 1100, 0.6) * np.exp(-t * 2.0)
    low = lp(noise(d), 250 + 100 * big) * np.exp(-t * (8 - 4 * big)) * (0.4 + big)
    return burst * (0.7 + 0.5 * big) + plunk + bub + low


def splash_exit():
    d = 0.7
    t = t_(d)
    return bp(noise(d), 800, 7000) * np.exp(-t * 7) * (1 - np.exp(-t * 60)) + drops(d, 14, 1200, 3600, 0.5) * np.exp(-t * 3)


# ------------------------------------------------------------------------------------------------ swimming
def swim_surface(i):
    d = 0.7
    t = t_(d)
    sweep = bp(noise(d), 350 + 40 * i, 2600) * np.exp(-((t - 0.2 - 0.02 * i) ** 2) / 0.011)
    return sweep * 0.9 + drops(d, 7, 1000, 3000, 0.35) * np.exp(-t * 3.5)


def swim_under(i):
    d = 0.9
    t = t_(d)
    sweep = lp(noise(d), 700 + 60 * i) * np.exp(-((t - 0.28) ** 2) / 0.03)
    return sweep * 1.0 + bp(drops(d, 6, 250, 700, 0.5), 150, 900)


def underwater_amb():
    d = 12.0
    base = loop_noise(d, lambda f: np.where(f < 40, 0.0, 1.0 / (1.0 + (f / 160.0) ** 2.5)), ((2, 0.2), (3, 0.1)))
    b = np.zeros(int(SR * d))
    for _ in range(18):                                                                                            # far bubbles
        at = rng.uniform(0, d - 0.3)
        dd = 0.16
        tt = t_(dd)
        c = np.sin(2 * np.pi * rng.uniform(300, 900) * tt * (1 + 1.5 * tt / dd)) * np.exp(-tt * 28) * rng.uniform(0.1, 0.4)
        s = int(at * SR)
        b[s:s + len(c)] += c
    return base + b * 0.5


def bubbles(n, lo, hi, d, amp=0.6):
    o = np.zeros(int(SR * d))
    for k in range(n):
        at = 0.05 + k * (d - 0.2) / max(n, 1) + rng.uniform(-0.01, 0.02)
        dd = rng.uniform(0.06, 0.2)
        tt = t_(dd)
        f0 = rng.uniform(lo, hi)
        c = np.sin(2 * np.pi * f0 * tt * (1 + 1.2 * tt / dd)) * np.exp(-tt * (22 + 10 * rng.random())) * rng.uniform(0.3, 1.0) * amp
        s = int(max(at, 0) * SR)
        e = min(len(o), s + len(c))
        o[s:e] += c[:e - s]
    return o


# ------------------------------------------------------------------------------------------------ the breath
def air_gasp():
    d = 0.9
    t = t_(d)
    inh = bp(noise(d), 500, 3500) * np.sin(np.pi * np.clip(t / 0.55, 0, 1)) ** 2 * (t < 0.6) * (1 + 0.3 * np.sin(2 * np.pi * 7 * t))
    return inh + bp(drops(d, 8, 800, 2400, 0.3), 600, 3000) * np.exp(-t * 4)


def drown_pulse():
    d = 0.8
    t = t_(d)
    beat = lambda at: np.sin(2 * np.pi * 52 * np.maximum(t - at, 0) * np.exp(-np.maximum(t - at, 0) * 4)) * np.exp(-np.maximum(t - at, 0) * 22) * (t >= at)
    return beat(0.0) + 0.6 * beat(0.22) + lp(noise(d), 300) * 0.05 * np.exp(-t * 3)


def reed_pull_out():
    d = 0.5
    t = t_(d)
    return bp(noise(d), 1500, 6000) * np.exp(-t * 8) * 0.5 + bubbles(5, 500, 1400, d, 0.6) + np.sin(2 * np.pi * 900 * t * (1 + t)) * np.exp(-t * 30) * 0.3


def air_pocket_refill():
    d = 1.4
    t = t_(d)
    x = bp(noise(d), 300, 2200) * (1 - np.exp(-t * 6)) * np.exp(-t * 1.4) * (1 + 0.4 * np.sin(2 * np.pi * 5 * t))
    return x + bubbles(10, 350, 1500, d, 0.5) * np.exp(-t * 1.2)


def main():
    save("waterfall_loop_near", waterfall_near(), peak=0.7, fade=0.0003)
    save("waterfall_loop_far", waterfall_far(), peak=0.6, fade=0.0003)
    save("waterfall_mist_drip", mist_drip(), peak=0.5, fade=0.0003)
    for k in range(3):
        save("splash_enter_%d" % k, splash_enter(k), peak=0.55 + 0.1 * k)
    save("splash_exit", splash_exit(), peak=0.5)
    for i in range(4):
        save("swim_surface_stroke_%d" % i, swim_surface(i), peak=0.45)
        save("swim_under_stroke_%d" % i, swim_under(i), peak=0.45)
    save("underwater_amb_loop", underwater_amb(), peak=0.5, fade=0.0003)
    save("bubbles_small", bubbles(7, 900, 2200, 0.8, 0.6), peak=0.4)
    save("bubbles_big", bubbles(4, 260, 700, 1.0, 0.8), peak=0.55)
    save("air_gasp", air_gasp(), peak=0.55)
    save("drown_pulse", drown_pulse(), peak=0.65)
    save("reed_pull_out", reed_pull_out(), peak=0.5)
    save("air_pocket_refill", air_pocket_refill(), peak=0.5)
    print("ok")


if __name__ == "__main__":
    main()
