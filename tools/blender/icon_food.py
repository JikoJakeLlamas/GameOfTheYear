"""What grows, swims, and is cooked."""
from icon_kit import *
import icon_first as first
from icon_first import facing, frond, one_carrot, round_fruit, shuffle
from icon_ui import BRASS, IRON, STEEL, bush, ear_of_wheat, made, plank, soil_heap, stitches, wicker
from icon_nav import flower

ICONS = {}
F = facing()
LEAF, STEM = "#4f9334", "#6d9a40"


def icon(yaw=0.0, tilt=0.0, roll=0.0, **more):
    def keep(make):
        ICONS[make.__name__.strip("_")] = (make, dict(yaw=yaw, tilt=tilt, roll=roll, **more))
        return make
    return keep


def fruit(t, profile, paint, at=(0, 0, 0), rot=None, size=1.0, ribs=0, deep=0.03, finish="skin", wobble=0.015, columns=120, shape=None):
    """paint(p, a, y) gives the color of every point."""
    p, a, y = round_fruit(profile, ribs, deep, wobble=wobble, columns=columns)
    if shape:
        p = shape(p, a, y)
    c = paint(p, a, y) if callable(paint) else np.broadcast_to(hexa(paint), p.shape)
    with t.at(at, rot, size):
        t.surface(p, c, 0.015, finish)
    return t


def bent(t, line, radii, paint, finish="skin", sides=60, corners=0, deep=0.0):
    """A bent fruit along a curve; paint(s, a) for how far along and around. With corners it is not quite round."""
    q = smooth(np.concatenate([np.asarray(line, float), np.asarray(radii, float)[:, None]], 1), 14)
    c, r = q[:, :3], np.maximum(q[:, 3], 0.0005)
    d = np.gradient(c, axis=0)
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    side = np.cross(d, (0, 0, 1.0) if np.abs(d[:, 2]).min() < 0.95 else (0, 1.0, 0))
    side /= np.linalg.norm(side, axis=1, keepdims=True)
    up = np.cross(side, d)
    a = np.linspace(0, TAU, sides)
    k = 1 + deep * np.cos(a * corners)
    p = c[:, None] + r[:, None, None] * k[None, :, None] * (np.cos(a)[None, :, None] * side[:, None] + np.sin(a)[None, :, None] * up[:, None])
    s = np.repeat(np.linspace(0, 1, len(c))[:, None], sides, 1)
    t.surface(p, paint(s, np.repeat(a[None], len(c), 0), p), 0.012, finish)


# ---------------------------------------------------------------- vegetables

@icon(yaw=0.1)
def eggplant(t):
    for at, lean, size in (((-0.30, 0, -0.1), 0.30, 1.0), ((0.36, -0.12, 0.18), -0.42, 0.88)):
        with t.at(at, (0, 0, lean), size):
            fruit(t, [(0, 0.62), (0.13, 0.60), (0.20, 0.42), (0.27, 0.1), (0.39, -0.28), (0.42, -0.55), (0.33, -0.83), (0.15, -0.97), (0, -0.99)],
                  lambda p, a, y: blend(blend("#4a1f6e", "#6a3192", fuzz(p * 3)), "#8a5a9e", step(y, 0.42, 0.62) * 0.6))
            for i in range(6):
                b = i * TAU / 6
                out = np.array((math.cos(b), 0, math.sin(b)))
                t.leaf(out * 0.05 + (0, 0.64, 0), out * 0.30 + (0, -0.24 - 0.08 * (i % 2), 0), 0.20, "#5c9a3c", up=out + (0, 0.6, 0), veins=0, bend=0.35, shape=0.75, thick=0.03)
            t.path([(0, 0.58, 0), (0.01, 0.76, 0), (0.08, 0.92, 0)], [0.12, 0.06, 0.075], "#6f9f45", "leaf")


@icon(tilt=0.06)
def strawberry(t):
    def one(size):
        pr = [(0, 0.42), (0.16, 0.43), (0.36, 0.33), (0.43, 0.1), (0.36, -0.2), (0.22, -0.48), (0.08, -0.62), (0, -0.64)]
        p, a, y = round_fruit(pr, 3, 0.02)
        hole = np.zeros_like(y)
        for r in range(8):
            h = 0.27 - r * 0.105
            for i in range(11):
                b = (i + 0.5 * (r % 2)) * TAU / 11
                far = (a - b + PI) % TAU - PI
                hole = np.maximum(hole, np.exp(-((far * np.hypot(p[..., 0], p[..., 2]) / 0.032) ** 2 + ((y - h) / 0.045) ** 2)))
                q = np.interp(h, [k[1] for k in pr[::-1]], [k[0] for k in pr[::-1]])
                t.ball((math.cos(b) * q * 0.985, h, math.sin(b) * q * 0.985), (0.035, 0.062, 0.035), "#f3cf6a", (0, -b, 0), "satin", 0.4)
        n = p / np.maximum(np.linalg.norm(p, axis=-1, keepdims=True), 1e-6)
        c = blend(blend("#c81f26", "#e23a34", fuzz(p * 4)), "#f0b08a", step(y, 0.30, 0.44) * 0.5)
        t.surface(p - n * (hole * 0.018)[..., None], blend(c, "#9f1820", hole * 0.4), 0.015, "skin")
        for i in range(9):
            b = i * TAU / 9
            out = np.array((math.cos(b), 0, math.sin(b)))
            t.leaf(out * 0.03 + (0, 0.42, 0), out * (0.40 + 0.08 * (i % 2)) + (0, 0.06 + 0.05 * (i % 2), 0), 0.17, light(LEAF, 0.1 * (i % 2)), veins=0, bend=0.32, fold=0.4, shape=0.85)
        t.path([(0, 0.42, 0), (0.01, 0.58, 0), (0.08, 0.72, 0)], [0.05, 0.035, 0.045], STEM, "leaf")
    with t.at((-0.28, 0.06, -0.12), (0.1, 0.2, 0.20), 1.0):
        one(1)
    with t.at((0.42, -0.14, 0.26), (0.1, 1.2, -0.32), 0.80):
        one(1)


