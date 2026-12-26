"""Goods, gifts, trees, cups and the ground."""
from icon_kit import *
import icon_first as first
from icon_first import facing, round_fruit, shuffle
from icon_animals import grow
from icon_dishes import disc_mark, dish, jar, label, scatter, sprig
from icon_food import LEAF, STEM, calamansi_fruit, fruit, mushroom_one, rose_head
from icon_nav import cup, flower, turf
from icon_ui import BRASS, IRON, STEEL, WOOD, buckle, bush, ear_of_wheat, feather, house, made, plank, soil_heap, stitches, tiles, wicker, braided

ICONS = {}
F = facing()


def icon(yaw=0.0, tilt=0.1, roll=0.0, name=None, **more):
    def keep(make):
        ICONS[name or make.__name__.strip("_")] = (make, dict(yaw=yaw, tilt=tilt, roll=roll, **more))
        return make
    return keep


# ---------------------------------------------------------------- hearts, stars, presents

@icon(yaw=-0.2, tilt=0.0)
def heart_(t):
    t.plate(heart(2.0), 0.36, lambda p: blend("#c92036", "#ea4a52", step(p[:, 1], -0.8, 0.8)), soft=0.16, dome=0.22, wide=0.62, finish="ceramic")


@icon(yaw=-0.22, tilt=0.0, roll=0.06)
def star_(t):
    s = star(5, 1.0, 0.56)
    t.plate(smooth([q for a, b in zip(s, np.roll(s, -1, 0)) for q in (a * 0.9 + b * 0.1, (a + b) / 2, a * 0.1 + b * 0.9)], 4, True), 0.30, lambda p: blend("#f0982a", "#ffd34e", step(p[:, 1], -0.8, 0.7)), soft=0.13, dome=0.16, wide=0.4, finish="satin")


@icon(yaw=-0.5, tilt=0.14)
def gift(t):
    t.box((0, -0.18, 0), (1.42, 1.05, 1.42), "#c9382f", soft=0.04, finish="paper")
    t.box((0, 0.42, 0), (1.56, 0.30, 1.56), "#d9483c", soft=0.045, finish="paper")
    for rot in (0, PI / 2):
        with t.at((0, 0, 0), (0, rot, 0)):
            t.box((0, -0.18, 0), (0.28, 1.06, 1.45), "#f3c552", soft=0.012, finish="cloth")
            t.box((0, 0.42, 0), (0.29, 0.32, 1.59), "#f3c552", soft=0.014, finish="cloth")
    bow(t, (0, 0.60, 0), 0.62, "#f3c552")
    with t.at((0.42, 0.16, 0.80), (0.05, 0, -0.18)):
        t.plate([(-0.20, 0.13), (0.14, 0.13), (0.24, 0), (0.14, -0.13), (-0.20, -0.13)], 0.03, "#f6ead0", soft=0.01, finish="bread")
        t.plate(heart(0.15), 0.03, "#c9382f", at=(-0.03, 0, 0.02), soft=0.012, finish="ceramic")


def bow(t, at, size, color, tails=True):
    with t.at(at, None, size):
        for s in (-1, 1):
            a = np.linspace(0, TAU, 80)
            u, k = np.meshgrid(a, np.linspace(-1, 1, 26), indexing="ij")
            x = s * (0.62 - 0.62 * np.cos(u)) * 0.86
            y = 0.30 * np.sin(u) * (1 - 0.15 * np.cos(u)) + 0.12 + 0.18 * (1 - np.cos(u)) * 0.5
            wide = 0.12 + 0.20 * (1 - np.cos(u)) * 0.5
            c = blend(dark(color, 0.18), light(color, 0.12), 0.5 + 0.5 * np.sin(u))
            t.surface(np.stack([x, y, k * wide], -1), c, 0.05, "cloth")
            if tails:
                q, k = np.meshgrid(np.linspace(0, 1, 40), np.linspace(-1, 1, 20), indexing="ij")
                x = s * (0.1 + 0.75 * q)
                y = 0.06 + 0.10 * np.sin(q * PI) - 0.16 * q
                t.surface(np.stack([x + 0.08 * np.abs(k) * (q > 0.97), y, 0.14 + 0.55 * q + k * (0.10 + 0.05 * q)], -1), dark(color, 0.08), 0.04, "cloth")
        t.ball((0, 0.14, 0), (0.34, 0.30, 0.36), color, finish="cloth")


@icon(yaw=0.5, tilt=0.06)
def piggy(t):
    c = Clay(0.016)
    pink = "#eb9aa2"
    c.ball((0, 0, 0), (1.5, 1.16, 1.12), pink, 0.05)
    c.ball((-0.56, 0.08, 0), (0.86, 0.84, 0.86), pink, 0.14)
    c.limb((-0.86, 0.02, 0), (-1.10, 0.0, 0), 0.23, 0.215, light(pink, 0.12), 0.05, flat=True)
    for z in (-1, 1):
        t.ball((-1.095, 0.02, z * 0.085), (0.05, 0.13, 0.08), "#a84f5e", finish="ceramic")
        c.limb((-0.46, 0.38, z * 0.27), (-0.60, 0.62, z * 0.36), 0.13, 0.03, pink, 0.04)
        for x in (-0.44, 0.44):
            c.limb((x, -0.4, z * 0.30), (x * 1.02, -0.68, z * 0.32), 0.16, 0.145, pink, 0.06, flat=True)
        c.paint((-0.78, -0.06, z * 0.36), (0.24, 0.2, 0.2), "#dd6f7e", 0.7)
    c.line([(0.72, 0.16, 0), (0.90, 0.26, 0.05), (0.92, 0.40, 0.0), (0.82, 0.36, -0.06), (0.92, 0.26, -0.04)], [0.06, 0.05, 0.045, 0.04, 0.03], pink, 0.03)
    t.box((0.05, 0.572, 0), (0.62, 0.05, 0.17), light(pink, 0.10), None, 0.02, "ceramic")
    t.box((0.05, 0.590, 0), (0.52, 0.03, 0.075), "#5a2832", None, 0.008, "satin")
    c.skin(t, "ceramic")
    for z in (-1, 1):
        t.ball((-0.88, 0.20, z * 0.27), (0.12, 0.14, 0.09), "#2a1719", (0, -z * 0.9 + PI / 2, 0), "eye")
        t.ball((-0.905, 0.235, z * 0.29), 0.035, "#ffffff", finish="glow")
        for i in range(5):
            a = i * TAU / 5
            t.ball((0.18 + math.cos(a) * 0.12, 0.05 + math.sin(a) * 0.12, z * 0.535), (0.14, 0.14, 0.06), "#fff3e6", finish="ceramic")
        t.ball((0.18, 0.05, z * 0.545), (0.10, 0.10, 0.07), "#f3c552", finish="ceramic")
    with t.at((0.05, 0.74, 0), (PI / 2, 0, PI / 2 + 0.25), 0.27):
        t.tube((0, 0, 0), 1, 1, 0.22, "#ffc850", soft=0.07, finish="gold")
        t.ring((0, 0.1, 0), 0.8, 0.07, "#ffdc86", finish="gold")


@icon(yaw=0.0, tilt=0.0)
def horseshoe(t):
    line = [(-0.56, -0.95, 0), (-0.74, -0.5, 0), (-0.80, 0.05, 0), (-0.60, 0.60, 0), (0, 0.88, 0), (0.60, 0.60, 0), (0.80, 0.05, 0), (0.74, -0.5, 0), (0.56, -0.95, 0)]
    t.path(line, 0.20, "#f0bd52", "gold", flat=((0, 0, 1), 0.5))
    q = smooth(line, 10)
    t.path(q[5:-5] + (0, 0, 0.09), 0.028, "#b87f28", "gold", soft=False)
    for i in (12, 24, 36, 48, 60, 70):
        if i < len(q):
            t.ball(q[i] + (0, 0, 0.10), (0.10, 0.10, 0.05), "#7d5420", finish="satin")
    for s in (-1, 1):
        t.box((s * 0.55, -0.98, 0), (0.44, 0.16, 0.22), "#f0bd52", (0, 0, s * 0.3), 0.05, "gold")
    bow(t, (0, 0.92, 0.12), 0.42, "#c9382f", False)
    for s in (-1, 1):
        t.path([(0, 0.95, 0.16), (s * 0.13, 0.66, 0.2), (s * 0.22, 0.42, 0.18)], 0.05, "#c9382f", "cloth", flat=((0, 0, 1), 0.4))
    for i in range(4):
        a = i * PI / 2 + PI / 4
        d = np.array((math.cos(a), math.sin(a), 0))
        t.leaf(np.array((0, -0.18, 0.05)), d * 0.32, 0.32, "#5fa83a", up=(0, 0, 1), veins=3, blunt=0.42, shape=1.3, vein="#b8dc80")
    t.path([(0, -0.18, 0.05), (0.06, -0.52, 0.05)], 0.03, "#5fa83a", "leaf", soft=False)
    t.path([(0, 0.86, 0.10), (0, 0.10, 0.05)], 0.022, "#c9382f", "cloth", soft=False)


# ---------------------------------------------------------------- wool and cloth

@icon(yaw=0.0, tilt=0.12)
def wool(t):
    c = Clay(0.02)
    for i in range(34):
        y = 1 - 1.7 * (i + 0.5) / 34
        a = i * 2.39996
        o = np.array((math.cos(a) * math.sqrt(1 - y * y), y, math.sin(a) * math.sqrt(1 - y * y)))
        c.ball(o * (0.66, 0.48, 0.58), 0.40 + 0.08 * shuffle(i), mix("#fbf4e6", "#fffcf6", shuffle(i, 2)), 0.03)
    c.ball((0, 0, 0), (1.3, 0.95, 1.15), "#e9dcc2", 0.03)
    c.tint = lambda p, k: blend(k, "#dccbb0", step(0.70 - np.linalg.norm(p / (1.0, 0.80, 0.92), axis=1), 0.0, 0.16))
    c.skin(t, "wool")
    grow(t, t.parts["wool"][-1], 16000, lambda p: 0.11 + 0 * p[:, 0], lambda p, n: np.stack([np.sin(p[:, 1] * 17 + p[:, 2] * 9), np.cos(p[:, 0] * 15), np.sin(p[:, 0] * 13 + p[:, 1] * 11)], 1), 0.25, 0.0085, 0.06)
    b = np.linspace(0, TAU, 90, endpoint=False)
    t.path(np.stack([np.sin(b) * 0.17, np.cos(b) * 0.73, np.sin(b) * 0.82], 1), 0.05, "#c9503f", "cloth", soft=False, closed=True, flat=((1, 0, 0), 1.0))
    bow(t, (0.02, 0.78, 0.18), 0.46, "#c9503f")


def yarn_ball(t, at, r, color, turns=9):
    t.ball(at, r * 1.86, dark(color, 0.35), finish="wool")
    for k in range(turns):
        basis = turn((shuffle(k, 1) * PI, shuffle(k, 2) * PI, shuffle(k, 3) * PI))
        for i in range(7):
            h = (i - 3) * 0.105
            q = np.linspace(0, TAU, 50, endpoint=False)
            w = math.sqrt(1 - h * h)
            line = np.stack([np.cos(q) * w, 0 * q + h, np.sin(q) * w], 1) @ basis.T
            t.path(np.asarray(at) + line * r * (0.94 + 0.012 * k), r * 0.058, mix(color, light(color, 0.3), shuffle(k * 7 + i)), "wool", soft=False, closed=True)


