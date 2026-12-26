"""The pictures on buttons, as real things made of wood, leather, brass, paper and cloth."""
from icon_kit import *
import icon_first as first
from icon_first import facing, frond, one_carrot, shuffle

ICONS = {}
WOOD, DARKWOOD, PALEWOOD = "#a9713f", "#7a4a28", "#cfa069"
STEEL, IRON, BRASS = "#c3cdd8", "#5b6470", "#e8b34a"


def icon(yaw=0.0, tilt=0.0, roll=0.0, **more):
    def keep(make):
        ICONS[make.__name__.strip("_")] = (make, dict(yaw=yaw, tilt=tilt, roll=roll, **more))
        return make
    return keep


def made(name):
    """Another picture's model, to put into this one, about as big as 2 and in the middle."""
    toy = Toy()
    import importlib, sys
    makers = [m for m in ("icon_first", "icon_ui", "icon_nav", "icon_food", "icon_dishes", "icon_things") if m in sys.modules]
    found = next((sys.modules[m].ICONS[name][0] for m in makers if name in sys.modules[m].ICONS), None) or getattr(sys.modules["icon_dishes"], name)
    found(toy)
    low, high = toy.bounds()
    whole = Toy()
    size = 2 / (high - low).max()
    return whole.more(toy, -(low + high) / 2 * size, None, size)


# ---------------------------------------------------------------- paper

def ellipse(u, w, x, y, rx, ry, soft=0.08):
    return 1 - step(np.hypot((u - x) / rx, (w - y) / ry), 1 - soft, 1 + soft)


def feather(t, foot, tip, wide, color, end, bow=0.12):
    foot, tip = np.asarray(foot, float), np.asarray(tip, float)
    d = tip - foot
    long = np.linalg.norm(d)
    y = d / long
    x = np.cross(y, (0, 0, 1.0))
    x /= np.linalg.norm(x)
    z = np.cross(x, y)
    s, v = np.meshgrid(np.linspace(0, 1, 110), np.linspace(-1, 1, 61), indexing="ij")
    w = wide / 2 * np.sin(PI * np.clip(s, 0, 1) ** 1.25) ** 0.55
    notch = 1 - 0.10 * (step(np.sin(s * 23 + np.sign(v) * 1.4), 0.86, 0.99)) * np.abs(v) ** 2
    curve = bow * long * np.sin(PI * (0.2 + s * 0.8)) 
    p = foot + y * (long * (0.2 + 0.8 * s) - np.abs(v) * w * -0.7)[..., None] + x * (v * w * notch * np.where(v > 0, 0.8, 1) + curve)[..., None] + z * (0.25 * w * (1 - v ** 2) + 0.02)[..., None]
    barbs = 0.5 + 0.5 * np.sin((s * long * 0.8 + np.abs(v) * w * -0.9) * 95)
    c = blend(blend(color, end, step(s, 0.35, 0.95)), "#ffffff", barbs * 0.14)
    c = blend(c, dark(color, 0.45), (np.abs(v) ** 4) * 0.25)
    t.surface(p, c, 0.018, "satin")
    k = np.linspace(0, 1, 12)
    line = [foot + y * long * (0.2 + 0.8 * q) + x * bow * long * math.sin(PI * (0.2 + q * 0.8)) + z * (0.27 * wide / 2 * math.sin(PI * min(q ** 1.25, 1)) ** 0.55 + 0.03) for q in k[:-1]]
    t.path([foot, foot + y * long * 0.1 + x * bow * long * 0.35] + line, [0.02, 0.026] + list(np.linspace(0.026, 0.006, 11)), "#f3e6c8", "satin")
    t.path([foot - y * 0.075 - x * 0.012, foot + y * 0.07], [0.006, 0.024], "#3b2a26", "satin", soft=False)


@icon(yaw=-0.25, tilt=0.1, roll=0.06)
def quests(t):
    # Parchment, rolled at both ends.
    s = np.linspace(0, 1, 260)
    turns, r = 2.6 * PI, 0.155
    line = []
    for q in s:
        if q < 0.28:
            a = (1 - q / 0.28) * turns
            k = r * (1 - 0.3 * a / turns)
            line.append((0.86 + 0 * k + math.sin(-a) * -k * 0 + k * math.sin(a), r - k * math.cos(a)))
        elif q > 0.72:
            a = (q - 0.72) / 0.28 * turns
            k = r * (1 - 0.3 * a / turns)
            line.append((-0.86 - k * math.sin(a), r - k * math.cos(a)))
        else:
            f = (q - 0.28) / 0.44
            line.append((0.86 - 1.72 * f, 0.03 * math.sin(PI * f) + 0.02 * math.sin(3 * PI * f)))
    line = np.array(line)
    v = np.linspace(-1, 1, 160)
    torn = 0.012 * np.sin(s * 80) + 0.012 * np.sin(s * 47 + 1)
    S, W = np.meshgrid(s, v, indexing="ij")
    x = W * (0.66 + torn[:, None] * np.abs(W) ** 6)
    p = np.stack([x, np.repeat(line[:, :1], 160, 1), np.repeat(line[:, 1:], 160, 1)], -1)
    c = blend("#ecd3a0", "#f6e5bd", fuzz(p * 4) * 1.4 - 0.2)
    c = blend(c, "#b9813f", step(np.abs(W), 0.86, 1.0) * 0.5 + step(fuzz(p * 7, 4), 0.62, 0.8) * 0.2)
    flat = (S > 0.28) & (S < 0.72)
    y = p[..., 1]
    ink = np.zeros_like(S)
    for i, (at, to) in enumerate(((0.52, 0.3), (0.25, 0.46), (0.02, 0.42), (-0.21, 0.46), (-0.44, 0.1))):
        wave = at + 0.014 * np.sin(x * 26 + i * 2) 
        ink = np.maximum(ink, (1 - step(np.abs(y - wave), 0.024 + 0.008 * (i == 0), 0.036 + 0.01 * (i == 0))) * (np.abs(x + (0.46 - to) * (i == 4)) < to))
    c = blend(c, "#54331f", ink * flat)
    t.surface(p, c, 0.022, "bread", back=blend(c, "#d9b679", 0.75 + 0 * S))
    # Red wax with a ribbon.
    for a, l in ((-0.5, 0.42), (0.25, 0.46)):
        with t.at((0.34, -0.5, 0.08), (0.12, 0, a)):
            t.plate([(-0.075, 0), (0.075, 0), (0.09, -l), (0.0, -l + 0.09), (-0.09, -l)], 0.025, "#a8231f", soft=0.008, finish="cloth")
    c = Clay(0.011)
    c.limb((0.34, -0.5, 0.06), (0.34, -0.5, 0.13), 0.13, 0.12, "#c62f28", 0.03)
    for i in range(9):
        a = i * TAU / 9
        c.ball((0.34 + math.cos(a) * 0.17, -0.5 + math.sin(a) * 0.17, 0.09), (0.15, 0.15 + 0.05 * shuffle(i), 0.1), "#c62f28", 0.05)
    c.ball((0.34, -0.5, 0.27), (0.29, 0.29, 0.14), "#b52722", 0.012, cut=True)
    c.skin(t, "ceramic")
    t.plate(star(5, 0.095, 0.045), 0.05, "#d8453a", at=(0.34, -0.5, 0.2), soft=0.018, finish="ceramic")
    feather(t, (-0.1, -0.22, 0.12), (0.92, 1.06, 0.42), 0.36, "#2e7f93", "#d9efe9", bow=-0.1)