@icon(roll=0.0)
def chili(t):
    for i, (x, y, z, lean, c1, c2) in enumerate(((-0.05, 0.22, -0.16, 0.35, "#e8892a", "#f0a63c"), (0.0, 0.0, 0.04, 0.08, "#cf2a1e", "#e04430"), (0.05, -0.20, 0.24, -0.20, "#c4231c", "#da3a2a"))):
        with t.at((x, y, z), (0, 0, lean - 0.45)):
            line = [(-0.86, 0.10, 0), (-0.80, 0.09, 0), (-0.45, 0.05, 0), (0.0, -0.04, 0), (0.45, -0.02, 0), (0.80, 0.12, 0), (0.98, 0.27, 0)]
            bent(t, line, [0.10, 0.155, 0.175, 0.150, 0.110, 0.06, 0.008], lambda s, a, p: blend(c1, c2, fuzz(p * 4)))
            for k in range(5):
                b = k * TAU / 5
                o = np.array((0.0, math.cos(b), math.sin(b)))
                t.leaf((-0.88, 0.10, 0) + o * 0.03, np.array((0.20, 0, 0)) + o * 0.14, 0.14, "#5c9a3c", up=o - (0.4, 0, 0), veins=0, bend=0.1, detail=0.5, thick=0.03)
            t.path([(-0.84, 0.10, 0), (-1.0, 0.14, 0), (-1.16, 0.26, 0)], [0.10, 0.045, 0.052], "#6f9f45", "leaf")


@icon(yaw=0.35)
def potato(t):
    def one(at, rot, size, seed):
        c = Clay(0.02)
        c.ball((0, 0, 0), (1.25, 0.86, 0.84), "#d3a35c", 0.05)
        c.ball((0.28, 0.08, 0.04), (0.78, 0.76, 0.72), "#d3a35c", 0.2)
        c.ball((-0.3, -0.06, -0.03), (0.72, 0.66, 0.7), "#d3a35c", 0.2)
        eyes = []
        for i in range(8):
            b, h = shuffle(i, seed) * TAU, shuffle(i, seed + 1) * 1.4 - 0.7
            q = np.array((h * 0.75, math.sin(b) * 0.40 * math.sqrt(1 - h * h * 0.8), math.cos(b) * 0.40 * math.sqrt(1 - h * h * 0.8)))
            c.ball(q * 1.08, (0.11, 0.035, 0.08), "#bd8c48", 0.03, (0, 0, shuffle(i, 7) - 0.5), cut=True)
        c.tint = lambda p, k: blend(blend(k, "#b98443", step(fuzz(p * 4, seed), 0.45, 0.75) * 0.7), "#8a5a30", step(noise(p * 26, seed), 0.80, 0.92) * 0.5)
        with t.at(at, rot, size):
            c.skin(t, "root")
    one((-0.30, 0.30, -0.35), (0.1, 0.5, 0.35), 0.86, 1)
    one((0.52, 0.02, -0.02), (0.2, -0.5, -0.25), 0.84, 5)
    one((-0.24, -0.24, 0.42), (0.1, 0.25, 0.08), 0.92, 9)


@icon(tilt=0.06)
def onion(t):
    def one(at, rot, size):
        def paint(p, a, y):
            lines = np.abs(np.sin(a * 11 + 0.3 * np.sin(y * 4))) ** 14
            c = blend(blend("#8f2450", "#b8386a", fuzz(np.stack([np.cos(a) * 5, y * 0.7, np.sin(a) * 5], -1))), "#d98aa6", lines * 0.45)
            return blend(c, "#d9a873", step(y, 0.52, 0.9) * 0.9)
        with t.at(at, rot, size):
            fruit(t, [(0, 1.04), (0.03, 1.02), (0.055, 0.86), (0.10, 0.68), (0.28, 0.52), (0.58, 0.28), (0.68, -0.02), (0.58, -0.34), (0.30, -0.54), (0.06, -0.60), (0, -0.60)], paint, wobble=0.01)
            for i in range(16):
                b = shuffle(i) * TAU
                t.path([(math.cos(b) * 0.05, -0.58, math.sin(b) * 0.05), (math.cos(b) * 0.12, -0.68, math.sin(b) * 0.12), (math.cos(b) * 0.2, -0.76 - 0.05 * shuffle(i, 2), math.sin(b) * 0.2)], 0.011, "#e0c79a", "soft", steps=4)
    one((-0.32, 0.08, -0.15), (0.05, 0, 0.12), 1.0)
    one((0.58, -0.20, 0.30), (0.1, 1, -0.30), 0.70)