@icon(tilt=0.1)
def angora(t):
    yarn_ball(t, (0, -0.05, 0), 0.78, "#e6b8c6")
    grow(t, t.parts["wool"][0], 1, lambda p: 0 * p[:, 0], lambda p, n: n)
    t.fur.clear()
    for s, c in ((-1, "#c98f52"), (1, "#c98f52")):
        a, b = np.array((s * 0.95, 1.02, -0.25)), np.array((-s * 0.72, -0.72, 0.15))
        t.path([a, b], [0.045, 0.03], c, "wood", soft=False)
        t.ball(a, 0.17, "#3f8fa8", finish="ceramic")
    t.path([(0.55, -0.55, 0.45), (0.85, -0.82, 0.55), (1.15, -0.72, 0.4), (1.25, -0.88, 0.3)], 0.045, "#e6b8c6", "wool")


def knit(p, across=0.075, high=0.062):
    """Little v's, row on row: how high the wool stands."""
    x = np.abs((p[..., 0] / across) % 1 - 0.5) * 2
    y = (p[..., 1] / high + x * 0.8) % 1
    return np.clip(np.sin(PI * y) * (1 - 0.55 * x), 0, 1)


@icon(yaw=-0.2, tilt=0.05)
def sweater(t):
    c = Clay(0.013)
    main = "#c4463c"
    c.box((0, -0.12, 0), (1.12, 1.30, 0.44), main, 0.05, soft=0.18)
    for s in (-1, 1):
        c.line([(s * 0.42, 0.38, 0), (s * 0.78, 0.10, 0.03), (s * 0.90, -0.42, 0.08), (s * 0.88, -0.62, 0.1)], [0.23, 0.205, 0.17, 0.16], main, 0.08)
    c.ball((0, 0.60, 0.05), (0.52, 0.36, 0.42), main, 0.03, cut=True)
    def pattern(p, k):
        y, x = p[:, 1], p[:, 0]
        body = np.abs(x) < 0.60
        c_ = np.broadcast_to(hexa(main), p.shape)
        band = (np.abs(y - 0.12) < 0.17) & body
        c_ = blend(c_, "#f3e6cc", band * 1.0)
        zig = np.abs(((x / 0.16) % 1) - 0.5) * 2 * 0.16
        c_ = blend(c_, "#2f7a5c", (band & (np.abs(y - 0.04 - zig) < 0.034)) * 1.0)
        for e in (0.31, -0.07):
            c_ = blend(c_, "#e0a53c", ((np.abs(y - e) < 0.024) & body) * 1.0)
        arm = np.abs(x) > 0.68
        c_ = blend(c_, "#f3e6cc", (arm & (np.abs(y + 0.30) < 0.05)) * 1.0)
        return blend(c_ * 0.80, c_, knit(p))
    c.tint = pattern
    c.skin(t, "knit")
    n = 30
    for (x, y, z, rx, rz, lean, h) in ((0, 0.55, 0.0, 0.285, 0.215, 0, 0.16), (0, -0.76, 0, 0.52, 0.215, 0, 0.16), (-0.885, -0.66, 0.1, 0.165, 0.165, 0, 0.15), (0.885, -0.66, 0.1, 0.165, 0.165, 0, 0.15)):
        for i in range(n if rx > 0.2 else 16):
            a = i * TAU / (n if rx > 0.2 else 16)
            t.capsule((x + math.cos(a) * rx, y, z + math.sin(a) * rz), 0.036, h, dark(main, 0.08 if i % 2 else 0.2), finish="knit")


@icon(yaw=0.0, tilt=0.05)
def scarf(t):
    c1, c2 = "#c4463c", "#f3e6cc"
    def ribbon(line, wide, thick=0.17, flip=(0, 0, 1), stripes=9, seed=0):
        q = smooth(line, 16)
        d = np.gradient(q, axis=0)
        d /= np.linalg.norm(d, axis=1, keepdims=True)
        far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))])
        x = np.cross(d, flip)
        x /= np.linalg.norm(x, axis=1, keepdims=True)
        z = np.cross(x, d)
        a = np.linspace(0, TAU, 60)
        px, pz = np.sign(np.cos(a)) * np.abs(np.cos(a)) ** 0.7 * wide / 2, np.sign(np.sin(a)) * np.abs(np.sin(a)) ** 0.8 * thick / 2
        p = q[:, None] + x[:, None] * px[None, :, None] + z[:, None] * pz[None, :, None]
        flat = np.stack([np.repeat(px[None], len(q), 0), np.repeat(far[:, None], 60, 1)], -1)
        k = knit(flat, 0.085, 0.07)
        c = blend(c1, c2, (np.floor(far / 0.20) % 2)[:, None] * np.ones(60))
        t.surface(p, blend(c * 0.80, c, k), 0.01, "knit")
        return q[-1], d[-1], x[-1]
    a = np.linspace(-0.25, TAU + 0.05, 15)
    ribbon(np.stack([np.sin(a) * 0.62, 0.42 + 0.10 * np.cos(a), np.cos(a) * 0.40], 1), 0.40, 0.20, (0, 0, 1) if False else (0.001, 0.02, 1))
    for x, l, lean in ((-0.12, -1.02, -0.10), (0.22, -0.80, 0.16)):
        e, d, w = ribbon([(x * 0.6, 0.42, 0.52), (x, 0.0, 0.52), (x + lean * 0.6, l * 0.5, 0.50), (x + lean, l, 0.46)], 0.40)
        for i in range(8):
            f = e + w * (i - 3.5) * 0.052
            t.path([f, f + d * 0.12 + (0.01 * (-1) ** i, 0, 0), f + d * 0.24], [0.024, 0.022, 0.026], c1 if i % 2 else c2, "wool")
    c = Clay(0.02)
    t.ball((0.04, 0.36, 0.56), (0.46, 0.36, 0.26), c1, finish="knit")


@icon(yaw=-0.45, tilt=0.2)
def blanket(t):
    colors = ("#c4463c", "#f3e6cc", "#3f7d8c", "#e0a53c")
    def plaid(p):
        x, z = p[:, 0], p[:, 2] + p[:, 1]
        c = np.broadcast_to(hexa("#c4463c"), p.shape)
        c = blend(c, "#8f2a28", (np.abs((x / 0.42) % 1 - 0.5) < 0.16) * 0.6)
        c = blend(c, "#8f2a28", (np.abs((z / 0.42) % 1 - 0.5) < 0.16) * 0.6)
        c = blend(c, "#f3e6cc", (np.abs((x / 0.42) % 1 - 0.02) < 0.05) * 0.85)
        c = blend(c, "#f3e6cc", (np.abs((z / 0.42) % 1 - 0.02) < 0.05) * 0.85)
        return blend(c, "#e0a53c", (np.abs((x / 0.42) % 1 - 0.5) < 0.03) * 0.8)
    for i, (y, w, d) in enumerate(((-0.42, 1.75, 1.20), (-0.18, 1.72, 1.16), (0.06, 1.74, 1.18), (0.30, 1.70, 1.14))):
        c = Clay(0.02)
        c.box((0, y, 0), (w, 0.25, d), colors[0], 0.02, soft=0.115)
        c.tint = lambda p, k: plaid(p)
        c.skin(t, "cloth")
    for y in (-0.30, -0.06, 0.18):
        t.box((0, y, 0.0), (1.60, 0.02, 1.06), "#7a2220", finish="cloth")
    for i in range(24):
        x = -0.80 + i * 1.6 / 23
        t.path([(x, 0.36, 0.55), (x, 0.24, 0.62), (x, 0.10, 0.625)], [0.024, 0.022, 0.026], "#f3e6cc" if i % 2 else "#c4463c", "wool")
    bow_ = Clay(0.02)
    t.box((0.0, -0.06, 0), (0.10, 1.02, 1.26), "#e3cfa0", soft=0.02, finish="cloth")
    bow(t, (0, 0.44, 0), 0.40, "#e3cfa0")


# ---------------------------------------------------------------- flowers

@icon(tilt=0.0, roll=0.05)
def bouquet(t):
    s, a = np.meshgrid(np.linspace(0, 1, 50), np.linspace(0, TAU, 150), indexing="ij")
    r = 0.13 + 0.62 * s ** 1.25 + 0.035 * np.sin(a * 12) * s
    y = -1.05 + 1.12 * s + 0.09 * np.sin(a * 6 + 1) * s ** 4
    t.surface(np.stack([np.cos(a) * r, y, np.sin(a) * r * 0.85], -1), blend("#e9d3a4", "#f6e8c6", s), 0.02, "bread")
    t.ball((0, 0.12, 0), (1.2, 0.7, 1.0), "#3f7a2c", finish="leaf")
    for i in range(16):
        b = i * TAU / 16
        t.leaf((math.cos(b) * 0.42, 0.05, math.sin(b) * 0.35), (math.cos(b) * 0.48, 0.26 + 0.1 * (i % 2), math.sin(b) * 0.4), 0.22, mix(LEAF, "#7fb84a", shuffle(i)), veins=3, detail=0.5)
    for x, y, z, k, c in ((-0.32, 0.42, 0.36, 0.42, "#d9345a"), (0.34, 0.38, 0.40, 0.42, "#f0a0b4"), (0.0, 0.70, 0.16, 0.44, "#f6e6d0"), (0.02, 0.18, 0.58, 0.38, "#f2b04a")):
        rose_head(t, (x, y, z), k, c, (x * 0.6, 0.6, 0.8))
    for x, y, z, c in ((-0.60, 0.60, 0.05, "#8a63d0"), (0.62, 0.62, 0.05, "#f3efe4"), (-0.62, 0.15, 0.36, "#f3efe4"), (0.60, 0.12, 0.40, "#8a63d0"), (0.28, 0.95, -0.1, "#8a63d0"), (-0.30, 0.95, -0.1, "#e98fc0")):
        flower(t, (x, y, z), 0.42, c, up=(x, 0.5, 0.9))
    t.ring((0, -0.60, 0), 0.32, 0.045, "#c9382f", finish="cloth")
    bow(t, (0, -0.62, 0.34), 0.46, "#c9382f")


@icon(tilt=0.32)
def flower_crown(t):
    r = 0.80
    for k in range(3):
        b = np.linspace(0, TAU, 160, endpoint=False)
        w = b * 13 + k * TAU / 3
        t.path(np.stack([np.cos(b) * (r + 0.045 * np.cos(w)), 0.045 * np.sin(w), np.sin(b) * (r + 0.045 * np.cos(w))], 1), 0.034, ("#7a9a45", "#8f7a45", "#6a8a3a")[k], "leaf", soft=False, closed=True)
    colors = ("#e98fc0", "#f3efe4", "#8a63d0", "#f2b04a", "#d9345a")
    for i in range(30):
        b = i * TAU / 30
        o = np.array((math.cos(b), 0, math.sin(b)))
        t.leaf(o * r, (np.array((-o[2], 0, o[0])) * (0.2 if i % 2 else -0.2) + o * (0.13 if i % 3 else -0.10) + (0, 0.09, 0)), 0.12, mix(LEAF, "#8cc04a", shuffle(i)), veins=0, detail=0.4)
    for i in range(12):
        b = i * TAU / 12 + 0.1
        o = np.array((math.cos(b), 0, math.sin(b)))
        flower(t, o * r + (0, 0.09, 0), 0.44 if i % 2 else 0.36, colors[i % 5], up=o * 0.35 + (0, 0.8, 0.45))