# ---------------------------------------------------------------- tools

def hammer(t, long=1.9):
    """Stands on the end of its handle, its face to the right."""
    s, a = np.meshgrid(np.linspace(0, 1, 80), np.linspace(0, TAU, 60), indexing="ij")
    k = np.interp(s, [0, 0.03, 0.12, 0.35, 0.6, 0.85, 1], [0.6, 0.98, 1.12, 1.0, 0.82, 0.74, 0.74])
    p = np.stack([np.cos(a) * k * 0.095, -long + s * long, np.sin(a) * k * 0.125], -1)
    c = blend("#b5793f", "#c98f52", fuzz(p * np.array([9, 0.8, 9])) * 1.6 - 0.3)
    c = blend(c, "#8d3b2c", step(0.2 - s, 0, 0.012) * 0.95)
    t.surface(p, c, 0.02, "wood", local=np.roll(p, -1, -1))
    c = Clay(0.011)
    c.box((0.02, 0.02, 0), (0.36, 0.27, 0.29), STEEL, 0.03, soft=0.05)
    c.limb((0.12, 0.02, 0), (0.42, 0.02, 0), 0.105, 0.105, STEEL, 0.04)
    c.limb((0.40, 0.02, 0), (0.56, 0.02, 0), 0.155, 0.155, STEEL, 0.03, flat=True)
    for z in (-1, 1):
        c.line([(-0.1, 0.05, z * 0.03), (-0.34, 0.07, z * 0.06), (-0.54, -0.02, z * 0.085), (-0.68, -0.17, z * 0.1)], [0.12, 0.095, 0.066, 0.03], STEEL, 0.02)
    c.skin(t, "metal")
    t.box((0, 0.165, 0), (0.12, 0.05, 0.16), "#8d5a2e", finish="wood")


def saw(t, long=1.9):
    """Its handle below, its teeth to the left."""
    n = 21
    edge = []
    for i in range(n):
        y = -0.02 + i * (long * 0.72) / n
        w = -0.33 + 0.12 * i / n
        edge += [(w, y), (w - 0.055, y + 0.012), (w, y + 0.055)]
    top = long * 0.72
    outline = edge + [(-0.2, top + 0.02), (-0.03, top + 0.03), (0.02, top - 0.04), (0.17, 0.0), (0.17, -0.12), (-0.33, -0.12)]
    t.plate(outline, 0.035, STEEL, soft=0.008, finish="metal", cell=0.008)
    grip = smooth([(-0.36, 0.1), (-0.40, -0.12), (-0.36, -0.42), (-0.26, -0.62), (-0.1, -0.66), (0.12, -0.6), (0.26, -0.45), (0.24, -0.2), (0.2, 0.1), (0.05, 0.03), (-0.12, 0.0), (-0.26, 0.06)], 8, True)
    hole = smooth([(-0.17, -0.14), (-0.2, -0.32), (-0.13, -0.46), (0.03, -0.42), (0.1, -0.3), (0.06, -0.14)], 8, True)
    t.plate(grip, 0.17, "#b5703a", soft=0.055, finish="wood", holes=[hole])
    for x, y in ((-0.25, 0.0), (0.12, 0.0), (0.16, -0.3)):
        t.ball((x, y, 0.085), (0.07, 0.07, 0.035), BRASS, finish="gold")


@icon(yaw=-0.12)
def build(t):
    with t.at((0.62, 0.62, 0.16), (0, 0, -0.80), 1.15):
        hammer(t)
    with t.at((0.33, -0.44, -0.10), (0, PI, -0.80), 1.18):
        with t.at((0, 0, 0)):
            saw(t)


# ---------------------------------------------------------------- the backpack

def stitches(t, points, color="#f0d9a8", every=0.055, r=0.011, closed=False):
    line = smooth(points, 24, closed)
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))])
    for d in np.arange(every * 0.5, far[-1] - every * 0.4, every):
        a = np.array([np.interp(d, far, line[:, k]) for k in range(3)])
        b = np.array([np.interp(d + every * 0.55, far, line[:, k]) for k in range(3)])
        t.path([a, b], r, color, "cloth", soft=False)


def buckle(t, at, w=0.15, h=0.13, rot=None):
    with t.at(at, rot):
        t.plate(rect(w, h, 0.03), 0.035, BRASS, holes=[rect(w - 0.065, h - 0.065, 0.015)], soft=0.014, finish="gold", cell=0.006)
        t.path([(-w * 0.32, 0, 0.018), (w * 0.4, 0, 0.022)], 0.012, BRASS, "gold", soft=False)


