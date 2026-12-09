#!/usr/bin/env python3
"""Sound effects and the two music loops of «نگهبانان زمان», synthesised from scratch (numpy + ffmpeg): no recordings, no third-party
material, so no licence is attached (docs/audio/sound_sources.json says so). Written to game_v4/audio/sfx and game_v4/audio/music.

    python3 tools/audio/synth_game_audio.py

Placeholder-quality by design: a human sound designer can replace any file with the same name (the code only loads names).
"""
import subprocess
from pathlib import Path
import numpy as np
from scipy import signal

SR = 44100
OUT = Path(__file__).resolve().parents[2] / "game_v4" / "audio"
rng = np.random.default_rng(7)


def t_(d):
    return np.arange(int(SR * d)) / SR


def env(n, a=0.005, r=0.1, curve=3.0):
    e = np.ones(n)
    na = max(int(a * SR), 1)
    e[:na] = np.linspace(0, 1, na)
    nr = max(int(r * SR), 1)
    e[-nr:] *= np.linspace(1, 0, nr) ** curve
    return e


def sine(f, d, harm=(1.0,)):
    t = t_(d)
    f = np.broadcast_to(f, t.shape) if np.ndim(f) == 0 else f
    ph = 2 * np.pi * np.cumsum(f) / SR
    return sum(h * np.sin(ph * (i + 1)) for i, h in enumerate(harm))


def bell(f, d, amp=1.0):
    t = t_(d)
    x = np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 14) + 0.25 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 28)
    return amp * x * np.exp(-t * (5.0 / d)) * env(len(t), 0.002, 0.03, 1.0)


def noise(d, lo=None, hi=None):
    x = rng.normal(size=int(SR * d))
    if lo and hi:
        b = signal.butter(2, [lo, hi], "band", fs=SR, output="sos")
    elif hi:
        b = signal.butter(2, hi, "low", fs=SR, output="sos")
    elif lo:
        b = signal.butter(2, lo, "high", fs=SR, output="sos")
    else:
        return x
    return signal.sosfilt(b, x)


def mix(*parts, n=None):
    n = n or max(len(p[0]) + int(p[1] * SR) for p in parts)
    o = np.zeros(n)
    for x, at in parts:
        s = int(at * SR)
        o[s:s + len(x)] += x[:max(0, n - s)]
    return o


def save(name, x, sub="sfx", peak=0.7, fade=0.004):
    x = x / (np.abs(x).max() + 1e-9) * peak
    n = int(fade * SR)
    x[:n] *= np.linspace(0, 1, n)
    x[-n:] *= np.linspace(1, 0, n)
    pcm = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
    OUT.joinpath(sub).mkdir(parents=True, exist_ok=True)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4",
                    str(OUT / sub / (name + ".ogg"))], input=pcm, check=True)


def sfx():
    for i in range(3):                                   # footsteps (three variants, grass-soft)
        d = 0.11
        x = noise(d, hi=900 + 300 * i) * np.exp(-t_(d) * 38) * 0.9 + sine(95 + 12 * i, d) * np.exp(-t_(d) * 45) * 0.8
        save("step_%d" % i, x, peak=0.45)
    t = t_(0.2)
    save("jump", sine(280 + 700 * t / 0.2, 0.2, (1, 0.3)) * env(len(t), 0.004, 0.12) + 0.12 * noise(0.2, 1500, 5000) * env(len(t)), peak=0.5)
    d = 0.22
    save("land", sine(110, d) * np.exp(-t_(d) * 22) + 0.5 * noise(d, hi=1200) * np.exp(-t_(d) * 26), peak=0.6)
    save("coin", mix((bell(1318, 0.12), 0), (bell(1760, 0.3), 0.07)), peak=0.55)
    save("heart", mix((bell(523, 0.5), 0), (bell(659, 0.5), 0.1), (bell(784, 0.6), 0.2)), peak=0.55)
    d = 0.14
    save("dew", sine(900 + 500 * t_(d) / d, d) * np.exp(-t_(d) * 24), peak=0.4)
    save("diamond", mix((bell(2093, 0.5), 0), (bell(2637, 0.5), 0.07), (bell(3136, 0.6), 0.14), (bell(4186, 0.5), 0.22)), peak=0.5)
    save("key", mix((bell(880, 0.5), 0), (bell(1175, 0.7), 0.12), (noise(0.5, 4000, 9000) * np.exp(-t_(0.5) * 8) * 0.12, 0.1)), peak=0.55)
    d = 0.22
    tw = sine(190, d, (1, 0.6, 0.3)) * np.exp(-t_(d) * 14)
    save("arrow", noise(d, 1200, 6000) * np.sin(np.pi * t_(d) / d) ** 2 * 0.6 + tw * 0.6, peak=0.5)
    d = 0.2
    save("hit", sine(150, d) * np.exp(-t_(d) * 20) + 0.7 * noise(d, hi=3000) * np.exp(-t_(d) * 30), peak=0.65)
    d = 0.38
    t = t_(d)
    f = 430 - 190 * t / d + 14 * np.sin(2 * np.pi * 9 * t)                     # a short falling "uh" (no blood: a soft startled voice)
    voice = sine(f, d, (1, 0.55, 0.35, 0.2)) * env(len(t), 0.01, 0.18)
    save("hurt", signal.sosfilt(signal.butter(2, [350, 2400], "band", fs=SR, output="sos"), voice), peak=0.55)
    d = 0.6
    t = t_(d)
    sw = sine(500 + 1100 * (t / d) ** 1.4, d, (1, 0.25)) * env(len(t), 0.01, 0.4)
    save("free", mix((sw * 0.6, 0), (bell(1568, 0.4), 0.25), (bell(2093, 0.4), 0.33)), peak=0.55)
    d = 0.15
    t = t_(d)
    chirp = sine(900 + 600 * np.sin(np.pi * t / d), d, (1, 0.4, 0.2)) * env(len(t), 0.005, 0.07)
    save("fox", mix((chirp, 0), (chirp * 0.8, 0.19)), peak=0.45)
    d = 0.05
    save("click", sine(1900, d) * np.exp(-t_(d) * 90) + 0.3 * noise(d, 3000) * np.exp(-t_(d) * 120), peak=0.4)
    save("star", mix((bell(1568, 0.6), 0), (bell(2349, 0.5), 0.06)), peak=0.55)
    notes = [523, 659, 784, 1047]
    save("win", mix(*[(bell(f, 0.9, 1.0 - 0.1 * i), 0.16 * i) for i, f in enumerate(notes)], (bell(1319, 1.2), 0.64)), peak=0.6)
    d = 0.6
    t = t_(d)
    save("gate", mix((sine(110 + 40 * t / d, d, (1, 0.5, 0.3)) * env(len(t), 0.02, 0.4) * 0.5, 0), (bell(784, 0.5), 0.3), (bell(1047, 0.6), 0.4)), peak=0.5)