@icon(tilt=0.16)
def kalabasa(t):
    def paint(p, a, y):
        groove = np.abs(np.cos(a * 4.5 + 0.2)) ** 10
        c = blend("#d9701f", "#ef9a35", fuzz(p * np.array([3, 1.2, 3])))
        return blend(blend(c, "#a94f16", groove * 0.55), "#e8c77a", step(noise(p * 13, 3), 0.74, 0.85) * 0.35)
    fruit(t, [(0, 0.40), (0.12, 0.42), (0.42, 0.56), (0.80, 0.46), (0.99, 0.12), (0.95, -0.24), (0.70, -0.52), (0.32, -0.62), (0, -0.58)], paint, ribs=9, deep=0.075, columns=220)
    t.path([(0, 0.36, 0), (0.0, 0.58, 0), (0.06, 0.76, 0), (0.22, 0.88, 0.02)], [0.18, 0.10, 0.085, 0.11], "#7d8a45", "root")
    t.leaf((-0.10, 0.48, 0.10), (-0.72, 0.22, 0.42), 0.62, "#5c9a3a", up=(-0.1, 1, 0.5), wave=0.18, blunt=0.55)
    t.path([(0.1, 0.55, 0.1), (0.45, 0.66, 0.35), (0.72, 0.50, 0.40), (0.80, 0.66, 0.35), (0.68, 0.70, 0.38), (0.72, 0.58, 0.40)], [0.03, 0.026, 0.024, 0.02, 0.016, 0.01], STEM, "leaf")


@icon(yaw=0.2)
def watermelon(t):
    def paint(p, a, y):
        w = np.cos(a * 7 + 0.5 * np.sin(y * 7) + 1.2 * (fuzz(p * 5) - 0.5))
        return blend(blend("#8cc058", "#a5cf6c", fuzz(p * 4)), "#2f6b30", step(w, -0.05, 0.25))
    with t.at((-0.16, 0.18, -0.34), (0.35, 0, 1.25)):
        fruit(t, [(0, 0.98), (0.22, 0.94), (0.58, 0.66), (0.76, 0.1), (0.72, -0.4), (0.44, -0.84), (0.16, -0.98), (0, -0.99)], paint, wobble=0.005)
    # A slice.
    a, r = np.linspace(PI, TAU, 80), 0.86
    half = np.stack([np.cos(a) * r, np.sin(a) * r], 1)
    def flesh(p):
        d = np.hypot(p[:, 0], p[:, 1])
        c = blend("#e2383c", "#ec5a50", fuzz(p * 6))
        c = blend(c, "#f3ead0", step(d, 0.70, 0.745))
        c = blend(c, "#b9d98a", step(d, 0.76, 0.79))
        return blend(c, "#3d7f38", step(d, 0.815, 0.83))
    with t.at((0.28, 0.20, 0.52), (-0.08, -0.12, 0.10)):
        t.plate(half, 0.24, flesh, soft=0.035, finish="cream")
        for x, y in ((-0.45, -0.18), (-0.20, -0.16), (0.08, -0.18), (0.35, -0.16), (-0.32, -0.40), (-0.05, -0.42), (0.23, -0.40), (0.08, -0.60)):
            t.ball((x, y, 0.118), (0.055, 0.09, 0.03), "#2e1c18", (0, 0, -x * 0.8), "eye")


# ---------------------------------------------------------------- fruit

def calamansi_fruit(t, at, r, seed=0, rot=None):
    fruit(t, [(0, 0.96), (0.2, 0.97), (0.66, 0.74), (0.98, 0.1), (0.80, -0.6), (0.3, -0.93), (0, -0.96)],
          lambda p, a, y: blend(blend("#6fa52c", "#8dbb38", fuzz(p * 1.5, seed)), "#c9c840", step(fuzz(p * 0.9, seed + 4), 0.5, 0.8) * 0.6), at, rot or (0.2, seed, 0.2), r, finish="citrus")
    b = turn(rot or (0.2, seed, 0.2))
    t.ball(np.asarray(at) + b @ np.array((0, 0.95 * r, 0)), np.array((0.22, 0.10, 0.22)) * r, "#7d8a45", b, "leaf")