@icon(yaw=-0.42, tilt=0.06)
def inventory(t):
    main, flap, strap = "#cc8440", "#b3672f", "#74432a"
    body = Clay(0.017)
    body.box((0, -0.12, 0), (1.26, 1.36, 0.74), main, 0.1, soft=0.22)
    body.box((0, -0.55, 0.04), (1.34, 0.56, 0.84), main, 0.2, soft=0.22)
    body.skin(t, "leather")
    pocket = Clay(0.014)
    pocket.box((0, -0.44, 0.42), (0.78, 0.55, 0.30), "#d28e4a", 0.05, soft=0.12)
    for s in (-1, 1):
        pocket.box((s * 0.69, -0.46, 0.02), (0.26, 0.58, 0.46), "#d28e4a", 0.05, soft=0.11)
    pocket.skin(t, "leather")
    lid = Clay(0.015)
    lid.box((0, 0.42, 0.0), (1.34, 0.42, 0.86), flap, 0.05, soft=0.17)
    lid.box((0, 0.25, 0.41), (1.22, 0.56, 0.10), flap, 0.10, rot=(-0.05, 0, 0), soft=0.045)
    lid.skin(t, "leather")
    small = Clay(0.013)
    small.box((0, -0.27, 0.575), (0.82, 0.2, 0.07), flap, 0.02, soft=0.034)
    small.skin(t, "leather")
    stitches(t, [(-0.55, 0.40, 0.475), (-0.55, 0.06, 0.465), (-0.45, 0.015, 0.465), (0.45, 0.015, 0.465), (0.55, 0.06, 0.465), (0.55, 0.40, 0.475)])
    stitches(t, [(-0.32, -0.48, 0.575), (-0.32, -0.62, 0.575), (-0.24, -0.66, 0.572), (0.24, -0.66, 0.572), (0.32, -0.62, 0.575), (0.32, -0.48, 0.575)])
    for x in (-0.33, 0.33):
        t.path([(x, 0.60, 0.30), (x, 0.50, 0.455), (x, 0.2, 0.49), (x, -0.1, 0.5)], 0.075, strap, "leather", flat=((0, 0, 1), 0.36))
        buckle(t, (x, -0.02, 0.535), 0.2, 0.17)
    buckle(t, (0, -0.33, 0.63), 0.15, 0.13)
    t.path([(-0.22, 0.58, -0.1), (-0.2, 0.82, -0.1), (0, 0.88, -0.1), (0.2, 0.82, -0.1), (0.22, 0.58, -0.1)], 0.055, strap, "leather")
    for s in (-1, 1):
        t.path([(s * 0.5, 0.55, -0.35), (s * 0.72, 0.25, -0.52), (s * 0.74, -0.3, -0.5), (s * 0.55, -0.72, -0.36)], 0.09, strap, "leather", flat=((0, 0, 1), 0.5))
    with t.at((0.36, 0.72, -0.1), (0.1, 0, -0.35), 0.66):
        one_carrot(t)
        for i, (x, y, z, k, bow) in enumerate(((-0.34, 1.22, 0, 0.33, 0.1), (0.36, 1.2, 0, 0.33, -0.1), (0.0, 1.38, -0.1, 0.36, 0.04), (0.1, 1.1, 0.16, 0.3, -0.06))):
            frond(t, (x * 0.1, 0.44, z * 0.3), (x, y, z), k, ("#4f8f34", "#5d9c3c", "#4b8733", "#6aa845")[i], bow=bow, seed=i * 20)


# ---------------------------------------------------------------- the workbench

def plank(t, at, size, color, rot=None, soft=None):
    t.box(at, size, color, rot, soft if soft is not None else min(size) * 0.2, "wood")


@icon(yaw=-0.6, tilt=0.14)
def craft(t):
    for i in range(3):
        plank(t, (0, 0, -0.30 + i * 0.30), (1.5, 0.19, 0.292), ("#c08a50", "#b57e45", "#c4935a")[i])
    for x in (-0.58, 0.58):
        for z in (-0.33, 0.33):
            plank(t, (x, -0.50, z), (0.2, 0.86, 0.2), "#8f5b31")
        plank(t, (x, -0.72, 0), (0.12, 0.14, 0.6), "#7d4d29")
        plank(t, (x, -0.14, 0), (0.14, 0.13, 0.8), "#7d4d29")
    plank(t, (0, -0.16, 0.39), (1.2, 0.15, 0.09), "#8f5b31")
    for i in range(3):
        plank(t, (0, -0.66, -0.2 + i * 0.2), (1.3, 0.06, 0.185), "#a06a3a")
    # A toolbox below, a vise in front, tools on top.
    plank(t, (0.3, -0.50, 0.02), (0.66, 0.26, 0.42), "#3f7d8c")
    plank(t, (0.3, -0.36, 0.02), (0.70, 0.05, 0.46), "#4b93a3")
    t.path([(0.12, -0.34, 0.02), (0.14, -0.26, 0.02), (0.46, -0.26, 0.02), (0.48, -0.34, 0.02)], 0.022, BRASS, "gold")
    vise = Clay(0.013)
    red = "#b23a30"
    vise.box((-0.36, 0.0, 0.50), (0.44, 0.36, 0.14), red, 0.02, soft=0.035)
    vise.box((-0.36, 0.0, 0.74), (0.44, 0.36, 0.13), red, 0.02, soft=0.035)
    vise.skin(t, "ceramic")
    t.capsule((-0.36, -0.02, 0.76), 0.052, 0.56, STEEL, (PI / 2, 0, 0), "metal")
    t.capsule((-0.36, -0.02, 1.0), 0.026, 0.42, STEEL, (0, 0, 0.7), "metal")
    for s in (-1, 1):
        t.ball(np.array((-0.36, -0.02, 1.0)) + turn((0, 0, 0.7)) @ np.array((0, s * 0.2, 0)), 0.075, STEEL, finish="metal")
    plank(t, (-0.36, 0.24, 0.62), (0.13, 0.62, 0.11), PALEWOOD, (0, 0, 0.0))
    with t.at((0.44, 0.29, 0.02), (0, 0.45, PI / 2), 0.64):
        with t.at((0, 0, 0), (0, PI / 2, 0)):
            hammer(t, 1.55)


# ---------------------------------------------------------------- people

def straw_hat(t, at, rot, size, ribbon, brim=1.0):
    pr = smooth([(0, 0.56), (0.24, 0.55), (0.44, 0.47), (0.525, 0.28), (0.55, 0.04), (0.60, -0.02), (0.78, -0.045), (0.94 * brim, -0.02), (1.04 * brim, 0.05)], 12)
    a = np.linspace(0, TAU, 180)
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pr, axis=0), axis=1))])
    R, A = np.repeat(pr[:, :1], 180, 1), np.repeat(a[None], len(pr), 0)
    F = np.repeat(far[:, None], 180, 1)
    row = F / 0.062
    braid = np.abs(np.sin(PI * row)) ** 0.7
    twist = np.sin(A * 62 + np.floor(row) * 1.7 + (row % 1 - 0.5) * 3)
    wavy = 0.035 * np.sin(A * 3 + 1) * step(R, 0.6, 1.0)
    p = np.stack([np.cos(A) * R, pr[:, 1:2] + wavy + 0.012 * braid, np.sin(A) * R], -1)
    c = blend("#c8923f", "#f0cd7c", 0.25 + 0.5 * braid + 0.22 * twist * braid + 0.3 * (fuzz(p * 5) - 0.5))
    with t.at(at, rot, size):
        t.surface(p, c, 0.05, "straw", back=blend(c, "#a87430", 0.5 + 0 * R))
        t.lathe((0, 0, 0), [(0.53, 0.235), (0.558, 0.22), (0.578, 0.12), (0.592, 0.04), (0.585, 0.02)], ribbon, finish="cloth")


