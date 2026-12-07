#!/usr/bin/env python3
"""TASK_24: packs the level-1 art (after tools/cut_l1.py) into the game:
  art/l1/n/<name>.png            named pieces (the picks by number from art/l1/<sheet>/NN.png, see PICK)
  art/world/l1_<env>_L0/L3/L6    painted world layers from art_in/ch01/env (far = sky+far, mid = middle, near = foreground)
  art/ground/l1c_*, l1g_*        painted ground (colour / grey) built from the new kit
  data/l1_art.json               sizes, anchors and the pose clips used by scripts/l1/pose_view.gd
  python3 game_v4/tools/cut_l1.py && python3 game_v4/tools/pack_l1.py"""
import json, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
G = os.path.join(HERE, "..")
REPO = os.path.join(G, "..")
L1 = os.path.join(G, "art", "l1")
N = os.path.join(L1, "n")
os.makedirs(N, exist_ok=True)

# name -> (sheet, piece number)
PICK = {
    # grandfather: stealth / climb
    "gf_bush_0": ("gf_stealth", 0), "gf_bush_1": ("gf_stealth", 1),
    "gf_sneak_0": ("gf_stealth", 2), "gf_sneak_1": ("gf_stealth", 3), "gf_sneak_2": ("gf_stealth", 4), "gf_sneak_3": ("gf_stealth", 5),
    "gf_climb_0": ("gf_stealth", 6), "gf_climb_1": ("gf_stealth", 7), "gf_climb_2": ("gf_stealth", 8),
    "gf_swing_0": ("gf_stealth", 11), "gf_swing_1": ("gf_stealth", 12), "gf_leap": ("gf_stealth", 14), "gf_tumble": ("gf_stealth", 15),
    # slide / swim
    "gf_slide_0": ("gf_swim", 0), "gf_slide_1": ("gf_swim", 1), "gf_slide_2": ("gf_swim", 2),
    "gf_float_0": ("gf_swim", 3), "gf_float_1": ("gf_swim", 4),
    "gf_dive_0": ("gf_swim", 6), "gf_dive_1": ("gf_swim", 7),
    "gf_under_0": ("gf_swim", 8), "gf_under_1": ("gf_swim", 9), "gf_under_2": ("gf_swim", 10), "gf_under_3": ("gf_swim", 11),
    "gf_surface_0": ("gf_swim", 12), "gf_surface_1": ("gf_swim", 13),
    "gf_out_0": ("gf_swim", 14), "gf_out_1": ("gf_swim", 15), "gf_out_2": ("gf_swim", 16),
    # with the egg
    "gf_take_0": ("gf_egg", 0), "gf_take_1": ("gf_egg", 1), "gf_egg_stand": ("gf_egg", 2), "gf_egg_idle_0": ("gf_egg", 3), "gf_egg_idle_1": ("gf_egg", 4),
    "gf_egg_run_0": ("gf_egg", 5), "gf_egg_run_1": ("gf_egg", 6), "gf_egg_run_2": ("gf_egg", 7), "gf_egg_run_3": ("gf_egg", 8), "gf_egg_run_4": ("gf_egg", 9),
    "gf_egg_jump_0": ("gf_egg", 10), "gf_egg_jump_1": ("gf_egg", 11), "gf_egg_jump_2": ("gf_egg", 12), "gf_egg_jump_3": ("gf_egg", 13),
    "gf_egg_float": ("gf_egg", 14), "gf_egg_slide": ("gf_egg", 16),
    "gf_egg_swim_0": ("gf_egg", 19), "gf_egg_swim_1": ("gf_egg", 20), "gf_egg_swim_2": ("gf_egg", 21),
    "gf_nest_0": ("gf_egg", 22), "gf_nest_1": ("gf_egg", 23), "gf_nest_2": ("gf_egg", 24),
    "gf_build_0": ("gf_egg", 26), "gf_build_1": ("gf_egg", 27), "gf_build_2": ("gf_egg", 28),
    "gf_look": ("gf_egg", 25), "gf_blown": ("gf_egg", 32), "gf_joy_0": ("gf_egg", 33), "gf_joy_1": ("gf_egg", 34),
    # cloak
    "gf_cloak_0": ("gf_cloak", 0), "gf_cloak_1": ("gf_cloak", 1), "gf_cloak_2": ("gf_cloak", 2), "gf_cloak_3": ("gf_cloak", 3),
    "gf_cloak_4": ("gf_cloak", 4), "gf_cloak_5": ("gf_cloak", 5),
    "gf_cam_0": ("gf_cloak", 6), "gf_cam_1": ("gf_cloak", 7), "gf_cam_2": ("gf_cloak", 8),
    "gf_cloak_egg_0": ("gf_cloak", 9), "gf_cloak_egg_1": ("gf_cloak", 10),
    "gf_cloak_rise": ("gf_cloak", 11), "gf_cloak_stoop": ("gf_cloak", 12), "gf_cloak_walk": ("gf_cloak", 13), "gf_cloak_stand": ("gf_cloak", 14),
    "gf_cloak_bush_0": ("gf_cloak", 15), "gf_cloak_bush_1": ("gf_cloak", 16), "gf_seen_0": ("gf_cloak", 17), "gf_seen_1": ("gf_cloak", 18),
    # Arsam care
    "ar_creep_0": ("arsam_care", 0), "ar_creep_1": ("arsam_care", 1), "ar_creep_2": ("arsam_care", 2), "ar_creep_3": ("arsam_care", 3),
    "ar_show_0": ("arsam_care", 4), "ar_show_1": ("arsam_care", 5), "ar_show_2": ("arsam_care", 6),
    "ar_offer_0": ("arsam_care", 7), "ar_offer_1": ("arsam_care", 9), "ar_offer_2": ("arsam_care", 10),
    "ar_moss_0": ("arsam_care", 12), "ar_moss_1": ("arsam_care", 13), "ar_moss_2": ("arsam_care", 14),
    "ar_point": ("arsam_care", 15), "ar_tap_0": ("arsam_care", 16), "ar_tap_1": ("arsam_care", 17), "ar_hold": ("arsam_care", 18),
    "ar_think_0": ("arsam_care", 19), "ar_think_1": ("arsam_care", 20), "ar_idea": ("arsam_care", 21),
    "ar_laugh_0": ("arsam_care", 22), "ar_laugh_1": ("arsam_care", 23), "ar_cheer_0": ("arsam_care", 24), "ar_cheer_1": ("arsam_care", 25),
    # Pilo
    "pilo_hide_0": ("pilo", 0), "pilo_hide_1": ("pilo", 1), "pilo_hide_2": ("pilo", 2),
    "pilo_scared_0": ("pilo", 3), "pilo_scared_1": ("pilo", 4),
    "pilo_eat_0": ("pilo", 6), "pilo_eat_1": ("pilo", 7), "pilo_eat_2": ("pilo", 8), "pilo_eat_3": ("pilo", 9),
    "pilo_sleep_0": ("pilo", 10), "pilo_sleep_1": ("pilo", 11), "pilo_sleep_2": ("pilo", 12),
    "pilo_run_0": ("pilo", 13), "pilo_run_1": ("pilo", 14), "pilo_run_2": ("pilo", 15), "pilo_run_3": ("pilo", 16), "pilo_run_4": ("pilo", 17), "pilo_run_5": ("pilo", 18),
    "pilo_jump_0": ("pilo", 19), "pilo_jump_1": ("pilo", 20), "pilo_jump_2": ("pilo", 21),
    "pilo_fail_0": ("pilo", 22), "pilo_fail_1": ("pilo", 23), "pilo_try": ("pilo", 24),
    "pilo_ok_0": ("pilo", 25), "pilo_ok_1": ("pilo", 26), "pilo_ok_2": ("pilo", 27),
    "pilo_happy_0": ("pilo", 28), "pilo_happy_1": ("pilo", 29), "pilo_happy_2": ("pilo", 30),
    "pilo_follow_0": ("pilo", 36), "pilo_follow_1": ("pilo", 38),
    # stealth items
    "bush_a": ("stealth", 0), "bush_b": ("stealth", 1), "bush_wide": ("stealth", 2), "reeds": ("stealth", 8),
    "hide_ring": ("stealth", 9), "sentry_lamp": ("stealth", 10), "alert_mark": ("stealth", 11), "trap_open": ("stealth", 12), "trap_shut": ("stealth", 13), "rock_s": ("stealth", 14),
    # climb / slide
    "vine_a": ("climb", 2), "vine_b": ("climb", 3), "vine_c": ("climb", 0), "swing_rope": ("climb", 4),
    "branch_a": ("climb", 1), "branch_b": ("climb", 5), "branch_c": ("climb", 6),
    "spring_idle": ("climb", 7), "spring_hit": ("climb", 8),
    "slide_straight": ("climb", 9), "slide_curve": ("climb", 10), "slide_fork": ("climb", 11), "trunk_stub": ("climb", 12), "hook": ("climb", 13), "rope_bridge": ("climb", 14),
    # pond
    "bubble_big": ("pond", 1), "bubble_small": ("pond", 2), "smoke_fish_0": ("pond", 3), "smoke_fish_1": ("pond", 4),
    "light_shafts": ("pond", 5), "algae_a": ("pond", 6), "algae_b": ("pond", 7), "current_a": ("pond", 8), "current_b": ("pond", 9), "current_c": ("pond", 10),
    "egg_island": ("pond", 11), "step_stone_a": ("pond", 12), "lily_bud": ("pond", 13),
    # smoke
    "guard": ("smoke", 0), "smoke_wall": ("smoke", 1), "smoke_col_a": ("smoke", 3), "smoke_col_b": ("smoke", 4), "smoke_col_c": ("smoke", 5),
    "smoke_wisp_a": ("smoke", 6), "smoke_wisp_b": ("smoke", 7), "smoke_puff_a": ("smoke", 10), "smoke_puff_b": ("smoke", 11), "smoke_puff_c": ("smoke", 12), "fallen_branch": ("smoke", 13),
    # nest
    "tree_hollow": ("nest", 0), "moss": ("nest", 1), "sticks": ("nest", 2), "leaves": ("nest", 3),
    "nest_0": ("nest", 4), "nest_1": ("nest", 5), "nest_2": ("nest", 6), "nest_3": ("nest", 7), "berry_basket": ("nest", 8), "sign_clock": ("nest", 9),
    # cage
    "cage_a": ("cage", 2), "cage_b": ("cage", 3), "cage_open": ("cage", 4), "rope_end": ("cage", 0), "smoke_cloud": ("cage", 6),
    "pulley_up": ("cage", 8), "pulley_down": ("cage", 9), "log_side": ("cage", 10), "log_ramp": ("cage", 11),
    "lamp_off": ("cage", 12), "lamp_on": ("cage", 13), "cage_arrow": ("cage", 14), "stone_a": ("cage", 16), "stone_b": ("cage", 18),
    # food and home
    "berry_blue": ("food", 0), "berry_pink": ("food", 1), "berry_green": ("food", 2), "berry_gold": ("food", 3), "berry_bush": ("food", 4), "berry_branch": ("food", 5),
    "bowl": ("food", 6), "moss_pile": ("food", 7), "stick_pile": ("food", 8), "leaf_a": ("food", 10), "roof": ("food", 12),
    "house_0": ("food", 13), "house_1": ("food", 14), "house_2": ("food", 15), "house_3": ("food", 16), "bed": ("food", 17),
    # set pieces
    "old_tree": ("setp", 0), "stump_a": ("setp", 1), "stump_b": ("setp", 2), "stump_c": ("setp", 3), "fallen_trunk": ("setp", 4),
    "rock_a": ("setp", 5), "rock_b": ("setp", 6), "rock_c": ("setp", 7), "cliff_a": ("setp", 8), "cliff_b": ("setp", 9),
    "egg_nest_full": ("fox_egg", 0), "egg_crack": ("fox_egg", 1), "egg_burst": ("fox_egg", 3), "egg_hatch": ("fox_egg", 4), "egg_shells": ("fox_egg", 7), "egg_nest_empty": ("fox_egg", 8),
    # pickups
    "coin_0": ("pickups", 0), "coin_1": ("pickups", 1), "coin_2": ("pickups", 2), "heart": ("pickups", 4), "dew": ("pickups", 11), "key": ("pickups", 15), "berry_gold2": ("pickups", 16), "arrow_sign": ("pickups", 18),
    # fx
    "bub_0": ("bubble", 8), "bub_1": ("bubble", 0), "bub_pop": ("bubble", 12), "bub_splash": ("bubble", 19), "bub_trail": ("bubble", 10),
    "pf_ring_0": ("pilofx", 0), "pf_ring_1": ("pilofx", 1), "pf_ring_2": ("pilofx", 2), "pf_beam": ("pilofx", 13),
    "mush_red_off": ("pilofx", 14), "mush_red_on": ("pilofx", 15), "mush_blue_off": ("pilofx", 16), "mush_blue_on": ("pilofx", 17),
    "mush_pink_off": ("pilofx", 18), "mush_pink_on": ("pilofx", 19), "ledge_dark": ("pilofx", 20), "ledge_lit": ("pilofx", 21), "green_wave": ("pilofx", 22),
    "glow_a": ("pilofx", 26), "glow_b": ("pilofx", 23), "spark_a": ("pilofx", 11),
}