@icon(tilt=0.08)
def calamansi(t):
    calamansi_fruit(t, (-0.42, 0.22, -0.2), 0.46, 1)
    calamansi_fruit(t, (0.38, 0.20, -0.12), 0.44, 2)
    calamansi_fruit(t, (-0.26, -0.36, 0.28), 0.45, 3)
    # One cut open.
    with t.at((0.42, -0.36, 0.42), (1.05, -0.35, 0), 0.45):
        fruit(t, [(0, 0.03), (0.9, 0.03), (0.98, -0.02), (0.93, -0.35), (0.6, -0.78), (0, -0.96)], "#7fb032", finish="citrus")
        r, a = np.meshgrid(np.linspace(0, 1, 50), np.linspace(0, TAU, 181), indexing="ij")
        seg = np.abs(np.sin(a * 4.5))
        c = blend("#f3a63a", "#f8c25c", fuzz(np.stack([r * np.cos(a) * 6, r * np.sin(a) * 6, 0 * r], -1)))
        c = blend(c, "#fbeec2", np.maximum(1 - step(seg * r, 0.04, 0.10), step(r, 0.83, 0.88)))
        c = blend(c, "#8fbb3c", step(r, 0.93, 0.97))
        t.surface(np.stack([np.cos(a) * r * 0.95, 0.035 + 0.05 * step(seg, 0.1, 0.6) * step(0.88 - r, 0, 0.1), np.sin(a) * r * 0.95], -1), c, 0.01, "gem")
    t.leaf((-0.30, 0.66, -0.2), (-0.42, 0.24, 0.12), 0.26, LEAF, up=(0, 0.5, 1))
    t.leaf((-0.28, 0.66, -0.2), (0.44, 0.26, 0.10), 0.28, light(LEAF, 0.08), up=(0, 0.5, 1))


@icon(yaw=0.0, roll=-0.1)
def banana(t):
    for i in range(4):
        with t.at((-0.55, 0.72, (0.20, 0.02, -0.18, 0.12)[i]), ((0.0, 0.05, -0.05, 0.10)[i], 0, (-0.10, 0.20, 0.50, 0.78)[i]), (1.0, 1.0, 0.94, 0.86)[i]):
            line = [(0.0, 0.10, 0.0), (0.01, -0.16, 0.02), (0.07, -0.48, 0.04), (0.30, -0.98, 0.05), (0.72, -1.34, 0.04), (1.08, -1.47, 0.02), (1.20, -1.49, 0.02)]
            bent(t, line, [0.08, 0.085, 0.165, 0.215, 0.185, 0.07, 0.055],
                 lambda s, a, p: blend(blend(blend("#f0c02f", "#fbdc55", fuzz(p * 3, i)), "#9fae3c", (1 - step(s, 0.06, 0.24)) * 0.7), "#5a3d24", np.maximum(step(s, 0.95, 0.975), step(noise(p * 22, i), 0.90, 0.96) * 0.45)), corners=5, deep=0.05)
    t.path([(-0.72, 1.16, 0.0), (-0.62, 0.94, 0.02), (-0.55, 0.72, 0.03)], [0.115, 0.12, 0.19], "#8f8a3a", "root")
    t.tube((-0.735, 1.18, 0.0), 0.115, 0.115, 0.07, "#5f4a2c", (0, 0, 0.45), finish="root")


@icon(yaw=-0.2)
def coconut(t):
    def husk(t, at, rot, size, half):
        c = Clay(0.02)
        c.ball((0, 0, 0), (1.5, 1.42, 1.5), "#7d4f2c", 0.03)
        if half:
            c.box((0, 0.75, 0), (3, 1.3, 3), "#e9d9b8", 0.01, soft=0.01, cut=True)
            c.ball((0, 0.16, 0), (1.16, 1.18, 1.16), "#fdf8ea", 0.02, cut=True)
        c.tint = lambda p, k: (blend(k, "#5a3419", step(fuzz(p * np.array([16, 3, 16])), 0.45, 0.65) * 0.8) if not half else
                               blend(blend(blend("#7d4f2c", "#5a3419", step(fuzz(p * np.array([16, 3, 16])), 0.45, 0.65) * 0.8), "#fbf5e6", step(np.linalg.norm(p, axis=1), 0.70, 0.66) * 0), "#fbf5e6", step(0.688 - np.linalg.norm(p / np.array((1, 0.95, 1)), axis=1), 0, 0.02)))
        with t.at(at, rot, size):
            c.skin(t, "husk")
            q = t.parts["husk"][-1]
            if not half:
                for b in (0.3, 0.3 + TAU / 3, 0.3 + 2 * TAU / 3):
                    t.ball((math.cos(b) * 0.2, 0.66, math.sin(b) * 0.2), (0.15, 0.07, 0.15), "#2e1a10", finish="soft")
                grow(t, q, 5000, lambda p: 0.10 + 0 * p[:, 0], lambda p, n: np.stack([0 * p[:, 0], 1 + 0 * p[:, 0], 0 * p[:, 0]], 1), 0.25, 0.007, 0.25)
    husk(t, (-0.42, 0.22, -0.35), (0.65, 0.3, 0.25), 0.92, False)
    husk(t, (0.42, -0.28, 0.42), (0.62, 0.0, -0.30), 0.86, True)


from icon_animals import grow


