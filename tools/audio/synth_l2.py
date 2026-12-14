#!/usr/bin/env python3
"""Step 108: the sounds of level 2 (bridge, weights, jobs, the two arenas), synthesised from scratch (numpy + scipy + ffmpeg, our own
work, no recording, no third-party licence; logged in docs/audio/sound_sources.json). Written to game_v4/audio/sfx/<name>.ogg.

    python3 tools/audio/synth_l2.py

Placeholder quality: a recording with the same file name replaces any of them (docs/audio/L2_SFX_NEEDED.md)."""
import sys
from pathlib import Path
import numpy as np
from scipy import signal
sys.path.insert(0, str(Path(__file__).resolve().parent))
from synth_game_audio import SR, t_, mix, bell, save  # noqa: E402

rng = np.random.default_rng(108)


def dec(d, k):
    return np.exp(-t_(d) * k)


def noise(d, lo, hi):
    return signal.sosfilt(signal.butter(2, [lo, hi], "band", fs=SR, output="sos"), rng.normal(size=int(SR * d)))


def tone(f, d, k):
    return np.sin(2 * np.pi * f * t_(d)) * dec(d, k)


def sweep(f0, f1, d, k=0.0):
    f = np.linspace(f0, f1, int(SR * d))
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * dec(d, k)


def swell(d, lo, hi):
    n = int(SR * d)
    return noise(d, lo, hi) * np.sin(np.linspace(0, np.pi, n)) ** 2


def clicks(d, n, lo, hi, k=250.0):
    o = np.zeros(int(SR * d))
    for _ in range(n):
        c = noise(0.012, lo, hi) * dec(0.012, k) * rng.uniform(0.35, 1.0)
        s = int(rng.uniform(0, d * 0.8) * SR)
        o[s:s + len(c)] += c[:len(o) - s]
    return o


def knock(f, d=0.22, k=22.0):                  # a hollow piece of wood struck
    return tone(f, d, k) + 0.5 * tone(f * 2.2, d, k * 1.6) + 0.5 * noise(d, 300, 2400) * dec(d, 60)


def rock(f, d=0.2):
    return noise(d, 1200, 5200) * dec(d, 60) * 0.8 + 0.5 * tone(f, d, 40) + 0.6 * tone(90, d, 24)


def chime(notes, step, d=0.5):
    return mix(*[(bell(f, d, 0.7), i * step) for i, f in enumerate(notes)])


def creak(d, f):
    t = t_(d)
    rough = 0.6 + 0.4 * np.sign(np.sin(2 * np.pi * (31 + 9 * np.sin(t * 7)) * t))
    return np.sin(2 * np.pi * np.cumsum(f + 40 * np.sin(t * 11)) / SR) * rough * np.sin(np.linspace(0, np.pi, len(t))) + 0.25 * noise(d, 600, 2000) * dec(d, 4)


def growl(d, f, k):
    t = t_(d)
    x = np.sign(np.sin(2 * np.pi * np.cumsum(f * (1.0 + 0.04 * np.sin(t * 34))) / SR))
    x = signal.sosfilt(signal.butter(2, 620, "low", fs=SR, output="sos"), x)
    return (x * 0.8 + 0.6 * noise(d, 120, 900)) * dec(d, k) * np.minimum(1.0, t * 14.0)


def flow_loop(d=4.0):                          # running water; built in the frequency domain so it joins with itself
    n = int(SR * d)
    f = np.fft.rfftfreq(n, 1.0 / SR)
    shape = np.exp(-((np.log(np.maximum(f, 1.0)) - np.log(700.0)) ** 2) / 1.3)
    x = np.fft.irfft(shape * np.exp(1j * rng.uniform(0, 2 * np.pi, len(f))), n)
    x /= np.abs(x).max()
    for _ in range(46):                        # small gurgles, wrapped round the end
        g = sweep(rng.uniform(350, 700), rng.uniform(800, 1500), 0.07) * np.sin(np.linspace(0, np.pi, int(SR * 0.07))) * rng.uniform(0.1, 0.35)
        s = rng.integers(0, n)
        x[(np.arange(len(g)) + s) % n] += g
    return x