def farmer(t, skin, hair, eyes="#2a1712", woman=False, shirt="#c2473a", bib="#3f6c9c", ribbon="#b8352c"):
    c = Clay(0.017)
    c.ball((0, 0.02, 0), (0.98, 1.02, 0.94), skin, 0.05)
    c.ball((0, -0.2, 0.06), (0.86, 0.72, 0.8), skin, 0.12)
    for s in (-1, 1):
        c.ball((s * 0.25, -0.17, 0.33), (0.34, 0.3, 0.24), skin, 0.1)
        c.ball((s * 0.5, -0.05, -0.02), (0.14, 0.26, 0.18), skin, 0.03)
        c.paint((s * 0.3, -0.18, 0.42), (0.3, 0.2, 0.3), mix(skin, "#e0604a", 0.42), 0.8)
    c.ball((0, -0.09, 0.47), (0.17, 0.15, 0.17), skin, 0.05)
    c.paint((0, -0.09, 0.56), (0.2, 0.16, 0.16), mix(skin, "#e0604a", 0.3), 0.8)
    c.limb((0, -0.4, -0.05), (0, -0.72, -0.08), 0.2, 0.22, skin, 0.05)
    c.skin(t, "face")
    # An open smile.
    s, v = np.meshgrid(np.linspace(0, 1, 24), np.linspace(-1, 1, 50), indexing="ij")
    x = v * 0.2
    top, low = -0.265 + 0.045 * v ** 2, -0.265 + 0.045 * v ** 2 - 0.15 * np.sqrt(np.maximum(1 - v ** 2, 0))
    y = top + (low - top) * s
    z = 0.475 - 0.42 * x ** 2 - 0.45 * (y + 0.25) ** 2 + (y + 0.27) * 0.16
    col = blend("#fff8ec", "#8c2f2a", step(s, 0.34, 0.42))
    col = blend(col, "#d9696a", step(s, 0.68, 0.8))
    t.surface(np.stack([x, y, z], -1), col, 0.012, "ceramic")
    t.path([(0.2 * k, -0.265 + 0.045 * k * k, 0.487 - 0.42 * (0.2 * k) ** 2) for k in np.linspace(-1.12, 1.12, 9)], [0.008] + [0.014] * 7 + [0.008], mix(skin, "#6a2a1e", 0.7), "satin")
    for s in (-1, 1):
        b = (0, s * 0.3, 0)
        t.ball((s * 0.19, 0.03, 0.425), (0.135, 0.185, 0.09), "#2a1712", b, "eye")
        t.ball((s * 0.19 - 0.025, 0.075, 0.468), (0.05, 0.055, 0.03), "#ffffff", b, "glow")
        t.path([(s * 0.10, 0.205, 0.475), (s * 0.19, 0.225, 0.455), (s * 0.29, 0.165, 0.41)], [0.018, 0.026, 0.014], hair, "soft")
    h = Clay(0.017)
    h.ball((0, 0.13, -0.1), (1.08, 1.02, 0.96), hair, 0.04)
    h.ball((0, -0.14, 0.42), (0.86, 0.98, 0.9), hair, 0.03, cut=True)
    if woman:
        for s in (-1, 1):
            h.line([(s * 0.47, 0.1, 0.02), (s * 0.55, -0.25, 0.04), (s * 0.56, -0.5, 0.12)], [0.11, 0.12, 0.09], hair, 0.03)
            for i in range(4):
                h.ball((s * (0.56 - 0.02 * i), -0.50 - 0.125 * i, 0.16 + 0.035 * i), (0.2 - 0.016 * i, 0.17, 0.19 - 0.016 * i), hair, 0.012)
            h.ball((s * 0.24, 0.27, 0.36), (0.42, 0.24, 0.2), hair, 0.05, (0, s * 0.4, -s * 0.35))
    else:
        for i in range(5):
            h.ball((-0.28 + i * 0.14, 0.29 - 0.02 * abs(i - 2), 0.39 - 0.03 * abs(i - 2)), (0.19, 0.17, 0.15), hair, 0.03, (0, 0, 0.5))
        for s in (-1, 1):
            h.ball((s * 0.455, 0.06, 0.12), (0.11, 0.3, 0.2), hair, 0.03)
    h.skin(t, "hairy")
    if woman:
        for s in (-1, 1):
            t.ring((s * 0.505, -0.965, 0.29), 0.055, 0.03, ribbon, finish="cloth")
            t.ball((s * 0.50, -1.05, 0.3), (0.13, 0.17, 0.12), hair, finish="hairy")
    straw_hat(t, (0, 0.30, -0.06), (-0.16, 0, 0.05 if woman else -0.05), 1.0, ribbon, 0.84)
    b = Clay(0.02)
    b.ball((0, -1.1, -0.1), (1.36, 0.94, 0.78), shirt, 0.05)
    b.limb((0, -0.72, -0.08), (0, -0.9, -0.08), 0.26, 0.4, shirt, 0.1)
    b.clip = ((-2, -1.12, -2), (2, 2, 2))
    b.skin(t, "cloth")
    f = Clay(0.02)
    f.ball((0, -1.18, -0.02), (0.92, 0.7, 0.78), bib, 0.02)
    for s in (-1, 1):
        f.line([(s * 0.3, -1.05, 0.27), (s * 0.34, -0.84, 0.18), (s * 0.36, -0.72, -0.05)], [0.09, 0.085, 0.08], bib, 0.02)
        t.ball((s * 0.31, -0.99, 0.385), (0.12, 0.12, 0.06), BRASS, finish="gold")
    f.clip = ((-2, -1.13, -2), (2, 2, 2))
    f.skin(t, "cloth")


@icon(tilt=0.04)
def social(t):
    with t.at((-0.50, 0.12, -0.42), (0, 0.22, 0.05)):
        farmer(t, "#b87a4e", "#2e1d16", shirt="#c9503f", bib="#3a6a9e", ribbon="#7a2f26")
    with t.at((0.50, -0.12, 0.30), (0, -0.24, -0.05)):
        farmer(t, "#d99c6c", "#4a2a1a", woman=True, shirt="#f0d9a0", bib="#4f8f5a", ribbon="#d9566a")


# ---------------------------------------------------------------- from the field

def wicker(t, r_low, r_high, tall, color="#b9803f", rows=9, stakes=20, y0=0.0):
    """A woven basket standing on y0."""
    n = stakes * 8
    a = np.arange(n) * TAU / n
    for i in range(rows):
        s = (i + 0.5) / rows
        r = r_low + (r_high - r_low) * s ** 0.8
        side = 1 if i % 2 else -1
        rr = r + side * 0.028 * np.cos(a * stakes / 2)
        p = np.stack([np.cos(a) * rr, np.full(n, y0 + s * tall), np.sin(a) * rr], 1)
        t.path(p, tall / rows * 0.60, mix(color, "#e2b06a", 0.55 * shuffle(i, 4)), "straw", soft=False, closed=True)
    for k in range(stakes):
        b = k * TAU / stakes
        t.path([(math.cos(b) * (r_low + (r_high - r_low) * s ** 0.8), y0 + s * tall, math.sin(b) * (r_low + (r_high - r_low) * s ** 0.8)) for s in np.linspace(0, 1, 6)], 0.032, dark(color, 0.2), "straw")
    for y, r, thick in ((y0 + 0.02, r_low, 0.05), (y0 + tall, r_high, 0.062)):
        for k in range(3):
            q = np.linspace(0, TAU, 140, endpoint=False)
            w = q * 14 + k * TAU / 3
            t.path(np.stack([np.cos(q) * (r + np.cos(w) * thick * 0.55), y + np.sin(w) * thick * 0.55, np.sin(q) * (r + np.cos(w) * thick * 0.55)], 1), thick * 0.62, mix(color, "#dba65c", 0.25 * k), "straw", soft=False, closed=True)
    t.tube((0, y0 + tall * 0.35, 0), r_low * 0.9, r_high * 0.88, tall * 0.7, dark(color, 0.55), finish="straw")