@icon(tilt=0.05)
def mango(t):
    def one(at, rot, size, seed):
        def shape(p, a, y):
            p = p.copy()
            p[..., 0] += 0.16 * np.sin((y + 0.75) * 1.9)
            p[..., 2] *= 0.86
            return p
        def paint(p, a, y):
            c = blend("#f2a92c", "#f8c84a", fuzz(p * 2.4, seed))
            c = blend(c, "#e2603a", step(p[..., 0] * 0.8 + y * 0.8 + 0.4 * (fuzz(p * 2, seed + 3) - 0.5), 0.25, 0.85) * 0.75)
            return blend(c, "#c98a24", step(noise(p * 34, seed), 0.86, 0.94) * 0.4)
        with t.at(at, rot, size):
            fruit(t, [(0, 0.72), (0.14, 0.72), (0.42, 0.56), (0.57, 0.2), (0.53, -0.25), (0.35, -0.62), (0.12, -0.80), (0, -0.81)], paint, shape=shape)
            t.path([(0.05, 0.66, 0), (0.06, 0.80, 0), (0.12, 0.96, 0)], [0.07, 0.036, 0.045], "#7d6a3a", "root")
    one((-0.30, 0.02, -0.1), (0, 0, 0.35), 1.0, 1)
    one((0.52, -0.24, 0.32), (0.1, 0.4, -0.55), 0.76, 6)
    t.leaf((-0.42, 0.78, -0.1), (0.72, 0.16, 0.2), 0.24, LEAF, up=(0, 0.7, 0.8), veins=9)
    t.leaf((-0.42, 0.78, -0.1), (-0.42, 0.34, 0.2), 0.2, light(LEAF, 0.08), up=(0, 0.6, 0.8), veins=8)


@icon()
def grapes(t):
    seed = 0
    for layer in range(7):
        count = (6, 8, 8, 7, 5, 3, 1)[layer]
        r = (0.36, 0.50, 0.46, 0.37, 0.25, 0.14, 0.0)[layer]
        for i in range(count):
            seed += 1
            b = i * TAU / count + layer * 0.5
            at = np.array((math.cos(b) * r, 0.34 - layer * 0.225 + 0.05 * (shuffle(seed) - 0.5), math.sin(b) * r * 0.85))
            fruit(t, [(0, 1), (0.5, 0.88), (0.95, 0.35), (0.98, -0.2), (0.7, -0.75), (0, -1)], lambda p, a, y: blend(blend("#5b2a86", "#7a44a8", fuzz(p * 1.2, seed)), "#c9b0dc", step(fuzz(p * 1.6, seed + 2), 0.55, 0.85) * 0.35), at, (shuffle(seed, 3), b, 0), 0.172, columns=48)
    t.path([(0, 0.30, 0), (0.02, 0.62, 0), (0.10, 0.94, -0.05)], [0.05, 0.045, 0.06], "#8a6a40", "wood")
    t.leaf((-0.04, 0.56, 0.1), (-0.74, 0.12, 0.34), 0.66, "#5c9a3a", up=(-0.1, 1, 0.6), blunt=0.5, wave=0.2)
    t.leaf((0.06, 0.60, 0.05), (0.70, 0.20, 0.28), 0.60, "#6fab44", up=(0.1, 1, 0.6), blunt=0.5, wave=0.2, seed=2)
    t.path([(0.08, 0.70, 0), (0.3, 0.92, 0.1), (0.5, 0.86, 0.15), (0.46, 0.74, 0.18), (0.36, 0.80, 0.16)], [0.02, 0.018, 0.016, 0.013, 0.008], STEM, "leaf")


@icon(tilt=0.12)
def berries(t):
    for i, (x, y, z) in enumerate(((-0.42, -0.12, 0.05), (0.08, -0.22, 0.42), (0.50, -0.10, 0.02), (0.02, -0.02, -0.38), (-0.14, 0.34, 0.02), (0.30, 0.32, 0.0), (-0.40, -0.28, 0.52), (0.55, -0.30, 0.50))):
        r = 0.31 - 0.03 * (i % 3)
        with t.at((x, y, z), (0.35 * math.sin(i * 2), i, 0.35 * math.cos(i * 3)), r):
            fruit(t, [(0, 0.80), (0.24, 0.78), (0.32, 0.92), (0.44, 0.94), (0.86, 0.5), (1.0, 0), (0.8, -0.62), (0.3, -0.93), (0, -0.95)], lambda p, a, y: blend(blend("#2f4688", "#4a68b0", fuzz(p * 1.5, i)), "#a9bfe4", step(fuzz(p * 1.3, i + 5), 0.45, 0.85) * 0.5), columns=70)
            t.plate(star(5, 0.38, 0.2), 0.05, "#26356b", at=(0, 0.85, 0), rot=(PI / 2, 0, 0), soft=0.02, finish="soft", cell=0.02)
    t.leaf((-0.2, 0.46, -0.1), (-0.66, 0.26, 0.1), 0.34, LEAF, up=(0, 0.7, 0.8))
    t.leaf((0.2, 0.5, -0.1), (0.62, 0.30, 0.1), 0.34, light(LEAF, 0.1), up=(0, 0.7, 0.8))


# ---------------------------------------------------------------- grain, mushrooms and flowers

