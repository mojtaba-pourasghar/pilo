#!/usr/bin/env python3
"""Step 110 (TASK_46): the sounds L3-A asks for that L2 did not make, synthesised from scratch with the same helpers as
synth_l2.py (numpy + scipy + ffmpeg, our own work, no recording, no third-party licence; logged in docs/audio/sound_sources.json).
Written to game_v4/audio/sfx/<name>.ogg.

    python3 tools/audio/synth_l3.py

Placeholder quality: a recording with the same file name replaces any of them (docs/audio/L3_SFX_NEEDED.md)."""
import numpy as np
from synth_l2 import t_, mix, bell, save, dec, noise, tone, sweep, swell, clicks, knock, rock, chime, growl  # noqa: F401


def build():
    s = {}
    # the way (OB31-OB36)
    s["splash_small"] = mix((swell(0.25, 400, 3500), 0.0), (clicks(0.35, 26, 1200, 6000, 120), 0.03), (sweep(700, 300, 0.2, 14) * 0.3, 0.02))
    s["rock_roll"] = mix((swell(1.1, 60, 600) * 1.1, 0.0), *[(rock(180 + 40 * (i % 4), 0.2) * 0.7, 0.1 + i * 0.12) for i in range(8)])
    # Brinelet (arena_l3_a): warnings (tele_) and blows (atk_) of its four attacks
    s["tele_glow"] = mix((sweep(300, 900, 0.7) * np.linspace(0.1, 1, int(44100 * 0.7)) * 0.5, 0.0), (swell(0.7, 1800, 6000) * 0.4, 0.0))
    s["atk_glow"] = mix((chime([880, 1175, 1568], 0.05, 0.8) * 0.7, 0.0), (swell(0.6, 2500, 8000) * 0.4, 0.0))
    s["tele_tail"] = mix((swell(0.8, 150, 1200), 0.0), (sweep(140, 260, 0.8) * 0.4, 0.0))
    s["atk_tail"] = mix((swell(0.3, 300, 2500), 0.0), (splash := swell(0.3, 600, 4000) * 0.8, 0.12), (tone(70, 0.3, 12), 0.1))
    s["tele_bubbles"] = mix(*[(sweep(400 + 90 * i, 900 + 120 * i, 0.08) * 0.5, 0.12 * i) for i in range(6)])
    s["atk_bubbles"] = mix(*[((noise(0.15, 500, 4000) * dec(0.15, 30) + tone(220 + 60 * i, 0.15, 25) * 0.5), 0.09 * i) for i in range(3)])
    s["tele_leap"] = mix((swell(1.0, 200, 1500) * 0.7, 0.0), (sweep(200, 500, 1.0) * np.linspace(0.05, 0.6, 44100), 0.0))
    s["atk_leap"] = mix((tone(55, 0.5, 7) * 1.1, 0.0), (swell(0.5, 300, 4000), 0.02), (clicks(0.5, 30, 800, 5000, 120), 0.05))
    return s


def main():
    for name, x in build().items():
        save(name, x, peak=0.75 if name.startswith("atk") else 0.62)
        print("sfx/%s.ogg" % name)


if __name__ == "__main__":
    main()