def braided(t, points, r, color):
    line = smooth(points, 24)
    d = np.gradient(line, axis=0)
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    z = np.cross(d, (0, 0, 1.0))
    z /= np.maximum(np.linalg.norm(z, axis=1, keepdims=True), 1e-6)
    w = np.cross(d, z)
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))])
    for k in range(3):
        q = far / r * 0.55 + k * TAU / 3
        t.path(line + z * (np.cos(q) * r * 0.55)[:, None] + w * (np.sin(q) * r * 0.55)[:, None], r * 0.62, mix(color, "#e0ac62", 0.25 * k), "straw", soft=False)


def ear_of_wheat(t, foot, tip, color="#e3a93c", size=1.0, seed=0):
    foot, tip = np.asarray(foot, float), np.asarray(tip, float)
    d = tip - foot
    long = np.linalg.norm(d)
    d /= long
    x = np.cross(d, (0, 0, 1.0))
    x /= np.linalg.norm(x)
    head = 0.62 * size
    t.path([foot, tip - d * head], 0.018 * size, "#c99a45", "straw", soft=False)
    for i in range(8):
        at = tip - d * head * (1 - i / 8)
        for s in (-1, 0, 1):
            out = d * 1.0 + x * s * 0.62 + np.array((0, 0, 1.0)) * (0.5 if s == 0 else 0.05)
            out /= np.linalg.norm(out)
            c = mix(color, "#f6cf72", shuffle(seed + i, s + 2) * 0.7)
            t.path([at, at + out * 0.10 * size, at + out * 0.185 * size], [0.02 * size, 0.047 * size, 0.012 * size], c, "straw", steps=5)
            if i > 1:
                t.path([at + out * 0.16 * size, at + (out + d * 0.6) * 0.27 * size], [0.007 * size, 0.003 * size], "#f0cd7c", "straw", soft=False)


@icon(yaw=-0.25, tilt=0.16)
def harvest(t):
    wicker(t, 0.66, 0.90, 0.80, rows=8, y0=-0.8)
    braided(t, [(-0.88, -0.05, 0), (-0.86, 0.45, -0.02), (-0.55, 0.92, -0.04), (0, 1.1, -0.05), (0.55, 0.92, -0.04), (0.86, 0.45, -0.02), (0.88, -0.05, 0)], 0.075, "#a9713a")
    t.more(made("cabbage"), (-0.36, 0.20, -0.26), (0.5, 0.3, 0.1), 0.50)
    t.more(made("tomato"), (0.12, 0.17, 0.42), (0.25, 0.4, -0.2), 0.36)
    t.more(made("tomato"), (-0.46, 0.12, 0.38), (0.3, 1.4, 0.25), 0.30)
    t.more(made("corn"), (0.50, 0.34, -0.1), (0.1, 0.3, -0.5), 0.62)
    with t.at((0.42, 0.18, 0.44), (0.6, 0, 1.9), 0.42):
        one_carrot(t, 3, 0.8)
    for i in range(7):
        ear_of_wheat(t, (-0.05 + 0.02 * i, 0, -0.42), (-0.38 + 0.15 * i, 1.0 + 0.1 * math.sin(i * 2.2), -0.46 - 0.05 * (i % 2)), seed=i * 9)


def soil_heap(t, r=0.9, tall=0.42):
    c = Clay(0.017)
    c.lump_size, c.lump_depth = 0.17, 0.045
    c.ball((0, 0, 0), (2 * r, 2 * tall, 1.7 * r), "#85532f", 0.05, woolly=True)
    for i in range(18):
        a, d = i * 2.4, r * (0.55 + 0.38 * shuffle(i))
        c.ball((math.cos(a) * d, -0.02 + tall * 0.75 * (1 - (d / r) ** 2), math.sin(a) * d * 0.85), 0.16 + 0.12 * shuffle(i, 3), mix("#6f4426", "#a26c44", shuffle(i, 5)), 0.03, woolly=True)
    c.clip = ((-3, -0.12, -3), (3, 3, 3))
    c.skin(t, "earth")
    for i in range(5):
        a = 0.5 + i * 1.3
        t.ball((math.cos(a) * r * 0.72, tall * 0.42, math.sin(a) * r * 0.62), (0.12, 0.08, 0.1), "#a8988a", (0, a, 0), "stone")


@icon(yaw=0.1, tilt=0.12)
def plant(t):
    soil_heap(t)
    stem = "#74a83c"
    t.path([(0, 0.25, 0), (-0.03, 0.6, 0.02), (0.02, 0.92, 0.02)], [0.075, 0.06, 0.055], stem, "leaf")
    t.path([(0.02, 0.9, 0.02), (-0.12, 1.03, 0.03), (-0.26, 1.06, 0.05)], [0.05, 0.042, 0.035], stem, "leaf")
    t.path([(0.02, 0.9, 0.02), (0.16, 1.06, 0.03), (0.28, 1.14, 0.05)], [0.05, 0.042, 0.035], stem, "leaf")
    t.leaf((-0.22, 1.05, 0.04), (-0.82, 0.30, 0.12), 0.62, "#58a832", up=(-0.25, 0.75, 0.75), bend=0.20, fold=0.28, veins=6, shape=0.85, blunt=0.7)
    t.leaf((0.24, 1.12, 0.04), (0.86, 0.46, 0.10), 0.66, "#66b834", up=(0.25, 0.7, 0.8), bend=0.20, fold=0.28, veins=6, shape=0.85, blunt=0.7)
    t.leaf((0.02, 0.92, 0.02), (0.05, 0.46, 0.06), 0.24, "#93c958", up=(0, 0.2, 1), bend=0.05, fold=0.4, veins=4, shape=0.9)


# ---------------------------------------------------------------- buildings

