"""Money, energy, the first crops, and what the first animals give."""
from icon_kit import *

ICONS = {}


def icon(yaw=0.0, tilt=0.0, roll=0.0, **more):
    def keep(make):
        ICONS[make.__name__.strip("_")] = (make, dict(yaw=yaw, tilt=tilt, roll=roll, **more))
        return make
    return keep


def facing(e=(0, 0, 0)):
    """For round things seen from the front: turns an axis that points up toward the viewer."""
    return turn(e) @ turn((PI / 2, 0, 0))


def shuffle(i, k=1.0):
    """The same random number between 0 and 1 every time."""
    return (math.sin(i * 12.9898 + k * 78.233) * 43758.5453) % 1.0


# ---------------------------------------------------------------- money and energy

def minted(t, gold="#ffd268", field=None, r=1.0, thick=0.17):
    """A coin with a raised rim, a ring of pearls and a hollow field."""
    h = thick / 2
    t.lathe((0, 0, 0), [(0, h * 0.35), (r * 0.78, h * 0.35), (r * 0.80, h * 0.5), (r * 0.825, h * 0.95), (r * 0.86, h * 1.05), (r * 0.955, h * 1.05), (r * 0.985, h * 0.9), (r, h * 0.55),
                        (r, 0), (r, -h * 0.55), (r * 0.985, -h * 0.9), (r * 0.95, -h * 1.05), (0, -h * 1.05)], gold, rot=facing(), finish="gold", steps=5)
    if not field:
        t.tube((0, 0, h * 0.3), r * 0.71, r * 0.71, 0.04, "#ffdf8c", rot=facing(), soft=0.012, finish="pale")
    n = 44
    for i in range(n):
        a = i * TAU / n
        t.ball((math.cos(a) * r * 0.745, math.sin(a) * r * 0.745, h * 0.38), 0.052 * r, gold, finish="gold", detail=0.5)
    for i in range(72):  # a milled edge
        a = i * TAU / 72
        t.capsule((math.cos(a) * r * 0.996, math.sin(a) * r * 0.996, 0), 0.016, thick * 0.72, gold, rot=facing(), finish="gold")
    if field:
        t.tube((0, 0, h * 0.3), r * 0.70, r * 0.70, 0.04, field, rot=facing(), soft=0.012, finish="gem")


@icon(yaw=-0.42, tilt=0.12)
def coin(t):
    minted(t)
    five = star(5, 0.56, 0.27)
    t.plate(five, 0.06, "#f0a02a", at=(0, -0.02, 0.05), soft=0.025, dome=0.085, wide=0.24, finish="gold", cell=0.007)


def llama_head(c, wool="#f7efe0", face="#ead5b4"):
    """In profile, as on a cameo."""
    c.limb((-0.12, -0.56, 0.02), (-0.04, 0.05, 0.05), 0.2, 0.135, wool, 0.05)
    c.ball((-0.14, -0.5, 0.03), (0.56, 0.36, 0.2), wool, 0.08)
    c.ball((0.0, 0.17, 0.07), (0.36, 0.33, 0.22), wool, 0.05)
    c.limb((0.08, 0.14, 0.09), (0.3, 0.06, 0.08), 0.115, 0.082, face, 0.04)
    for i, (x, y) in enumerate(((-0.12, 0.3), (-0.03, 0.36), (0.07, 0.33), (-0.17, 0.16))):
        c.ball((x, y, 0.09), 0.16, wool, 0.025)
    for x, y, a in ((-0.09, -0.12, 0.16), (-0.16, -0.27, 0.18), (-0.02, -0.26, 0.17)):
        c.ball((x, y, 0.13), (a, a * 1.1, 0.12), wool, 0.02)
    for x in (-0.12, 0.06):
        c.limb((x, 0.36, 0.05), (x - 0.03, 0.52, 0.05), 0.052, 0.05, wool, 0.03)
        c.limb((x - 0.03, 0.52, 0.05), (x + 0.02, 0.63, 0.06), 0.05, 0.012, wool, 0.02)
        c.paint((x - 0.02, 0.5, 0.11), (0.05, 0.2, 0.08), "#d9a58c", 0.3)
    c.paint((0.385, 0.075, 0.12), (0.06, 0.05, 0.2), "#7a5344", 0.4)
    c.paint((0.33, 0.012, 0.16), (0.18, 0.016, 0.2), "#8a6250", 0.4, rot=(0, 0, 0.2))