def load(sheet, k):
    return Image.open(os.path.join(L1, sheet, "%02d.png" % k)).convert("RGBA")


def trim_alpha(im, thr=12):
    a = np.asarray(im)[..., 3]
    ys, xs = np.where(a > thr)
    if len(xs) == 0:
        return im
    return im.crop((int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1))


def pieces():
    info = {}
    for name, (sheet, k) in PICK.items():
        try:
            im = trim_alpha(load(sheet, k))
        except FileNotFoundError:
            print("MISSING", name, sheet, k)
            continue
        im.save(os.path.join(N, name + ".png"))
        info[name] = [im.width, im.height]
    # the six swimming strokes on the surface are one strip: cut it into six equal frames
    strip = load("gf_swim", 5)
    sw = strip.width / 6.0
    for i in range(6):
        fr = trim_alpha(strip.crop((int(i * sw), 0, int((i + 1) * sw), strip.height)))
        fr.save(os.path.join(N, "gf_swimsurf_%d.png" % i))
        info["gf_swimsurf_%d" % i] = list(fr.size)
    # the golden egg alone (the owner's decision: the egg is golden everywhere): the egg of the full nest
    full = Image.open(os.path.join(N, "egg_nest_full.png")).convert("RGBA")
    box = (int(full.width * 0.27), 0, int(full.width * 0.73), int(full.height * 0.77))
    c = full.crop(box)
    yy, xx = np.mgrid[:c.height, :c.width]
    ell = ((yy - c.height * 0.5) / (c.height * 0.5)) ** 2 + ((xx - c.width * 0.5) / (c.width * 0.5)) ** 2 <= 1.0
    al = ndi.gaussian_filter(ell.astype(float), 1.5)
    arr = np.asarray(c).copy()
    arr[..., 3] = (arr[..., 3] * al).astype("uint8")
    egg = trim_alpha(Image.fromarray(arr, "RGBA"))
    egg.save(os.path.join(N, "egg_gold.png"))
    info["egg_gold"] = list(egg.size)
    # the lamp's cone alone (the right part of the sentry lamp picture)
    lamp = Image.open(os.path.join(N, "sentry_lamp.png"))
    cone = trim_alpha(lamp.crop((int(lamp.width * 0.22), 0, lamp.width, lamp.height)))
    cone.save(os.path.join(N, "lamp_cone.png"))
    info["lamp_cone"] = list(cone.size)
    long_branches(info)
    scene_pieces(info)
    return info