# ---------------------------------------------------------------- sacks, jars and tools

def sack(t, color, y0=-0.85, open_=True, r=0.72, tall=1.35):
    s, a = np.meshgrid(np.linspace(0, 1, 90), np.linspace(0, TAU, 200), indexing="ij")
    k = np.interp(s, [0, 0.05, 0.14, 0.45, 0.78, 0.90, 1.0], [0, 0.70, 0.94, 1.0, 0.86, 0.80, 0.82])
    k = k * (1 + 0.025 * np.sin(a * 9 + s * 3) * step(s, 0.5, 1) + 0.02 * np.sin(a * 5 + s * 7))
    q = np.stack([np.cos(a) * k * r * 1.06, y0 + s * tall, np.sin(a) * k * r * 0.86], -1)
    t.surface(q, blend(color, dark(color, 0.14), fuzz(q * 6) * 0.8), 0.03, "burlap")
    b = np.linspace(0, TAU, 120, endpoint=False)
    t.path(np.stack([np.cos(b) * r * 0.90, y0 + tall + 0.025 * np.sin(b * 7), np.sin(b) * r * 0.735], 1), 0.085, light(color, 0.10), "burlap", soft=False, closed=True)


def emblem(t, z, at, size, paint_, r=0.42):
    t.plate(circle(r), 0.03, "#f3e4c0", at=(at[0], at[1], z), rot=(-0.04, 0, 0), soft=0.01, finish="burlap")


@icon(yaw=-0.25, tilt=0.14)
def feed(t):
    sack(t, "#d3aa6a")
    for i in range(170):
        y = 1 - 1.0 * (i + 0.5) / 170
        b = i * 2.39996
        o = np.array((math.cos(b) * math.sqrt(1 - y * y) * 0.62, 0.50 + y * 0.26, math.sin(b) * math.sqrt(1 - y * y) * 0.51))
        t.ball(o, (0.10, 0.115, 0.075), ("#f0b83c", "#f6cf62", "#c98a3a", "#e0a02e")[i % 4], (shuffle(i, 1) * 3, shuffle(i, 2) * 3, 0), "skin", 0.4)
    with t.at((0.0, -0.22, 0.605), (-0.03, 0, 0)):
        t.plate(circle(0.36), 0.03, "#b8452f", soft=0.01, finish="burlap")
        t.plate(circle(0.31), 0.03, "#f3e4c0", at=(0, 0, 0.006), soft=0.01, finish="burlap")
        with t.at((0, 0.02, 0.03), None, 0.72):  # a hen
            t.plate(smooth([(-0.26, 0.10), (-0.14, -0.14), (0.05, -0.20), (0.20, -0.06), (0.20, 0.12), (0.17, 0.26), (0.06, 0.24), (0.02, 0.06), (-0.12, 0.04)], 8, True), 0.03, "#b8452f", soft=0.01, finish="burlap", cell=0.008)
            t.plate([(0.19, 0.20), (0.29, 0.16), (0.19, 0.13)], 0.03, "#e0a02e", soft=0.006, finish="burlap")
            for x in (0.0, 0.08):
                t.box((x, -0.25, 0), (0.02, 0.12, 0.03), "#e0a02e", soft=0.005)
    for i, (x, z) in enumerate(((0.62, 0.72), (0.78, 0.55), (0.50, 0.84), (0.90, 0.74), (0.70, 0.90))):
        t.ball((x, -0.80, z), (0.115, 0.08, 0.10), ("#f0b83c", "#f6cf62", "#c98a3a")[i % 3], (0, i, 0), "skin", 0.5)


@icon(yaw=-0.25, tilt=0.14)
def fertilizer(t):
    sack(t, "#cfc09a")
    t.ball((0, 0.44, 0), (1.18, 0.52, 0.96), "#5a3822", finish="earth")
    for i in range(70):
        y = 1 - 1.0 * (i + 0.5) / 70
        b = i * 2.39996
        o = np.array((math.cos(b) * math.sqrt(1 - y * y) * 0.58, 0.45 + y * 0.27, math.sin(b) * math.sqrt(1 - y * y) * 0.47))
        t.ball(o, 0.10 + 0.06 * shuffle(i), mix("#4a2e1c", "#8a5a38", shuffle(i, 3)), finish="earth", detail=0.4)
    t.path([(0, 0.66, 0.05), (0.02, 0.92, 0.05)], 0.035, STEM, "leaf", soft=False)
    t.leaf((0.02, 0.90, 0.05), (-0.36, 0.18, 0.08), 0.26, "#5fa83a", up=(0, 0.7, 0.7), veins=5)
    t.leaf((0.02, 0.90, 0.05), (0.38, 0.24, 0.08), 0.28, "#6fb844", up=(0, 0.7, 0.7), veins=5)
    with t.at((0.0, -0.22, 0.605), (-0.03, 0, 0)):
        t.plate(circle(0.36), 0.03, "#4f8f3a", soft=0.01, finish="burlap")
        t.plate(circle(0.31), 0.03, "#f3e9cc", at=(0, 0, 0.006), soft=0.01, finish="burlap")
        t.leaf((0.0, -0.20, 0.03), (-0.20, 0.32, 0.0), 0.19, "#4f8f3a", up=(0, 0, 1), veins=4, detail=0.6)
        t.leaf((0.0, -0.20, 0.03), (0.20, 0.32, 0.0), 0.19, "#5fa83a", up=(0, 0, 1), veins=4, detail=0.6)


@icon(yaw=-0.2, tilt=0.08)
def medicine(t):
    r = 0.62
    t.lathe((0, 0, 0), [(0, 0.40), (0.42, 0.42), (r, 0.22), (r, -0.86), (r * 0.9, -0.95), (0, -0.95)], "#b5622a", finish="gem")
    t.tube((0, 0.62, 0), 0.47, 0.47, 0.36, "#f3ead6", soft=0.06, finish="ceramic")
    for i in range(30):
        a = i * TAU / 30
        t.capsule((math.cos(a) * 0.47, 0.60, math.sin(a) * 0.47), 0.022, 0.26, "#e6d9bd", finish="ceramic")
    label(t, r + 0.012, -0.32, 0.80, lambda c, u, w: disc_mark(c, u, w, [(0, -0.20, 0.32, 0.26, "#3f8a8c"), (-0.36, 0.16, 0.12, 0.16, "#3f8a8c"), (-0.13, 0.36, 0.13, 0.18, "#3f8a8c"), (0.13, 0.36, 0.13, 0.18, "#3f8a8c"), (0.36, 0.16, 0.12, 0.16, "#3f8a8c")]), 1.05, "#f6ecd4")
    with t.at((0.62, -0.72, 0.62), (0.0, 0.5, 0.12)):
        t.path([(-0.1, 0, 0), (0.55, 0.10, 0)], [0.035, 0.05], STEEL, "metal", soft=False)
        t.ball((-0.24, -0.02, 0), (0.40, 0.13, 0.28), STEEL, finish="metal")
        t.ball((-0.24, 0.035, 0), (0.33, 0.09, 0.22), "#d9465a", finish="gem")


@icon(yaw=-0.2, tilt=0.12)
def vitamins(t):
    r = 0.56
    t.lathe((0, 0, 0), [(0, 0.40), (0.36, 0.42), (r, 0.22), (r, -0.80), (r * 0.9, -0.89), (0, -0.89)], "#f0a02c", finish="gem")
    t.tube((0, 0.60, 0), 0.42, 0.42, 0.34, "#f6f0e0", soft=0.06, finish="ceramic")
    label(t, r + 0.012, -0.30, 0.74, lambda c, u, w: disc_mark(c, u, w, [(0, 0, 0.62, 0.62, "#f0a02c"), (0, 0, 0.52, 0.52, "#fbd488"), (0.3, 0.7, 0.24, 0.12, "#5c9f3a")] + [(math.cos(i * TAU / 7) * 0.29, math.sin(i * TAU / 7) * 0.29, 0.12, 0.12, "#f08a1c") for i in range(7)]), 1.05, "#f6ecd4")
    for i, (x, z, c, d) in enumerate(((-0.66, 0.50, "#d9465a", 0), (-0.30, 0.80, "#f3c552", 1), (0.12, 0.88, "#5fae4a", 0), (0.52, 0.72, "#3f8fc0", 1), (0.80, 0.42, "#d9465a", 0), (-0.02, 0.62, "#f0902a", 0), (-0.55, 0.86, "#9a6ad0", 0))):
        if d:
            t.path([(x - 0.11, -0.78, z), (x + 0.0, -0.78, z)], 0.095, c, "gem", soft=False)
            t.path([(x + 0.0, -0.78, z), (x + 0.11, -0.78, z)], 0.094, "#fbf5e6", "ceramic", soft=False)
        else:
            t.ball((x, -0.78, z), (0.24, 0.19, 0.24), c, finish="gem")


@icon(yaw=-0.25, tilt=0.06)
def pest_spray(t):
    t.lathe((0, 0, 0), [(0, 0.30), (0.17, 0.30), (0.20, 0.18), (0.36, 0.02), (0.50, -0.16), (0.52, -0.40), (0.52, -0.88), (0.46, -0.97), (0, -0.97)], "#5fae5a", finish="ceramic")
    t.tube((0, 0.38, 0), 0.20, 0.20, 0.20, "#f3ead6", soft=0.04, finish="ceramic")
    c = Clay(0.013)
    red = "#d3432f"
    c.box((-0.08, 0.68, 0), (0.62, 0.30, 0.26), red, 0.02, soft=0.10)
    c.limb((-0.30, 0.70, 0), (-0.56, 0.72, 0), 0.09, 0.08, red, 0.03, flat=True)
    c.limb((0, 0.44, 0), (0, 0.62, 0), 0.12, 0.13, red, 0.04)
    c.line([(-0.16, 0.56, 0), (-0.24, 0.40, 0), (-0.38, 0.28, 0)], [0.06, 0.05, 0.04], red, 0.03)
    c.skin(t, "ceramic")
    t.tube((-0.60, 0.72, 0), 0.085, 0.10, 0.10, "#f3ead6", (0, 0, PI / 2), 0.02, "ceramic")
    for i in range(12):
        a, d = (shuffle(i) - 0.5) * 0.9, 0.12 + 0.30 * shuffle(i, 2)
        t.ball((-0.68 - math.cos(a) * d, 0.72 + math.sin(a) * d, 0.1 * (shuffle(i, 3) - 0.5)), 0.05 + 0.05 * shuffle(i, 4), "#bfe3ee", finish="gem", detail=0.5)
    label(t, 0.532, -0.48, 0.66, lambda c, u, w: disc_mark(c, u, w, [(0, -0.05, 0.60, 0.60, "#d3432f"), (0, -0.05, 0.46, 0.46, "#f6ecd4"), (0, -0.12, 0.17, 0.30, "#3a3030"), (0, 0.24, 0.12, 0.12, "#3a3030"), (-0.24, 0.0, 0.14, 0.03, "#3a3030"), (0.24, 0.0, 0.14, 0.03, "#3a3030"), (-0.24, -0.18, 0.14, 0.03, "#3a3030"), (0.24, -0.18, 0.14, 0.03, "#3a3030")]), 1.0, "#f6ecd4")