@icon(yaw=-0.42, tilt=0.12)
def cash(t):
    minted(t, field="#6a35b8")
    c = Clay(0.009)
    llama_head(c)
    with t.at((-0.05, -0.03, 0.05), None, 1.1):
        c.skin(t, "cream")
        t.ball((0.1, 0.19, 0.17), (0.055, 0.07, 0.04), "#2a1a2c", finish="eye")


@icon(yaw=-0.4, roll=-0.08)
def energy(t):
    bolt = np.array([(0.2, 1.0), (-0.52, -0.1), (-0.07, -0.1), (-0.27, -1.0), (0.54, 0.2), (0.08, 0.2), (0.46, 1.0)]) * (1.22, 1)
    fade = lambda p: blend("#f0781a", "#ffc93f", step(p[:, 1], -0.9, 0.8))
    # Cut like a gem: flat in front, with a wide slanted edge.
    middle = bolt.mean(0)
    n = len(bolt)
    inner = []
    for i in range(n):
        a, b, c = bolt[i - 1], bolt[i], bolt[(i + 1) % n]
        u, v = (b - a) / np.linalg.norm(b - a), (c - b) / np.linalg.norm(c - b)
        nu, nv = np.array([-u[1], u[0]]), np.array([-v[1], v[0]])
        m = (nu + nv) / max(1 + nu @ nv, 0.35)
        inner.append(b + m * 0.105)
    inner = np.array(inner)
    front, back = 0.2, -0.2
    for i in range(n):
        j = (i + 1) % n
        for z, s in ((front, 1), (back, -1)):
            q = np.array([[*bolt[i], z * 0.3], [*bolt[j], z * 0.3], [*inner[j], z], [*inner[i], z]])
            m = np.cross(q[1] - q[0], q[2] - q[0])
            m = m if m[2] * s > 0 else -m
            t.add(q, np.repeat(m[None], 4, 0), np.array([[0, 1, 2, 3]]), fade(q), "gem")
        q = np.array([[*bolt[i], 0.06], [*bolt[j], 0.06], [*bolt[j], -0.06], [*bolt[i], -0.06]])
        d = bolt[j] - bolt[i]
        t.add(q, np.repeat([[d[1], -d[0], 0.0]], 4, 0) * -1, np.array([[0, 1, 2, 3]]), fade(q), "gem")
        t.path([[*bolt[i], front * 0.3], [*bolt[j], front * 0.3]], 0.014, "#ffd98a", soft=False)
        t.path([[*inner[i], front], [*inner[j], front]], 0.012, "#ffe7a8", soft=False)
    t.plate(inner, 0.1, lambda p: blend("#ff9526", "#ffe06a", step(p[:, 1], -0.8, 0.8)), at=(0, 0, front - 0.051), soft=0.006, finish="gem")
    t.plate(inner, 0.1, "#f0901f", at=(0, 0, back + 0.051), soft=0.006, finish="gem")


# ---------------------------------------------------------------- crops