def long_branches(info):
    """Q55: the long logs and branches (art/v3/long_branches_v4, cut by tools/cut_parts_sheet.py) for the bridge and the upper routes."""
    V = os.path.join(G, "art", "v3", "long_branches_v4")
    def part(k):
        return trim_alpha(Image.open(os.path.join(V, "%02d.png" % k)).convert("RGBA"))
    def save(name, im):
        im.save(os.path.join(N, name + ".png"))
        info[name] = [im.width, im.height]
    save("log_moss", part(0))
    save("log_bark", part(1))
    leaf, tip = part(2), part(3)
    save("branch_leaf", leaf)
    save("branch_tip", tip)
    # the longest road in the air: the leafy branch and the thin one joined, the cut rings in the join faded into each other
    def fade(im, left, right):
        a = np.array(im).astype(float)
        if left:
            a[:, :left, 3] *= np.linspace(0.0, 1.0, left)[None, :]
        if right:
            a[:, -right:, 3] *= np.linspace(1.0, 0.0, right)[None, :]
        return Image.fromarray(a.clip(0, 255).astype("uint8"))
    tip2 = tip.resize((int(tip.width * 1.15), int(tip.height * 1.15)), Image.LANCZOS)
    a = fade(leaf.crop((0, 0, leaf.width - 34, leaf.height)), 0, 60)
    b = fade(tip2.crop((30, 0, tip2.width, tip2.height)), 60, 0)
    def wood(im, x):
        col = np.where(np.array(im)[:, x, 3] > 128)[0]
        return int(col.min()), int(col.max())
    ya, yb = wood(a, a.width - 45), wood(b, 45)
    dy = (ya[0] + ya[1]) // 2 - (yb[0] + yb[1]) // 2
    top = min(0, dy)
    out = Image.new("RGBA", (a.width + b.width - 60, max(a.height, b.height + dy) - top))
    out.alpha_composite(a, (0, -top))
    out.alpha_composite(b, (a.width - 60, dy - top))
    save("branch_long", trim_alpha(out))