@icon(yaw=0.0, tilt=0.05)
def stethoscope(t):
    tube_ = "#2f8f8c"
    t.path([(-0.62, 0.52, 0), (-0.60, 0.10, 0), (-0.30, -0.28, 0.04), (-0.10, -0.36, 0.05), (0.10, -0.28, 0.04), (0.40, 0.10, 0), (0.42, 0.52, 0)], 0.062, tube_, "ceramic")
    t.path([(-0.10, -0.36, 0.05), (-0.08, -0.72, 0.05), (0.18, -0.96, 0.05), (0.56, -0.86, 0.05), (0.70, -0.50, 0.05), (0.72, -0.20, 0.05)], 0.066, tube_, "ceramic")
    for s, x in ((-1, -0.62), (1, 0.42)):
        t.path([(x, 0.48, 0), (x, 0.80, 0), (x - s * 0.10, 1.0, 0), (x - s * 0.22, 1.05, 0.02)], 0.042, STEEL, "metal")
        t.ball((x - s * 0.24, 1.055, 0.02), 0.13, "#3a3a44", finish="satin")
    with t.at((0.72, 0.04, 0.10), (0, -0.25, 0)):
        t.tube((0, 0, 0), 0.33, 0.33, 0.13, STEEL, F, 0.04, "metal")
        t.ring((0, 0, 0.06), 0.28, 0.045, STEEL, F, "metal")
        t.tube((0, 0, 0.06), 0.25, 0.25, 0.04, "#f6ecd4", F, 0.012, "ceramic")
        t.plate(heart(0.26), 0.05, "#d3334a", at=(0, -0.005, 0.09), soft=0.02, finish="ceramic")


@icon(yaw=0.0, tilt=0.03)
def sick(t):
    c = Clay(0.02)
    c.ball((0, 0, 0), (1.7, 1.62, 1.5), "#b9c95a", 0.02)
    c.paint((-0.45, -0.18, 0.6), (0.42, 0.3, 0.5), "#8fae3e", 0.8)
    c.paint((0.45, -0.18, 0.6), (0.42, 0.3, 0.5), "#8fae3e", 0.8)
    c.skin(t, "skin")
    for s in (-1, 1):
        t.path([(s * 0.18, 0.10, 0.73), (s * 0.30, 0.04, 0.70), (s * 0.45, 0.08, 0.64)], [0.022, 0.035, 0.022], "#4a3a20", "satin")
        t.path([(s * 0.14, 0.30, 0.70), (s * 0.30, 0.34, 0.66), (s * 0.46, 0.26, 0.60)], [0.018, 0.028, 0.016], "#6a6a2a", "satin")
    t.path([(-0.24, -0.38, 0.68), (-0.10, -0.30, 0.71), (0.04, -0.36, 0.71), (0.18, -0.29, 0.70), (0.30, -0.36, 0.66)], [0.018, 0.03, 0.03, 0.03, 0.018], "#4a3a20", "satin")
    with t.at((0.24, -0.34, 0.74), (0.25, 0.4, -0.95)):
        t.path([(0, 0, 0), (0, 0.72, 0)], 0.062, "#e8f0f0", "ceramic", soft=False)
        t.path([(0, 0.05, 0.035), (0, 0.45, 0.035)], 0.03, "#d3334a", "ceramic", soft=False)
        t.ball((0, -0.02, 0), 0.13, "#d3334a", finish="ceramic")
    # A cool bag on the head.
    b = Clay(0.02)
    b.ball((0.04, 0.80, 0.0), (1.05, 0.52, 0.95), "#4a94b8", 0.03)
    b.ball((0.06, 1.02, 0.02), (0.56, 0.30, 0.5), "#4a94b8", 0.12)
    b.tint = lambda p, k: blend(k, "#e6f0f0", (np.floor((p[:, 0] + p[:, 1] * 0.3) / 0.13) % 2) * 0.55)
    b.skin(t, "cloth")
    t.tube((0.06, 1.20, 0.02), 0.17, 0.17, 0.13, "#f3ead6", soft=0.04, finish="ceramic")


@icon(yaw=0.35, tilt=0.12)
def watering_can(t):
    c1 = "#4a94b8"
    r = 0.56
    t.lathe((0, 0, 0), [(0.50, 0.42), (0.54, 0.44), (0.56, 0.40), (0.60, -0.62), (0.64, -0.66), (0.62, -0.72), (0, -0.72)], c1, finish="ceramic", sharp=True)
    t.lathe((0, 0, 0), [(0.50, 0.42), (0.52, 0.0), (0, -0.05)], dark(c1, 0.35), finish="ceramic", sharp=True)
    for y in (0.20, -0.42):
        t.ring((0, y, 0), 0.575 if y > 0 else 0.60, 0.022, light(c1, 0.25), finish="ceramic")
    t.lathe((0, 0, 0), [(0.0, 0.50), (0.30, 0.46), (0.52, 0.43)], c1, finish="ceramic")
    t.path([(0.50, -0.38, 0), (0.85, -0.10, 0), (1.12, 0.36, 0)], [0.15, 0.10, 0.08], c1, "ceramic")
    with t.at((1.17, 0.45, 0), (0, 0, -0.55)):
        t.lathe((0, 0, 0), [(0, 0.15), (0.20, 0.12), (0.225, 0.06), (0.10, -0.12), (0, -0.14)], "#e8b34a", finish="gold")
        for i in range(12):
            q = scatter(12, 0.16)[i]
            t.ball((q[0], 0.135, q[1]), 0.03, "#7a5420", finish="satin", detail=0.4)
    t.path([(-0.55, 0.30, 0), (-0.98, 0.34, 0), (-1.05, -0.05, 0), (-0.58, -0.48, 0)], 0.06, "#e8b34a", "gold")
    t.path([(-0.34, 0.42, 0), (-0.28, 0.80, 0), (0.10, 0.92, 0), (0.42, 0.72, 0), (0.44, 0.42, 0)], 0.058, "#e8b34a", "gold")
    flower(t, (0.05, -0.10, 0.60), 0.42, "#f6ead0", up=(0, 0.05, 1))
    for i, (x, y) in enumerate(((1.36, 0.36), (1.48, 0.18), (1.30, 0.14), (1.42, -0.04))):
        t.lathe((x, y - 0.02, 0.05 * (i % 2)), np.array([(0, 0.62), (0.05, 0.50), (0.14, 0.26), (0.225, 0.02), (0.2, -0.14), (0.10, -0.235), (0, -0.25)]) * 0.2, "#6fbfe2", finish="gem")


@icon(yaw=0.0, tilt=0.18)
def cooking_pot(t):
    c1 = "#c4463c"
    t.lathe((0, 0, 0), [(0.80, 0.22), (0.86, 0.22), (0.86, 0.16), (0.84, -0.38), (0.70, -0.60), (0, -0.62)], c1, finish="ceramic")
    t.lathe((0, 0, 0), [(0, 0.52), (0.30, 0.50), (0.62, 0.40), (0.84, 0.27), (0.87, 0.24), (0.84, 0.20), (0, 0.20)], light(c1, 0.06), finish="ceramic")
    t.ring((0, 0.225, 0), 0.86, 0.028, STEEL, finish="metal")
    t.tube((0, 0.55, 0), 0.10, 0.08, 0.10, STEEL, finish="metal")
    t.ball((0, 0.66, 0), (0.32, 0.18, 0.32), "#8a5730", finish="wood")
    for s in (-1, 1):
        t.path([(s * 0.82, 0.06, -0.17), (s * 1.08, 0.12, -0.14), (s * 1.10, 0.12, 0.14), (s * 0.82, 0.06, 0.17)], 0.06, c1, "ceramic")
    for i in range(9):
        a = i * TAU / 9 + 0.17
        with t.at((math.sin(a) * 0.855, -0.14, math.cos(a) * 0.855), (0, a, 0)):
            for k in range(5):
                b = k * TAU / 5
                t.ball((math.cos(b) * 0.075, math.sin(b) * 0.075, 0), (0.10, 0.10, 0.04), "#f6ead0", finish="ceramic", detail=0.5)
            t.ball((0, 0, 0.01), (0.07, 0.07, 0.05), "#f0b040", finish="ceramic", detail=0.5)


@icon(yaw=0.6, tilt=0.06)
def wooden_llama(t):
    w = "#d3a062"
    c = Clay(0.016)
    c.box((0, 0.02, 0), (0.44, 0.46, 0.92), w, 0.05, soft=0.17)
    c.limb((0, 0.16, 0.34), (0, 0.78, 0.46), 0.155, 0.125, w, 0.08)
    c.box((0, 0.88, 0.56), (0.27, 0.27, 0.46), w, 0.05, (0.12, 0, 0), soft=0.11)
    for s in (-1, 1):
        c.limb((s * 0.075, 1.0, 0.44), (s * 0.095, 1.24, 0.43), 0.048, 0.02, w, 0.02)
        for z in (-0.32, 0.32):
            c.limb((s * 0.13, -0.1, z), (s * 0.14, -0.56, z), 0.085, 0.075, w, 0.03, flat=True)
    c.limb((0, 0.2, -0.44), (0, 0.33, -0.56), 0.07, 0.05, w, 0.03)
    c.skin(t, "wood")
    for z in (-0.02,):
        t.lathe((0, 0.03, z), [(0.252, 0.22), (0.27, 0.20), (0.27, -0.20), (0.252, -0.22)], "#c4463c", (PI / 2, 0, 0), "cloth", sharp=True)
        for q, col in ((-0.17, "#f0b040"), (0.17, "#f0b040"), (0.0, "#3f8a8c")):
            t.ring((0, 0.03, z + q), 0.272, 0.02, col, (PI / 2, 0, 0), "cloth")
    t.ring((0, 0.55, 0.42), 0.145, 0.032, "#c4463c", (0.2, 0, 0), "cloth")
    t.ball((0, 0.46, 0.585), 0.09, BRASS, finish="gold")
    for s in (-1, 1):
        t.ball((s * 0.125, 0.94, 0.58), (0.04, 0.075, 0.075), "#2e1c18", finish="eye")
        t.ball((s * 0.142, 0.96, 0.60), 0.022, "#ffffff", finish="glow")
        t.ball((s * 0.05, 0.86, 0.79), 0.035, "#6a4028", finish="satin")
    plank(t, (0, -0.60, 0), (0.52, 0.10, 1.10), "#3f8a8c")
    for s in (-1, 1):
        for z in (-0.36, 0.36):
            t.tube((s * 0.31, -0.68, z), 0.17, 0.17, 0.10, "#c4463c", (0, 0, PI / 2), 0.03, "ceramic")
            t.tube((s * 0.355, -0.68, z), 0.075, 0.075, 0.06, "#f0b040", (0, 0, PI / 2), 0.02, "ceramic")