def tiles(t, a, b, down, out, rows, columns, color, thick=0.045, vary=0.3, seed=0):
    """Rows of tiles from the ridge a-b down a slope. down: the whole way, out: away from the roof."""
    a, b, down, out = (np.asarray(q, float) for q in (a, b, down, out))
    u, w = b - a, np.linalg.norm(b - a) / columns
    u /= np.linalg.norm(u)
    long = np.linalg.norm(down) / rows
    d = down / np.linalg.norm(down)
    out = out / np.linalg.norm(out)
    basis = np.stack([u, d, np.cross(u, d)], 1)
    tip = basis @ turn((0.13 * np.sign(np.cross(u, d) @ out), 0, 0))
    t.box((a + b) / 2 + down / 2, (np.linalg.norm(b - a), np.linalg.norm(down), thick), dark(color, 0.45), basis, finish="clay")
    for r in range(rows):
        cuts = np.linspace(0, columns, columns + 1) if r % 2 == 0 else np.concatenate([[0], np.arange(columns) + 0.5, [columns]])
        for i, (p, q) in enumerate(zip(cuts, cuts[1:])):
            k = shuffle(seed + r * 31 + i, 2)
            c = mix(dark(color, vary * 0.6 * k), light(color, 0.18), 0.35 * shuffle(r * 17 + i, seed + 5))
            at = a + u * w * (p + q) / 2 + d * long * (r + 0.55) + out * (thick * 0.9 + 0.004 * k)
            t.box(at, (w * (q - p) * 0.95, long * 1.3, thick), c, tip, soft=thick * 0.42, finish="clay")


def window(t, at, w, h, frame="#f0e2c4", rot=None, glow="#ffd98a"):
    with t.at(at, rot):
        t.box((0, 0, 0), (w, h, 0.05), glow, finish="lit", soft=0.01)
        for s in (-1, 1):
            t.box((s * w / 2, 0, 0.012), (0.05, h + 0.08, 0.07), frame, finish="wood", soft=0.012)
            t.box((0, s * h / 2, 0.012), (w + 0.08, 0.05, 0.07), frame, finish="wood", soft=0.012)
        t.box((0, 0, 0.012), (0.03, h, 0.05), frame, finish="wood", soft=0.01)
        t.box((0, 0, 0.012), (w, 0.03, 0.05), frame, finish="wood", soft=0.01)
        t.box((0, -h / 2 - 0.05, 0.03), (w + 0.14, 0.05, 0.13), frame, finish="wood", soft=0.014)


def house(t, w, h, d, peak, wall, roof_, timber="#7a4a28", rows=6, columns=7, door="#3f7d8c", windows=((0, 0.0),), chimney=0.0, seed=0, beams=True):
    """Its gable looks at the viewer; it stands on y 0."""
    t.plate([(-w / 2, 0), (w / 2, 0), (w / 2, h), (0, h + peak), (-w / 2, h)], d, wall, soft=0.015, finish="clay")
    f = d / 2 + 0.012
    if beams:
        for x in (-w / 2 + 0.035, w / 2 - 0.035):
            for z in (-1, 1):
                t.box((x, h / 2, z * f * 0.985), (0.09, h, 0.07), timber, finish="wood", soft=0.014)
        t.box((0, h - 0.01, f), (w, 0.085, 0.06), timber, finish="wood", soft=0.014)
        t.box((0, h + peak * 0.42, f), (0.075, peak * 0.8, 0.05), timber, finish="wood", soft=0.012)
        for s in (-1, 1):
            t.box((s * (w / 2 - 0.0), h - 0.02, 0), (0.05, 0.085, d), timber, finish="wood", soft=0.014)
    t.box((0, 0.045, 0), (w + 0.1, 0.13, d + 0.1), "#9a9184", finish="stone", soft=0.03)
    over, z = 0.13, d / 2 + 0.12
    for s in (-1, 1):
        run = np.array((s * w / 2, -peak, 0.0))
        run = run * (1 + over / np.linalg.norm(run))
        n = np.array((s * peak, w / 2, 0.0)) / math.hypot(peak, w / 2)
        top = np.array((0, h + peak + 0.05, 0.0))
        tiles(t, top - (0, 0, z), top + (0, 0, z), run, n, rows, columns, roof_, seed=seed + 3 * s)
        slope = math.atan2(run[1], run[0])
        t.box(top + run / 2 + n * -0.01 + (0, 0, z - 0.01), (np.linalg.norm(run), 0.11, 0.055), light(timber, 0.12), (0, 0, slope), finish="wood", soft=0.014)
    for i in range(columns):
        t.capsule((0, h + peak + 0.09, -z + (i + 0.5) * 2 * z / columns), 0.06, 2.35 * z / columns, dark(roof_, 0.12 * shuffle(i, seed)), (PI / 2, 0, 0), "clay")
    if door:
        t.box((0, 0.29, f), (0.34, 0.54, 0.05), door, finish="wood", soft=0.014)
        t.ball((0.10, 0.28, f + 0.035), 0.045, BRASS, finish="gold")
        for s in (-1, 1):
            t.box((s * 0.19, 0.3, f + 0.01), (0.055, 0.6, 0.06), timber, finish="wood", soft=0.012)
        t.box((0, 0.59, f + 0.01), (0.46, 0.065, 0.08), timber, finish="wood", soft=0.012)
    for x, y in windows:
        window(t, (x, h * 0.62 + y, f), 0.2, 0.24)
    if chimney:
        t.box((chimney, h + peak * 0.75, -d * 0.18), (0.2, 0.62, 0.2), "#a08f80", finish="stone", soft=0.02)
        t.box((chimney, h + peak * 0.75 + 0.32, -d * 0.18), (0.27, 0.08, 0.27), "#8a7a6d", finish="stone", soft=0.02)


def side_windows(t, x, y, zs, frame="#f0e2c4"):
    for z in zs:
        window(t, (x, y, z), 0.22, 0.26, frame, (0, PI / 2 * np.sign(x), 0))


def bush(t, at, size, color="#5f9a3c", leaves=60, seed=0, dots=None):
    at = np.asarray(at, float)
    t.ball(at, np.asarray(size) * 0.8, dark(color, 0.35), finish="leaf")
    size = np.broadcast_to(np.asarray(size, float), 3)
    for i in range(leaves):
        y = 1 - 1.65 * (i + 0.5) / leaves
        a = i * 2.39996
        o = np.array((math.cos(a) * math.sqrt(1 - y * y), y, math.sin(a) * math.sqrt(1 - y * y)))
        k = size.min()
        t.leaf(at + o * size * 0.36, (o + np.array((0, 0.25, 0)) + 0.35 * (np.array([shuffle(i, 1), shuffle(i, 2), shuffle(i, 3)]) - 0.5)) * k * 0.24, k * 0.17, mix(dark(color, 0.12), light(color, 0.2), 0.5 * y + 0.5 * shuffle(i, seed)), up=o + (0, 0.3, 0), veins=0, detail=0.22, bend=0.25)
    if dots is not None:
        for i in range(14):
            y, a = 0.85 - 1.1 * i / 14, i * 2.4 + 1
            o = np.array((math.cos(a) * math.sqrt(1 - y * y), y, math.sin(a) * math.sqrt(1 - y * y)))
            t.ball(at + o * size * 0.52, size.min() * 0.15, dots, finish="skin", detail=0.5)