def scene_pieces(info):
    """step 14: the lure lamp, the grabbing vine, the plank gate and the lever, straight from the V3 sheets."""
    V = os.path.join(G, "art", "v3")
    for name, sheet, k in [("lure_off", "l1_stealth_v3", 6), ("lure_on", "l1_stealth_v3", 5), ("snare_vine", "trunk_kit_v3", 7),
                           ("wood_gate", "l1_cage_v3", 0), ("lever_off", "l1_cage_v3", 9), ("lever_on", "l1_cage_v3", 10)]:
        a = np.array(Image.open(os.path.join(V, sheet, "%02d.png" % k)).convert("RGBA"))
        if name == "snare_vine":                     # white paper shut between the leaves
            rgb = a[..., :3].astype(int)
            white = (rgb.min(-1) >= 222) & (rgb.max(-1) - rgb.min(-1) <= 26)
            a[..., 3][ndi.binary_dilation(white, iterations=1) & (rgb.min(-1) >= 190)] = 0
        im = trim_alpha(Image.fromarray(a, "RGBA"))
        im.save(os.path.join(N, name + ".png"))
        info[name] = [im.width, im.height]


def white_edge_alpha(im, thr=236, big=1500):
    a = np.asarray(im.convert("RGBA")).copy()
    mn = a[..., :3].min(-1)
    white = mn >= thr
    lab, n = ndi.label(white)
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    sizes = ndi.sum(white, lab, index=np.arange(1, n + 1))
    bigs = {i + 1 for i, v in enumerate(sizes) if v > big}
    bg = np.isin(lab, list(edge | bigs))
    near = ndi.binary_dilation(bg, iterations=2) & ~bg
    soft = np.clip((255 - mn) / (255 - thr + 1e-6), 0, 1)
    alpha = np.where(bg, 0.0, np.where(near, soft, 1.0))
    inner = ndi.binary_erosion(~bg, iterations=3)
    idx = ndi.distance_transform_edt(~inner, return_distances=False, return_indices=True)
    fill = a[..., :3][idx[0], idx[1]]
    rgb = np.where(near[..., None], fill, a[..., :3])
    return Image.fromarray(np.dstack([rgb, (alpha * 255).astype("uint8")]), "RGBA")