@icon(yaw=-0.4, tilt=0.14)
def wood(t):
    def log(at, rot, long, r, seed):
        with t.at(at, rot):
            s, a = np.meshgrid(np.linspace(0, 1, 70), np.linspace(0, TAU, 140), indexing="ij")
            q = np.stack([np.cos(a) * r, (s - 0.5) * long, np.sin(a) * r], -1)
            n = fuzz(np.stack([np.cos(a) * 6, s * long * 1.6, np.sin(a) * 6], -1), seed)
            q[..., 0] *= 1 + 0.10 * (n - 0.5)
            q[..., 2] *= 1 + 0.10 * (n - 0.5)
            t.surface(q, blend(blend("#6a452c", "#9a6a44", step(n, 0.3, 0.7)), "#4a2e1e", step(np.abs(n - 0.5), 0.05, 0.0) * 0.6), 0.01, "wood", local=np.roll(q, -1, -1))
            for e in (-1, 1):
                k, b = np.meshgrid(np.linspace(0, 1, 60), np.linspace(0, TAU, 90), indexing="ij")
                w = k * (1 + 0.05 * np.sin(b * 3 + seed))
                ring_ = 0.5 + 0.5 * np.sin(w * 34)
                c = blend(blend("#e8c48c", "#c9955a", ring_ * 0.65), "#6a452c", step(k, 0.90, 0.94))
                t.surface(np.stack([np.cos(b) * k * r * 0.995, 0 * k + e * long / 2, np.sin(b) * k * r * 0.995], -1), c, 0.012, "satin")
    side = (0, 0, PI / 2)
    for i, (y, z) in enumerate(((-0.36, -0.38), (-0.36, 0.08), (-0.36, 0.54), (0.04, -0.15), (0.04, 0.31), (0.43, 0.08))):
        log((0.03 * (-1) ** i, y, z), side, 1.75 + 0.06 * (i % 3), 0.225, i)
    for x in (-0.45, 0.45):
        t.path([(x, -0.58, 0.78), (x, -0.1, 0.72), (x, 0.42, 0.36), (x, 0.69, 0.08), (x, 0.42, -0.20), (x, -0.1, -0.56), (x, -0.58, -0.62)], 0.03, "#d9bd88", "cloth", steps=6)


@icon(yaw=-0.5, tilt=0.18)
def crate(t):
    for s in (-1, 1):
        for i in range(3):
            y = -0.52 + i * 0.27
            plank(t, (0, y, s * 0.52), (1.60, 0.24, 0.07), mix("#b67f46", "#cf9a5c", shuffle(i, s)))
            plank(t, (s * 0.80, y, 0), (0.07, 0.24, 1.0), mix("#b67f46", "#cf9a5c", shuffle(i, s + 5)))
        for x in (-0.80, 0.80):
            plank(t, (x, -0.25, s * 0.54), (0.13, 0.86, 0.12), "#8f5b31")
    plank(t, (0, -0.62, 0), (1.5, 0.06, 1.0), "#8f5b31")
    t.box((0, -0.05, 0), (1.5, 0.2, 0.95), "#5a3822", finish="earth")
    t.more(made("cabbage"), (-0.44, 0.24, -0.16), (0.4, 0.2, 0), 0.40)
    t.more(made("tomato"), (0.10, 0.18, 0.26), (0.3, 0.4, 0.1), 0.27)
    t.more(made("tomato"), (0.48, 0.18, 0.20), (0.3, 1.4, -0.2), 0.26)
    t.more(made("eggplant"), (0.44, 0.30, -0.26), (0.2, 0, -0.9), 0.46)
    t.more(made("corn"), (0.0, 0.36, -0.30), (0.1, 0, 0.1), 0.52)
    with t.at((-0.42, 0.14, 0.32), (0.4, 0.2, 1.75), 0.36):
        first.one_carrot(t, 2, 0.8)


@icon(yaw=-0.25, tilt=0.16)
def basket(t):
    wicker(t, 0.66, 0.92, 0.72, "#c08a45", rows=7, y0=-0.72)
    braided(t, [(-0.90, -0.05, 0), (-0.84, 0.50, 0), (-0.50, 0.96, 0), (0, 1.10, 0), (0.50, 0.96, 0), (0.84, 0.50, 0), (0.90, -0.05, 0)], 0.07, "#a9713a")
    s, a = np.meshgrid(np.linspace(0, 1, 50), np.linspace(0, TAU, 160), indexing="ij")
    r = np.interp(s, [0, 0.55, 0.7, 1], [0.70, 0.90, 1.0, 1.02])
    y = np.interp(s, [0, 0.55, 0.7, 1], [-0.05, 0.06, 0.03, -0.30]) - 0.10 * np.abs(np.sin(a * 2)) * step(s, 0.6, 1)
    line = (np.floor(a * 40 / TAU) % 2 + np.floor(s * 12) % 2) / 2
    t.surface(np.stack([np.cos(a) * r, y, np.sin(a) * r], -1), blend("#f3ead6", "#c4463c", line * 0.95), 0.025, "cloth")
    t.ball((0, -0.1, 0), (1.5, 0.4, 1.5), "#8a5a34", finish="straw")
    t.more(made("mango"), (-0.38, 0.28, -0.12), (0.1, 0, 0.2), 0.42)
    t.more(made("grapes"), (0.42, 0.22, 0.36), (-0.6, 0, 0.1), 0.44)
    t.more(made("banana"), (0.22, 0.38, -0.34), (-0.4, 0.5, 0.8), 0.48)
    for x, y, z, c in ((-0.42, 0.20, 0.42, "#c9302a"), (-0.05, 0.22, 0.50, "#d9452f"), (-0.02, 0.36, 0.10, "#c9302a")):
        fruit(t, [(0, 0.78), (0.16, 0.84), (0.52, 0.88), (0.94, 0.42), (0.98, -0.05), (0.74, -0.68), (0.36, -0.90), (0.1, -0.84), (0, -0.82)], lambda p, a, y_: blend(blend(c, "#e8973a", step(fuzz(np.stack([np.cos(a) * 3, y_ * 0.8, np.sin(a) * 3], -1)), 0.45, 0.8) * 0.6), "#e9d27a", step(y_, 0.72, 0.9) * 0.5), (x, y, z), (0.2, x, 0.1), 0.235)
        t.path([(x, y + 0.17, z), (x + 0.03, y + 0.30, z)], 0.02, "#6a4a2a", "wood", soft=False)


@icon(yaw=-0.5, tilt=0.12)
def harvest_cart(t):
    for i in range(3):
        for s in (-1, 1):
            plank(t, (0, -0.02 + i * 0.21, s * 0.52), (1.90, 0.19, 0.07), mix("#a9713f", "#c08a50", shuffle(i, s)))
        plank(t, (-0.95, -0.02 + i * 0.21, 0), (0.07, 0.19, 1.02), "#b57e45")
        plank(t, (0.95, -0.02 + i * 0.21, 0), (0.07, 0.19, 1.02), "#b57e45")
    plank(t, (0, -0.12, 0), (1.95, 0.08, 1.05), "#8f5b31")
    for x in (-0.95, 0.95):
        for z in (-0.54, 0.54):
            plank(t, (x, 0.18, z), (0.11, 0.74, 0.11), "#7d4d29")
    for x in (-0.52, 0.52):
        for z in (-0.66, 0.66):
            with t.at((x, -0.32, z), F):
                t.ring((0, 0, 0), 0.36, 0.065, "#8f5b31", finish="wood")
                t.ring((0, 0, 0), 0.425, 0.022, IRON, finish="metal")
                t.tube((0, 0, 0), 0.10, 0.10, 0.17, "#7d4d29", finish="wood")
                for k in range(8):
                    a = k * TAU / 8
                    t.path([(0, 0, 0), (math.cos(a) * 0.34, 0, math.sin(a) * 0.34)], 0.032, "#b57e45", "wood", soft=False)
    t.box((0, 0.40, 0), (1.8, 0.2, 0.95), "#c9a050", finish="straw")
    t.more(made("kalabasa"), (-0.52, 0.70, 0.02), (0.1, 0.3, 0), 0.44)
    t.more(made("cabbage"), (0.12, 0.66, 0.20), (0.5, 0.2, 0), 0.36)
    t.more(made("corn"), (0.02, 0.78, -0.26), (0, 0, 0.3), 0.50)
    t.more(made("tomato"), (0.55, 0.62, 0.26), (0.3, 0.4, 0), 0.25)
    t.more(made("tomato"), (0.80, 0.60, 0.0), (0.3, 1.4, 0), 0.24)
    t.more(made("eggplant"), (0.62, 0.70, -0.24), (0.1, 0, -0.7), 0.40)


# ---------------------------------------------------------------- places

def pine(t, at, tall, wide, color="#3f7f45", seed=0):
    at = np.asarray(at, float)
    t.tube(at + (0, tall * 0.08, 0), wide * 0.13, wide * 0.10, tall * 0.2, "#7a4e30", finish="wood")
    for k in range(5):
        y0, r = tall * (0.14 + 0.165 * k), wide / 2 * (1 - 0.17 * k)
        h = tall * 0.30
        n = 24
        s, a = np.meshgrid(np.linspace(0, 1, 26), np.linspace(0, TAU, 145), indexing="ij")
        jag = 1 + 0.10 * np.sin(a * n / 2 + k) * step(s, 0.5, 1)
        q = np.stack([np.cos(a) * r * s ** 0.9 * jag, y0 + h * (1 - s) ** 1.05 - 0.02 * tall * np.sin(a * n / 2 + k) * s ** 3, np.sin(a) * r * s ** 0.9 * jag], -1)
        c = blend(light(color, 0.16), dark(color, 0.22), fuzz(q / tall * 14, seed + k))
        t.surface(at + q, blend(c, light(color, 0.25), step(s, 0.85, 1) * 0.6), 0.03 * wide, "foliage", back=dark(color, 0.45) + 0 * q)


@icon(yaw=0.0, tilt=0.12)
def forest(t):
    pine(t, (0.08, -0.7, -0.45), 1.9, 1.15, "#356f42", 1)
    pine(t, (-0.68, -0.7, 0.0), 1.4, 0.95, "#4a8f4a", 2)
    pine(t, (0.74, -0.7, 0.05), 1.25, 0.90, "#5a9f4c", 3)
    c = Clay(0.025)
    c.ball((0, -0.76, 0), (2.4, 0.34, 1.6), "#6fae3c", 0.05)
    c.tint = lambda p, k: blend(k, "#4f8f30", fuzz(p * 6))
    c.skin(t, "foliage")
    mushroom_one(t, (-0.18, -0.52, 0.56), (0, 0, 0.1), 0.24, "#c4382c")
    mushroom_one(t, (0.06, -0.56, 0.66), (0, 0, -0.15), 0.17, "#c4382c")
    for i in range(14):
        x, z = scatter(14, 0.95, 1)[i]
        for k in range(3):
            t.leaf((x, -0.62, z * 0.7), (0.05 * (k - 1), 0.17, 0.02), 0.04, "#8cc04a", up=(0, 0, 1), veins=0, detail=0.25)