@icon(tilt=0.02)
def wheat(t):
    for i in range(11):
        b = (i - 5) / 5
        z = -0.22 * (i % 3) + 0.2
        ear_of_wheat(t, (b * 0.10, -0.25, z * 0.4), (b * 0.86, 1.02 - 0.30 * b * b - 0.07 * (i % 2), z), size=1.25, seed=i * 11)
        t.path([(b * 0.10, -0.25, z * 0.4), (-b * 0.34, -0.98 + 0.05 * (i % 2), z * 0.8)], 0.032, mix("#c99a45", "#e0bd68", shuffle(i)), "straw", soft=False)
    for k in range(3):
        t.ring((0, -0.20 - k * 0.055, 0.02), 0.165, 0.036, "#b8382f", finish="cloth")
    for s in (-1, 1):
        t.path([(0.0, -0.24, 0.20), (s * 0.18, -0.14, 0.26), (s * 0.28, -0.26, 0.26), (s * 0.14, -0.32, 0.25), (0, -0.25, 0.22)], 0.034, "#b8382f", "cloth")
        t.path([(0, -0.26, 0.22), (s * 0.10, -0.42, 0.26), (s * 0.18, -0.56, 0.26)], 0.032, "#b8382f", "cloth")


@icon(tilt=0.02)
def rice(t):
    seed = 0
    for i in range(9):
        b = (i - 4) / 4
        z = 0.2 * (i % 2)
        foot = np.array((b * 0.08, -0.35, z * 0.3))
        line = smooth([foot, (b * 0.34, 0.45, z), (b * 0.70, 0.86 - 0.12 * abs(b), z), (b * 1.0 + 0.10 * np.sign(b + 0.01), 0.60 - 0.2 * abs(b), z + 0.05), (b * 1.12 + 0.12 * np.sign(b + 0.01), 0.20 - 0.1 * abs(b), z + 0.08)], 12)
        t.path(line[::3], 0.02, "#a9b04a", "leaf")
        t.path([foot, (-b * 0.32, -1.0, z)], 0.032, mix("#9aa846", "#c9b65a", shuffle(i)), "leaf", soft=False)
        for k in range(20, len(line)):
            seed += 1
            for s in (-1, 1):
                d = line[min(k + 1, len(line) - 1)] - line[k - 1]
                d /= np.linalg.norm(d)
                side = np.cross(d, (0, 0, 1.0)) * s
                at = line[k] + side * 0.055 + (0, 0, 0.03 * ((k % 3) - 1))
                t.ball(at, (0.075, 0.145, 0.07), mix("#d9a53a", "#f3d274", shuffle(seed)), toward((0, 0, 0), d + side * 0.45), "straw", 0.4)
        t.leaf(foot, (b * 0.9 + 0.12, 0.62, -0.15), 0.10, mix("#8fae45", "#b5b850", shuffle(i, 4)), up=(0, 0, 1), veins=0, bend=0.2)
    for k in range(3):
        t.ring((0, -0.30 - k * 0.055, 0.02), 0.155, 0.036, "#3f7d8c", finish="cloth")


def mushroom_one(t, at, rot, size, cap="#a8653a"):
    with t.at(at, rot, size):
        t.lathe((0, 0, 0), [(0.0, 0.55), (0.15, 0.55), (0.15, 0.2), (0.19, -0.2), (0.24, -0.42), (0.17, -0.52), (0, -0.53)], "#f0dfc0", finish="cream")
        fruit(t, [(0, 0.98), (0.26, 0.94), (0.55, 0.72), (0.66, 0.42), (0.60, 0.32), (0.45, 0.36), (0.15, 0.42), (0, 0.42)],
              lambda p, a, y: blend(blend(blend(cap, dark(cap, 0.25), fuzz(p * 4)), light(cap, 0.3), step(y, 0.7, 1) * 0.4), blend("#e6cfa4", "#b9976a", np.abs(np.sin(a * 30)) * 0.8), step(0.36 - y, -0.02, 0.0) + (np.hypot(p[..., 0], p[..., 2]) < 0.52) * (y < 0.44)), finish="skin", columns=240)


@icon(tilt=-0.02)
def mushroom(t):
    mushroom_one(t, (-0.18, 0.12, -0.1), (0, 0, 0.10), 1.0)
    mushroom_one(t, (0.55, -0.20, 0.15), (0.05, 1, -0.22), 0.66, "#b5713f")
    mushroom_one(t, (-0.68, -0.32, 0.35), (0.05, 2, 0.28), 0.46, "#b5713f")


@icon(yaw=0.2)
def truffle(t):
    def one(at, size, seed, cut=False):
        c = Clay(0.02)
        c.lump_size, c.lump_depth = 0.16, 0.05
        c.ball((0, 0, 0), (1.3, 1.16, 1.2), "#4a3428", 0.05, woolly=True)
        c.ball((0.28, 0.18, 0.1), 0.72, "#4a3428", 0.12, woolly=True)
        if cut:
            c.box((0, 0, 0.95), (3, 3, 1.2), "#d9b98a", 0.01, soft=0.01, cut=True)
        def paint(p, k):
            c_ = blend("#3f2b21", "#6b4c38", fuzz(p * 7, seed))
            if cut:
                veins = np.exp(-((fuzz(p * np.array([5, 5, 1]), 2) - 0.5) / 0.022) ** 2)
                c_ = blend(c_, blend(blend("#a07b55", "#8a6544", fuzz(p * 9)), "#f0dfc0", veins * 0.9), step(p[:, 2], 0.33, 0.345))
            return c_
        c.tint = paint
        with t.at(at, (0.0, 0.0 if cut else seed, 0.1), size):
            c.skin(t, "root" if cut else "stone")
    one((-0.34, 0.20, -0.32), 0.92, 1)
    one((0.52, -0.06, 0.02), 0.62, 3)
    one((-0.12, -0.34, 0.62), 0.56, 5, True)


