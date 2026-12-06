#!/usr/bin/env python3
"""TASK_22: names the pieces of the pickup / fox fx / egg / setpiece / ambient / weather sheets and copies them to
game_v4/art/ch01_items/<group>/<name>.png (slice_sheet.py reading order, dil 4 unless noted). Writes
docs/screens/task22/items/<group>.jpg (a labelled contact sheet) and data/ch01_items_index.json (group -> name -> file, source piece)."""
import json, os, sys
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import slice_sheet
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "game_v4", "art", "ch01_items"); SHEETS = os.path.join(ROOT, "docs", "screens", "task22", "items")
os.makedirs(SHEETS, exist_ok=True)
G = {
 "pickups": ("ui/pickups_v4", 4, {"coin_front": 0, "coin_side": 1, "heart": 2, "dew_drop": 3, "shield_bubble": 4, "arrows_bundle": 5, "key_blue": 6, "key_orange": 7, "sparkle": 8}),
 "fox_fx": ("fx/fox_fx_v1", 4, {"burst_a": 0, "swoosh": 1, "orb_glow": 2, "ring_swirl": 4, "ring_sparks": 6, "burst_b": 8, "bubble": 11, "dome": 12, "leaf_slash": 13,
                                "spark_a": 3, "spark_b": 5, "spark_c": 7, "spark_d": 9, "spark_e": 10, "spark_f": 14, "spark_g": 15}),
 "fox_egg": ("items/fox_egg_v1", 4, {"egg": 0, "egg_cracked": 1, "egg_rays": 2, "egg_hatching": 3, "egg_halves": 4, "sparkle_a": 5, "sparkle_b": 6, "nest_empty": 7}),
 "waterfall": ("items/setpiece_waterfall_v1", 4, {"fall_full": 0, "fall_mid": 1, "fall_low": 2, "lever_up": 3, "lever_down": 4}),
 "waterfall_side": ("items/setpiece_waterfall_side_v1", 4, {"lever_up": 0, "lever_down": 1, "basin_dry": 2, "gate_open": 3, "basin_water": 4, "gate_closed": 5, "ramp_water": 6, "block": 7}),
 "rootcave": ("items/setpiece_rootcave_v1", 4, {"arch_wide": 0, "arch_narrow": 1, "rune_totem": 2, "roots_hang_a": 3, "roots_hang_b": 4, "door_closed": 5, "door_open": 6,
                                                  "lamp_mushroom": 7, "stalactites": 8, "crystal_a": 9, "crystal_b": 10, "crystal_c": 11, "crystal_d": 12, "crystal_e": 13}),
 "giant_tree": ("items/setpiece_giant_tree_v1", 4, {"log_curved": 0, "tree_door": 1, "log_straight": 2, "vine_thin_a": 3, "vine_thin_b": 4, "vine_thick": 5, "vine_twist": 6, "rope_swing": 7,
                                                    "bud": 8, "bud_half": 9, "flower_open": 10, "petal_a": 11, "petal_b": 12, "petal_c": 13, "petal_d": 14, "petal_e": 15, "petal_f": 16,
                                                    "petal_g": 17, "petal_h": 18, "sapling_dry": 19, "sapling_leafy": 20, "float_island_a": 21, "float_island_b": 22, "float_island_c": 23}),
 "mushroom_valley": ("items/setpiece_mushroom_valley_v1", 4, {"spring_s": 0, "spring_m": 1, "spring_l": 2, "spring_wide": 3, "glow_pair_red_blue": 4, "glow_pair_green_purple": 5,
                                                              "bracket_platform": 6, "glow_yellow": 7}),
 "hidden_garden": ("items/setpiece_hidden_garden_v1", 4, {"ivy_wall": 0, "arch_garden": 1, "rune_sun": 2, "rune_moon": 3, "rune_lotus": 4, "orb_a": 6, "orb_b": 8, "orb_c": 10,
                                                           "fountain": 11, "mosaic_floor": 23, "lantern": 24, "firefly_a": 17, "firefly_b": 19, "firefly_c": 22, "firefly_d": 25,
                                                           "firefly_e": 26, "firefly_f": 18, "firefly_g": 21, "firefly_h": 27, "firefly_i": 29, "firefly_j": 30}),
 "guardian_lair_side": ("items/setpiece_guardian_lair_side_v1", 4, {"platform_runes": 0, "obelisk_dim": 1, "obelisk_mid": 2, "obelisk_lit": 3, "stone_a": 4, "stone_pair": 5, "stone_c": 6, "stone_d": 7,
                                                                   "thorn_wall": 8, "thorn_left": 9, "thorn_right": 10, "heart_empty": 12, "heart_lit": 13}),
 "ambient": ("fx/ambient_creatures_v1", 4, {"bird_sit": 0, "bird_fly": 1, "butterfly_a": 2, "butterfly_b": 3, "firefly_sit": 4, "firefly_fly": 5, "frog_sit": 6, "frog_jump": 7,
                                           "lizard_a": 8, "lizard_b": 9, "snail_a": 10, "snail_b": 11, "squirrel_sit": 12, "squirrel_run": 13, "bat_a": 14, "bat_b": 15}),
 "weather": ("fx/weather_hazards_v1", 4, dict({"wind_s": 32, "wind_m": 33, "wind_l": 34, "cloud": 40, "leaf_a": 29, "leaf_b": 30, "leaf_c": 31, "leaf_d": 35, "leaf_e": 36, "leaf_f": 38, "leaf_g": 39},
                                                **{"rain_%02d" % i: i for i in range(0, 29)})),
 "hazards": ("fx/weather_hazards_b_v1", 4, {"boulder_a": 0, "boulder_b": 1, "boulder_c": 2, "boulder_d": 3, "spike_trap": 4, "web_branch": 5, "stone_slab": 6, "mud_slick": 7,
                                           "plank": 8, "cloud_platform": 9, "plank_broken": 10, "plank_chunk": 11, "ice_floe": 12}),
}
idx = {}
for g, (sheet, dil, names) in G.items():
    tmp = os.path.join("/tmp", "exp_" + g)
    res = slice_sheet.run(os.path.join(ROOT, "art_proc", "ch01", sheet + ".png"), tmp, dil, 300)
    os.makedirs(os.path.join(OUT, g), exist_ok=True)
    cells = []
    idx[g] = {}
    for nm, i in names.items():
        if i >= len(res):
            print("MISSING", g, nm, i); continue
        im = Image.open(os.path.join(tmp, res[i][0])).convert("RGBA")
        im.save(os.path.join(OUT, g, nm + ".png"))
        idx[g][nm] = {"file": "res://art/ch01_items/%s/%s.png" % (g, nm), "size": list(im.size), "source": "%s#%02d" % (sheet, i)}
        cells.append((nm, im))
    cell = 130; cols = 8; rows = (len(cells) + cols - 1) // cols
    sh = Image.new("RGBA", (cols * (cell + 6), rows * (cell + 20)), (96, 120, 140, 255)); d = ImageDraw.Draw(sh)
    for k, (nm, im) in enumerate(cells):
        t = im.copy(); t.thumbnail((cell, cell)); x, y = (k % cols) * (cell + 6), (k // cols) * (cell + 20)
        sh.alpha_composite(t, (x + (cell - t.width) // 2, y + (cell - t.height) // 2)); d.text((x + 2, y + cell + 4), nm[:20], fill=(255, 255, 200, 255))
    sh.convert("RGB").save(os.path.join(SHEETS, g + ".jpg"), quality=85)
    print(g, len(idx[g]), "of", len(res), "pieces named")
json.dump(idx, open(os.path.join(ROOT, "game_v4", "data", "ch01_items_index.json"), "w", encoding="utf-8"), indent=1)