@icon(yaw=-0.45, tilt=0.14)
def barangay(t):
    """A house of bamboo and palm leaves on stilts, with a flag of bunting."""
    turf(t, 2.1, 1.8, 0.24)
    for x in (-0.55, 0.55):
        for z in (-0.42, 0.42):
            t.tube((x, 0.32, z), 0.06, 0.06, 0.5, "#a9834a", finish="wood")
    plank(t, (0, 0.54, 0.08), (1.42, 0.09, 1.25), "#c49a5a")
    n = 13
    for i in range(n):
        x = -0.58 + i * 1.16 / (n - 1)
        for z in (-0.44, 0.44):
            if z > 0 and abs(x) < 0.17:
                continue
            t.tube((x, 0.90, z), 0.048, 0.048, 0.66, mix("#d9b56c", "#c49a50", shuffle(i, z)), finish="wood")
    for i in range(10):
        z = -0.42 + i * 0.84 / 9
        for x in (-0.60, 0.60):
            t.tube((x, 0.90, z), 0.048, 0.048, 0.66, mix("#d9b56c", "#c49a50", shuffle(i, x)), finish="wood")
    t.box((0, 0.86, 0.40), (0.34, 0.58, 0.04), "#5a3822", finish="wood")
    for x in (-0.38, 0.38):
        t.box((x, 0.95, 0.49), (0.26, 0.28, 0.05), "#ffd98a", soft=0.01, finish="lit")
        t.box((x, 0.95, 0.51), (0.03, 0.30, 0.04), "#8a5a30", finish="wood")
        t.box((x, 0.79, 0.52), (0.34, 0.04, 0.09), "#8a5a30", finish="wood")
    for side in range(4):  # palm leaves, layer on layer
        with t.at((0, 0, 0), (0, side * PI / 2, 0)):
            wide, deep = (0.98, 0.80) if side % 2 == 0 else (0.80, 0.98)
            for row in range(6):
                s = row / 6
                m = int(22 * (1 - 0.72 * (1 - s)))
                for i in range(max(m, 5)):
                    x = ((i + 0.5) / max(m, 5) * 2 - 1) * wide * (0.14 + 0.92 * s)
                    y, z = 1.90 - 0.78 * s, deep * (0.10 + 0.92 * s)
                    t.leaf((x * 0.82, y + 0.10, z - 0.10), (x * 0.18 + 0.02 * (shuffle(i, row) - 0.5), -0.26, 0.24), 0.15, mix("#a97a3c", "#dcb468", shuffle(i, row + side * 7)), up=(0, 1, 0.8), veins=0, bend=0.05, detail=0.3, finish="straw")
    t.tube((0, 1.94, 0), 0.17, 0.10, 0.16, "#b5853f", finish="straw")
    for i in range(3):  # a ladder
        plank(t, (0, 0.18 + i * 0.13, 0.86 - i * 0.07), (0.36, 0.035, 0.07), "#a9713f")
    for s in (-1, 1):
        t.path([(s * 0.19, 0.08, 0.92), (s * 0.19, 0.56, 0.68)], 0.028, "#8a5a30", "wood", soft=False)
    bush(t, (0.86, 0.24, 0.52), (0.34, 0.34, 0.34), seed=3, leaves=50, dots="#d9465a")
    bush(t, (-0.88, 0.22, 0.50), (0.30, 0.30, 0.30), "#6ba544", seed=5, leaves=50)


# ---------------------------------------------------------------- trees and saplings

def broad_tree(t, tall, wide, color, hang, trunk="#8a5a38"):
    t.path([(0.02, 0, 0), (0, 0.35 * tall, 0), (0.03, 0.62 * tall, 0)], [0.17 * wide, 0.115 * wide, 0.09 * wide], trunk, "wood")
    for a, d in ((0.5, 0.30), (2.6, 0.32), (4.4, 0.24)):
        t.path([(0.0, 0.34 * tall, 0), (math.cos(a) * d * wide * 0.6, 0.52 * tall, math.sin(a) * d * wide * 0.6), (math.cos(a) * d * wide, 0.66 * tall, math.sin(a) * d * wide)], [0.08 * wide, 0.055 * wide, 0.04 * wide], trunk, "wood")
    for i in range(5):
        a = i * TAU / 5 + 0.5
        t.path([(0, 0.07, 0), (math.cos(a) * 0.17 * wide, 0.03, math.sin(a) * 0.17 * wide), (math.cos(a) * 0.30 * wide, -0.02, math.sin(a) * 0.30 * wide)], [0.08 * wide, 0.06 * wide, 0.02 * wide], trunk, "wood")
    for i, (x, y, z, k) in enumerate(((0, 0.86, 0, 0.72), (-0.34, 0.70, 0.12, 0.52), (0.36, 0.72, 0.08, 0.54), (0.02, 0.66, 0.30, 0.50), (0.0, 0.68, -0.32, 0.5))):
        bush(t, (x * wide, y * tall, z * wide), (k * wide, k * wide * 0.86, k * wide), mix(color, light(color, 0.12), y - 0.5), leaves=80, seed=i)
    for i in range(13):
        a, up = -0.45 + (PI + 0.9) * i / 12, (0.02, 0.62, 0.30)[i % 3]
        r = 0.56 * wide * math.cos(up)
        hang((math.cos(a) * r, tall * (0.70 + 0.30 * math.sin(up)), math.sin(a) * r * 0.95), i)


@icon(yaw=0.1, tilt=0.05)
def mango_tree(t):
    def one(at, i):
        fruit(t, [(0, 0.72), (0.14, 0.72), (0.42, 0.56), (0.57, 0.2), (0.53, -0.25), (0.35, -0.62), (0.12, -0.80), (0, -0.81)], lambda p, a, y: blend(blend("#f2a92c", "#f8c84a", fuzz(p * 2.4, i)), "#e2603a", step(y + p[..., 0], 0.1, 0.8) * 0.7), np.array(at) - (0, 0.08, 0), (0, i, 0.15 * (-1) ** i), 0.155, columns=50)
    broad_tree(t, 1.7, 1.5, "#4a8f34", one)


@icon(yaw=0.1, tilt=0.05)
def calamansi_tree(t):
    broad_tree(t, 1.45, 1.4, "#4f9a3c", lambda at, i: calamansi_fruit(t, at, 0.095, i))


def frond_big(t, root, a, long, wide, droop, color, whole, seed=0):
    root, out = np.asarray(root, float), np.array((math.cos(a), 0, -math.sin(a)))
    line = np.array([root + out * long * p * (1 - 0.18 * p * droop) + (0, long * (0.60 * p - (0.55 + 0.6 * droop) * p * p), 0) for p in np.linspace(0, 1, 15)])
    t.path(line, np.linspace(0.035, 0.008, 15) * long, mix(color, "#d9dc8a", 0.45), "leaf", steps=3)
    across = np.cross(out, (0, 1, 0))
    if whole:
        s, v = np.meshgrid(np.linspace(0, 1, 90), np.linspace(-1, 1, 41), indexing="ij")
        c = np.stack([np.interp(s, np.linspace(0, 1, 15), line[:, k]) for k in range(3)], -1)
        w = wide * np.sin(PI * np.clip(0.10 + 0.86 * s, 0, 1)) ** 0.6 * (1 - 0.16 * step(np.sin(s * 40 + np.sign(v) * 2 + seed), 0.86, 0.99) * np.abs(v) ** 2)
        q = c + across * (v * w)[..., None] + np.array((0, 1.0, 0)) * (0.16 * w * (np.abs(v) - 1.2 * v ** 2) + 0.012)[..., None]
        lines = 0.5 + 0.5 * np.sin((s * 1.0 - np.abs(v) * 0.05) * 150)
        k = blend(blend(dark(color, 0.12), light(color, 0.15), lines * 0.6 + 0.3 * np.abs(v)), "#d3dc86", np.exp(-(v / 0.05) ** 2) * 0.8)
        t.surface(q, k, 0.014, "leaf")
    else:
        n = 26
        for i in range(n):
            p = 0.10 + 0.90 * i / n
            at = np.array([np.interp(p, np.linspace(0, 1, 15), line[:, k]) for k in range(3)])
            d = np.array([np.interp(min(p + 0.05, 1), np.linspace(0, 1, 15), line[:, k]) for k in range(3)]) - at
            d /= max(np.linalg.norm(d), 1e-6)
            reach = wide * 1.7 * math.sin(PI * min(0.95, 0.22 + 0.72 * p))
            for s in (-1, 1):
                t.leaf(at, across * s * reach + d * reach * 0.75 + (0, -0.30 * reach, 0), 0.06 * long, mix(dark(color, 0.12), light(color, 0.18), shuffle(i, s + seed)), veins=0, detail=0.25, bend=-0.05)


def mound(t, r=0.42):
    c = Clay(0.02)
    c.ball((0, 0, 0), (2 * r, 0.26, 2 * r), "#6fae3c", 0.03)
    c.tint = lambda p, k: blend(k, "#4f8f30", fuzz(p * 8))
    c.skin(t, "foliage")


@icon(yaw=0.0, tilt=0.03)
def banana_tree(t):
    t.path([(0, 0, 0), (0.02, 0.6, 0), (0, 1.2, 0)], [0.165, 0.13, 0.10], "#a9b562", "root")
    for i in range(4):
        t.leaf((math.cos(i * 1.7) * 0.10, 0.02, math.sin(i * 1.7) * 0.10), (math.cos(i * 1.7) * 0.05, 1.0, math.sin(i * 1.7) * 0.05), 0.20, mix("#b5a45a", "#8fa84a", i / 3), up=(math.cos(i * 1.7), 0, math.sin(i * 1.7)), veins=0, bend=0.03)
    for i in range(8):
        frond_big(t, (0, 1.18, 0), i * TAU / 8 + 0.2, 1.02, 0.20, 0.45 if i % 2 else 0.80, "#6fb53c" if i % 2 else "#58a033", True, i)
    t.path([(0.02, 1.15, 0.05), (0.06, 1.12, 0.26), (0.06, 0.85, 0.34), (0.05, 0.52, 0.34)], 0.032, "#8a9a45", "leaf")
    for row in range(3):
        for i in range(6):
            b = -1.4 + 2.8 * i / 5
            o = np.array((math.sin(b), 0, math.cos(b)))
            at = np.array((0.06, 1.0 - row * 0.13, 0.33))
            t.path([at + o * 0.03, at + o * 0.11 + (0, 0.02, 0), at + o * 0.15 + (0, 0.11, 0)], [0.028, 0.038, 0.014], mix("#f0c22e", "#c9c83e", shuffle(i, row) * 0.5), "skin")
    t.ball((0.05, 0.44, 0.34), (0.15, 0.24, 0.15), "#7d2f52", finish="skin")
    mound(t)


def palm(t, fruit=True):
    line = [np.array((0.24 * (i / 9) ** 2, 1.95 * i / 9, 0)) for i in range(10)]
    t.path(line, np.linspace(0.125, 0.075, 10), "#a98a66", "wood")
    for i in range(15):
        u = (i + 0.5) / 15
        t.ring((0.24 * u * u, 1.95 * u, 0), 0.125 - 0.05 * u, 0.012, "#7d6044", (0, 0, -0.45 * u * 0.5), "wood")
    top = (0.24, 1.98, 0)
    for i in range(10):
        frond_big(t, top, i * TAU / 10, 1.08, 0.19, 0.30 if i % 2 else 0.75, "#5da63a" if i % 2 else "#478f32", False, i)
    for i in range(5 if fruit else 0):
        b = i * TAU / 5 + 0.4
        t.ball((0.24 + math.cos(b) * 0.24 - 0.02, 1.60, math.sin(b) * 0.24), (0.23, 0.26, 0.23), "#7fae3c" if i % 2 else "#8a5a34", finish="skin")
    mound(t, 0.46)