def build():
    s = {}
    # the jobs and the weights
    s["wrong_wedge"] = mix((knock(150, 0.18), 0.0), (sweep(320, 140, 0.28, 8), 0.05), (clicks(0.3, 14, 2500, 7000), 0.02))
    s["deny"] = mix((tone(240, 0.12, 14), 0.0), (tone(190, 0.18, 12), 0.11))
    s["gate_fall"] = mix((growl(0.5, 55, 6) * 0.4, 0.0), *[(rock(160 + 30 * (i % 3), 0.25) * (1.0 - i * 0.1), 0.05 + i * 0.09) for i in range(7)])
    s["hollow_drum"] = mix((knock(120, 0.45, 9), 0.0), (knock(118, 0.45, 9) * 0.7, 0.28), (knock(122, 0.5, 8) * 0.6, 0.56))
    s["stone_take"] = mix((rock(700, 0.1), 0.0), (rock(880, 0.12) * 0.7, 0.08))
    s["stone_pan"] = mix((rock(520, 0.2), 0.0), (bell(392, 0.5, 0.25), 0.02), (creak(0.3, 210) * 0.25, 0.08))
    s["basket_tip"] = mix((creak(0.4, 190) * 0.6, 0.0), *[(rock(380 + 60 * i, 0.18), 0.22 + 0.08 * i) for i in range(4)])
    s["log_creak"] = creak(0.55, 170)
    s["log_break"] = mix((noise(0.25, 500, 5000) * dec(0.25, 24), 0.0), (knock(95, 0.4, 10), 0.01), (clicks(0.5, 30, 800, 4000, 160) * 0.8, 0.05))
    s["collapse"] = mix((swell(0.9, 60, 500) * 1.2, 0.0), *[(knock(80 + 14 * i, 0.3, 12), 0.08 + 0.13 * i) for i in range(5)], (clicks(0.9, 45, 600, 3800, 130), 0.05))
    s["rope_cut"] = mix((noise(0.07, 2500, 9000) * dec(0.07, 50), 0.0), (sweep(900, 180, 0.3, 11) * 0.6, 0.02))
    s["sling"] = mix((swell(0.22, 500, 3200), 0.0), (noise(0.06, 1500, 8000) * dec(0.06, 60), 0.2), (sweep(500, 220, 0.2, 14) * 0.5, 0.21))
    s["wood_work"] = mix((knock(230), 0.0), (knock(205), 0.18), (knock(250, 0.3, 16), 0.36))
    s["wedge_hammer"] = mix((knock(170), 0.0), (rock(300, 0.2) * 0.8, 0.01), (knock(160), 0.24), (rock(280, 0.2), 0.25), (bell(262, 0.6, 0.3), 0.27))
    s["lever_pull"] = mix((creak(0.3, 260) * 0.5, 0.0), (rock(240, 0.2), 0.27), (clicks(0.2, 8, 1500, 5000), 0.05))
    s["lamp_on"] = mix((swell(0.35, 600, 4000) * 0.7, 0.0), (chime([659, 880], 0.09, 0.45) * 0.5, 0.12))
    s["switch_role"] = chime([523, 784], 0.08, 0.35)
    s["piece_found"] = chime([659, 784, 988, 1319], 0.09, 0.6)
    # the guardian and the arena
    s["arena_in"] = mix((swell(0.7, 100, 900), 0.0), (growl(0.7, 72, 3.5) * 0.7, 0.25))
    s["boss_roar"] = growl(0.95, 88, 2.6)
    s["boss_stagger"] = mix((growl(0.45, 130, 6) * 0.7, 0.0), (rock(150, 0.3), 0.0), (chime([988, 740], 0.07, 0.3) * 0.4, 0.05))
    s["boss_free"] = mix((swell(0.8, 900, 5000) * 0.5, 0.0), (chime([523, 659, 784, 1047], 0.13, 0.9), 0.15))
    s["tele_push"] = mix((sweep(110, 210, 0.5) * np.linspace(0.1, 1, int(SR * 0.5)), 0.0), (clicks(0.5, 18, 1500, 6000) * 0.7, 0.05))
    s["tele_spin"] = swell(0.7, 250, 2200) * (0.55 + 0.45 * np.sin(2 * np.pi * np.linspace(3, 12, int(SR * 0.7)) * t_(0.7)))
    s["tele_slam"] = mix((sweep(180, 320, 0.45) * np.linspace(0.1, 1, int(SR * 0.45)), 0.0), (creak(0.45, 120) * 0.5, 0.0))
    s["tele_shards"] = mix((clicks(0.6, 40, 2500, 8000, 200), 0.0), (sweep(400, 700, 0.6) * 0.3, 0.0))
    s["tele_reflect"] = mix((chime([784, 1175], 0.12, 0.7), 0.0), (swell(0.6, 2000, 7000) * 0.35, 0.0))
    s["atk_push"] = mix((swell(0.25, 200, 1800), 0.0), (rock(130, 0.35), 0.1), (tone(60, 0.35, 10), 0.1))
    s["atk_spin"] = mix((swell(0.45, 300, 3500), 0.0), (rock(200, 0.2) * 0.6, 0.22))
    s["atk_slam"] = mix((tone(52, 0.45, 7) * 1.2, 0.0), (rock(110, 0.3), 0.0), (clicks(0.4, 20, 800, 4000), 0.04))
    s["atk_shards"] = mix(*[(rock(900 + 130 * i, 0.12) * 0.7, 0.035 * i) for i in range(6)], (swell(0.25, 1500, 7000) * 0.5, 0.0))
    s["atk_reflect"] = mix((bell(988, 0.6, 0.8), 0.0), (noise(0.1, 2000, 8000) * dec(0.1, 40), 0.0))
    s["shield_spark"] = mix((rock(1400, 0.12), 0.0), (bell(1319, 0.45, 0.5), 0.01), (clicks(0.25, 16, 3000, 9000), 0.02))
    s["quorin_flash"] = mix((swell(0.18, 2500, 9000) * 0.6, 0.0), (chime([1175, 1568], 0.05, 0.35), 0.06))
    s["arrow_hit"] = mix((knock(320, 0.12, 40), 0.0), (noise(0.06, 2000, 7000) * dec(0.06, 70), 0.0))
    return s


def main():
    for name, x in build().items():
        save(name, x, peak=0.75 if name.startswith(("atk", "boss", "collapse", "gate")) else 0.62)
        print("sfx/%s.ogg" % name)
    save("water_flow_loop", flow_loop(), peak=0.5, fade=0.0005)
    print("sfx/water_flow_loop.ogg")


if __name__ == "__main__":
    main()