@icon(yaw=-0.42, tilt=0.12)
def town(t):
    with t.at((-0.1, 0, -0.75), (0, 0, 0)):
        house(t, 0.86, 1.36, 0.9, 0.62, "#ecd9b4", "#b8452f", windows=((-0.2, 0.1), (0.2, 0.1), (0, 0.62)), chimney=0.24, seed=1, door=None)
        side_windows(t, 0.44, 0.95, (-0.2, 0.2))
    with t.at((-0.72, 0, 0.12)):
        house(t, 0.82, 0.78, 0.82, 0.52, "#d9e2dc", "#3f7f94", windows=((-0.0, 0.42),), chimney=-0.2, seed=5, door="#a8482f")
    with t.at((0.62, 0, 0.06)):
        house(t, 0.94, 0.7, 0.9, 0.56, "#f0dcae", "#d9893a", windows=((-0.3, -0.02), (0.3, -0.02), (0, 0.44)), seed=9, door="#4f7f4a")
        side_windows(t, 0.48, 0.42, (-0.2, 0.2))
    bush(t, (-0.05, 0.16, 0.45), (0.38, 0.38, 0.38), seed=2, leaves=70)
    bush(t, (1.22, 0.15, 0.34), (0.36, 0.36, 0.36), "#6ba544", seed=4, leaves=70)
    bush(t, (-1.2, 0.13, 0.52), (0.32, 0.32, 0.32), "#6ba544", seed=6, leaves=60)


@icon(yaw=-0.55, tilt=0.12)
def farm(t):
    red, trim = "#b23a2e", "#f0e4cc"
    w, h, d = 1.5, 0.80, 1.5
    gable = [(-w / 2, 0), (w / 2, 0), (w / 2, h), (w * 0.35, h + 0.46), (0, h + 0.72), (-w * 0.35, h + 0.46), (-w / 2, h)]
    t.plate(gable, d, dark(red, 0.25), soft=0.015, finish="wood")
    n = 11
    for i in range(n):  # boards
        x = -w / 2 + (i + 0.5) * w / n
        top = np.interp(abs(x) + w / n * 0.5, [0, w * 0.35, w / 2], [h + 0.72, h + 0.46, h])
        t.box((x, top / 2, d / 2 + 0.01), (w / n * 0.94, top, 0.05), mix(red, dark(red, 0.25), shuffle(i)), soft=0.012, finish="wood")
        z = -d / 2 + (i + 0.5) * d / n
        for s in (-1, 1):
            t.box((s * (w / 2 + 0.01), h / 2, z), (0.05, h, d / n * 0.94), mix(red, dark(red, 0.25), shuffle(i, 3)), soft=0.012, finish="wood")
    slope = [(-w / 2 - 0.12, h - 0.10), (-w * 0.365, h + 0.50), (0, h + 0.80), (w * 0.365, h + 0.50), (w / 2 + 0.12, h - 0.10)]
    z = d / 2 + 0.13
    for i, ((ax, ay), (bx, by)) in enumerate(zip(slope, slope[1:])):
        if i < 2:
            (ax, ay), (bx, by) = (bx, by), (ax, ay)
        out = np.array((-(by - ay), bx - ax, 0.0))
        out = out if out[1] > 0 else -out
        tiles(t, (ax, ay, -z), (ax, ay, z), (bx - ax, by - ay, 0), out, 4, 9, "#7d8794", vary=0.35, seed=i * 7)
        t.box(((ax + bx) / 2, (ay + by) / 2 - 0.0, z), (math.hypot(bx - ax, by - ay) + 0.05, 0.12, 0.06), trim, (0, 0, math.atan2(by - ay, bx - ax)), soft=0.014, finish="wood")
    f = d / 2 + 0.05
    t.box((0, 0.36, f), (0.84, 0.74, 0.04), dark(red, 0.12), soft=0.01, finish="wood")
    for s in (-1, 1):
        x = s * 0.215
        for k in (-1, 1):
            t.box((x + k * 0.185, 0.36, f + 0.03), (0.06, 0.74, 0.05), trim, soft=0.012, finish="wood")
            t.box((x, 0.36 + k * 0.34, f + 0.03), (0.4, 0.06, 0.05), trim, soft=0.012, finish="wood")
            t.box((x, 0.36, f + 0.025), (0.055, 0.74, 0.04), trim, (0, 0, k * 0.46), soft=0.012, finish="wood")
    window(t, (0, 1.08, f - 0.01), 0.26, 0.28, trim)
    side_windows(t, w / 2 + 0.03, 0.46, (-0.42, 0.0, 0.42), trim)
    t.box((0, 0.03, 0), (w + 0.12, 0.1, d + 0.12), "#8f867a", finish="stone", soft=0.03)


# ---------------------------------------------------------------- the market

