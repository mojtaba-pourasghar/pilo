#!/usr/bin/env python3
"""TASK_40 row 3: the bell mushroom's ring and the light blade's swish, synthesised (no recordings; our own work).
    python3 tools/audio/synth_blade.py   -> game_v4/audio/sfx/bell_ring.ogg, blade.ogg"""
import numpy as np
from synth_game_audio import t_, env, bell, noise, mix, save, sine

d = 2.2
t = t_(d)
wob = 1.0 + 0.25 * np.sin(2 * np.pi * 5.5 * t) * np.exp(-t * 1.2)            # the swing of the bell: the ring beats as it rocks
ring = mix((bell(392, d, 1.0) * wob, 0), (bell(392 * 2.0, d * 0.7, 0.45) * wob[:int(d * 0.7 * 44100)], 0), (bell(392 * 2.4, d * 0.5, 0.3), 0),
           (noise(0.05, 2000, 7000) * np.exp(-t_(0.05) * 60) * 0.4, 0))      # (the clapper's knock)
save("bell_ring", mix((ring, 0), (ring * 0.35, 0.42)), peak=0.6)

d = 0.32
t = t_(d)
sweep = noise(d, 900, 7000) * np.sin(np.pi * t / d) ** 2
shim = sine(1800 + 1400 * t / d, d, (1, 0.3)) * env(len(t), 0.02, 0.2) * 0.25
save("blade", mix((sweep * 0.8 + shim, 0), (bell(2637, 0.4, 0.3), 0.12)), peak=0.5)
print("ok")