@icon(yaw=0.0, tilt=0.03)
def coconut_tree(t):
    palm(t)


@icon(yaw=0.5, tilt=0.03)
def palm_tree(t):
    palm(t, False)


CLUMPS = ((0, 1.28, 0, 1.06), (-0.44, 1.02, 0.14, 0.72), (0.46, 1.04, 0.10, 0.74), (0.04, 0.98, 0.42, 0.70), (0.0, 1.0, -0.42, 0.7), (-0.24, 1.42, 0.24, 0.62), (0.28, 1.44, 0.16, 0.62))


def big_tree(t, color, trunk):
    from icon_game import foliage
    t.path([(0.03, -0.02, 0), (0, 0.30, 0), (-0.02, 0.62, 0), (0.02, 0.95, 0)], [0.17, 0.12, 0.105, 0.08], trunk, "wood")
    for a in (0.5, 2.6, 4.4):
        t.path([(0, 0.42, 0), (math.cos(a) * 0.22, 0.68, math.sin(a) * 0.22), (math.cos(a) * 0.42, 0.90, math.sin(a) * 0.42)], [0.08, 0.06, 0.04], trunk, "wood")
    for i in range(6):
        a = i * TAU / 6 + 0.3
        t.path([(0, 0.09, 0), (math.cos(a) * 0.20, 0.03, math.sin(a) * 0.20), (math.cos(a) * 0.34, -0.03, math.sin(a) * 0.34)], [0.09, 0.06, 0.02], trunk, "wood")
    for x, y, z, k in CLUMPS:
        size = np.array((k, k * 0.86, k))
        t.ball((x, y, z), size * 0.88, dark(color, 0.38), finish="leaf")
        foliage(t, np.array((x, y, z)), size * 0.98, int(330 * k), 0.145, mix(color, light(color, 0.14), min(max(y - 0.6, 0), 1)), -0.8)


@icon(yaw=0.2, tilt=0.05)
def shade_tree(t):
    big_tree(t, "#569a38", "#8a5a38")
    mound(t, 0.46)


@icon(yaw=0.2, tilt=0.05)
def blossom_tree(t):
    big_tree(t, "#ee94b6", "#6e4a3c")
    n = 0
    for x, y, z, k in CLUMPS:
        many = int(62 * k)
        for i in range(many):
            up = 0.97 - 1.55 * (i + 0.5) / many
            a = i * 2.39996 + n
            o = np.array((math.cos(a) * math.sqrt(1 - up * up), up, math.sin(a) * math.sqrt(1 - up * up)))
            at = np.array((x, y, z)) + o * np.array((k, k * 0.86, k)) * 0.60
            if any(np.linalg.norm((at - q[:3]) / (q[3], q[3] * 0.86, q[3])) < 0.52 for q in CLUMPS):
                continue
            n += 1
            b = np.cross(o, (0.3, 0.2, 1.0))
            b /= np.linalg.norm(b)
            c = np.cross(o, b)
            tone = mix("#f9c3d6", "#fff1f5", shuffle(n, 3))
            for j in range(5):
                w = j * TAU / 5 + n
                t.leaf(at, (b * math.cos(w) + c * math.sin(w) + o * 0.35) * 0.062, 0.060, tone, up=o, veins=0, bend=-0.1, detail=0.25, blunt=0.9, finish="petal")
            t.ball(at + o * 0.012, 0.026, "#e8a53a", finish="petal", detail=0.4)
    mound(t, 0.46)
    for i in range(16):  # fallen petals
        x, z = scatter(16, 0.42, 5)[i]
        t.leaf((x, 0.125 - 0.45 * (x * x + z * z), z), (0.05, 0.012, 0.02 * (i % 3)), 0.045, "#f7bfd3", veins=0, detail=0.25, finish="petal")


@icon(yaw=0.2, tilt=0.04)
def pine_tree(t):
    """Skirt over skirt of drooping branches, on a trunk that shows."""
    t.tube((0, 0.16, 0), 0.150, 0.11, 0.6, "#8a5a38", finish="wood")
    n = 0
    skirts = 6
    for k in range(skirts):
        s = k / (skirts - 1)
        top, low, r = 2.02 - 1.13 * s, 1.60 - 1.16 * s, 0.25 + 0.47 * s
        t.lathe((0, low, 0), [(0, top - low), (r * 0.24, (top - low) * 0.66), (r * 0.66, 0.05), (r * 0.60, 0.0), (0, 0.05)], "#23502f", finish="foliage")
        for row in range(6):
            q = row / 5
            many = int((15 + 24 * s) * (0.5 + 0.5 * q))
            for i in range(many):
                n += 1
                a = (i + 0.5 * (row % 2) + 0.35 * shuffle(n)) * TAU / many + k
                o = np.array((math.cos(a), 0, math.sin(a)))
                at = o * r * (0.16 + 0.62 * q) + (0, top + 0.03 - (top - low) * (0.18 + 0.66 * q), 0)
                go = o * (0.17 + 0.05 * s) + (0, -0.13 + 0.03 * shuffle(n, 2), 0)
                tone = mix(mix("#2c6a3c", "#4a9246", 0.15 + 0.75 * q), "#7cbc58", 0.30 * shuffle(n, 4))
                t.leaf(at, go, 0.062 + 0.014 * s, tone, up=o * 0.75 + (0, 1, 0), veins=0, bend=-0.22, detail=0.35, blunt=1.0)
    for i in range(6):
        a = i * TAU / 6
        t.leaf((0, 1.92, 0), (math.cos(a) * 0.06, 0.20, math.sin(a) * 0.06), 0.05, "#6fb352", up=(math.cos(a), 0, math.sin(a)), veins=0, detail=0.3)
    mound(t, 0.40)


@icon(yaw=0.35, tilt=0.05, roll=-0.62)
def axe(t):
    """For cutting trees: a forged steel head on a handle of ash."""
    line = [(0.10, -1.22, 0), (0.05, -1.08, 0), (-0.02, -0.70, 0), (0.03, -0.10, 0), (0.0, 0.50, 0), (0.0, 0.98, 0)]
    t.path(line, [0.135, 0.115, 0.095, 0.092, 0.098, 0.090], "#c98f52", "wood", flat=((0, 0, 1), 0.78))
    for i in range(6):
        t.ring((0.02 - 0.012 * i, -0.86 + i * 0.062, 0), 0.098, 0.034, "#8c3b2a" if i % 2 else "#7a3022", finish="leather")
    u, a = np.meshgrid(np.linspace(0, 1, 90), np.linspace(0, TAU, 90), indexing="ij")
    high = np.interp(u, [0, 0.02, 0.25, 0.42, 0.70, 1.0], [0.0, 0.17, 0.185, 0.185, 0.30, 0.50])
    deep = np.interp(u, [0, 0.02, 0.30, 0.42, 0.72, 0.90, 1.0], [0.0, 0.135, 0.150, 0.130, 0.062, 0.032, 0.004])
    box = lambda q: np.sign(q) * np.abs(q) ** 0.45
    y = box(np.cos(a)) * high
    x = 0.30 - 1.12 * u - 0.14 * u ** 3 * (1 - (y / np.maximum(high, 1e-6)) ** 2)
    p = np.stack([x, 0.70 + y - 0.10 * u ** 2, box(np.sin(a)) * deep], -1)
    c = blend(blend("#5d6874", "#77838f", fuzz(p * 7)), "#e6edf3", step(u, 0.80, 0.83))
    t.surface(p, c, 0.012, "metal")
    t.box((0.0, 0.99, 0), (0.03, 0.03, 0.13), "#e8d0a0", finish="wood")


def sapling(t, stick=True):
    t.lathe((0, -0.50, 0), [(0.36, 0.30), (0.42, 0.33), (0.46, 0.30), (0.46, 0.17), (0.42, 0.14), (0.38, 0.12), (0.30, -0.42), (0.26, -0.46), (0, -0.46)], "#c4663c", finish="clay", sharp=False)
    t.tube((0, -0.24, 0), 0.38, 0.38, 0.06, "#5a3822", finish="earth")
    for i in range(20):
        x, z = scatter(20, 0.34)[i]
        t.ball((x, -0.20, z), 0.08, mix("#4a2e1c", "#7d5032", shuffle(i)), finish="earth", detail=0.5)
    if stick:
        t.path([(0, -0.22, 0), (0.03, 0.15, 0), (-0.01, 0.55, 0), (0.0, 0.78, 0)], [0.05, 0.04, 0.034, 0.024], "#7d6a3a", "wood")


@icon(tilt=0.1)
def mango_sapling(t):
    sapling(t)
    for i in range(12):
        b, y = i * 2.39996, 0.18 + 0.055 * i
        up_ = 0.02 + 0.03 * i
        t.leaf((0, y, 0), (math.cos(b) * 0.56, up_, math.sin(b) * 0.56), 0.17, mix("#3f8a34", "#7fbf4a", i / 11) if i < 10 else "#d98a4a", veins=8, bend=0.25)
    toy = made("mango")
    t.more(toy, (0.30, -0.60, 0.40), None, 0.22)


@icon(tilt=0.1)
def calamansi_sapling(t):
    sapling(t)
    for i in range(24):
        b, y = i * 2.39996, 0.10 + 0.032 * i
        r = 0.34 * math.sin(PI * (0.25 + 0.6 * i / 24))
        d = np.array((math.cos(b), 0, math.sin(b)))
        t.path([(0, y - 0.06, 0), d * r + (0, y + 0.02, 0)], 0.014, "#7d6a3a", "wood", soft=False)
        t.leaf(d * r * 0.7 + (0, y, 0), d * 0.30 + (0, 0.10, 0), 0.20, mix("#4a9438", "#86c24a", shuffle(i)), veins=4, blunt=0.55, detail=0.6)
    for i, (x, y, z) in enumerate(((0.30, 0.34, 0.28), (-0.30, 0.52, 0.26), (0.04, 0.74, 0.30))):
        calamansi_fruit(t, (x, y, z), 0.10, i)


@icon(tilt=0.1)
def banana_sapling(t):
    sapling(t, False)
    t.path([(0, -0.22, 0), (0, 0.42, 0)], [0.10, 0.06], "#a9b562", "root", soft=False)
    for i in range(6):
        frond_big(t, (0, 0.32 + 0.03 * i, 0), i * 2.39996 + 0.6, 0.72, 0.17, 0.2 + 0.09 * i % 0.5, "#6fb53c" if i % 2 else "#58a033", True, i)