def round_fruit(profile, ribs=0, deep=0.03, rows=90, columns=120, wobble=0.02):
    """Points of a grown thing: never quite round. Returns a grid and how far round and down each point is."""
    pr = smooth(profile, max(2, rows // len(profile)))
    pr[:, 0] = np.maximum(pr[:, 0], 0)
    a = np.linspace(0, TAU, columns)
    r, y = np.repeat(pr[:, :1], columns, 1), np.repeat(pr[:, 1:2], columns, 1)
    a = np.repeat(a[None], len(pr), 0)
    big = pr[:, 0].max()
    grow = 1 + (deep * np.cos(a * ribs + 0.4) * np.clip(r / big * 1.6, 0, 1) if ribs else 0) + wobble * np.sin(a * 2 + 1) + wobble * 0.7 * np.sin(a * 3 + y * 2)
    return np.stack([np.cos(a) * r * grow, y, np.sin(a) * r * grow], -1), a, y


@icon(tilt=0.14, roll=0.07)
def tomato(t):
    p, a, y = round_fruit([(0, 0.46), (0.08, 0.47), (0.28, 0.60), (0.56, 0.61), (0.82, 0.43), (0.94, 0.08), (0.88, -0.3), (0.65, -0.58), (0.32, -0.71), (0, -0.72)], 6, 0.028)
    n = fuzz(p * 2.6)
    c = blend("#c9201c", "#e2402a", n * 1.5 - 0.3)
    c = blend(c, "#e8862f", step(y, 0.36, 0.66) * (0.25 + 0.6 * fuzz(p * np.array([5, 1.0, 5]), 3)))
    c = blend(c, "#f0b48a", (noise(p * 30) > 0.93) * 0.16)
    t.surface(p, c, 0.02, "skin")
    for i in range(6):
        b = i * TAU / 6 + 0.35
        out = np.array([math.cos(b), 0, math.sin(b)])
        t.leaf(out * 0.04 + (0, 0.5, 0), out * (0.62 + 0.1 * shuffle(i)) + (0, 0.13, 0), 0.19, "#4c8a34", bend=0.3, fold=0.4, veins=0, shape=0.7, blunt=0.9, wave=0.3, seed=i, twist=0.5 * (shuffle(i, 2) - 0.5), thick=0.03)
    t.path([(0, 0.48, 0), (0.01, 0.62, 0), (0.05, 0.74, 0.01), (0.13, 0.84, 0.02)], [0.085, 0.05, 0.046, 0.062], "#5c8c3a", "leaf")


@icon(roll=-0.62, tilt=-0.05)
def corn(t):
    rows, per = 16, 27
    seed = 0
    for k in range(rows):
        for i in range(per):
            seed += 1
            s = i / (per - 1)
            y = -0.82 + 1.78 * s
            r = 0.40 * (1 - max(s - 0.45, 0) ** 2.2 * 2.6) * (0.93 + 0.07 * min(s * 6, 1))
            a = k * TAU / rows + 0.03 * math.sin(i * 0.9 + k)
            if math.sin(a) < -0.35:
                continue
            wide = r * TAU / rows
            c = mix("#f0b429", "#fbd968", shuffle(seed) * 0.75 + 0.2 * s)
            t.ball((math.cos(a) * r, y, math.sin(a) * r), (wide * 1.0, 0.074, 0.13), c, rot=(0, PI / 2 - a, 0), finish="skin", detail=0.4)
    t.lathe((0, 0, 0), [(0, 1.0), (0.13, 0.96), (0.26, 0.78), (0.365, 0.3), (0.365, -0.8), (0, -0.9)], "#d99a26", finish="skin")
    # The husk, pulled down on both sides.
    husks = [(2.75, 1.45, 0.50, 0.62, "#7fae45"), (0.35, 1.4, 0.48, 0.62, "#8ab84d"), (-1.2, 1.7, 0.7, 0.3, "#6d9f3c"), (-2.1, 1.75, 0.7, 0.3, "#79a944"), (1.75, 0.95, 0.52, 0.5, "#93bf58"), (1.05, 1.05, 0.45, 0.62, "#7fae45")]
    for j, (a, long, wide, open_, color) in enumerate(husks):
        s, v = np.meshgrid(np.linspace(0, 1, 60), np.linspace(-1, 1, 49), indexing="ij")
        w = wide * np.sin(PI * (0.18 + 0.82 * s)) ** 0.75
        r = 0.24 + 0.215 * step(s, 0, 0.22) + open_ * np.maximum(s - 0.35, 0) ** 1.6 * 1.1
        ang = a + v * w / np.maximum(r, 0.3) * (1 - 0.35 * s)
        yy = -1.08 + long * s - open_ * np.maximum(s - 0.55, 0) ** 2 * 1.4
        q = np.stack([np.cos(ang) * r, yy, np.sin(ang) * r], -1)
        lines = 0.5 + 0.5 * np.cos(v * 34 + np.sin(s * 5 + j) * 0.4)
        c = blend(blend("#c3d58c", color, step(s, 0.0, 0.35)), "#dbe8a4", lines ** 3 * 0.45)
        t.surface(q, blend(c, "#c9b46a", step(s, 0.88, 1) * 0.6), 0.02, "leaf", back=blend(c, "#e4ecc0", 0.5 + 0 * s))
    t.tube((0, -1.13, 0), 0.12, 0.17, 0.24, "#a9bf6c", finish="leaf")
    for i in range(26):
        a, l = shuffle(i) * TAU, 0.2 + 0.16 * shuffle(i, 3)
        t.path([(math.cos(a) * 0.04, 0.95, math.sin(a) * 0.04), (math.cos(a) * 0.09, 1.08, math.sin(a) * 0.09), (math.cos(a) * (0.12 + 0.1 * shuffle(i, 5)), 1.05 + l, math.sin(a) * 0.14)], 0.009, mix("#c98a4a", "#e6c67a", shuffle(i, 7)), "soft", steps=5)


def frond(t, root, tip, size, color, pairs=9, bow=0.12, face=(0, 0, 1), seed=0):
    """The feathery leaf of a carrot."""
    root, tip = np.asarray(root, float), np.asarray(tip, float)
    d = tip - root
    side = np.cross(d, face)
    side /= np.linalg.norm(side)
    line = smooth([root, root + d * 0.35 + side * bow * 0.6, root + d * 0.7 + side * bow, tip], 12)
    t.path(line[::4], np.linspace(0.028, 0.008, len(line[::4])), mix(color, "#c7dc8a", 0.35), "leaf")
    for i in range(pairs):
        s = 0.34 + 0.66 * i / pairs
        k = int(s * (len(line) - 1))
        at, along = line[k], line[min(k + 1, len(line) - 1)] - line[max(k - 1, 0)]
        along /= np.linalg.norm(along)
        long = size * math.sin(PI * (0.25 + 0.7 * i / pairs)) * 0.9
        for hand in (-1, 1):
            out = along * 0.75 + side * hand + np.asarray(face) * 0.18 * (shuffle(seed + i) - 0.5)
            out /= np.linalg.norm(out)
            shade = light(color, 0.12 * shuffle(seed + i, hand + 3))
            t.leaf(at, out * long, long * 0.42, shade, up=face, veins=0, bend=0.15, detail=0.3, shape=1.1)
            for back in (-1, 1):
                o2 = out + np.cross(out, face) * back * 0.75
                t.leaf(at + out * long * 0.35, o2 / np.linalg.norm(o2) * long * 0.62, long * 0.3, shade, up=face, veins=0, bend=0.1, detail=0.25)
    t.leaf(line[-3], (tip - root) / np.linalg.norm(d) * size * 0.7, size * 0.3, light(color, 0.1), up=face, veins=0, detail=0.3)


def one_carrot(t, seed=0, long=1.0):
    p, a, y = round_fruit([(0, 0.50), (0.12, 0.52), (0.26, 0.47), (0.325, 0.32), (0.315, 0.1), (0.25, -0.35 * long), (0.16, -0.8 * long), (0.075, -1.15 * long), (0.025, -1.36 * long), (0, -1.42 * long)], 0, rows=150, wobble=0.012)
    rings = np.zeros_like(y)
    for i in range(34):
        at, b, w = 0.42 - 1.6 * long * shuffle(i, seed + 1), shuffle(i, seed + 2) * TAU, 0.25 + 0.55 * shuffle(i, seed + 3)
        far = np.abs((a - b + PI) % TAU - PI)
        rings = np.maximum(rings, np.exp(-((y - at - 0.012 * np.cos(far * 3)) / 0.0085) ** 2) * step(w - far, 0, 0.22) * (0.5 + 0.5 * shuffle(i, 9)))
    p[..., [0, 2]] *= (1 - 0.035 * rings)[..., None]
    c = blend("#e2701c", "#f39336", fuzz(p * np.array([4, 2, 4]), seed) * 1.6 - 0.3)
    c = blend(c, "#b9521a", rings * 0.7)
    c = blend(c, "#9a7a3a", step(y, 0.42, 0.52) * 0.65)
    t.surface(p, c, 0.02, "root")


@icon(roll=-0.6)
def carrot(t):
    one_carrot(t, 0, 0.84)
    for i, (x, y, z, s, bow) in enumerate(((-0.42, 1.38, -0.06, 0.30, 0.1), (0.40, 1.42, -0.05, 0.30, -0.1), (0.0, 1.62, -0.1, 0.33, 0.04), (-0.2, 1.24, 0.14, 0.27, 0.06), (0.24, 1.2, 0.16, 0.26, -0.06))):
        frond(t, (x * 0.1, 0.44, z * 0.3), (x, y, z), s, ("#4f8f34", "#57983a", "#467f2f", "#6aa845", "#62a040")[i], bow=bow, seed=i * 20)


def cup(t, turn_, lean, size, color, ruffle, seed, close=0.0, wide=1.0):
    """A leaf of a cabbage: a piece of a bowl with a crinkled edge and pale veins."""
    s, v = np.meshgrid(np.linspace(0, 1, 90), np.linspace(-1, 1, 101), indexing="ij")
    half = wide * np.sin(PI * np.clip(0.14 + 0.62 * s ** 0.8, 0, 1)) ** 0.8 * (1 - 0.86 * step(s, 0.80, 1.0) * np.abs(v) ** 2.2) 
    a = v * half
    up = -1.25 + (1.9 + close) * s * (1 - 0.13 * np.abs(v) ** 2.5)
    r = size * (1 + 0.02 * np.sin(v * 9 + seed))
    edge = np.maximum(step(np.abs(v), 0.55, 1), step(s, 0.7, 1))
    r = r + ruffle * edge * (np.sin(a * 15 + seed * 3) * 0.6 + np.sin(a * 26 + s * 9 + seed)) * 0.5
    flare = lean * step(s, 0.45, 1.0) ** 1.3
    rib = np.exp(-(v * half / (0.075 * (1.25 - s))) ** 2)
    branch = np.zeros_like(s)
    for hand in (-1, 1):
        for i in range(6):
            line = 0.1 + i * 0.135 + np.abs(v) ** 0.9 * 0.42
            branch = np.maximum(branch, np.exp(-((s - line) / (0.013 + 0.006 * (1 - np.abs(v)))) ** 2) * (np.sign(v) == hand) * (1 - np.abs(v) ** 5))
    fine = np.exp(-((noise(np.stack([a * 11, s * 13, 0 * s + seed], -1)) - 0.5) / 0.045) ** 2) * 0.4
    r = r + 0.035 * rib + 0.018 * branch + 0.006 * fine
    x, y, z = np.sin(a) * np.cos(up) * (r + flare), np.sin(up) * r + flare * 0.25, np.cos(a) * np.cos(up) * (r + flare)
    base = hexa(color)
    c = blend(light(base, 0.3), base, step(s, 0.0, 0.7))
    c = blend(c, dark(base, 0.12), edge * 0.7)
    c = blend(c, "#e6efc0", np.clip(rib * 0.9 * (1.15 - s) + branch * 0.62 + fine * 0.35, 0, 0.9))
    q = np.stack([x, y, z], -1) @ turn((0, turn_, 0)).T
    t.surface(q, c, 0.028, "leaf", back=blend(c, "#dcebb4", 0.35 + 0 * s))


@icon(tilt=0.12)
def cabbage(t):
    t.ball((0, 0, 0), 1.24, "#c5dc84", finish="leaf")
    cup(t, 0.35, 0.0, 0.645, "#bcd878", 0.012, 1, close=0.55, wide=1.25)
    cup(t, -0.95, 0.02, 0.665, "#aed069", 0.02, 2, close=0.42, wide=1.2)
    cup(t, 1.5, 0.03, 0.68, "#a5ca5f", 0.024, 3, close=0.3, wide=1.2)
    for i, (a, lean, size, color) in enumerate(((3.0, 0.1, 0.72, "#86b84e"), (-1.9, 0.14, 0.73, "#7bb048"), (2.1, 0.16, 0.74, "#7bb048"), (-0.62, 0.17, 0.74, "#74aa45"), (0.78, 0.19, 0.75, "#6ea341"), (-1.5, 0.32, 0.77, "#5f963a"), (1.72, 0.34, 0.77, "#649b3c"))):
        cup(t, a, lean, size, color, 0.055 + 0.01 * i, 4 + i, close=0.0 if i < 3 else -0.30 - 0.03 * i, wide=1.05)


# ---------------------------------------------------------------- from the animals

@icon(tilt=0.1)
def egg(t):
    for i, (x, y, z, size, lean, color, dots) in enumerate(((-0.34, 0.1, -0.22, 1.0, 0.16, "#f1dfc6", 0.0), (0.36, 0.06, -0.12, 0.96, -0.2, "#d99e6c", 0.9), (-0.02, -0.12, 0.38, 0.92, 0.5, "#e9c39b", 0.5))):
        p, a, h = round_fruit([(0, 0.5), (0.13, 0.475), (0.27, 0.36), (0.36, 0.13), (0.375, -0.08), (0.32, -0.27), (0.2, -0.39), (0.08, -0.43), (0, -0.435)], wobble=0.004)
        c = blend(color, dark(color, 0.1), fuzz(p * 5, i) * 0.8)
        spots = step(noise(p * 21, i + 3), 0.80, 0.9) * 0.55 + step(noise(p * 42, i + 8), 0.8, 0.9) * 0.4
        c = blend(c, "#9a5c36", spots * dots)
        with t.at((x, y, z), (0.1, 0.4 * i, lean), size):
            t.surface(p, c, 0.02, "shell")


@icon(yaw=-0.3, tilt=0.06)
def milk(t):
    outer = [(0.235, 0.74), (0.262, 0.72), (0.262, 0.64), (0.225, 0.6), (0.215, 0.42), (0.27, 0.24), (0.40, 0.06), (0.445, -0.14), (0.45, -0.5), (0.45, -0.82), (0.42, -0.925), (0.36, -0.95), (0, -0.95)]
    inner = [(0, 0.36), (0.12, 0.36), (0.185, 0.365), (0.19, 0.35), (0.245, 0.2), (0.37, 0.04), (0.41, -0.14), (0.415, -0.5), (0.415, -0.8), (0.385, -0.88), (0, -0.89)]
    t.lathe((0, 0, 0), inner, "#fbf3e4", finish="cream")
    t.lathe((0, 0, 0), outer, "#dcecf0", finish="glass")
    # A cap of checked cloth, tied with twine.
    s, a = np.meshgrid(np.linspace(0, 1, 60), np.linspace(0, TAU, 181), indexing="ij")
    fold = np.sin(a * 9) * step(s, 0.62, 1)
    r = np.interp(s, [0, 0.4, 0.5, 0.62, 0.72, 1.0], [0, 0.25, 0.275, 0.262, 0.262, 0.375]) + fold * 0.03
    y = np.interp(s, [0, 0.4, 0.5, 0.62, 0.72, 1.0], [0.8, 0.795, 0.76, 0.66, 0.615, 0.47]) + fold * 0.012
    q = np.stack([np.cos(a) * r, y, np.sin(a) * r], -1)
    line = (np.floor(a * 36 / TAU * 1.0) % 2 + np.floor(s * 15) % 2) / 2
    t.surface(q, blend("#f1ead9", "#3f78ad", line * 0.95), 0.016, "cloth")
    for k in (0, 1):
        t.ring((0, 0.635 - k * 0.03, 0), 0.272, 0.017, "#c49a62", finish="cloth")
    for hand in (-1, 1):
        t.path([(0.02 * hand, 0.62, 0.285), (0.12 * hand, 0.69, 0.31), (0.17 * hand, 0.62, 0.32), (0.09 * hand, 0.575, 0.32), (0.0, 0.62, 0.3)], 0.013, "#c49a62", "cloth")
        t.path([(0.01 * hand, 0.62, 0.29), (0.06 * hand, 0.52, 0.32), (0.1 * hand, 0.40, 0.33)], 0.013, "#c49a62", "cloth")
    # A paper label with a cow.
    s, v = np.meshgrid(np.linspace(-1, 1, 80), np.linspace(-0.95, 0.95, 160), indexing="ij")
    q = np.stack([np.sin(v) * 0.457, -0.42 + s * 0.235, np.cos(v) * 0.457], -1)
    u, w = v * 0.457 / 0.235, s
    c = np.broadcast_to(hexa("#e7cfa4"), q.shape)
    c = blend(c, "#5f86ad", step(np.abs(s), 0.80, 0.83) * (1 - step(np.abs(s), 0.90, 0.93)))
    e = lambda x, y, rx, ry: 1 - step(np.hypot((u - x) / rx, (w - y) / ry), 0.93, 1.05)
    head = np.maximum(e(0, 0.08, 0.4, 0.46), np.maximum(e(-0.52, 0.28, 0.24, 0.12), e(0.52, 0.28, 0.24, 0.12)))
    c = blend(c, "#5b4334", head)
    c = blend(c, "#f3e7d2", e(0, 0.3, 0.12, 0.34)), 
    c = blend(c[0], "#e6a798", e(0, -0.3, 0.34, 0.2))
    for x in (-1, 1):
        c = blend(c, "#1f1512", e(x * 0.2, 0.14, 0.055, 0.075))
        c = blend(c, "#8a5548", e(x * 0.12, -0.3, 0.045, 0.06))
    t.surface(q, c, 0.012, "satin")
