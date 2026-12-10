#!/usr/bin/env python3
"""TASK_37 row 5: sounds for the threatening smoke beast, synthesised from scratch (numpy + scipy + ffmpeg, our own work, no recording,
no third-party licence; logged in docs/audio/sound_sources.json). Written to game_v4/audio/sfx:

    beast_roar.ogg    a low breathy growl that swells and falls (not a scream; ages 8-15)
    beast_thud.ogg    a heavy, soft footfall / ground rumble

    python3 tools/audio/synth_beast.py

Placeholder quality: a recording with the same file name replaces either one.
"""
import sys
from pathlib import Path
import numpy as np
from scipy import signal
sys.path.insert(0, str(Path(__file__).resolve().parent))
from synth_game_audio import SR, t_, noise, mix, save  # noqa: E402

rng = np.random.default_rng(37)


def roar(d=1.5):
    t = t_(d)
    # pitch glides 62 -> 80 -> 52 Hz with a slow wobble (the "throat")
    f = 62 + 18 * np.sin(np.pi * t / d) ** 1.5 - 10 * (t / d) ** 2 + 3 * np.sin(2 * np.pi * 7.5 * t)
    ph = 2 * np.pi * np.cumsum(f) / SR
    saw = sum(np.sin(k * ph) / k for k in range(1, 14))
    # growl: amplitude flutter at ~28 Hz
    flutter = 0.65 + 0.35 * np.sin(2 * np.pi * 28 * t + 0.6 * rng.normal(size=len(t)).cumsum() / SR * 40)
    body = saw * flutter
    b = signal.butter(2, [70, 900], "band", fs=SR, output="sos")
    body = signal.sosfilt(b, body)
    breath = noise(d, 180, 1400) * 0.55
    env = np.minimum(1, t / 0.25) * np.clip((d - t) / 0.6, 0, 1) ** 1.3
    x = (body + breath) * env
    sub = np.sin(2 * np.pi * np.cumsum(f * 0.5) / SR) * env * 0.5
    return x + sub


def thud(d=0.7):
    t = t_(d)
    f = 48 + 40 * np.exp(-t * 18)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 6.5)
    x += noise(d, hi=420) * np.exp(-t * 14) * 0.7
    return x


if __name__ == "__main__":
    save("beast_roar", roar(), peak=0.75, fade=0.02)
    save("beast_thud", thud(), peak=0.7, fade=0.01)
    print("ok")