@icon(yaw=-0.42, tilt=0.1)
def shop(t):
    for x in (-0.88, 0.88):
        for z, top in ((-0.42, 1.05), (0.42, 0.78)):
            plank(t, (x, (top - 0.9) / 2, z), (0.11, top + 0.9, 0.11), "#8a5730")
    # The counter.
    for i in range(8):
        plank(t, (-0.80 + i * 0.2286, -0.56, 0.44), (0.215, 0.66, 0.07), mix("#a9713f", "#c08a50", shuffle(i)))
    for i in range(3):
        for s in (-1, 1):
            plank(t, (s * 0.90, -0.76 + i * 0.21, 0), (0.06, 0.2, 0.86), mix("#a9713f", "#c08a50", shuffle(i, 5)))
    plank(t, (0, -0.21, 0.10), (2.0, 0.09, 0.98), "#cf9a5c")
    # Slanted boxes with produce.
    for k, (x, name) in enumerate(((-0.62, "tomato"), (0.0, "cabbage"), (0.62, "orange"))):
        with t.at((x, -0.03, 0.22), (0.42, 0, 0)):
            plank(t, (0, 0, 0), (0.58, 0.05, 0.62), "#8f5b31")
            for s in (-1, 1):
                plank(t, (s * 0.28, 0.06, 0), (0.04, 0.16, 0.62), "#b67f46")
                plank(t, (0, 0.06, s * 0.3), (0.58, 0.16, 0.04), "#b67f46")
            if name == "cabbage":
                for i, (a, b) in enumerate(((-0.13, 0.13), (0.14, 0.14), (0.0, -0.13), (-0.2, -0.16), (0.2, -0.15))):
                    t.more(HEAD(), (a, 0.17, b), (0.3, i * 1.3, 0), 0.155)
            else:
                for i in range(11):
                    a, b = -0.19 + 0.19 * (i % 3) + 0.05 * (i // 3 % 2), 0.2 - 0.135 * (i // 3)
                    c = ("#d2362a" if name == "tomato" else "#ef9a2e")
                    t.ball((a, 0.13 + 0.02 * (i % 2), b), (0.2, 0.18, 0.2), mix(c, light(c, 0.15), shuffle(i)), finish="skin")
                    if name == "tomato":
                        for q in range(5):
                            t.leaf((a, 0.215 + 0.02 * (i % 2), b), (math.cos(q * 1.257) * 0.07, 0.01, math.sin(q * 1.257) * 0.07), 0.03, "#4c8a34", veins=0, detail=0.2)
    # Striped cloth with a scalloped hem.
    n, wide, stripes = 241, 2.24, 9
    s, v = np.meshgrid(np.linspace(0, 1, 90), np.linspace(-1, 1, n), indexing="ij")
    lane = (v + 1) / 2 * stripes
    on_top = np.minimum(s / 0.80, 1)
    hang = np.maximum(s - 0.80, 0) / 0.20
    scallop = 0.13 + 0.10 * np.sqrt(np.maximum(1 - (2 * (lane % 1) - 1) ** 2, 0))
    y = 1.16 - 0.36 * on_top - 0.10 * np.sin(PI * on_top) * 0.7 - hang * scallop
    z = -0.62 + 1.34 * on_top + 0.03 * hang
    puff = 0.018 * np.sin(PI * (lane % 1)) * step(s, 0.0, 0.15)
    p = np.stack([v * wide / 2, y + puff, z + puff * hang], -1)
    c = blend("#c93a30", "#f6ead0", (np.floor(np.clip(lane, 0, stripes - 1e-6)) % 2))
    t.surface(p, c, 0.03, "cloth")
    for s_ in (-1, 1):
        y1 = np.interp(np.linspace(0, 1, 30), np.linspace(0, 1, 30), 1.16 - 0.36 * np.linspace(0, 1, 30) - 0.07 * np.sin(PI * np.linspace(0, 1, 30)))
        z1 = -0.62 + 1.34 * np.linspace(0, 1, 30)
        q = np.stack([np.stack([np.full(30, s_ * wide / 2), y1 - k * 0.16, z1], -1) for k in np.linspace(0, 1, 6)], 0)
        t.surface(q, "#c93a30", 0.025, "cloth")
    # A sign with a coin, and a string of garlic and chilies.
    for i in range(5):
        t.path([(-0.66, 0.46 - i * 0.075, 0.50), (-0.66 + 0.09 * (-1) ** i, 0.36 - i * 0.075, 0.54)], [0.035, 0.012], "#cf3226", "skin", soft=False)
    t.path([(-0.66, 0.66, 0.5), (-0.66, 0.1, 0.5)], 0.012, "#c49a62", "cloth", soft=False)


_head = []


def HEAD():
    """A small cabbage, simpler than the one with its own picture."""
    if not _head:
        _head.append(made("cabbage"))
    return _head[0]


# ---------------------------------------------------------------- the camera and the sun

@icon(yaw=-0.42, tilt=0.12)
def camera(t):
    leather, silver = "#8d4f2a", "#d5d3cb"
    t.plate(rect(1.9, 1.16, 0.2), 0.62, leather, at=(0, -0.08, 0), soft=0.05, finish="leather")
    for y in (0.50, -0.66):
        t.plate(rect(1.93, 0.17 if y > 0 else 0.13, 0.06), 0.66, silver, at=(0, y, 0), soft=0.03, finish="metal")
    t.plate([(-0.42, 0), (0.42, 0), (0.32, 0.27), (-0.32, 0.27)], 0.52, silver, at=(0, 0.56, 0), soft=0.05, finish="metal")
    t.plate(rect(0.36, 0.17, 0.04), 0.05, "#2f3b46", at=(0, 0.69, 0.255), soft=0.012, finish="ceramic")
    t.tube((0.70, 0.63, 0), 0.15, 0.15, 0.13, silver, finish="metal")
    t.tube((0.70, 0.71, 0), 0.085, 0.085, 0.09, "#c23b30", finish="ceramic")
    t.tube((-0.68, 0.63, 0), 0.19, 0.19, 0.12, silver, finish="metal")
    for i in range(20):
        a = i * TAU / 20
        t.capsule((-0.68 + math.cos(a) * 0.19, 0.63, math.sin(a) * 0.19), 0.014, 0.1, silver, finish="metal")
    t.box((-0.66, 0.27, 0.31), (0.3, 0.16, 0.05), "#ffe9b0", finish="lit", soft=0.02)
    t.ball((0.70, 0.27, 0.31), (0.11, 0.11, 0.06), "#d9483a", finish="glow")
    f = facing()
    t.tube((0, -0.08, 0.38), 0.54, 0.54, 0.16, silver, f, finish="metal", soft=0.03)
    t.tube((0, -0.08, 0.52), 0.47, 0.45, 0.24, "#39332f", f, finish="satin", soft=0.03)
    for i in range(36):
        a = i * TAU / 36
        t.capsule((math.cos(a) * 0.463, -0.08 + math.sin(a) * 0.463, 0.52), 0.017, 0.15, "#4a433e", f, "satin")
    t.ring((0, -0.08, 0.64), 0.40, 0.045, BRASS, f, "gold")
    t.tube((0, -0.08, 0.60), 0.37, 0.37, 0.08, "#17212c", f, finish="ceramic", soft=0.01)
    p, a, h = first.round_fruit([(0, 0.13), (0.15, 0.115), (0.26, 0.06), (0.31, 0.0), (0, -0.02)], wobble=0)
    r = np.hypot(p[..., 0], p[..., 2])
    c = blend("#6fb7d9", "#1c3f66", step(r, 0.05, 0.27))
    c = blend(c, "#7a5bc0", np.exp(-((r - 0.2) / 0.035) ** 2) * 0.5)
    with t.at((0, -0.08, 0.645), f):
        t.surface(p, c, 0.004, "gem")
    t.ball((-0.1, 0.05, 0.765), (0.12, 0.075, 0.02), "#eaf6ff", (0, 0, 0.6), "glow")
    for s in (-1, 1):
        t.ring((s * 1.0, 0.36, 0), 0.07, 0.02, BRASS, f, "gold")


@icon(tilt=0.0, roll=0.13)
def sunny(t):
    t.ball((0, 0, 0), (1.12, 1.12, 0.92), "#ffb52e", finish="sun")
    n = 12
    for i in range(n):
        a = i * TAU / n
        long, wide = (0.40, 0.34) if i % 2 == 0 else (0.27, 0.26)
        d = np.array((math.cos(a), math.sin(a), 0))
        with t.at(d * 0.66, (0, 0, a - PI / 2)):
            t.plate(smooth([(-wide / 2, 0.02), (0, -0.03), (wide / 2, 0.02), (wide * 0.27, long * 0.5), (0, long), (-wide * 0.27, long * 0.5)], 8, True), 0.13, lambda p: blend("#f58a1c", "#ffc63d", step(p[:, 1], 0, 0.36)), soft=0.035, dome=0.05, wide=0.1, finish="sun")