def tick():                                              # a clock far across the water: tick (high), tock (low), a soft echo
    out = np.zeros(int(SR * 4.0))
    for i in range(8):
        f = 1500 if i % 2 == 0 else 1050
        t = t_(0.12)
        a = (np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 2.7 * t)) * np.exp(-t * 60) + rng.normal(size=len(t)) * np.exp(-t * 220) * 0.6
        s = int(i * 0.5 * SR)
        out[s:s + len(a)] += a * (0.8 if i % 2 == 0 else 0.65)
    out = np.convolve(out, np.ones(6) / 6, "same")
    d = int(0.18 * SR)
    echo = np.zeros_like(out)
    echo[d:] = out[:-d] * 0.3
    save("tick", out + echo, peak=0.6)


def pluck(f, d=1.2, amp=1.0):
    t = t_(d)
    x = (np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * f * 2 * t) * np.exp(-t * 9) + 0.15 * np.sin(2 * np.pi * f * 3 * t) * np.exp(-t * 14))
    return amp * x * np.exp(-t * 3.2) * env(len(t), 0.004, 0.05, 1.0)


def pad(f, d, amp=0.3):
    t = t_(d)
    x = sum(np.sin(2 * np.pi * f * k * t + k) / k for k in (1, 2, 3)) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.11 * t + 1)) * 0.5
    return amp * x * env(len(t), 0.6, 0.6, 1.0)


def music(name, bpm, bars, chords, melody, arp=False, vol=0.5):
    beat = 60.0 / bpm
    total = bars * 4 * beat
    n = int(SR * total)
    o = np.zeros(n + SR * 3)
    for bar in range(bars):
        ch = chords[bar % len(chords)]
        at = bar * 4 * beat
        for i, f in enumerate(ch):
            p = pad(f / 2, 4 * beat + 0.8, 0.22)
            s = int(at * SR)
            o[s:s + len(p)] += p
        if arp:
            for k in range(8):
                f = ch[k % len(ch)] * (2 if k % 4 < 2 else 1)
                p = pluck(f, 0.7, 0.35)
                s = int((at + k * beat / 2) * SR)
                o[s:s + len(p)] += p
    for (b, f, d) in melody:
        p = pluck(f, d * beat + 0.6, 0.6)
        s = int(b * beat * SR)
        o[s:s + len(p)] += p
    tail = o[n:]
    x = o[:n].copy()
    x[:len(tail)] += tail                                  # wrap the ring-out over the start: a seamless loop
    verb = signal.fftconvolve(x, np.exp(-t_(1.2) * 4) * rng.normal(size=int(SR * 1.2)) * 0.02)[:n]
    x = x + 0.35 * verb
    save(name, x, sub="music", peak=vol, fade=0.0005)


def musics():
    C, D, E, G, A = 261.63, 293.66, 329.63, 392.0, 440.0
    ch_menu = [(C, E, G), (A / 2, C, E), (C * 1.335, A, C * 2), (G / 2, D, G)]
    mel = [(0, G * 2, 2), (2.5, E * 2, 1.5), (4, D * 2, 2), (8, C * 2, 1), (9, D * 2, 1), (10, E * 2, 2), (14, G * 2, 2), (16, A * 2, 2), (18.5, G * 2, 1.5),
           (20, E * 2, 3), (24, D * 2, 2), (26, C * 2, 2), (28, E * 2, 2), (30.5, D * 2, 1.5)]
    music("menu", 72, 8, ch_menu, mel)
    mel2 = [(0, E * 2, 1), (1, G * 2, 1), (2, A * 2, 2), (4, G * 2, 1), (5, E * 2, 1), (6, D * 2, 2), (8, C * 2, 1), (9, E * 2, 1), (10, G * 2, 2), (12, A * 2, 1), (13, G * 2, 1), (14, E * 2, 2),
            (16, D * 2, 2), (18, E * 2, 2), (20, G * 2, 2), (22, A * 2, 2), (24, G * 2, 1), (25, E * 2, 1), (26, D * 2, 2), (28, C * 2, 4)]
    music("level", 96, 8, ch_menu, mel2, arp=True, vol=0.42)


if __name__ == "__main__":       # (importable: tools/audio/synth_surfaces.py uses its helpers)
    sfx()
    tick()
    musics()
    print("ok")