def tileable(im, frac=0.2):
    a = np.asarray(im).astype(np.float32)
    w = a.shape[1]
    ov = int(w * frac)
    out = a[:, : w - ov].copy()
    r = np.linspace(0.0, 1.0, ov)[None, :, None]
    r = r * r * (3 - 2 * r)
    out[:, :ov] = a[:, w - ov:] * (1.0 - r) + a[:, :ov] * r
    return Image.fromarray(out.clip(0, 255).astype(np.uint8), im.mode)


def worlds():
    E = os.path.join(REPO, "art_in", "ch01", "env")
    W = os.path.join(G, "art", "world")
    def far(n):
        return Image.open(os.path.join(E, n + ".png")).convert("RGB")
    def layer(n):
        return white_edge_alpha(Image.open(os.path.join(E, n + ".png")))
    envs = {
        "l1_dawn": ("l1_dawn_far", "l1_dawn_mid", "l1_dawn_near"),
        "l1_trunk": ("l1_trunk_far", "l1_trunk_mid", "l1_trunk_near"),
        "l1_pond": ("l1_pond_far", "l1_pond_mid", "l1_pond_near"),
        "l1_under": ("l1_pond_under_far", None, "l1_pond_near"),
        "l1_garden": ("l1_garden_far", "l1_garden_mid", "l1_garden_near"),
        "l1_grey": ("l1_grey_far", "l1_grey_mid", "l1_grey_near"),
        "l1_cage": ("l1_cage_cave_far", "l1_cage_cave_mid", "l1_cage_cave_near"),
        "l1_dusk": ("l1_meadow_dusk_far", "l1_meadow_mid", "l1_meadow_near"),
        "l1_night": ("l1_meadow_night_far", "l1_meadow_mid", "l1_meadow_near"),
        "l1_mdawn": ("l1_meadow_dawn_far", "l1_meadow_mid", "l1_meadow_near"),
    }
    for env, (f, m, nr) in envs.items():
        tileable(far(f), 0.2).save(os.path.join(W, env + "_L0.png"))
        if m:
            tileable(layer(m), 0.2).save(os.path.join(W, env + "_L3.png"))
        tileable(layer(nr), 0.2).save(os.path.join(W, env + "_L6.png"))
        print("world", env)
    # the vertical trunk far picture (scene A4) is a tall strip: used as the L0 of l1_trunk's slide part
    Image.open(os.path.join(E, "l1_trunk_vertical_far.png")).convert("RGB").save(os.path.join(W, "l1_vtrunk_L0.png"))


