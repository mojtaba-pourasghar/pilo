#!/usr/bin/env python3
"""TASK L3: writes data/levels/ch01_l3_a.json, ch01_l3_b.json, ch01_l3_b_nodeed.json from the design in docs/CHAPTER_01_ROUTE_DESIGN.md
section 3 / 12 / 13. Run it after changing the numbers here (the JSON files are generated; the geometry lives in this file)."""
import json, os, math
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "levels")


class Level:
    def __init__(self):
        self.ground = []        # runs: list of pts or {"pts","depth"}
        self.main = []          # pts lists the main route walks on (for gy())
        self.props = []
        self.dew = []
        self.pick = []

    def run(self, pts, depth=None, main=True):
        self.ground.append(pts if depth is None else {"pts": pts, "depth": depth})
        if main:
            self.main.append(pts)

    def gy(self, x):
        for pts in self.main:
            for a, b in zip(pts, pts[1:]):
                if a[0] <= x <= b[0]:
                    return a[1] + (b[1] - a[1]) * (x - a[0]) / max(b[0] - a[0], 1)
        return None

    def dew_on(self, x0, x1, dy=-80, step=110):
        pts = []
        x = x0
        while x <= x1:
            y = self.gy(x)
            if y is not None:
                pts.append([round(x), round(y + dy)])
            x += step
        if len(pts) >= 2:
            self.dew.append([pts, step])

    def dew_arc(self, x0, x1, peak=150):
        ya, yb = self.gy(x0), self.gy(x1)
        pts = []
        for i in range(6):
            t = i / 5
            x = x0 + (x1 - x0) * t
            y = ya + (yb - ya) * t - 70 - peak * math.sin(math.pi * t)
            pts.append([round(x), round(y)])
        self.dew.append([pts, 90])

    def coins(self, xs, dy=-200):
        for x in xs:
            y = self.gy(x)
            if y is not None:
                self.pick.append({"type": "pickup", "kind": "coin", "x": x, "y": round(y + dy)})


A_OLD = [("props/envA_old/p18", 200), ("props/envA_old/p24", 150), ("props/envA_old/p30", 130), ("props/envA_old/p12", 120),
         ("props/envA_old/p27", 110), ("props/envA_old/p14", 110), ("props/envA_old/p25", 110), ("props/envA_old/p31", 120)]
A_NEW = [("props/envA_new/p12", 170), ("props/envA_new/p19", 150), ("props/envA_new/p24", 130), ("props/envA_new/p26", 110),
         ("props/envA_new/p11", 260), ("props/envA_new/p18", 90), ("props/envA_new/p17", 120), ("props/envA_new/p20", 120)]
B_ENV = [("props/envB/p18", 170), ("props/envB/p19", 180), ("props/envB/p21", 300), ("props/envB/p11", 420), ("props/envB/p15", 230)]
C_ENV = [("props/envC/p05", 220)]


def scatter(L, spans, art, y_of, step=640, flip0=False):
    """deco props along `spans` [(x0,x1)]: one every `step` px, cycling the art list."""
    i = 0
    for x0, x1 in spans:
        x = x0
        while x < x1:
            y = L.gy(x)
            if y is not None:
                a, h = art[i % len(art)]
                L.props.append({"type": "deco", "art": a, "x": round(x), "y": round(y + y_of), "h": h, "flip": bool((i + flip0) % 2)})
                i += 1
            x += step