@icon(tilt=0.1)
def coconut_sapling(t):
    t.lathe((0, -0.50, 0), [(0.36, 0.30), (0.42, 0.33), (0.46, 0.30), (0.46, 0.17), (0.42, 0.14), (0.38, 0.12), (0.30, -0.42), (0.26, -0.46), (0, -0.46)], "#c4663c", finish="clay")
    t.tube((0, -0.24, 0), 0.38, 0.38, 0.06, "#5a3822", finish="earth")
    fruit(t, [(0, 0.95), (0.4, 0.85), (0.85, 0.35), (0.9, -0.2), (0.6, -0.8), (0, -1)], lambda p, a, y: blend("#7d4f2c", "#a9713f", step(fuzz(p * np.array([9, 1.5, 9])), 0.35, 0.65)), (0, -0.10, 0.02), (0, 0, 0.5), 0.26, finish="husk")
    for i in range(6):
        frond_big(t, (0.02, 0.05, 0), i * 2.39996 + 0.9, 0.95, 0.13, 0.05 + 0.07 * i, "#5da63a" if i % 2 else "#4a9434", False, i)


# ---------------------------------------------------------------- cups of the weekly best

def weekly(board, place):
    metal, shade = (("#f7c04a", "#fff0b8"), ("#c9d3de", "#f3f7fb"), ("#c9804a", "#f0b888"))[place - 1]
    def make(t):
        cup(t, metal, shade)
        with t.at((0, 0.42, 0.56), (0.08, 0, 0)):
            if board == "pretty":
                t.plate(heart(0.62), 0.12, "#d3334a", soft=0.05, dome=0.06, wide=0.18, finish="gem")
            elif board == "show":
                for s in (-1, 1):
                    t.plate([(-0.09, 0), (0.09, 0), (0.09, -0.46), (0, -0.38), (-0.09, -0.46)], 0.03, "#2a62a8", at=(s * 0.10, -0.10, -0.02), rot=(0, 0, s * 0.3), soft=0.01, finish="cloth")
                for i in range(16):
                    a = i * TAU / 16
                    t.ball((math.cos(a) * 0.235, math.sin(a) * 0.235, 0), (0.14, 0.14, 0.08), "#3f82cf" if i % 2 else "#2a62a8", finish="cloth", detail=0.6)
                t.tube((0, 0, 0.03), 0.21, 0.21, 0.06, "#f6ecd4", F, 0.02, "ceramic")
                t.ball((0, -0.05, 0.065), (0.17, 0.14, 0.04), "#7a4a2a", finish="satin")
                for i in range(4):
                    t.ball((-0.10 + i * 0.067, 0.05 + 0.03 * (i in (1, 2)), 0.065), (0.06, 0.08, 0.035), "#7a4a2a", finish="satin", detail=0.6)
            else:
                t.path([(0, -0.34, 0), (0, 0.30, 0)], 0.022, "#4f8f34", "leaf", soft=False)
                for i in range(4):
                    for s in (-1, 1):
                        t.leaf((0, -0.20 + i * 0.13, 0.01), (s * 0.17, 0.15, 0.03), 0.12, mix("#4f8f34", "#86c24a", i / 3), up=(0, 0, 1), veins=0, detail=0.5)
                t.leaf((0, 0.26, 0.01), (0, 0.18, 0.02), 0.12, "#86c24a", up=(0, 0, 1), veins=0, detail=0.5)
    return make


for board in ("farming", "pretty", "show"):
    for place in (1, 2, 3):
        icon(yaw=-0.12, tilt=0.06, name=f"trophy_{board}_{place}")(weekly(board, place))


# ---------------------------------------------------------------- pieces of ground

def ground(top):
    def make(t):
        c = Clay(0.025)
        c.box((0, -0.24, 0), (2.0, 0.42, 2.0), "#7d5032", 0.02, soft=0.06)
        for i in range(18):
            s = i % 4
            u = ((i // 4) + 0.2 + 0.6 * shuffle(i, 8)) / 4.5 * 1.8 - 0.9
            at = [(u, 0, 1.0), (1.0, 0, u), (u, 0, -1.0), (-1.0, 0, u)][s]
            c.ball((at[0], -0.15 - 0.24 * shuffle(i, 4), at[2]), 0.12 + 0.1 * shuffle(i, 5), "#a08c78", 0.012)
        c.tint = lambda p, k: blend(k, k * 0.65, fuzz(p * 7))
        c.skin(t, "earth")
        top(t)
    return make


def grass_top(t):
    c = Clay(0.022)
    c.lump_size, c.lump_depth = 0.12, 0.03
    c.box((0, -0.01, 0), (2.04, 0.13, 2.04), "#5c9434", 0.02, soft=0.05)
    c.tint = lambda p, k: blend("#3f7024", "#6a9f3a", fuzz(p * 6))
    c.skin(t, "leaf")
    for i in range(1500):  # blades all over it, that hang over the edges
        x, z = shuffle(i, 1) * 2.08 - 1.04, shuffle(i, 2) * 2.08 - 1.04
        over = np.array((max(abs(x) - 0.93, 0) * np.sign(x), 0, max(abs(z) - 0.93, 0) * np.sign(z))) * 9
        lean = np.array((shuffle(i, 3) - 0.5, 0, shuffle(i, 4) - 0.5)) * 0.16 + over * 0.10
        long = 0.12 + 0.09 * shuffle(i, 5)
        t.leaf((min(max(x, -1), 1), 0.03, min(max(z, -1), 1)), lean + (0, long - 0.16 * min(np.abs(over).max(), 1.4), 0), 0.036, mix("#4f8a2c", "#a2cf58", 0.15 + 0.8 * shuffle(i, 6)), up=(lean[0] * 0.5, 0.3, 1 + lean[2]), veins=0, detail=0.2, bend=0.3)
    for i in range(7):  # a few daisies
        x, z = scatter(7, 0.78, 3)[i]
        for k in range(7):
            a = k * TAU / 7
            t.leaf((x, 0.17, z), (math.cos(a) * 0.055, 0.012, math.sin(a) * 0.055), 0.036, "#fff8ec", veins=0, detail=0.25, finish="petal")
        t.ball((x, 0.18, z), (0.045, 0.03, 0.045), "#f2b93a", finish="petal", detail=0.5)


def dirt_top(t):
    c = Clay(0.022)
    c.box((0, 0.0, 0), (2.04, 0.14, 2.04), "#d0a26a", 0.02, soft=0.06)
    c.tint = lambda p, k: blend(blend("#c08e58", "#deb684", fuzz(p * 3.2)), "#a9774a", step(noise(p * 15), 0.8, 0.95) * 0.5)
    c.skin(t, "earth")
    for i in range(20):
        x, z = shuffle(i, 1) * 1.8 - 0.9, shuffle(i, 2) * 1.8 - 0.9
        t.ball((x, 0.07, z), (0.10 + 0.07 * shuffle(i, 3), 0.06, 0.09), "#b3a08a", (0, i, 0), "stone", 0.5)


def soil_top(t):
    c = Clay(0.018)
    c.lump_size, c.lump_depth = 0.085, 0.045
    c.box((0, -0.03, 0), (2.02, 0.14, 2.02), "#6a4128", 0.02, soft=0.05)
    for i in range(5):
        x = -0.80 + i * 0.40
        c.line([(x, 0.0, -0.93), (x + 0.02, 0.03, -0.4), (x - 0.02, 0.02, 0.2), (x, 0.0, 0.93)], [0.12, 0.145, 0.14, 0.12], "#7d4d30", 0.08, woolly=True)
    for i in range(70):
        x, z = -0.80 + 0.40 * (i % 5) + (shuffle(i, 1) - 0.5) * 0.26, shuffle(i, 2) * 1.8 - 0.9
        c.ball((x, 0.09 + 0.05 * shuffle(i, 3), z), 0.07 + 0.09 * shuffle(i, 4), "#7d4d30", 0.03, woolly=True)
    c.tint = lambda p, k: blend(blend("#472a1a", "#8a5a3a", step(p[:, 1], -0.02, 0.17)), "#3f2415", step(fuzz(p * 11), 0.45, 0.75) * 0.55)
    c.skin(t, "earth")


def stones_top(t):
    t.box((0, -0.02, 0), (2.0, 0.14, 2.0), "#8a9a5a", soft=0.05, finish="earth")
    for r in range(4):
        for q in range(4):
            x, z = -0.74 + q * 0.5 + (0.10 if r % 2 else -0.06), -0.75 + r * 0.5
            w, d = 0.46 + 0.08 * shuffle(r * 4 + q), 0.42 + 0.08 * shuffle(r * 4 + q, 3)
            a = np.linspace(0, TAU, 9, endpoint=False)
            k = np.array([0.85 + 0.25 * shuffle(r * 40 + q * 9 + i, 5) for i in range(9)])
            t.plate(smooth(np.stack([np.cos(a) * w / 2 * k, np.sin(a) * d / 2 * k], 1), 5, True), 0.13, mix("#a9a49a", "#cdc6b8", shuffle(r * 4 + q, 7)), at=(max(min(x, 0.78), -0.78), 0.05, z), rot=(PI / 2, 0, 0), soft=0.045, finish="stone", cell=0.018)


def bricks_top(t):
    t.box((0, -0.02, 0), (2.0, 0.14, 2.0), "#c9b496", soft=0.04, finish="earth")
    for r in range(8):
        for q in range(5):
            x = -1.0 + q * 0.5 + (0.0 if r % 2 else 0.25)
            low, high = max(x - 0.235, -0.99), min(x + 0.235, 0.99)
            if high - low < 0.1:
                continue
            t.box(((low + high) / 2, 0.05, -0.87 + r * 0.249), (high - low, 0.11, 0.222), mix("#a84a34", "#cf6f4e", shuffle(r * 5 + q)), soft=0.028, finish="clay")


for name, top in (("grass", grass_top), ("dirt", dirt_top), ("soil", soil_top), ("stones", stones_top), ("bricks", bricks_top)):
    icon(yaw=0.785, tilt=0.30, name="ground_" + name)(ground(top))


@icon(yaw=0.1, tilt=0.12)
def duck_egg(t):
    """Pale blue eggs in a nest."""
    for i, (x, z, lean, turned) in enumerate(((-0.30, 0.05, 0.22, 0.2), (0.32, 0.02, -0.25, 1.1), (0.02, 0.34, 0.05, 2.0))):
        p, a, h = round_fruit([(0, 0.5), (0.13, 0.475), (0.27, 0.36), (0.36, 0.13), (0.375, -0.08), (0.32, -0.27), (0.2, -0.39), (0.08, -0.43), (0, -0.435)], wobble=0.004)
        c = blend("#cfe6e2", "#a9cfd0", fuzz(p * 5, i) * 0.8)
        c = blend(c, "#7ba3a0", step(noise(p * 30, i + 3), 0.84, 0.94) * 0.4)
        with t.at((x, 0.20, z), (0.15, turned, lean), 1.0):
            t.surface(p, c, 0.02, "shell")
    rng = np.random.default_rng(2)
    for i in range(170):
        b, r, y = rng.random() * TAU, rng.uniform(0.62, 0.92), rng.uniform(-0.42, -0.02)
        r *= 0.80 + 0.45 * (y + 0.42)
        long = rng.uniform(0.25, 0.50)
        q = [(math.cos(b + u * long) * (r + rng.normal(0, 0.035)), y + rng.normal(0, 0.04), math.sin(b + u * long) * (r + rng.normal(0, 0.035))) for u in (-1, 0, 1)]
        t.path(q, 0.021, mix("#a97a3c", "#e6c784", rng.random()), "straw", steps=5)
    t.ball((0, -0.30, 0), (1.5, 0.45, 1.5), "#9a7038", finish="straw")