def grounds():
    import build_ground as bg
    for era, lipk, stonek in (("l1c", (2, 1), (2, 1, 14)), ("l1g", (21, 20), (21, 20, 33))):
        pcs = {}
        for k in set(lipk) | set(stonek):
            pcs[k] = np.asarray(load("kit", k))
        bands = [bg.lip_band(pcs[k], 0.62) for k in lipk]
        bg.make_lip(bands).save(os.path.join(G, "art", "ground", era + "_lip.png"))
        stones = [pcs[k][int(pcs[k].shape[0] * 0.5):, :] for k in stonek]
        bg.make_rock(stones).save(os.path.join(G, "art", "ground", era + "_rock.png"))
        print("ground", era)


def cage_without_dog():
    """Q43 decision 2: the picture's dog-like creature is hidden: Pilo is drawn inside the cage (scripts/l1). Here the
    cage halves are kept as they are; the game draws smoke over the middle."""


if __name__ == "__main__":
    what = sys.argv[1:] or ["pieces", "worlds", "grounds"]
    info = {}
    if "pieces" in what:
        info = pieces()
        json.dump(info, open(os.path.join(G, "data", "l1_art.json"), "w"), indent=0)
        print(len(info), "pieces")
    if "worlds" in what:
        worlds()
    if "grounds" in what:
        grounds()