@icon(tilt=0.02)
def sunflower(t):
    t.path([(0, 0, -0.1), (0.04, -0.6, -0.12), (0, -1.25, -0.1)], [0.07, 0.07, 0.08], STEM, "leaf")
    t.leaf((0.03, -0.75, -0.08), (0.62, 0.24, 0.15), 0.42, LEAF, up=(0, 0.6, 0.8))
    t.leaf((0.03, -0.95, -0.08), (-0.60, 0.20, 0.15), 0.40, light(LEAF, 0.08), up=(0, 0.6, 0.8))
    for ring, (count, r, long, wide, z) in enumerate(((17, 0.34, 0.56, 0.25, -0.04), (15, 0.32, 0.48, 0.23, 0.03))):
        for i in range(count):
            b = (i + 0.5 * ring) * TAU / count
            d = np.array((math.cos(b), math.sin(b), 0.0))
            t.leaf(d * r + (0, 0, z), d * long + (0, 0, 0.03), wide, mix("#eda11f", "#fbc93a", shuffle(i, ring)), up=(0, 0, 1), veins=0, bend=0.12 + 0.1 * shuffle(i, 5), fold=0.35, vein="#c9771a", finish="leaf")
    t.lathe((0, 0, 0), [(0, 0.13), (0.2, 0.15), (0.36, 0.12), (0.43, 0.02), (0.40, -0.08), (0, -0.1)], "#5b3820", F, "earth")
    for i in range(190):
        r, b = 0.42 * math.sqrt((i + 0.5) / 190), i * 2.39996
        t.ball((math.cos(b) * r, math.sin(b) * r, 0.14 + 0.02 * math.sin(r * 7) - 0.06 * step(np.array(r), 0.34, 0.42)), (0.05, 0.05, 0.075), "#4a2c18" if r < 0.2 else "#8a5324" if r < 0.33 else "#d9932a", finish="satin", detail=0.3)


def rose_head(t, at, size, color, up=(0, 0.75, 0.65)):
    basis = toward((0, 0, 0), up)
    with t.at(at, basis, size):
        seed = 0
        for ring, (count, r, tall, open_, wide) in enumerate(((3, 0.13, 0.62, 0.02, 2.4), (4, 0.24, 0.60, 0.10, 2.0), (5, 0.36, 0.54, 0.24, 1.7), (6, 0.47, 0.46, 0.44, 1.5))):
            for i in range(count):
                seed += 1
                s, v = np.meshgrid(np.linspace(0, 1, 34), np.linspace(-1, 1, 33), indexing="ij")
                a = (i + 0.37 * ring) * TAU / count + v * wide / 2 * np.sin(PI * (0.2 + 0.62 * s)) ** 0.7
                rr = r * (0.35 + 0.65 * np.sqrt(s)) + open_ * s ** 3 + 0.02 * v
                y = -0.18 + (tall + 0.05 * (i % 2)) * s * (1 - 0.18 * v ** 4) - open_ * 0.35 * s ** 5
                p = np.stack([np.cos(a) * rr, y, np.sin(a) * rr], -1)
                c = blend(dark(color, 0.28), light(color, 0.10), s * 0.9 + 0.1 * shuffle(seed))
                t.surface(p, blend(c, light(color, 0.35), step(s, 0.88, 1.0) * 0.5), 0.022, "petal")
        t.ball((0, 0.05, 0), (0.2, 0.6, 0.2), dark(color, 0.3), finish="petal")


@icon(roll=-0.12)
def rose(t):
    t.path([(0, 0.10, -0.1), (-0.05, -0.5, -0.12), (0.02, -1.3, -0.08)], [0.055, 0.05, 0.06], "#5c8a3a", "leaf")
    rose_head(t, (0, 0.42, 0), 1.0, "#cf2438")
    for i in range(5):
        b = i * TAU / 5
        t.leaf((0, 0.14, -0.06), (math.cos(b) * 0.36, -0.05, math.sin(b) * 0.36), 0.13, LEAF, veins=0, bend=0.3)
    t.leaf((-0.05, -0.50, -0.1), (-0.60, 0.26, 0.16), 0.40, LEAF, up=(0, 0.6, 0.8))
    t.leaf((-0.02, -0.80, -0.1), (0.62, 0.24, 0.16), 0.42, light(LEAF, 0.08), up=(0, 0.6, 0.8))
    for y, s in ((-0.32, 1), (-0.65, -1), (-1.05, 1)):
        t.path([(0.03 * s - 0.03, y, -0.09), (0.13 * s - 0.03, y + 0.05, -0.08)], [0.035, 0.004], "#8a6a45", "leaf", soft=False)