def life_open(L, spans, mist_col, ray_col):
    for x0, x1 in spans:
        y = L.gy((x0 + x1) // 2) or 900
        L.props.append({"type": "life", "kind": "mist", "x": x0 + 800, "y": round(y - 40), "w": 1500, "thick": 100, "color": mist_col})
        x = x0 + 400
        while x < x1:
            L.props.append({"type": "life", "kind": "rays", "x": round(x), "y": 100, "h": 800, "w": 180, "color": ray_col})
            x += 1800
        L.props.append({"type": "life", "kind": "butterflies", "x": (x0 + x1) // 2, "y": round(y - 40), "r": 240, "n": 4, "color": [1.0, 0.85, 0.5]})


def life_cave(L, x0, x1, floor_y_fn, colors=([0.35, 0.9, 0.85], [0.9, 0.5, 0.95])):
    x = x0
    k = 0
    while x < x1:
        y = floor_y_fn(x)
        if y is not None:
            L.props.append({"type": "life", "kind": "glow_flower", "x": round(x), "y": round(y), "color": colors[k % 2]})
            L.props.append({"type": "hang_root", "x": round(x + 200), "y": round(y - 420), "h": 1100})
            if k % 2 == 0:
                L.props.append({"type": "life", "kind": "drip", "x": round(x + 330), "y": round(y - 330), "h": 300})
        x += 520
        k += 1


def finish(L, d, name):
    d["ground"] = L.ground
    d["props"] = L.props + L.pick
    d["dew_paths"] = L.dew
    with open(os.path.join(OUT, name + ".json"), "w", encoding="utf-8") as f:
        json.dump(d, f, ensure_ascii=False)


# =================================================================== A
def make_a():
    L = Level()
    # S0 meadow up to the rock shelf
    L.run([[-400, 900], [600, 900], [900, 880], [1250, 830], [1560, 830]])
    # S1 wet stepping stones beside the fall (each a short run); the stream bed below catches a missed jump (no heart)
    for a, b, y in [(1700, 1960, 830), (2190, 2440, 810), (2670, 2920, 830), (3140, 3440, 850)]:
        L.run([[a, y], [b, y]], depth=150)
    L.run([[1560, 1030], [2000, 1030], [3300, 1030], [3600, 900]], depth=120, main=False)       # stream bed = the LOWER way
    # S2..S3 work area, then the curtain channel
    L.run([[3600, 900], [4000, 900], [4500, 900], [4800, 880], [5400, 880], [5650, 960], [6050, 960], [6300, 880], [6700, 880], [7000, 880]], depth=200)
    # S4 pond: leaves; right bank
    L.run([[7900, 880], [8500, 880], [8800, 900], [9100, 1000], [9400, 1110], [9900, 1110], [10200, 1010], [10400, 940],
           [11000, 940], [11300, 880], [12000, 880], [12900, 880]], depth=200)
    props = L.props
    # wet rocks on the stones (+ a warning rain stretch), a thin side fall
    for a, b, y in [(1700, 1960, 830), (2190, 2440, 810), (2670, 2920, 830), (3140, 3440, 850)]:
        props.append({"type": "wetrock", "x0": a, "x1": b, "y": y})
    props.append({"type": "rain", "x0": 1500, "x1": 3600, "y0": 0, "y1": 1000})
    props.append({"type": "waterfall", "x": 3000, "y0": 120, "y1": 1030, "w": 150})
    props.append({"type": "current", "x0": 2000, "x1": 3300, "y": 1030, "push": 300})          # the bed's stream carries him on
    props.append({"type": "chest", "x": 2300, "y": 1030, "drops": 5})
    props.append({"type": "hide_moss", "x": 2700, "y": 880, "h": 300})
    # the two sluices (deed water_diverted)
    props.append({"type": "work", "x": 4000, "y": 900, "deed": "water_diverted", "kind": "sluice", "part": 1, "parts": 2, "hold": 1.5})
    props.append({"type": "work", "x": 8250, "y": 880, "deed": "water_diverted", "kind": "sluice", "part": 2, "parts": 2, "hold": 1.5})
    # the curtain: waterfall + a current against the hero in the dip; the upper way: spring -> the branch walk with a cage
    props.append({"type": "waterfall", "x": 5850, "y0": 60, "y1": 960, "w": 330})
    props.append({"type": "current", "x0": 5620, "x1": 6100, "y": 960, "push": -300})
    props.append({"type": "walkway", "x0": 5030, "x1": 5290, "y": 780, "y1": 780})          # a step above the way (one jump up) with the bounce mushroom on it
    props.append({"type": "spring", "x": 5160, "y": 780, "power": 1650})
    props.append({"type": "walkway", "x0": 5320, "x1": 6050, "y": 470, "y1": 460})
    props.append({"type": "wetrock", "x0": 5650, "x1": 6050, "y": 960})
    # pond: lily leaves; the cave's drips and a wet slope
    props.append({"type": "wetrock", "x0": 8950, "x1": 9350, "y": 1000})
    props.append({"type": "drip_hazard", "x": 9650, "y": 1110, "period": 2.6})
    props.append({"type": "drip_hazard", "x": 9950, "y": 1110, "period": 2.2})
    d = {
        "id": "CH01_LV03_A", "chapter_id": 1, "level_id": 3, "era": "old", "hero_id": "grandfather", "companion_id": "",
        "objective": "c1_l3a_goal", "duration_target": 95, "difficulty": 3,
        "deeds": {"water_diverted": "two sluice gates: open the one before the curtain and the one after the pond (hold 1.5 s each)"},
        "zones": [[-100000, "envA_old"], [5000, "envC"], [8900, "envB"], [10700, "envD"]],
        "vines": [],
        "ponds": [[7050, 900, 800]], "leaves": [[7200, 895], [7450, 895], [7700, 895]],
        "enemies": [["murkling", 800, 900, 220], ["murkangler", 7450, 900, 330], ["spinroot", 11600, 880, 330]],
        "cages": [[5800, 463], [9750, 1110], [2700, 1030, "hidden"]],
        "checkpoints": [[300, 880], [1500, 826], [3650, 896], [5300, 876], [6750, 876], [8000, 876], [10300, 976]],
        "exit": [12400, 880], "bounds": [-300, 13100],
        "camera_look": [[1500, 3500, 60], [7000, 7900, 90]],
        "sections": [[1500, "c1_l3a_s1"], [3700, "c1_l3a_s2"], [5000, "c1_l3a_s3"], [6750, "c1_l3a_s4"], [8700, "c1_l3a_s5"], [10500, "c1_l3a_s6"]],
        "stars": [20, 35, 50],
        "story_events": [{"at": 600, "who": "grandfather", "line": "ch01.lv03.a.1"}, {"at": 12000, "who": "grandfather", "line": "ch01.lv03.a.2"}],
        "paths": {"main": ["P0", "P1", "P2", "wheel1", "J1", "curtain", "P5", "pond", "wheel2", "cave", "P7", "gate"],
                  "lower": ["P1", "bed", "ramp", "P2"], "upper": ["J1", "spring", "branch_walk", "cage1", "P5"], "hidden": ["bed", "moss", "cage3", "bed"]},
    }
    key_x = [1100, 4200, 11200]
    d["key_spots"] = [[x, round(L.gy(x) - 6)] for x in key_x]
    # dew: along the main way, arcs over the gaps
    L.dew_on(200, 1500)
    for a, b in [(1560, 1700), (1960, 2190), (2440, 2670), (2920, 3140), (3440, 3600)]:
        L.dew_arc(a, b, 120)
    L.dew_on(3700, 4900)
    L.dew_on(5400, 5650)
    L.dew_on(6300, 7000)
    L.dew_on(7900, 8800)
    L.dew_on(9000, 10300, step=100)
    L.dew_on(10400, 12000)
    L.dew.append([[[5350, 390], [5550, 380], [5750, 380], [5950, 390]], 100])      # the branch walk: the skilled way
    L.dew.append([[[1620, 970], [1900, 970], [2200, 970], [2500, 970], [2800, 970], [3100, 970]], 120])   # the stream bed
    scatter(L, [(300, 3500), (3600, 4900), (8000, 8800), (10300, 12600)], A_OLD, 2, 700)
    scatter(L, [(9000, 10200)], B_ENV, 2, 900)
    scatter(L, [(5400, 6900)], C_ENV, 2, 900)
    life_open(L, [(300, 3500), (10300, 12500)], [1.0, 0.95, 0.82, 0.15], [1.0, 0.93, 0.7])
    life_open(L, [(5000, 7000)], [0.84, 0.92, 0.97, 0.22], [0.78, 0.88, 1.0])
    life_cave(L, 8900, 10300, lambda x: L.gy(x))
    # coins and hearts
    L.coins([400, 800, 1200, 4100, 4400, 4700, 8100, 8400, 9400, 9800, 10600, 11000, 11800, 12100])
    L.pick += [{"type": "pickup", "kind": "coin", "x": x, "y": 770} for x in (1830, 2315, 2795)]
    L.pick += [{"type": "pickup", "kind": "coin", "x": x, "y": 380} for x in (5400, 5600, 5700)]
    L.pick += [{"type": "pickup", "kind": "heart", "x": 5950, "y": 390}, {"type": "pickup", "kind": "heart", "x": 2900, "y": 980}]
    L.pick += [{"type": "pickup", "kind": "coin", "x": x, "y": 960} for x in (1900, 2500, 3100)]
    finish(L, d, "ch01_l3_a")


# =================================================================== B
def make_b(deed: bool):
    L = Level()
    # S0 dry bed start, the slide of dry mud, the long dry bed with wet rocks and drips, J1 climb
    main = [[-400, 880], [700, 880], [1000, 900], [1350, 1100], [3000, 1100], [3300, 1020], [3700, 960], [3800, 960]]
    L.run(main)
    L.run([[4050, 960], [4400, 960], [4700, 960], [5000, 1040], [5800, 1040], [6100, 980], [6900, 980], [7500, 980]], depth=200)
    pond_w = 620 if deed else 1000
    bank = 7500 + pond_w + 80
    L.run([[bank, 980], [bank + 600, 980], [bank + 1000, 940], [bank + 1400, 880], [bank + 1800, 820], [bank + 2400, 820],
           [bank + 2800, 880], [bank + 4300, 880]], depth=200)
    # the lower way (a pit under J1): bed -> ramp up into the cave floor
    L.run([[3500, 1300], [3800, 1300], [4700, 1300], [5100, 1340], [5900, 1340], [6300, 1260], [6800, 1100], [7000, 985]], depth=140, main=False)
    props = L.props
    P = props.append
    rocks = [(1500, 2000), (2300, 2700)] if deed else [(1500, 2000), (2300, 2700), (2800, 3000), (3200, 3500)]
    for a, b in rocks:
        P({"type": "wetrock", "x0": a, "x1": b, "y": 1100 if b <= 3000 else 1000})
    if not deed:
        P({"type": "current", "x0": 1400, "x1": 3000, "y": 1100, "push": -260})          # without the deed the old stream still runs along the bed
    P({"type": "drip_hazard", "x": 1850, "y": 1100, "period": 2.5})
    P({"type": "drip_hazard", "x": 2500, "y": 1100, "period": 2.2})
    P({"type": "rain", "x0": 1000, "x1": 3400, "y0": 0, "y1": 1000})
    # J1: the spring + the walk above the hole; cave root hang, pool
    P({"type": "walkway", "x0": 3380, "x1": 3640, "y": 880, "y1": 880})
    P({"type": "spring", "x": 3510, "y": 880, "power": 1650})
    P({"type": "walkway", "x0": 3680, "x1": 4620, "y": 560, "y1": 550})
    P({"type": "chest", "x": 5000, "y": 1340, "drops": 5})
    P({"type": "hide_moss", "x": 5300, "y": 1160, "h": 300})
    # pool: a spring over the pond to a walk above it
    P({"type": "walkway", "x0": 7200, "x1": 7420, "y": 860, "y1": 860})
    P({"type": "spring", "x": 7310, "y": 860, "power": 1650})
    P({"type": "walkway", "x0": 7460, "x1": bank - 100 + (0 if deed else 300), "y": 540, "y1": 540})
    # the key ledge only the fox can light
    P({"type": "fox_ledge", "x": bank + 1950, "y": 600, "w": 380})
    P({"type": "wetrock", "x0": bank + 400, "x1": bank + 900, "y": 960})
    props.append({"type": "drip_hazard", "x": 5600, "y": 1040, "period": 2.6})
    d = {
        "id": "CH01_LV03_B", "chapter_id": 1, "level_id": 3, "era": "new", "hero_id": "arsam", "companion_id": "companion_fox",
        "objective": "c1_l3b_goal", "duration_target": 95, "difficulty": 3, "deeds": {"water_diverted": deed},
        "zones": [[-100000, "envA_new"], [4300, "envB"], [7300, "envC"], [bank + 2100, "envA_new"]],
        "vines": [],
        "ponds": [[7500, 1000, pond_w]],
        "leaves": [[7700, 995], [7950, 995]] if deed else [[7700, 995], [7970, 995], [8340, 995]],
        "enemies": [["murkling", 1900, 1100, 200], ["murkling", 5500, 1040, 260], ["murkangler", 7800, 1000, pond_w // 2 - 120],
                    ["spinroot", bank + 3000, 880, 330]],
        "cages": [[5400, 1040], [bank + 1950, 596], [5400, 1340, "hidden"]],
        "checkpoints": [[300, 876], [3300, 1016], [4450, 956], [6800, 976], [bank + 100, 976], [bank + 2500, 816]],
        "exit": [bank + 3900, 880], "bounds": [-300, bank + 4400],
        "camera_look": [[3200, 4500, 100], [7300, bank, 90]],
        "sections": [[700, "c1_l3b_s1"], [1500, "c1_l3b_s2"], [3300, "c1_l3b_s3"], [4600, "c1_l3b_s4"], [6900, "c1_l3b_s4"], [bank + 1400, "c1_l3b_s5"], [bank + 2800, "c1_l3b_s6"]],
        "stars": [20, 35, 50],
        "story_events": [{"at": 900, "who": "fox", "line": "ch01.lv03.b.1"}, {"at": bank + 1100, "who": "fox", "line": "ch01.lv03.b.2"}],
        "paths": {"main": ["P0", "P1", "P2", "J1", "cave", "pool", "P4", "ledge", "P5", "gate"], "lower": ["J1", "pit", "pool_bed", "ramp", "pool"],
                  "upper": ["J1", "spring", "walk", "P3"], "hidden": ["pool_bed", "moss", "cage3", "pool_bed"]},
    }
    key_x = [700, 6500, bank + 1100]
    d["key_spots"] = [[x, round(L.gy(x) - 6)] for x in key_x]
    L.dew_on(200, 1000)
    L.dew_on(1350, 3200)
    L.dew_arc(3800, 4050, 120)
    L.dew_on(3300, 3800)
    L.dew_on(4050, 7500, step=100)
    L.dew_on(bank, bank + 4200)
    L.dew.append([[[3750, 480], [3950, 470], [4150, 470], [4400, 470], [4600, 480]], 100])
    L.dew.append([[[3600, 1220], [4000, 1220], [4500, 1220], [5000, 1260], [5600, 1260], [6100, 1220]], 120])
    scatter(L, [(300, 3300)], A_NEW, 2, 650)
    scatter(L, [(4400, 7200)], B_ENV, 2, 700)
    scatter(L, [(bank, bank + 4200)], A_NEW, 2, 700, True)
    life_open(L, [(300, 3300), (bank + 2100, bank + 4200)], [0.84, 0.9, 0.97, 0.17], [0.78, 0.88, 1.0])
    life_cave(L, 4400, 7200, lambda x: L.gy(x))
    life_open(L, [(7300, bank + 2000)], [0.84, 0.92, 0.97, 0.22], [0.78, 0.88, 1.0])
    L.coins([400, 800, 1600, 2200, 2900, 4500, 4900, 5300, 6300, 6600, bank + 200, bank + 700, bank + 1200, bank + 2500, bank + 3100, bank + 3400])
    L.pick += [{"type": "pickup", "kind": "coin", "x": x, "y": 480} for x in (3800, 4000, 4200, 4400)]
    L.pick += [{"type": "pickup", "kind": "coin", "x": x, "y": 460} for x in (7650, 7900, 8100)]
    L.pick += [{"type": "pickup", "kind": "heart", "x": 4500, "y": 470}, {"type": "pickup", "kind": "heart", "x": 5600, "y": 1230}]
    L.pick += [{"type": "pickup", "kind": "coin", "x": x, "y": 1200} for x in (4100, 4500, 5300, 5700)]
    finish(L, d, "ch01_l3_b" if deed else "ch01_l3_b_nodeed")


make_a()
make_b(True)
make_b(False)
print("ok")
