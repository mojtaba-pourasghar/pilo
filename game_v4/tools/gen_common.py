"""Shared helpers of tools/gen_l4.py and gen_l5.py (copied from gen_l3.py): Level builder, deco scatter, living scenery."""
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




def j1_skeleton(L, J, door=None):
    """The J1 junction (the pit under the way, as in level 3 B): the main way jumps a 250 px hole at x=J (y 960); under it the LOWER way
    (a bed that rises back to the main way at J+3200); above it the UPPER way (a step with a bounce mushroom, then a plank walk with a cage;
    `door` = (glyph group) puts a secret door across the walk before the cage); the lower way holds a chest and a cage behind moss (hidden)."""
    L.run([[J - 300, 1300], [J, 1300], [J + 900, 1300], [J + 1300, 1340], [J + 2100, 1340], [J + 2500, 1260], [J + 3000, 1100], [J + 3200, 985]], depth=140, main=False)
    P = L.props.append
    P({"type": "walkway", "x0": J - 420, "x1": J - 160, "y": 880, "y1": 880})
    P({"type": "spring", "x": J - 290, "y": 880, "power": 1650})
    P({"type": "walkway", "x0": J - 120, "x1": J + 820, "y": 560, "y1": 550})
    P({"type": "chest", "x": J + 1200, "y": 1340, "drops": 5})
    P({"type": "hide_moss", "x": J + 1500, "y": 1160, "h": 300})
    if door:
        P({"type": "secret_door", "x": J + 640, "y": 553, "h": 300, "group": door})
    L.dew.append([[[J - 50, 480], [J + 150, 470], [J + 350, 470], [J + 600, 470], [J + 800, 480]], 100])
    L.dew.append([[[J - 200, 1220], [J + 200, 1220], [J + 700, 1220], [J + 1200, 1260], [J + 1800, 1260], [J + 2300, 1220]], 120])
    L.pick += [{"type": "pickup", "kind": "coin", "x": x, "y": 480} for x in (J, J + 200, J + 400, J + 580)]
    L.pick += [{"type": "pickup", "kind": "heart", "x": J + 760, "y": 470}, {"type": "pickup", "kind": "heart", "x": J + 1800, "y": 1230}]
    L.pick += [{"type": "pickup", "kind": "coin", "x": x, "y": 1200} for x in (J + 300, J + 700, J + 1500, J + 1900)]
    L.dew_arc(J, J + 250, 120)


def j1_right(J):
    """The main way right of the hole (the same shape as level 3 B)."""
    return [[J + 250, 960], [J + 600, 960], [J + 900, 960], [J + 1200, 1040], [J + 2000, 1040], [J + 2300, 980], [J + 3100, 980]]
