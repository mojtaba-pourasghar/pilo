#!/usr/bin/env python3
"""TASK_37 row 5: sounds for the threatening smoke beast, synthesised from scratch (numpy + scipy + ffmpeg, our own work, no recording,
no third-party licence; logged in docs/audio/sound_sources.json). Written to game_v4/audio/sfx:

    beast_roar.ogg    a low breathy growl that swells and falls (not a scream; ages 8-15)
    beast_thud.ogg    a heavy, soft footfall / ground rumble
    enemy_charge.ogg  (TASK_38 row 4) the rising shimmer of a smoke bolt gathering before it is spat
    enemy_shot.ogg    the whoosh of the bolt leaving
    enemy_hit.ogg     the soft burst and crackle when a bolt lands (on the hero, a bush or the ground)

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


def charge(d=0.55):
    t = t_(d)
    f = 180 + 700 * (t / d) ** 2
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * (t / d) ** 1.5 * 0.5
    x += noise(d, 1200, 5200) * (t / d) ** 2 * 0.35
    x *= 1.0 + 0.3 * np.sin(2 * np.pi * 18 * t)
    return x * np.clip((d - t) / 0.04, 0, 1)


def shot(d=0.35):
    t = t_(d)
    x = noise(d, 300, 2600) * np.exp(-t * 7.0) * np.minimum(1, t / 0.02)
    x += np.sin(2 * np.pi * np.cumsum(260 - 150 * t / d) / SR) * np.exp(-t * 9.0) * 0.5
    return x


def hit(d=0.5):
    t = t_(d)
    x = noise(d, hi=900) * np.exp(-t * 12.0) * 0.9
    x += np.sin(2 * np.pi * np.cumsum(140 - 70 * t / d) / SR) * np.exp(-t * 14.0) * 0.8
    crackle = noise(d, 2500, 9000) * np.exp(-t * 9.0) * (rng.random(len(t)) > 0.985)
    return x + crackle * 3.0


if __name__ == "__main__":
    save("enemy_charge", charge(), peak=0.55, fade=0.01)
    save("enemy_shot", shot(), peak=0.6, fade=0.01)
    save("enemy_hit", hit(), peak=0.7, fade=0.01)
    save("beast_roar", roar(), peak=0.75, fade=0.02)
    save("beast_thud", thud(), peak=0.7, fade=0.01)
    print("ok")