@icon(yaw=0.0)
def orchid(t):
    t.path([(-0.62, -1.05, 0), (-0.52, -0.2, 0), (-0.15, 0.55, 0), (0.42, 0.82, 0), (0.92, 0.62, 0)], [0.05, 0.045, 0.04, 0.032, 0.02], STEM, "leaf")
    for d, w in (((-0.55, 0.22, 0.2), 0.32), ((0.72, 0.16, 0.2), 0.34)):
        t.leaf((-0.60, -1.0, 0), d, w, LEAF, up=(0, 0.7, 0.8), veins=0, bend=0.3)
    for i, (x, y, s) in enumerate(((-0.34, 0.12, 0.88), (0.10, 0.52, 0.98), (0.62, 0.50, 0.80))):
        with t.at((x, y, 0.14), (0.0, 0.15 * (i - 1), -0.15 * i), s):
            for b, long, wide in ((PI / 2, 0.46, 0.30), (PI / 2 + 2.25, 0.44, 0.27), (PI / 2 - 2.25, 0.44, 0.27)):
                d = np.array((math.cos(b), math.sin(b), 0))
                t.leaf(d * 0.03, d * long, wide, "#e9a5d6", up=(0, 0, 1), veins=5, vein="#c763b0", bend=0.12, blunt=0.5, finish="petal")
            for h in (-1, 1):
                d = np.array((h * 0.97, 0.24, 0))
                t.leaf(d * 0.03 + (0, 0, 0.03), d * 0.52, 0.50, "#f0b6e0", up=(0, 0, 1), veins=6, vein="#c763b0", bend=0.14, blunt=0.42, finish="petal")
                t.leaf((0, -0.03, 0.07), (h * 0.15, -0.13, 0.12), 0.15, "#b0308a", up=(0, 0.3, 1), veins=0, blunt=0.5, detail=0.5, finish="petal")
            t.leaf((0, -0.02, 0.07), (0, -0.30, 0.12), 0.24, "#c23f98", up=(0, 0.2, 1), veins=0, blunt=0.5, detail=0.6, finish="petal")
            t.ball((0, 0.01, 0.10), (0.11, 0.13, 0.11), "#f3cf5a", finish="petal")
    t.ball((0.92, 0.62, 0.02), (0.14, 0.18, 0.14), "#d98ac6", (0, 0, -1), "petal")


@icon(tilt=0.02)
def lavender(t):
    seed = 0
    for i in range(9):
        b = (i - 4) / 4
        z = 0.18 * ((i * 2) % 3 - 1)
        foot, tip = np.array((b * 0.08, -0.35, z * 0.4)), np.array((b * 0.86, 1.0 - 0.28 * b * b - 0.08 * (i % 2), z))
        d = (tip - foot) / np.linalg.norm(tip - foot)
        x = np.cross(d, (0, 0, 1.0))
        t.path([foot, tip], 0.024, "#7f9f50", "leaf", soft=False)
        t.path([foot, (-b * 0.30, -1.0 + 0.05 * (i % 2), z * 0.7)], 0.026, "#7f9f50", "leaf", soft=False)
        for k in range(9):
            for q in range(6):
                seed += 1
                a = q * TAU / 6 + k * 0.5
                o = x * math.cos(a) + np.cross(d, x) * math.sin(a)
                r = 0.075 * (1 - 0.055 * k)
                t.ball(tip - d * (0.02 + (8 - k) * 0.085) + o * r, (0.085, 0.13, 0.085), mix("#6f4fc0", "#a48be0", shuffle(seed)), toward((0, 0, 0), d + o * 0.7), "petal", 0.4)
        if i % 2:
            t.leaf(foot, d * 0.8 + x * 0.2 * np.sign(b), 0.07, "#8aac58", up=(0, 0, 1), veins=0)
    for k in range(3):
        t.ring((0, -0.30 - k * 0.05, 0.02), 0.15, 0.034, "#e3cfa0", finish="cloth")


@icon(tilt=0.05)
def wildflower(t):
    for i, (x, y, z, s, c) in enumerate(((-0.55, 0.55, 0.0, 0.66, "#8a63d0"), (0.10, 0.85, -0.1, 0.72, "#e98fc0"), (0.62, 0.42, 0.1, 0.62, "#f0b93a"), (-0.10, 0.18, 0.3, 0.64, "#f3efe4"), (0.42, -0.10, 0.35, 0.46, "#8a63d0"), (-0.62, -0.02, 0.25, 0.44, "#e98fc0"))):
        t.path([(0.02 * i - 0.05, -1.0, 0), (x * 0.45, y * 0.2 - 0.4, z * 0.5), (x, y, z - 0.05)], 0.026, STEM, "leaf")
        flower(t, (x, y, z), s, c, up=(x * 0.4, 0.45, 1), petals=9)
    for i in range(7):
        b = -1.2 + i * 0.4
        t.leaf((0.02 * i - 0.06, -1.0, 0), (math.sin(b) * 0.75, 0.66 - 0.2 * abs(b), 0.18 * (i % 2)), 0.15, mix(LEAF, "#8cbd4c", shuffle(i)), up=(0, 0.2, 1), veins=0, bend=0.18)
