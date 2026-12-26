"""What is cooked, pressed and put into jars."""
from icon_kit import *
import icon_first as first
from icon_first import facing, one_carrot, round_fruit, shuffle
from icon_food import F, LEAF, STEM, bent, calamansi_fruit, fruit, rose_head
from icon_ui import BRASS, IRON, STEEL, made, plank, stitches

ICONS = {}
CHINA = "#efe6d6"


def icon(yaw=0.0, tilt=0.22, roll=0.0, **more):
    def keep(make):
        ICONS[make.__name__.strip("_")] = (make, dict(yaw=yaw, tilt=tilt, roll=roll, **more))
        return make
    return keep


# ---------------------------------------------------------------- dishes to put it on

def dish(t, r=1.0, color=CHINA, band="#4f86a8", at=(0, 0, 0)):
    """A plate; food lies on y 0."""
    def paint(p, a, y):
        d = np.hypot(p[..., 0], p[..., 2]) / r
        c = np.broadcast_to(hexa(color), p.shape)
        return blend(c, band, (step(d, 0.86, 0.875) - step(d, 0.93, 0.945)) * 0.9)
    fruit(t, [(0, 0.0), (r * 0.5, 0.0), (r * 0.62, 0.015), (r * 0.80, 0.085), (r * 0.96, 0.135), (r, 0.13), (r * 0.98, 0.10), (r * 0.80, 0.03), (r * 0.6, -0.06), (r * 0.5, -0.085), (0, -0.085)], paint, at, finish="ceramic", wobble=0, columns=160)


def bowl(t, r=1.0, tall=0.72, color=CHINA, band="#4f86a8", waves=True):
    """Its rim is at y 0."""
    def paint(p, a, y):
        c = np.broadcast_to(hexa(color), p.shape)
        k = -y / tall
        c = blend(c, band, (step(k, 0.05, 0.065) - step(k, 0.10, 0.115)) * (np.hypot(p[..., 0], p[..., 2]) > 0.3 * r))
        if waves:
            c = blend(c, band, (1 - step(np.abs(k - 0.21 - 0.045 * np.sin(a * 14)), 0.016, 0.028)) * 0.9)
        return c
    fruit(t, [(0, -tall * 0.75), (r * 0.5, -tall * 0.68), (r * 0.86, -tall * 0.30), (r * 0.955, -0.02), (r * 0.98, 0.015), (r, -0.01), (r * 0.93, -tall * 0.34), (r * 0.66, -tall * 0.74), (r * 0.42, -tall * 0.88), (r * 0.40, -tall), (0, -tall)], paint, finish="ceramic", wobble=0, columns=200)


def pool(t, r, y, paint, finish="ceramic", rough=0.01, seed=0, heap=0.0):
    """Soup, or rice when it is heaped."""
    q, a = np.meshgrid(np.linspace(0, 1, 90), np.linspace(0, TAU, 200), indexing="ij")
    x, z = np.cos(a) * q * r, np.sin(a) * q * r
    flat = np.stack([x, 0 * x, z], -1)
    p = np.stack([x, y + rough * (fuzz(flat * 7, seed) - 0.5) * 2 + heap * (1 - q ** 2) ** 0.8, z], -1)
    c = paint(flat, q) if callable(paint) else np.broadcast_to(hexa(paint), p.shape)
    t.surface(p, c, 0.006, finish)


def chunk(t, at, size, color, rot=None, finish="root", rough=0.12, seed=0):
    """A lump of meat, tofu or vegetable, not quite even."""
    p, faces = kit_sphere()
    n = p / np.linalg.norm(p, axis=1, keepdims=True)
    box = np.sign(p) * np.abs(p) ** 0.62
    k = 1 + rough * (noise(p * 2.2, seed + 1) - 0.5) * 2
    q = box * k[:, None] * np.asarray(size, float) / 2
    c = blend(color if isinstance(color, str) else color, dark(color, 0.32), step(fuzz(p * 2.5, seed + 4), 0.42, 0.8) * 0.9)
    t._put(q, n / np.asarray(size, float), faces, at, rot, c, finish)


def kit_sphere():
    from icon_kit import _sphere
    return _sphere(36, 20)


def sprig(t, at, size, count=5, color="#5c9f3a", seed=0):
    for i in range(count):
        b = i * TAU / count + seed
        t.leaf(at, (math.cos(b) * size, size * 0.35, math.sin(b) * size), size * 0.7, mix(color, light(color, 0.2), shuffle(i, seed)), veins=3, blunt=0.6, wave=0.3, detail=0.45, seed=i)


def rings(t, spots, y, size, color="#7fbf45"):
    for i, (x, z) in enumerate(spots):
        t.ring((x, y, z), size, size * 0.36, mix(color, "#d9ecb0", shuffle(i)), (0.3 * (shuffle(i, 2) - 0.5), 0, 0.3 * (shuffle(i, 3) - 0.5)), "leaf")


def scatter(n, r, seed=0):
    return [(math.cos(i * 2.39996 + seed) * r * math.sqrt((i + 0.5) / n), math.sin(i * 2.39996 + seed) * r * math.sqrt((i + 0.5) / n)) for i in range(n)]


def rice_heap(t, at, r, tall, seed=0, color="#f8f1e2"):
    at = np.asarray(at, float)
    t.ball(at, (2 * r * 0.94, 2 * tall * 0.94, 2 * r * 0.94), dark(color, 0.12), finish="cream")
    n = 420
    for i in range(n):
        y = 1 - 1.02 * (i + 0.5) / n
        a = i * 2.39996
        o = np.array((math.cos(a) * math.sqrt(1 - y * y), y, math.sin(a) * math.sqrt(1 - y * y)))
        t.ball(at + o * (r, tall, r) * 0.97, (0.05, 0.105, 0.05), mix(color, "#ffffff", shuffle(i, 3) * 0.4), (shuffle(i, 1) * 3, shuffle(i, 2) * 3, 0), "cream", 0.22)


# ---------------------------------------------------------------- stews and noodles

@icon()
def adobo(t):
    dish(t, 1.0, CHINA, "#b5553a")
    pool(t, 0.70, 0.035, lambda p, q: blend("#5a2812", "#7d3d1a", fuzz(p * 4)), rough=0.012)
    rice_heap(t, (-0.40, 0.04, -0.14), 0.42, 0.36)
    for i, (x, z, r) in enumerate(((0.30, -0.30, 0.3), (0.52, 0.06, 1.2), (0.12, 0.10, 2.0), (0.34, 0.40, 0.5), (-0.10, 0.44, 1.5), (0.33, 0.04, 0.9))):
        chunk(t, (x, 0.15 + (0.20 if i == 5 else 0), z), (0.36, 0.25, 0.30), "#8f4a22", (0.2 * math.sin(i), r, 0.15 * math.cos(i)), "glazed", seed=i)
    t.leaf((0.05, 0.28, 0.36), (0.42, 0.10, -0.14), 0.17, "#6f8a3a", bend=0.1, veins=7)
    t.leaf((0.52, 0.32, 0.24), (-0.16, 0.10, -0.38), 0.15, "#7f9a45", bend=0.1, veins=7)
    for x, z in scatter(9, 0.6, 1):
        t.ball((x + 0.1, 0.10, z + 0.1), 0.045, "#2e1a12", finish="skin", detail=0.4)
    rings(t, [(0.28, 0.20), (0.40, -0.10), (0.05, 0.30)], 0.33, 0.045)


@icon(tilt=0.28)
def sinigang(t):
    bowl(t, 1.0, 0.70, "#b5633a", "#e8c99a", False)
    pool(t, 0.90, -0.12, lambda p, q: blend("#d99a52", "#e8b468", fuzz(p * 3)), rough=0.012)
    for i, (x, z, r) in enumerate(((-0.30, -0.24, 0.4), (0.26, -0.34, 1.0), (0.05, 0.12, 2.1))):
        chunk(t, (x, -0.03, z), (0.40, 0.26, 0.32), "#b5714f", (0.1, r, 0.1), "glazed", seed=i)
    for i, (x, z, r) in enumerate(((-0.50, 0.22, 0.2), (0.50, 0.10, 1.4))):
        with t.at((x, -0.04, z), (0.9 if i == 0 else 0.6, r, 0.2), 0.20):
            fruit(t, [(0, 0.05), (0.8, 0.05), (0.98, 0.0), (0.9, -0.5), (0.5, -0.85), (0, -0.95)], "#cf3a28", finish="skin")
            t.tube((0, 0.06, 0), 0.75, 0.75, 0.03, "#e8705a", finish="gem")
    for i in range(3):
        t.path([(-0.12 + i * 0.13, -0.02, 0.62 - 0.03 * i), (0.05 + i * 0.12, 0.06, 0.34), (0.25 + i * 0.10, -0.03, 0.20)], 0.03, "#5f9a3a", "leaf")
    sprig(t, (-0.05, 0.02, -0.42), 0.36, 6)
    sprig(t, (0.45, 0.0, 0.42), 0.24, 5, seed=2)
    bent(t, [(-0.62, -0.06, -0.12), (-0.52, 0.10, 0.0), (-0.30, 0.14, 0.18)], [0.02, 0.055, 0.03], lambda s, a, p: blend("#5f9a3a", "#8fc05a", s), "leaf")


@icon(tilt=0.28)
def ginataan(t):
    bowl(t, 1.0, 0.70, "#e9dcc0", "#3f7d8c")
    pool(t, 0.90, -0.10, lambda p, q: blend("#f3e6cc", "#fbf4e2", fuzz(p * 3)), "cream", rough=0.02)
    for i, (x, z) in enumerate(scatter(12, 0.66)):
        c = ("#e8913a", "#a06ac0", "#f3f0e4", "#e8b84a")[i % 4]
        if i % 4 == 2:
            t.ball((x, -0.04, z), 0.24, "#fbf6ea", finish="cream")
        else:
            chunk(t, (x, -0.04, z), (0.27, 0.22, 0.25), c, (0.2, i, 0.2), "satin", 0.06, i)
    for i in range(26):
        x, z = scatter(26, 0.75, 2)[i]
        t.ball((x, -0.06, z), 0.065, "#f6eee0" if i % 2 else "#d97a9a", finish="gem", detail=0.4)
    t.leaf((0.12, 0.02, 0.10), (0.44, 0.12, -0.4), 0.16, "#5c9a3a", veins=8)


@icon(tilt=0.28)
def arroz_caldo(t):
    bowl(t, 1.0, 0.70, "#3f7d8c", "#e8d6a8")
    pool(t, 0.90, -0.10, lambda p, q: blend("#e9c46a", "#f6e2a6", step(noise(p * 17), 0.3, 0.7)), "cream", rough=0.035)
    with t.at((-0.28, -0.05, 0.14), (0.15, 0.4, 0.15), 0.34):
        fruit(t, [(0, 0.12), (0.6, 0.10), (0.92, 0.0), (0.85, -0.3), (0, -0.4)], lambda p, a, y: blend("#fdf8ec", "#efe2c8", fuzz(p * 3)), finish="cream", shape=lambda p, a, y: p * np.array((1, 1, 1.3)))
        t.ball((0, 0.10, 0), (0.98, 0.30, 1.05), "#f0a52e", finish="gem")
    for i in range(5):
        chunk(t, (0.18 + 0.12 * (i % 3), -0.02, -0.30 + 0.13 * i), (0.30, 0.10, 0.12), "#e0bd8c", (0.1, i * 0.9, 0.1), "bread", seed=i)
    rings(t, [(0.45, 0.28), (0.30, 0.45), (0.05, -0.45), (-0.35, -0.35), (0.55, 0.0), (0.12, 0.30), (-0.05, 0.55), (0.62, -0.25)], -0.03, 0.055)
    for i, (x, z) in enumerate(scatter(16, 0.6, 4)):
        t.ball((x, 0.0, z), (0.06, 0.03, 0.05), "#b5702a", (0, i, 0), "bread", 0.4)
    calamansi_fruit(t, (0.62, 0.02, 0.48), 0.15, 2)


@icon(tilt=0.28)
def mushroom_soup(t):
    bowl(t, 1.0, 0.70, "#8a5a38", "#e8d6a8", False)
    pool(t, 0.90, -0.10, lambda p, q: blend(blend("#e3cba4", "#f2e2c4", fuzz(p * 3)), "#fdf6e6", np.exp(-((q * 6 - (np.arctan2(p[..., 2], p[..., 0]) + PI) / TAU * 1.0 - 1.5) % 2 - 1) ** 2 / 0.05) * 0.8 * (q < 0.7)), "cream", rough=0.012)
    for i, (x, z, b) in enumerate(((-0.36, -0.18, 0.2), (0.22, -0.34, 1.2), (0.42, 0.18, 2.4), (-0.10, 0.34, 0.9), (0.02, -0.02, 1.9))):
        with t.at((x, -0.02, z), (-1.05, b, 0.15), 0.34):
            t.plate(smooth([(-0.62, 0.12), (-0.5, 0.45), (0, 0.66), (0.5, 0.45), (0.62, 0.12), (0.42, 0.02), (0.17, 0.05), (0.18, -0.42), (0.0, -0.5), (-0.18, -0.42), (-0.17, 0.05), (-0.42, 0.02)], 6, True), 0.20, lambda p: blend("#ead3ab", "#a9764a", step(np.abs(p[:, 1] - 0.16 + 0.55 * p[:, 0] ** 2 * 0 - 0.42 * np.sqrt(np.maximum(0, 1 - (p[:, 0] / 0.64) ** 2))), 0.10, 0.0)), soft=0.06, finish="satin", cell=0.02)
    sprig(t, (0.05, 0.05, 0.10), 0.20, 5)
    for x, z in scatter(14, 0.75, 3):
        t.ball((x, -0.08, z), 0.03, "#3a2a22", finish="satin", detail=0.4)


def noodles(t, r, y, tall, color, strands=70, thick=0.036, seed=0):
    for i in range(strands):
        a = shuffle(i, seed) * TAU
        h = y + tall * (i / strands) ** 0.8
        k = r * (1 - 0.62 * (i / strands) ** 1.4) * (0.6 + 0.4 * shuffle(i, seed + 1))
        c = np.array((math.cos(a * 3) * r * 0.16, 0, math.sin(a * 2) * r * 0.16))
        long = 1.6 + 1.8 * shuffle(i, seed + 2)
        pts = [c + (math.cos(a + s * long) * k * (1 + 0.14 * math.sin(s * 9 + i)), h + 0.035 * math.sin(s * 11 + i * 2) - 0.05 * tall, math.sin(a + s * long) * k * (1 + 0.14 * math.sin(s * 7 + i))) for s in np.linspace(0, 1, 9)]
        t.path(pts, thick, mix(dark(color, 0.12), light(color, 0.2), shuffle(i, seed + 3)), "glazed", steps=5)


@icon()
def pancit(t):
    dish(t, 1.0, CHINA, "#c9553a")
    noodles(t, 0.68, 0.06, 0.36, "#dba444", 95)
    for i, (x, z) in enumerate(scatter(20, 0.52, 1)):
        h = 0.46 - 0.55 * (x * x + z * z)
        if i % 4 == 0:
            t.box((x, h, z), (0.27, 0.035, 0.06), "#e8792a", (0.2, i, 0.2), 0.012, "root")
        elif i % 4 == 1:
            t.leaf((x, h, z), (0.22, 0.05, 0.10 * (-1) ** i), 0.18, "#7fb84a", veins=2, detail=0.4)
        elif i % 4 == 2:
            bent(t, [(x - 0.10, h, z), (x - 0.02, h + 0.05, z + 0.08), (x + 0.10, h + 0.03, z + 0.03), (x + 0.08, h + 0.0, z - 0.07)], [0.055, 0.06, 0.045, 0.02], lambda s, a, p: blend("#f0906a", "#f8d6c0", 0.5 + 0.5 * np.sin(s * 26)), "skin", 24)
        else:
            chunk(t, (x, h, z), (0.2, 0.08, 0.10), "#a5633a", (0, i, 0.1), "glazed", seed=i)
    with t.at((0.62, 0.16, 0.44), (0.9, -0.3, 0), 0.19):
        fruit(t, [(0, 0.03), (0.9, 0.03), (0.98, -0.02), (0.93, -0.35), (0.6, -0.78), (0, -0.96)], "#7fb032", finish="citrus")
        t.tube((0, 0.04, 0), 0.86, 0.86, 0.04, "#f3b04a", finish="gem")


@icon()
def truffle_pasta(t):
    dish(t, 1.0, "#3f4a52", "#d9a84a")
    noodles(t, 0.60, 0.06, 0.46, "#f0d48c", 95, 0.04, 3)
    for i, (x, z) in enumerate(((-0.22, 0.12), (0.18, 0.22), (0.05, -0.16), (0.36, -0.06), (-0.36, -0.14))):
        h = 0.55 - 0.7 * (x * x + z * z)
        with t.at((x, h, z), (0.35 * math.sin(i * 2), i, 0.35 * math.cos(i * 3))):
            fruit(t, [(0, 0.012), (0.12, 0.012), (0.155, 0.0), (0.12, -0.012), (0, -0.012)], lambda p, a, y: blend(blend("#7a5a40", "#d9bd94", np.exp(-((fuzz(p * 16, i) - 0.5) / 0.04) ** 2)), "#2f211b", step(np.hypot(p[..., 0], p[..., 2]), 0.13, 0.145)), wobble=0.06, finish="satin")
    for i, (x, z) in enumerate(scatter(26, 0.5, 2)):
        t.box((x, 0.56 - 0.8 * (x * x + z * z), z), (0.11, 0.014, 0.05), "#fbf0cf", (shuffle(i), i, shuffle(i, 2) - 0.5), 0.005, "cream")
    sprig(t, (0.02, 0.60, 0.02), 0.20, 5)


@icon(tilt=0.3)
def paella(t):
    r = 1.0
    t.lathe((0, 0, 0), [(0, -0.12), (0.80, -0.12), (0.93, 0.02), (0.96, 0.10), (1.0, 0.11), (1.0, 0.06), (0.86, -0.17), (0, -0.18)], "#4a4f57", finish="metal")
    for s in (-1, 1):
        t.path([(s * 0.95, 0.06, -0.22), (s * 1.16, 0.12, -0.18), (s * 1.20, 0.12, 0), (s * 1.16, 0.12, 0.18), (s * 0.95, 0.06, 0.22)], 0.042, "#c9432f", "ceramic")
    pool(t, 0.90, 0.02, lambda p, q: blend("#d98f24", "#f6c95a", step(noise(p * 19), 0.25, 0.7)), "cream", rough=0.05, heap=0.05)
    for i in range(5):  # shrimps
        b = i * TAU / 5 + 0.3
        with t.at((math.cos(b) * 0.52, 0.13, math.sin(b) * 0.52), (PI / 2, 0, b), 0.95):
            bent(t, [(-0.20, -0.02, 0), (-0.13, 0.13, 0), (0.04, 0.18, 0), (0.18, 0.08, 0), (0.18, -0.09, 0), (0.08, -0.15, 0)], [0.05, 0.085, 0.09, 0.075, 0.05, 0.02], lambda s, a, p: blend("#e8683f", "#fad0b0", 0.5 + 0.5 * np.sin(s * 30)), "skin", 30)
            for k in (-1, 1):
                t.leaf((0.08, -0.14, 0), (-0.10, -0.08 * k - 0.02, 0.02), 0.08, "#e8683f", up=(0, 0, 1), veins=0, detail=0.4)
    for i in range(4):  # mussels
        b = i * TAU / 4 + 0.75
        with t.at((math.cos(b) * 0.34, 0.12, math.sin(b) * 0.34), (0, -b, 0.3), 0.19):
            for k in (-1, 1):
                t.ball((0, 0.15 * k, 0.0), (1.5, 0.22, 0.86), "#2f3a55", (0, 0, 0.28 * k), "ceramic")
            t.ball((0.1, 0.02, 0), (0.9, 0.24, 0.55), "#e9973f", finish="skin")
    for i, (x, z) in enumerate(scatter(30, 0.82, 2)):
        t.ball((x, 0.09, z), 0.075, "#6fae3a", finish="skin", detail=0.4)
    for i, (x, z) in enumerate(scatter(12, 0.8, 5)):
        t.box((x, 0.10, z), (0.24, 0.035, 0.06), "#d3392f", (0, i * 1.7, 0.1), 0.015, "skin")
    for b in (0.2, 2.3, 4.4):
        with t.at((math.cos(b) * 0.76, 0.17, math.sin(b) * 0.76), (0, -b, 0)):
            t.plate(np.concatenate([circle(0.2, n=30, end=PI)]), 0.10, lambda p: blend("#f7e08a", "#f0c02e", step(np.hypot(p[:, 0], p[:, 1]), 0.15, 0.175)), soft=0.02, finish="citrus")


@icon()
def salad(t):
    bowl(t, 1.0, 0.72, "#a5693a", "#c98f55", False)
    for i in range(26):
        b, h = i * 2.39996, i / 26
        r = 0.80 * (1 - h) ** 0.5
        d = np.array((math.cos(b), 0, math.sin(b)))
        t.leaf(d * r * 0.55 + (0, -0.10 + 0.24 * h, 0), d * (0.50 - 0.12 * h) + (0, 0.16 + 0.24 * h, 0), 0.50, mix("#5c9f3a", "#a9d060", shuffle(i)), up=(0, 1, 0), wave=0.38, blunt=0.5, veins=5, detail=0.7, seed=i)
    for i, (x, z, h) in enumerate(((-0.42, 0.30, 0.18), (0.40, 0.36, 0.17), (0.02, -0.10, 0.42), (0.50, -0.22, 0.18), (-0.38, -0.26, 0.24))):
        t.ball((x, h, z), 0.29, "#d3352a", finish="skin")
    for i, (x, z, h) in enumerate(((0.0, 0.46, 0.16), (0.26, 0.10, 0.36), (-0.26, 0.05, 0.36), (0.12, -0.46, 0.22))):
        with t.at((x, h, z), (0.6 + 0.2 * i, i, 0.4)):
            t.tube((0, 0, 0), 0.19, 0.19, 0.06, "#5c9a45", soft=0.015, finish="skin")
            t.tube((0, 0.012, 0), 0.165, 0.165, 0.06, "#dcebb8", soft=0.01, finish="gem")
    for i, (x, z) in enumerate(scatter(12, 0.55, 3)):
        t.ring((x, 0.34 - 0.4 * (x * x + z * z), z), 0.10, 0.016, "#b04a80", (0.8 * math.sin(i), 0, 0.8 * math.cos(i)), "skin")


@icon()
def sunflower_snack(t):
    bowl(t, 0.96, 0.62, "#c9763f", "#f0dcae")
    for i in range(130):
        y = 1 - 1.0 * (i + 0.5) / 130
        b = i * 2.39996
        o = np.array((math.cos(b) * math.sqrt(1 - y * y) * 0.72, y * 0.40 - 0.10, math.sin(b) * math.sqrt(1 - y * y) * 0.72))
        with t.at(o, (shuffle(i, 1) * 1.2 - 0.6 + PI / 2 * 0.8, shuffle(i, 2) * 6, 0)):
            q, f = kit_sphere()
            p = q * (0.075, 0.135, 0.04)
            p[:, 0] *= 1 - 0.35 * (q[:, 1] > 0) * q[:, 1]
            stripe = np.cos(q[:, 0] * 9) > 0.1
            t._put(p, q / (0.075, 0.135, 0.04), f, (0, 0, 0), None, blend("#38302e", "#eee2cb", stripe * 1.0), "satin")
    flower_ = (0.70, 0.02, 0.62)
    toy = made("sunflower_head")
    t.more(toy, flower_, (-0.5, 0.3, 0), 0.36)


def sunflower_head(t):
    from icon_food import sunflower
    sunflower(t)
    for finish in list(t.parts):
        t.parts[finish] = [q for q in t.parts[finish] if np.abs(q[0]).max() < 1.02]


# ---------------------------------------------------------------- fried and grilled

def paper(t, r=0.92):
    pool(t, r, 0.04, lambda p, q: blend("#efe0bd", "#e0c890", fuzz(p * 5) * (0.6 + 0 * q)), "bread", rough=0.03)


@icon()
def lumpia(t):
    dish(t, 1.0, CHINA, "#5f9a5a")
    for i, (x, y, z) in enumerate(((-0.46, 0.15, 0.06), (-0.16, 0.15, 0.02), (0.14, 0.15, 0.06), (-0.31, 0.38, 0.04), (0.0, 0.38, 0.02), (-0.16, 0.60, 0.04))):
        with t.at((x, y, z), (0.04 * i, 0.05 * (i % 3) - 0.05, 0)):
            bent(t, [(0, 0, -0.56), (0, 0, -0.52), (0, 0, 0), (0, 0, 0.52), (0, 0, 0.56)], [0.05, 0.13, 0.142, 0.13, 0.05], lambda s, a, p: blend(blend("#d99136", "#edb45a", fuzz(p * 6, i)), "#a45c1e", step(fuzz(p * 9, i + 2), 0.55, 0.75) * 0.7 + 0.5 * (np.abs(a - 2.0) < 0.05)), "bread", 48, 3, 0.03)
            t.ball((0, 0, 0.54), (0.17, 0.17, 0.05), "#8a5a34", finish="bread")
            for k in range(5):
                t.ball((0.05 * math.cos(k * 1.3), 0.05 * math.sin(k * 1.3), 0.56), 0.04, ("#e8792a", "#7fb84a", "#f0e2c0")[k % 3], finish="root", detail=0.4)
    t.lathe((0.62, 0.16, 0.40), [(0, 0.02), (0.18, 0.03), (0.215, 0.10), (0.24, 0.10), (0.21, -0.06), (0.12, -0.13), (0, -0.13)], CHINA, finish="ceramic")
    t.tube((0.62, 0.21, 0.40), 0.20, 0.20, 0.05, "#d9461f", finish="gem", soft=0.01)


@icon()
def okoy(t):
    dish(t, 1.0, CHINA, "#d98a3a")
    for i, (x, y, z, s) in enumerate(((-0.34, 0.10, -0.12, 1.0), (0.36, 0.12, -0.08, 0.95), (0.0, 0.26, 0.24, 1.05))):
        with t.at((x, y, z), (0.12, i * 1.3, 0.06 * i), 0.44 * s):
            fruit(t, [(0, 0.20), (0.55, 0.18), (0.92, 0.10), (1.0, 0.0), (0.9, -0.10), (0, -0.12)], lambda p, a, y: blend(blend("#dd9130", "#f0b950", fuzz(p * 5, i)), "#a65a1c", step(fuzz(p * 7, i + 3), 0.5, 0.75) * 0.8), finish="bread", wobble=0.05)
            for k in range(46):
                a, r = shuffle(k, i) * TAU, 0.95 * math.sqrt(shuffle(k, i + 1))
                b = shuffle(k, i + 5) * TAU
                q = np.array((math.cos(a) * r, 0.20 - 0.10 * r ** 3, math.sin(a) * r))
                t.path([q, q + (math.cos(b) * 0.16, 0.05, math.sin(b) * 0.16), q + (math.cos(b) * 0.30, 0.0, math.sin(b) * 0.30)], 0.032, ("#e8a03a", "#f0c060", "#e07a2a")[k % 3], "bread", steps=4)
            with t.at((0.0, 0.33, 0.02), (PI / 2, 0, i), 1.5):
                bent(t, [(-0.20, -0.02, 0), (-0.13, 0.13, 0), (0.04, 0.18, 0), (0.18, 0.08, 0), (0.18, -0.09, 0), (0.08, -0.15, 0)], [0.05, 0.085, 0.09, 0.075, 0.05, 0.02], lambda s, a, p: blend("#e8683f", "#fad0b0", 0.5 + 0.5 * np.sin(s * 30)), "skin", 30)


@icon()
def tortang_talong(t):
    dish(t, 1.0, CHINA, "#7a4aa0")
    with t.at((0, 0, 0), (0, 0.35, 0)):
        q, a = np.meshgrid(np.linspace(0, 1, 70), np.linspace(0, TAU, 160), indexing="ij")
        wob = 1 + 0.05 * np.sin(a * 5) + 0.03 * np.sin(a * 11 + 1)
        x, z = np.cos(a) * q * 0.78 * wob, np.sin(a) * q * 0.46 * wob
        f = np.stack([x, 0 * x, z], -1)
        h = 0.07 + 0.14 * (1 - q ** 4) + 0.05 * (fuzz(f * 9) - 0.5) + 0.05 * np.exp(-(z / 0.16) ** 2) * (1 - q ** 2)
        c = blend(blend("#efb740", "#f8d878", fuzz(f * 5)), "#b56a24", step(fuzz(f * 6, 3), 0.52, 0.75) * 0.75)
        c = blend(c, "#c98030", step(q, 0.88, 1) * 0.7)
        for k in range(5):
            c = blend(c, "#6b3f2a", np.exp(-((z - 0.055 * (k - 2) - 0.012 * np.sin(x * 9 + k)) / 0.013) ** 2) * (np.abs(x) < 0.52) * 0.55)
        t.surface(np.stack([x, h, z], -1), c, 0.05, "bread")
        t.path([(0.66, 0.16, 0), (0.86, 0.20, 0), (1.02, 0.28, 0)], [0.13, 0.07, 0.06], "#6a4a7a", "skin")
        t.path([(0.90, 0.22, 0), (1.06, 0.32, 0)], 0.05, "#6f9a45", "leaf")
    for x, z in ((-0.55, 0.52), (-0.36, 0.62)):
        t.tube((x, 0.10, z), 0.15, 0.15, 0.05, "#d3392f", (0.35, 0, 0.1), 0.015, "skin")
        t.tube((x, 0.117, z + 0.006), 0.125, 0.125, 0.045, "#ec7a5e", (0.35, 0, 0.1), 0.01, "gem")
    rings(t, [(-0.1, 0.1), (0.2, -0.05), (0.05, 0.22), (-0.35, -0.02), (0.35, 0.16)], 0.27, 0.045)


def fish_body(t, long, tall, back, belly, fins, thick=0.42, pattern=None, whiskers=False, seed=0, eye_="#f3e6c0", fork=0.5, finish="fishskin", grill=False):
    """Swims to the left."""
    s, a = np.meshgrid(np.linspace(0, 1, 120), np.linspace(0, TAU, 90), indexing="ij")
    k = np.interp(s, [0, 0.03, 0.12, 0.30, 0.50, 0.72, 0.88, 1.0], [0.05, 0.30, 0.72, 1.0, 0.93, 0.55, 0.26, 0.22])
    k = np.stack([np.convolve(np.pad(k[:, 0], 6, "edge"), np.ones(13) / 13, "valid")] * 90, 1)
    k[0] = 0
    x = (s - 0.5) * long
    y, z = np.cos(a) * k * tall / 2, np.sin(a) * k * tall / 2 * thick * (1 - 0.35 * s)
    up = np.cos(a)
    y = y + 0.02 * tall * np.sin(s * PI)
    c = blend(belly, back, step(up, -0.25, 0.65))
    row = (s * long / tall * 9) 
    col = a / TAU * 34
    scale = np.hypot((row + 0.5 * (np.floor(col) % 2)) % 1 - 0.5, col % 1 - 0.5)
    c = blend(c, light(back, 0.35), step(scale, 0.30, 0.5) * step(s, 0.22, 0.30) * (1 - step(s, 0.86, 0.92)) * 0.33)
    if pattern:
        c = pattern(c, s, up)
    gill = np.abs(s - 0.225 + 0.035 * up ** 2 * 1.6)
    c = blend(c, dark(back, 0.45), (1 - step(gill, 0.004, 0.011)) * (np.abs(up) < 0.8) * 0.8)
    c = blend(c, "#e8a08a", np.exp(-(((s - 0.15) / 0.05) ** 2 + ((up + 0.2) / 0.3) ** 2)) * 0.35)
    if grill:
        c = blend(c, "#3a1d10", (step(np.sin((s * long + y * 0.5) * 17), 0.72, 0.9)) * 0.85)
    t.surface(np.stack([x, y, z], -1), c, 0.01, finish)

    def fin(root, tip, rays, push=0.0, notch=0.05):
        """A thin skin with rays between the line where it grows and the line where it ends."""
        n = rays * 14
        a_, b_ = (np.asarray(smooth(np.asarray(q, float), 24)) for q in (root, tip))
        a_, b_ = (np.stack([np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(q)), q[:, i]) for i in range(3)], 1) for q in (a_, b_))
        q = np.linspace(0, 1, 40)[:, None, None]
        u = np.linspace(0, 1, n)
        ray = 0.5 + 0.5 * np.cos(u * TAU * rays)
        far = 1 - notch * (1 - ray) * 1.0
        p = a_[None] + (b_ - a_)[None] * q * far[None, :, None]
        p[..., 2] += 0.022 * tall * (ray[None] - 0.5) + push * (q[..., 0] ** 1.6)
        w = q[..., 0]
        c = blend(dark(fins, 0.12), light(fins, 0.22), step(np.broadcast_to(ray[None], p.shape[:2]), 0.35, 0.95))
        c = blend(c, back, (1 - step(w, 0.0, 0.35)) * 0.55 * np.ones(p.shape[:2]))
        c = blend(c, dark(fins, 0.3), step(w, 0.82, 1.0) * 0.35 * np.ones(p.shape[:2]))
        t.surface(p, c, 0.02, "finned")
    end, th = long * 0.455, tall * 0.11
    f = tall * fork
    r = long * 0.24
    fin([(end, th, 0), (end + 0.02, th * 0.4, 0), (end + 0.02, -th * 0.4, 0), (end, -th, 0)],
        [(end + r * 0.95, f * 0.98, 0), (end + r * 1.02, f * 0.80, 0), (end + r * 0.62, f * 0.22, 0), (end + r * 0.55, 0, 0), (end + r * 0.62, -f * 0.22, 0), (end + r * 1.02, -f * 0.80, 0), (end + r * 0.95, -f * 0.98, 0)], 11, notch=0.03)
    top = lambda u: float(np.interp(u, [-0.2, -0.05, 0.15, 0.30, 0.42], [0.97, 0.95, 0.68, 0.40, 0.25])) * tall / 2 + 0.02 * tall
    span = (-0.17, 0.20) if not whiskers else (-0.16, 0.36)
    us = np.linspace(*span, 6)
    high = np.array([0.20, 0.34, 0.30, 0.23, 0.17, 0.10]) * tall * (1 if not whiskers else 0.62)
    fin([(long * u, top(u) - 0.05 * tall, 0) for u in us], [(long * (u + 0.045 + 0.03 * i / 5), top(u) + h, 0) for i, (u, h) in enumerate(zip(us, high))], 11, notch=0.10)
    us = np.linspace(0.12 if not whiskers else 0.02, 0.32 if not whiskers else 0.36, 5)
    high = np.array([0.18, 0.22, 0.17, 0.13, 0.08]) * tall * (1 if not whiskers else 0.8)
    fin([(long * u, -top(u) + 0.09 * tall, 0) for u in us], [(long * (u + 0.05), -top(u) + 0.04 * tall - h, 0) for u, h in zip(us, high)], 7, notch=0.10)
    z = tall / 2 * thick
    fin([(-long * 0.215, -tall * 0.07, z * 0.86), (-long * 0.21, -tall * 0.13, z * 0.86), (-long * 0.20, -tall * 0.20, z * 0.82)],
        [(-long * 0.05, -tall * 0.07, z * 1.15), (-long * 0.03, -tall * 0.20, z * 1.25), (-long * 0.07, -tall * 0.34, z * 1.2), (-long * 0.14, -tall * 0.36, z * 1.05)], 7, 0.03)
    fin([(-long * 0.12, -tall * 0.44, z * 0.2), (-long * 0.06, -tall * 0.45, z * 0.2)], [(-long * 0.04, -tall * 0.66, z * 0.5), (long * 0.03, -tall * 0.57, z * 0.4)], 5)
    ex, ey = -long * 0.385, tall * 0.10
    ez = tall / 2 * thick * 0.72
    t.ball((ex, ey, ez * 0.92), (tall * 0.19, tall * 0.19, tall * 0.09), eye_, (0, -0.35, 0), "eye")
    t.ball((ex, ey, ez * 0.92 + tall * 0.022), (tall * 0.12, tall * 0.12, tall * 0.07), "#17110f", (0, -0.35, 0), "eye")
    t.ball((ex - tall * 0.028, ey + tall * 0.035, ez * 0.92 + tall * 0.055), tall * 0.04, "#ffffff", finish="glow")
    t.path([(-long * 0.497, -tall * 0.035, 0.02), (-long * 0.47, -tall * 0.075, tall * 0.09), (-long * 0.43, -tall * 0.09, tall * 0.15)], [0.008, 0.014, 0.006], dark(back, 0.5), "satin")
    if whiskers:
        for i, (dx, dy, dz) in enumerate(((-0.10, 0.34, 0.10), (-0.20, 0.10, 0.22), (-0.16, -0.22, 0.24), (0.04, -0.36, 0.24))):
            o = np.array((-long * 0.475, -tall * 0.02, tall * 0.10))
            t.path([o, o + (dx * 0.6, dy * 0.35, dz * 0.5), o + (dx * 1.1, dy * 0.8, dz * 0.9), o + (dx * 0.8 + 0.06, dy * 1.25, dz)], [0.020, 0.016, 0.011, 0.005], dark(back, 0.15), "satin")


@icon(yaw=0.3, tilt=0.05, roll=0.12)
def bangus(t):
    fish_body(t, 2.0, 0.62, "#5f7f98", "#e6e9ea", "#8fa3b0", fork=0.75)


@icon(yaw=0.3, tilt=0.05, roll=0.12)
def tilapia(t):
    fish_body(t, 1.8, 0.88, "#5a6a5c", "#c9c4ae", "#6f7f70", 0.36, lambda c, s, up: blend(c, "#3a463c", (np.sin(s * 34) > 0.45) * step(up, -0.4, 0.2) * (s > 0.28) * (s < 0.88) * 0.45), fork=0.45)


@icon(yaw=0.3, tilt=0.05, roll=0.12)
def hito(t):
    fish_body(t, 2.0, 0.50, "#4a4f57", "#b9b3a6", "#59606a", 0.7, whiskers=True, fork=0.35, finish="gem")


@icon(yaw=0.3, tilt=0.05, roll=0.12)
def fish(t):
    fish_body(t, 1.9, 0.74, "#2f86b8", "#cfe6ee", "#e8a03a", fork=0.6)


@icon(yaw=0.3, tilt=0.05, roll=0.12)
def golden_fish(t):
    fish_body(t, 1.7, 0.80, "#f0a21e", "#ffe08a", "#f6c24a", 0.45, fork=0.85, finish="goldfish")
    for i, (x, y, s) in enumerate(((-0.70, 0.55, 0.13), (0.42, 0.66, 0.10), (0.55, -0.60, 0.12))):
        t.plate(np.array([(0, 1), (0.22, 0.22), (1, 0), (0.22, -0.22), (0, -1), (-0.22, -0.22), (-1, 0), (-0.22, 0.22)]) * s, 0.04, "#ffe9a0", at=(x, y, 0.2), soft=0.015, finish="glow")


@icon()
def grilled_fish(t):
    dish(t, 1.0, "#4f7f8c", "#e8d6a8")
    t.leaf((-0.95, 0.12, 0.10), (1.9, 0.05, -0.2), 0.95, "#5c9a3a", up=(0, 1, 0), veins=14, fold=0.03, bend=0.0, blunt=0.4)
    with t.at((0.02, 0.27, 0.0), (-1.05, 0.12, 0.03), 0.92):
        fish_body(t, 1.75, 0.66, "#a5602a", "#d99a52", "#8a4a20", 0.45, grill=True, eye_="#f3ead8")
    for x, z in ((-0.50, 0.52), (-0.25, 0.60)):
        t.tube((x, 0.18, z), 0.15, 0.15, 0.05, "#d3392f", (0.3, 0, 0.1), 0.015, "skin")
        t.tube((x, 0.197, z + 0.006), 0.125, 0.125, 0.045, "#ec7a5e", (0.3, 0, 0.1), 0.01, "gem")
    calamansi_fruit(t, (0.52, 0.22, 0.52), 0.16, 3)
    rings(t, [(0.12, 0.42), (0.24, 0.52), (0.02, 0.54)], 0.20, 0.05, "#b04a80")


@icon(yaw=0.1, tilt=0.05)
def hipon(t):
    c1, c2 = "#e8805a", "#f8c8a8"
    line = [(-0.62, 0.42, 0), (-0.30, 0.62, 0), (0.14, 0.60, 0), (0.48, 0.32, 0), (0.56, -0.08, 0), (0.36, -0.42, 0), (0.06, -0.56, 0)]
    bent(t, line, [0.12, 0.225, 0.24, 0.215, 0.18, 0.13, 0.07], lambda s, a, p: blend(blend(c1, c2, 0.5 + 0.5 * np.cos(a - 0.4)), "#c9553a", (1 - step(np.abs((s * 9) % 1 - 0.5), 0.40, 0.48) * 0 - step(np.abs((s * 9) % 1 - 0.5), 0.0, 0.42)) * step(s, 0.25, 0.3) * 0.75), "skin", 60)
    t.path([(-0.50, 0.50, 0), (-0.80, 0.42, 0), (-1.02, 0.46, 0)], [0.13, 0.06, 0.01], c1, "skin")
    for d in ((-0.26, -0.18, 0), (-0.34, -0.02, 0.04), (-0.12, -0.28, 0)):
        t.leaf((0.08, -0.55, 0), d, 0.17, "#e0603a", up=(0, 0, 1), veins=4, detail=0.6)
    for i in range(6):
        q = np.array([(-0.42, 0.30), (-0.28, 0.32), (-0.13, 0.34), (0.02, 0.36), (0.17, 0.32), (0.27, 0.20)][i])
        t.path([(*q, 0.08), (q[0] - 0.05, q[1] - 0.18, 0.12), (q[0] - 0.16, q[1] - 0.30, 0.08)], [0.03, 0.024, 0.008], "#e8906a", "skin")
    for s in (-1, 1):
        t.path([(-0.74, 0.44, 0.06 * s), (-0.95, 0.72, 0.1 * s), (-0.62, 0.98 + 0.08 * s, 0.1 * s), (-0.10, 1.02 + 0.10 * s, 0.1 * s)], [0.02, 0.016, 0.012, 0.004], "#d9603f", "satin")
    t.ball((-0.64, 0.50, 0.13), 0.115, "#1a1210", finish="eye")
    t.ball((-0.66, 0.53, 0.18), 0.035, "#ffffff", finish="glow")


@icon(yaw=-0.2, tilt=0.14)
def bait(t):
    wood = "#8a5a34"
    t.tube((0, -0.42, 0), 0.62, 0.72, 0.66, "#b9c3cc", soft=0.03, finish="metal", hollow=0.12)
    for y in (-0.62, -0.20):
        t.ring((0, y, 0), 0.655 if y < -0.4 else 0.70, 0.028, "#a3aeb8", finish="metal")
    pool(t, 0.66, -0.17, lambda p, q: blend("#4a2c1c", "#7a4e30", fuzz(p * 6)), "earth", rough=0.10)
    for i, pts in enumerate(([(-0.42, -0.1, 0.1), (-0.40, 0.22, 0.14), (-0.12, 0.36, 0.2), (0.02, 0.10, 0.26), (0.14, -0.1, 0.28)], [(0.32, -0.1, -0.1), (0.42, 0.26, -0.06), (0.22, 0.50, 0.0), (0.02, 0.42, -0.1), (-0.02, 0.60, -0.14)], [(0.46, -0.08, 0.26), (0.62, 0.10, 0.36), (0.80, 0.0, 0.46), (0.86, -0.24, 0.48)], [(-0.10, -0.1, -0.35), (-0.24, 0.24, -0.35), (-0.50, 0.32, -0.28), (-0.66, 0.14, -0.2)])):
        bent(t, pts, [0.075, 0.085, 0.09, 0.08, 0.03][:len(pts) - 1] + [0.03], lambda s, a, p: blend(blend("#d9807a", "#e9a09a", 0.5 + 0.5 * np.sin(s * 90)), "#c9605a", np.exp(-((s - 0.35) / 0.05) ** 2) * 0.7), "skin", 30)


# ---------------------------------------------------------------- bread, cakes and pies

def crust(p, seed=0, base="#dc9a45", dark_="#a5602a", scale=5):
    return blend(blend(dark(base, 0.05), light(base, 0.22), fuzz(p * scale, seed)), dark_, step(fuzz(p * scale * 0.6, seed + 4), 0.5, 0.8) * 0.5)


@icon()
def pandesal(t):
    dish(t, 1.0, "#a5693a", "#c98f55")
    for i, (x, y, z) in enumerate(((-0.42, 0.18, -0.12), (0.40, 0.18, -0.14), (0.0, 0.18, 0.40), (0.0, 0.48, 0.02))):
        with t.at((x, y, z), (0.1, i, 0.05), 0.42):
            c = Clay(0.035)
            c.ball((0, 0, 0), (2.0, 1.24, 1.8), "#dc9a45", 0.1)
            c.tint = lambda p, k: blend(blend(crust(p, i, "#e0a04e", scale=2.5), "#f6dfae", step(-p[:, 1], 0.05, 0.4)), "#f8ecd0", step(noise(p * 17, i), 0.62, 0.8) * step(p[:, 1], 0.0, 0.3) * 0.7)
            c.skin(t, "bread")


@icon(yaw=-0.45, tilt=0.12)
def bread(t):
    c = Clay(0.02)
    c.box((0, 0, 0), (1.7, 0.62, 0.86), "#d9953f", 0.05, soft=0.2)
    for i in range(4):
        c.ball((-0.62 + i * 0.41, 0.24, 0), (0.62, 0.62, 0.96), "#d9953f", 0.05)
    c.box((1.25, 0, 0), (0.9, 3, 3), "#f8e8c4", 0.01, soft=0.01, cut=True)
    c.tint = lambda p, k: blend(blend(crust(p, 1, "#d9953f"), "#f3d49a", step(-p[:, 1], 0.12, 0.3)), blend("#f8e8c4", "#ecd3a0", step(noise(p * 13), 0.55, 0.8)), step(p[:, 0], 0.785, 0.80))
    c.skin(t, "bread")
    for k, (x, r) in enumerate(((1.02, 0.30), (1.32, 0.62))):
        s = Clay(0.02)
        s.box((0, -0.02, 0), (0.17, 0.60, 0.84), "#f8e8c4", 0.03, soft=0.06)
        s.ball((0, 0.22, 0), (0.17, 0.60, 0.94), "#f8e8c4", 0.03)
        s.tint = lambda p, q: blend(blend("#f8e8c4", "#ecd3a0", step(noise(p * 13), 0.55, 0.8)), "#c98435", step(np.maximum(np.hypot(p[:, 1] - 0.05, p[:, 2]) - 0.375, np.abs(p[:, 2]) - 0.375), 0.0, 0.03))
        with t.at((x, -0.06 - 0.10 * k, 0.08 * k), (0, -0.12 * k, -r)):
            s.skin(t, "bread")


@icon(yaw=-0.5, tilt=0.22)
def cornbread(t):
    plank(t, (0, -0.10, 0), (1.9, 0.12, 1.4), "#9a6236", soft=0.05)
    for i, (x, y, z, r) in enumerate(((-0.48, 0.17, -0.22, 0.05), (0.18, 0.17, -0.24, -0.06), (-0.16, 0.17, 0.36, 0.1), (0.54, 0.17, 0.32, -0.12), (0.04, 0.55, 0.02, 0.35))):
        with t.at((x, y, z), (0, r, 0)):
            c = Clay(0.02)
            c.box((0, 0, 0), (0.60, 0.40, 0.56), "#f0be4a", 0.02, soft=0.05)
            c.tint = lambda p, k: blend(blend(blend("#efbb48", "#f9d983", fuzz(p * 7, i)), "#d99a2e", step(noise(p * 22, i), 0.75, 0.9) * 0.6), crust(p, i, "#d08a34"), step(p[:, 1], 0.135, 0.175))
            c.skin(t, "bread")
    t.box((0.04, 0.78, 0.02), (0.24, 0.10, 0.20), "#fbe59a", (0, 0.6, 0.05), 0.03, "cream")
    d = Clay(0.013)
    d.ball((0.04, 0.755, 0.02), (0.44, 0.05, 0.40), "#e89a1e", 0.02)
    d.limb((0.2, 0.75, 0.24), (0.22, 0.5, 0.30), 0.045, 0.05, "#e89a1e", 0.04)
    d.limb((-0.08, 0.75, 0.24), (-0.10, 0.60, 0.29), 0.04, 0.045, "#e89a1e", 0.04)
    d.skin(t, "gem")


def pie(t, filling, top, pan="#c4663c"):
    t.lathe((0, 0, 0), [(0, -0.28), (0.70, -0.28), (0.90, 0.02), (0.97, 0.05), (0.95, 0.09), (0.86, 0.07), (0, 0.0)], pan, finish="ceramic")
    pool(t, 0.88, 0.06, filling, "gem", rough=0.02)
    for i in range(30):
        b = i * TAU / 30
        with t.at((math.cos(b) * 0.88, 0.10, math.sin(b) * 0.88), (0, -b, 0)):
            t.ball((0, 0, 0), (0.24, 0.17, 0.215), mix("#dc9a45", "#edb868", shuffle(i)), (0, 0, 0.25), "bread", 0.7)
    top(t)


@icon()
def berry_pie(t):
    def lattice(t):
        for k in range(2):
            for i in range(5):
                x = (i - 2) * 0.33
                h = math.sqrt(max(0.80 ** 2 - x * x, 0))
                pts = [np.array((x, 0.115 + 0.035 * math.cos((j / 12 * 2 - 1) * h / 0.33 * PI + (i + k) * PI), (j / 12 * 2 - 1) * h)) for j in range(13)]
                pts = [q if k == 0 else np.array((q[2], q[1], q[0])) for q in pts]
                t.path(pts, 0.075, mix("#dc9a45", "#ecb765", shuffle(i, k)), "bread", steps=3, flat=((0, 1, 0), 0.45))
    pie(t, lambda p, q: blend("#5a1f58", "#8a2f6a", step(noise(p * 8), 0.3, 0.7)), lattice)
    for i, (x, z) in enumerate(scatter(26, 0.72, 1)):
        t.ball((x, 0.09, z), 0.15, "#3f3a80", finish="gem", detail=0.5)


@icon()
def buko_pie(t):
    def top(t):
        pool(t, 0.86, 0.13, lambda p, q: blend(crust(p, 2, "#e8b45e"), "#8f5220", np.max([(1 - step(np.abs((np.arctan2(p[..., 2], p[..., 0]) - b + PI) % TAU - PI) * q, 0.02, 0.035)) * (q > 0.22) * (q < 0.6) for b in np.arange(6) * TAU / 6], 0) * 0.85), "bread", rough=0.02, heap=0.13)
        for i in range(3):
            t.leaf((0, 0.27, 0), (math.cos(i * 2.1 + 0.4) * 0.26, 0.03, math.sin(i * 2.1 + 0.4) * 0.26), 0.16, "#cf8a3a", veins=4, finish="bread", vein="#a5602a")
    pie(t, "#f3e2bd", top, "#4f8a94")


@icon()
def kalabasa_pie(t):
    def top(t):
        # Whipped cream.
        for i in range(5):
            r = 0.27 * (1 - i / 5.5)
            t.ring((0, 0.15 + i * 0.085, 0), r * 0.55, r * 0.62, "#fbf3e2", finish="cream")
        t.path([(0, 0.5, 0), (0.02, 0.62, 0)], [0.06, 0.012], "#fbf3e2", "cream")
        for i in range(3):
            b = i * 2.1 + 0.9
            t.leaf((math.cos(b) * 0.36, 0.13, math.sin(b) * 0.36), (math.cos(b) * 0.28, 0.02, math.sin(b) * 0.28), 0.17, "#d08a34", veins=4, finish="bread", vein="#a5602a")
    pie(t, lambda p, q: blend("#c9691f", "#e08a35", fuzz(p * 3)), top, "#e6d8bc")


@icon()
def bibingka(t):
    for i in range(7):
        b = i * TAU / 7
        t.leaf((math.cos(b) * 0.1, -0.06, math.sin(b) * 0.1), (math.cos(b) * 0.98, 0.05, math.sin(b) * 0.98), 0.74, mix("#5c9238", "#7fb04a", shuffle(i)), up=(0, 1, 0), veins=9, fold=0.05, bend=0.02, blunt=0.45)
    def paint(p, a, y):
        c = crust(p, 3, "#f0b848", "#8f4a1c", 3)
        return blend(c, "#c97a2a", step(np.hypot(p[..., 0], p[..., 2]), 0.62, 0.78) * 0.7)
    fruit(t, [(0, 0.24), (0.4, 0.23), (0.66, 0.17), (0.78, 0.04), (0.74, -0.04), (0, -0.05)], paint, finish="bread", wobble=0.012)
    for i, (x, z, b) in enumerate(((-0.30, -0.10, 0.3), (0.24, -0.26, 1.2), (0.16, 0.28, 2.0))):
        with t.at((x, 0.26, z), (0.05, b, 0)):
            t.ball((0, 0, 0), (0.40, 0.09, 0.27), "#f8f2e2", finish="cream")
            t.ball((0, 0.03, 0), (0.22, 0.08, 0.17), "#e8912a", finish="gem")
    for i, (x, z) in enumerate(scatter(40, 0.55, 2)):
        t.box((x, 0.25 - 0.1 * (x * x + z * z), z), (0.10, 0.018, 0.018), "#fdf8ec", (0, i * 1.3, 0.1), 0.007, "cream")


@icon()
def fruit_cake(t):
    t.lathe((0, -0.62, 0), [(0, 0.06), (0.85, 0.06), (0.98, 0.10), (1.0, 0.07), (0.9, 0.0), (0.3, -0.03), (0.24, -0.14), (0.36, -0.20), (0, -0.20)], "#e6d8bc", finish="ceramic")
    t.tube((0, -0.19, 0), 0.78, 0.78, 0.72, "#f0c27a", soft=0.05, finish="bread")
    for y in (-0.30,):
        t.ring((0, y, 0), 0.74, 0.06, "#d3455a", finish="gem")
    c = Clay(0.02)
    c.limb((0, 0.08, 0), (0, 0.18, 0), 0.80, 0.80, "#fbf2e2", 0.03, flat=True)
    c.box((0, 0.95, 0), (4, 1.4, 4), "#fbf2e2", 0.05, soft=0.02, cut=True)
    for i in range(12):
        b = i * TAU / 12
        low = 0.02 - 0.20 * shuffle(i, 4)
        c.limb((math.cos(b) * 0.77, 0.14, math.sin(b) * 0.77), (math.cos(b) * 0.79, low, math.sin(b) * 0.79), 0.10, 0.085, "#fbf2e2", 0.06)
    c.clip = ((-2, -0.32, -2), (2, 2, 2))
    c.skin(t, "cream")
    for i in range(8):
        b = i * TAU / 8 + 0.2
        for k in range(3):
            r = 0.13 * (1 - k * 0.3)
            t.ball((math.cos(b) * 0.62, 0.30 + k * 0.07, math.sin(b) * 0.62), (2 * r, r * 1.1, 2 * r), "#fdf6ea", finish="cream")
        t.ball((math.cos(b) * 0.62, 0.52, math.sin(b) * 0.62), 0.17, ("#d3263a", "#3f4a90")[i % 2], finish="gem")
    toy = made("strawberry")
    t.more(toy, (0, 0.52, 0), (-0.2, 0.3, 0), 0.30)
    t.leaf((-0.12, 0.40, 0.18), (-0.24, 0.10, 0.12), 0.15, LEAF)


@icon()
def leche_flan(t):
    dish(t, 1.0, CHINA, "#d9a84a")
    pool(t, 0.80, 0.035, lambda p, q: blend("#a5480f", "#d9771e", fuzz(p * 3)), "gem", rough=0.01)
    def paint(p, a, y):
        c = blend("#f0bd48", "#f8d678", fuzz(p * 3))
        return blend(c, "#8f3f10", step(y + 0.07 * np.sin(a * 5) + 0.05 * np.sin(a * 9 + 1), 0.36, 0.44))
    fruit(t, [(0, 0.56), (0.34, 0.56), (0.47, 0.54), (0.52, 0.48), (0.60, 0.24), (0.66, 0.05), (0, 0.04)], paint, finish="gem", wobble=0, shape=lambda p, a, y: p * np.array((1.12, 1, 0.92)))
    for i in range(3):
        t.leaf((0, 0.57, 0), (math.cos(i * 0.9 + 0.2) * 0.22, 0.10, math.sin(i * 0.9 + 0.2) * 0.22), 0.13, LEAF, veins=4)
    t.ball((-0.04, 0.63, 0.02), 0.15, "#d3263a", finish="gem")


@icon(yaw=-0.55, tilt=0.12)
def cheese(t):
    pts = [(-0.95, -0.42), (0.95, -0.42), (0.95, 0.42)]
    c = Clay(0.018)
    c.box((0, 0, 0), (1.9, 0.9, 1.2), "#f3bf3e", 0.02, soft=0.04)
    c.box((-0.155, 0, 0.786), (3.4, 2, 1.0), "#f3bf3e", 0.02, (0, -0.315, 0), soft=0.03, cut=True)
    c.box((-0.155, 0, -0.786), (3.4, 2, 1.0), "#f3bf3e", 0.02, (0, 0.315, 0), soft=0.03, cut=True)
    for x, y, z, r in ((0.35, 0.12, 0.42, 0.30), (0.02, -0.18, 0.24, 0.24), (0.68, -0.22, 0.60, 0.26), (0.5, 0.46, 0.05, 0.28), (0.12, 0.46, -0.06, 0.18), (0.72, 0.46, -0.32, 0.2), (0.95, 0.12, -0.1, 0.34), (0.95, -0.2, 0.3, 0.2), (-0.35, 0.1, 0.03, 0.15)):
        c.ball((x, y, z), r, "#e0a22c", 0.015, cut=True)
    c.tint = lambda p, k: blend(k, "#d98a24", step(p[:, 0], 0.92, 0.94) * 0.75)
    c.skin(t, "cream")


@icon(tilt=0.2)
def kesong_puti(t):
    t.leaf((-1.0, -0.12, 0.1), (2.0, 0.04, -0.2), 1.35, "#5c9a3a", up=(0, 1, 0), veins=14, fold=0.05, bend=0.0, blunt=0.4)
    c = Clay(0.02)
    c.ball((-0.12, 0.10, -0.05), (1.16, 0.62, 0.98), "#fbf5e6", 0.05)
    c.box((-0.12, 0.05, -0.05), (0.98, 0.40, 0.82), "#fbf5e6", 0.12, soft=0.15)
    c.tint = lambda p, k: blend(k, "#e3d4b0", step(np.sin(p[:, 0] * 24) * np.sin(p[:, 2] * 24), 0.5, 0.9) * step(p[:, 1], 0.1, 0.3) * 0.7)
    c.skin(t, "cream")
    for i, (x, z, r) in enumerate(((0.62, 0.22, 0.5), (0.72, 0.50, 0.9))):
        t.box((x, 0.02 + 0.03 * i, z), (0.46, 0.13, 0.36), "#fdf8ec", (0.08, r, 0.10), 0.05, "cream")
    sprig(t, (-0.15, 0.40, 0.05), 0.20, 5)


# ---------------------------------------------------------------- rings, sticks and snacks

@icon(yaw=-0.25, tilt=0.06)
def french_fries(t):
    for i in range(30):
        x, z = -0.46 + 0.92 * (i % 10) / 9, -0.16 + 0.16 * (i // 10)
        h = 0.62 + 0.36 * shuffle(i) - 0.35 * abs(x) 
        t.box((x, h - 0.24, z * 0.9), (0.115, 0.98, 0.115), mix("#eeb23c", "#f9d874", shuffle(i, 2)), ((shuffle(i, 3) - 0.5) * 0.12, shuffle(i, 5), -x * 0.30 + (shuffle(i, 4) - 0.5) * 0.12), 0.022, "bread")
    s, v = np.meshgrid(np.linspace(0, 1, 40), np.linspace(-1, 1, 90), indexing="ij")
    for z, sign in ((0.27, 1), (-0.27, -1)):
        wide = 0.44 + 0.20 * s
        top = 0.30 + (0.16 * v ** 2 if sign > 0 else 0.34 - 0.10 * v ** 2)
        p = np.stack([v * wide, -0.98 + (0.98 + top) * s, z * (1 - 0.55 * np.abs(v) ** 6) * (0.75 + 0.3 * s) * (1.0)], -1)
        c = blend("#cf3a2e", "#f6ead0", np.floor(((v + 1) * 4.5)) % 2)
        t.surface(p, c, 0.03, "bread", back=blend("#efe0c0", "#e0c890", s))
    t.box((0, -0.97, 0), (0.80, 0.05, 0.36), "#b02f25", soft=0.02, finish="bread")
    t.plate(circle(0.21), 0.04, "#f0b93a", at=(0, -0.38, 0.275), rot=(0.03, 0, 0), soft=0.015, finish="satin")
    t.plate(star(5, 0.13, 0.065), 0.04, "#cf3a2e", at=(0, -0.38, 0.30), soft=0.012, finish="satin")


@icon()
def onion_rings(t):
    dish(t, 1.0, "#4f7f8c", "#e8d6a8")
    for i, (x, y, z, r, lean) in enumerate(((-0.36, 0.14, -0.14, 0.34, 0.05), (0.34, 0.14, -0.20, 0.32, -0.05), (0.0, 0.16, 0.34, 0.34, 0.08), (-0.10, 0.36, 0.0, 0.31, -0.15), (0.32, 0.40, 0.22, 0.28, 0.55), (-0.42, 0.42, 0.22, 0.27, -0.6))):
        a = np.linspace(0, TAU, 60, endpoint=False)
        line = np.stack([np.cos(a) * r * (1 + 0.04 * np.sin(a * 5 + i)), 0.02 * np.sin(a * 7), np.sin(a) * r * (1 + 0.04 * np.sin(a * 3))], 1)
        with t.at((x, y, z), (0.2 * math.sin(i), 0, lean)):
            k = 0.105 * (1 + 0.14 * np.sin(a * 11 + i) + 0.10 * np.sin(a * 17))
            t.path(line, k, "#dc9838", "crumbs", soft=False, closed=True)
    t.lathe((0.66, 0.14, 0.46), [(0, 0.02), (0.18, 0.03), (0.215, 0.10), (0.24, 0.10), (0.21, -0.06), (0.12, -0.13), (0, -0.13)], CHINA, finish="ceramic")
    t.tube((0.66, 0.19, 0.46), 0.20, 0.20, 0.05, "#c9301f", finish="gem", soft=0.01)


@icon(yaw=0.0, tilt=0.12, roll=0.10)
def banana_cue(t):
    for j, (y, z, r) in enumerate(((0.30, -0.12, 0.05), (-0.24, 0.16, -0.04))):
        with t.at((0, y, z), (0, 0, r)):
            t.path([(-1.12, 0, 0), (1.05, 0, 0)], [0.03, 0.03], "#d9b478", "wood", soft=False)
            for i in range(3):
                x = -0.42 + i * 0.52
                with t.at((x, 0, 0), (0.1, 0, 0.0)):
                    bent(t, [(-0.27, 0.0, 0), (-0.22, 0.0, 0), (0, 0.03, 0), (0.22, 0.0, 0), (0.27, 0.0, 0)], [0.05, 0.17, 0.215, 0.17, 0.05], lambda s, a, p: blend(blend("#c97020", "#e89a3a", fuzz(p * 5, i + j * 3)), "#7a3410", step(fuzz(p * 6, i + 7), 0.45, 0.7) * 0.75), "glazed", 48)


@icon(tilt=0.2)
def salted_egg(t):
    dish(t, 1.0, CHINA, "#a8386a")
    def egg(at, rot, size, half):
        with t.at(at, rot, size):
            if not half:
                fruit(t, [(0, 1.0), (0.26, 0.95), (0.54, 0.72), (0.72, 0.26), (0.75, -0.16), (0.64, -0.54), (0.4, -0.78), (0.16, -0.86), (0, -0.87)], lambda p, a, y: blend("#a82f62", "#cf4f82", fuzz(p * 3)), finish="shell", wobble=0.004)
            else:
                k = lambda p, a, y: blend("#a82f62", "#cf4f82", fuzz(p * 3))
                fruit(t, [(0, 0.0), (0.70, 0.0), (0.75, -0.02), (0.72, -0.24), (0.5, -0.56), (0.2, -0.72), (0, -0.74)], k, finish="shell", wobble=0, shape=lambda p, a, y: p * np.array((1, 1, 1.25)))
                q, a = np.meshgrid(np.linspace(0, 1, 60), np.linspace(0, TAU, 120), indexing="ij")
                x, z = np.cos(a) * q * 0.70, np.sin(a) * q * 0.70 * 1.25
                d = np.hypot(x, z - 0.04) / 0.40
                c = blend(blend("#ee8a1c", "#f8b03a", fuzz(np.stack([x, 0 * x, z], -1) * 6)), "#fbf5e6", step(d, 0.94, 1.02))
                t.surface(np.stack([x, 0.02 + 0.09 * np.sqrt(np.clip(1 - d ** 2, 0, 1)), z], -1), c, 0.01, "cream")
    egg((-0.36, 0.42, -0.26), (0.15, 0, 0.35), 0.52, False)
    egg((0.36, 0.36, -0.30), (0.1, 0, -0.5), 0.48, False)
    egg((-0.34, 0.34, 0.36), (0.30, 0.35, 0.05), 0.50, True)
    egg((0.36, 0.32, 0.38), (0.30, -0.4, -0.05), 0.48, True)


# ---------------------------------------------------------------- drinks

def tumbler(t, drink, r=0.50, tall=1.5, ice=True, straw="#d3392f", fade=None):
    """Its middle is the middle of the glass."""
    h = tall / 2
    t.lathe((0, 0, 0), [(0, h * 0.72), (r * 0.90, h * 0.72), (r * 0.90, h * 0.70), (r * 0.74, -h * 0.90), (0, -h * 0.90)], (lambda y: mix(drink, fade, float(step(np.array(y), h * 0.6, -h * 0.8)))) if fade else drink, finish="gem", sharp=True)
    t.lathe((0, 0, 0), [(r * 0.96, h), (r, h), (r, h * 0.97), (r * 0.80, -h * 0.95), (r * 0.76, -h), (0, -h)], "#dcecf0", finish="glass", sharp=True)
    t.ring((0, h, 0), r * 0.98, 0.022, "#e8f3f5", finish="glass")
    if ice:
        for i in range(3):
            b = i * 2.1 + 0.5
            t.box((math.cos(b) * r * 0.42, h * 0.74 + 0.02 * i, math.sin(b) * r * 0.42), (0.27, 0.24, 0.26), "#e6f2f4", (0.4 * i, i, 0.3), 0.05, "glass")
    if straw:
        with t.at((r * 0.18, h * 0.9, -r * 0.1), (0, 0, -0.2)):
            t.path([(0, -h * 0.9, 0), (0, h * 0.62, 0), (0.10, h * 0.78, 0), (0.30, h * 0.86, 0)], 0.052, straw, "satin")
            for i in range(7):
                t.ring((0, -h * 0.1 + i * h * 0.12, 0), 0.05, 0.012, "#fbf2e2", (0, 0, 0.5), "satin")


@icon(yaw=0.0, tilt=0.06)
def calamansi_juice(t):
    tumbler(t, "#d9d24a", fade="#b9c23a", straw="#4f9a5a")
    with t.at((-0.47, 0.66, 0.12), (0, -0.4, 0)):
        slice_(t, 0.27, "#7fb032", "#f3b04a")
    calamansi_fruit(t, (0.60, -0.54, 0.35), 0.22, 1)
    calamansi_fruit(t, (-0.58, -0.58, 0.32), 0.20, 2)


def slice_(t, r, peel, flesh, seg=4):
    def paint(p):
        d, a = np.hypot(p[:, 0], p[:, 1]) / r, np.arctan2(p[:, 1], p[:, 0])
        c = blend(flesh, light(flesh, 0.25), fuzz(p * 20))
        c = blend(c, "#fbeec2", np.maximum(1 - step(np.abs(np.sin(a * seg)) * d, 0.05, 0.12), step(d, 0.76, 0.82)))
        return blend(c, peel, step(d, 0.88, 0.93))
    t.plate(circle(r), 0.09, paint, soft=0.02, finish="citrus")


@icon(yaw=0.0, tilt=0.06)
def mango_shake(t):
    tumbler(t, "#f8b02c", fade="#f0921e", ice=False, straw="#3f8fa8")
    c = Clay(0.02)
    c.ball((0, 0.66, 0), (0.86, 0.46, 0.86), "#fbf2dc", 0.05)
    c.ball((0.02, 0.86, 0), (0.54, 0.36, 0.54), "#fbf2dc", 0.05)
    c.ball((0.0, 1.02, 0), (0.26, 0.26, 0.26), "#fbf2dc", 0.05)
    c.skin(t, "cream")
    for i, (x, y, z) in enumerate(((-0.22, 0.86, 0.26), (0.20, 0.82, 0.32), (0.0, 1.04, 0.16))):
        t.box((x, y, z), (0.17, 0.15, 0.16), "#f39a1e", (0.4, i, 0.3), 0.035, "gem")
    toy = made("mango")
    t.more(toy, (0.62, -0.48, 0.34), None, 0.32)


@icon(yaw=0.0, tilt=0.06)
def melon_shake(t):
    tumbler(t, "#ef5a55", fade="#e23f48", ice=False, straw="#5c9f3a")
    c = Clay(0.02)
    c.ball((0, 0.60, 0), (0.88, 0.30, 0.88), "#f6a09a", 0.05)
    c.skin(t, "cream")
    for i, (x, z) in enumerate(scatter(7, 0.3, 2)):
        t.ball((x, 0.74, z), (0.06, 0.03, 0.045), "#3a201c", (0, i, 0), "eye", 0.5)
    a = np.linspace(PI, TAU, 50)
    half = np.stack([np.cos(a), np.sin(a)], 1) * 0.40
    def flesh(p):
        d = np.hypot(p[:, 0], p[:, 1]) / 0.40
        return blend(blend(blend("#e2383c", "#f3ead0", step(d, 0.78, 0.83)), "#a9cf7a", step(d, 0.86, 0.89)), "#3d7f38", step(d, 0.93, 0.95))
    with t.at((-0.42, 0.98, 0.10), (0, -0.2, 0.75)):
        t.plate(half, 0.12, flesh, soft=0.02, finish="cream")
        for x, y in ((-0.16, -0.12), (0.02, -0.15), (0.18, -0.10)):
            t.ball((x, y, 0.06), (0.035, 0.055, 0.02), "#2e1c18", finish="eye", detail=0.5)


@icon(yaw=0.0, tilt=0.06)
def grape_juice(t):
    tumbler(t, "#6a2f98", fade="#4a1f78", straw="#e8a03a")
    toy = made("grapes")
    t.more(toy, (0.56, -0.36, 0.36), (0, 0, -0.1), 0.42)


@icon(tilt=0.2)
def coffee(t):
    dish(t, 0.98, "#3f7d8c", "#e8d6a8", (0, -0.55, 0))
    t.lathe((0, 0, 0), [(0.58, 0.34), (0.62, 0.36), (0.645, 0.33), (0.62, 0.05), (0.52, -0.28), (0.36, -0.46), (0.36, -0.52), (0, -0.52)], "#3f7d8c", finish="ceramic")
    t.lathe((0, 0, 0), [(0.60, 0.33), (0.55, 0.0), (0.4, -0.3), (0, -0.4)], "#e8dcc0", finish="ceramic")
    q, a = np.meshgrid(np.linspace(0, 1, 90), np.linspace(0, TAU, 200), indexing="ij")
    x, z = np.cos(a) * q * 0.575, np.sin(a) * q * 0.575
    f = np.stack([x, 0 * x, z], -1)
    c = blend("#6b3a1c", "#a5682f", step(q, 0.80, 1.0))
    h = polygon_distance(x, -z - 0.03, heart(0.66))
    c = blend(c, "#f3dfb8", 1 - step(h, -0.01, 0.012))
    h2 = polygon_distance(x, -z - 0.03, heart(0.36))
    c = blend(c, "#c98f50", (1 - step(np.abs(h2), 0.008, 0.028)) * 0.8)
    t.surface(np.stack([x, 0.235 + 0 * x, z], -1), c, 0.006, "ceramic")
    t.path([(0.60, 0.22, 0), (0.86, 0.26, 0), (0.94, 0.04, 0), (0.80, -0.16, 0), (0.55, -0.18, 0)], 0.07, "#3f7d8c", "ceramic")
    for i, (x, z, b) in enumerate(((-0.70, 0.36, 0.4), (-0.56, 0.52, 1.6), (-0.80, 0.14, 2.4))):
        with t.at((x, -0.40, z), (0.2, b, 0.1)):
            t.ball((0, 0, 0), (0.20, 0.12, 0.145), "#5a3018", finish="satin")
            t.path([(-0.08, 0.058, 0), (0, 0.062, 0.012), (0.08, 0.058, 0)], 0.009, "#2a140a", "satin")


@icon(yaw=0.0, tilt=0.08)
def halo_halo(t):
    r, h = 0.60, 0.78
    prof = [(0.99, 1), (0.92, 0.55), (0.80, 0.0), (0.62, -0.5), (0.40, -0.72)]
    at = lambda y: float(np.interp(y, [q[1] for q in prof[::-1]], [q[0] for q in prof[::-1]])) * r
    bands = [(-0.72, -0.48, "#7a3a24"), (-0.48, -0.20, "#e8a83a"), (-0.20, 0.08, "#5c9f45"), (0.08, 0.34, "#d3455a"), (0.34, 0.66, "#f3ece0")]
    for low, high, c in bands:
        t.lathe((0, 0, 0), [(0, high * h), (at(high) * 0.93, high * h), (at(low) * 0.93, low * h), (0, low * h)], c, finish="gem", sharp=True)
        for i in range(22):
            b, k = i * 2.4, low + (high - low) * shuffle(i, 3)
            t.ball((math.cos(b) * at(k) * 0.86, k * h, math.sin(b) * at(k) * 0.86), 0.12, light(c, 0.15 * shuffle(i, 5)), finish="gem", detail=0.4)
    t.lathe((0, 0, 0), [(r * 0.96, h * 1.0), (r, h * 1.0), (r * 0.94, h * 0.55), (r * 0.82, 0.0), (r * 0.64, -h * 0.5), (r * 0.42, -h * 0.76), (0.09, -h * 0.90), (0.09, -h * 1.05), (0.34, -h * 1.18), (0.36, -h * 1.22), (0, -h * 1.22)], "#dcecf0", finish="glass")
    ube = Clay(0.02)
    ube.lump_size, ube.lump_depth = 0.10, 0.018
    ube.ball((-0.14, 0.80, 0.08), 0.66, "#8a55b8", 0.03, woolly=True)
    ube.skin(t, "cream")
    for i in range(46):  # shaved ice
        x, z = scatter(46, 0.52, 1)[i]
        t.box((x, 0.62 + 0.10 * shuffle(i), z), (0.16, 0.13, 0.15), "#f3f6f6", (shuffle(i, 2) * 3, shuffle(i, 3) * 3, 0), 0.03, "cream")
    with t.at((0.28, 0.86, 0.16), (0.15, 0.3, -0.25)):
        t.box((0, 0, 0), (0.36, 0.26, 0.26), "#f0b83e", soft=0.05, finish="gem")
        t.box((0, 0.13, 0), (0.37, 0.05, 0.27), "#a5521a", soft=0.02, finish="gem")
    t.ball((0.06, 1.02, 0.32), 0.17, "#cf2438", finish="gem")
    t.path([(0.06, 1.08, 0.32), (0.12, 1.26, 0.28)], 0.014, "#7a8a3a", "leaf", soft=False)
    t.leaf((-0.2, 1.06, -0.05), (-0.22, 0.40, -0.05), 0.20, LEAF, up=(0, 0, 1))
    t.path([(0.34, 0.60, -0.1), (0.62, 1.44, -0.2)], [0.03, 0.036], STEEL, "metal", soft=False)


# ---------------------------------------------------------------- jars, bottles, scents

def label(t, r, y, tall, paint, wide=0.95, paper_="#ecd9ae"):
    s, v = np.meshgrid(np.linspace(-1, 1, 70), np.linspace(-wide, wide, 150), indexing="ij")
    p = np.stack([np.sin(v) * r, y + s * tall / 2, np.cos(v) * r], -1)
    c = np.broadcast_to(hexa(paper_), p.shape)
    c = blend(c, "#a5693a", step(np.maximum(np.abs(s), np.abs(v) / wide * 1.0), 0.86, 0.88) * (1 - step(np.maximum(np.abs(s), np.abs(v) / wide), 0.92, 0.94)) * 0.8)
    t.surface(p, paint(c, v * r / (tall / 2), s), 0.012, "bread")


def jar(t, content, lid, picture, lumps=None, r=0.62):
    t.lathe((0, 0, 0), [(0, 0.50), (r * 0.80, 0.50), (r * 0.93, 0.38), (r * 0.94, -0.62), (r * 0.80, -0.72), (0, -0.72)], content, finish="gem")
    if lumps:
        for i in range(40):
            b = i * 2.4
            t.ball((math.cos(b) * r * 0.84, 0.42 - 1.08 * shuffle(i), math.sin(b) * r * 0.84), 0.16, lumps, finish="gem", detail=0.5)
    t.lathe((0, 0, 0), [(r * 0.76, 0.66), (r * 0.80, 0.58), (r * 0.98, 0.42), (r, 0.30), (r, -0.62), (r * 0.92, -0.76), (r * 0.7, -0.79), (0, -0.79)], "#dcecf0", finish="glass")
    label(t, r * 1.012, -0.16, 0.62, picture)
    # A cloth cap.
    s, a = np.meshgrid(np.linspace(0, 1, 60), np.linspace(0, TAU, 181), indexing="ij")
    fold = np.sin(a * 11) * step(s, 0.66, 1)
    k = r / 0.62
    rr = np.interp(s, [0, 0.42, 0.52, 0.66, 0.74, 1.0], [0, 0.50, 0.545, 0.53, 0.53, 0.70]) * k + fold * 0.035
    y = np.interp(s, [0, 0.42, 0.52, 0.66, 0.74, 1.0], [0.86, 0.85, 0.81, 0.68, 0.62, 0.46]) + fold * 0.014
    line = (np.floor(a * 30 / TAU) % 2 + np.floor(s * 14) % 2) / 2
    t.surface(np.stack([np.cos(a) * rr, y, np.sin(a) * rr], -1), blend("#f1ead9", lid, line * 0.95), 0.02, "cloth")
    for q in (0, 1):
        t.ring((0, 0.65 - q * 0.035, 0), 0.545 * k, 0.02, "#c49a62", finish="cloth")


def disc_mark(c, u, w, spots):
    for x, y, rx, ry, color in spots:
        c = blend(c, color, 1 - step(np.hypot((u - x) / rx, (w - y) / ry), 0.92, 1.06))
    return c


@icon(yaw=-0.15, tilt=0.08)
def tomato_sauce(t):
    jar(t, "#c4281a", "#5c9a45", lambda c, u, w: disc_mark(c, u, w, [(0, -0.06, 0.52, 0.46, "#d3352a"), (-0.16, 0.10, 0.12, 0.07, "#f08a70"), (0, 0.38, 0.30, 0.09, "#4f9334"), (0, 0.46, 0.06, 0.16, "#4f9334")]))


@icon(yaw=-0.15, tilt=0.08)
def strawberry_jam(t):
    jar(t, "#b01528", "#d3405a", lambda c, u, w: disc_mark(c, u, w, [(0, 0.10, 0.42, 0.34, "#d3263a"), (0, -0.14, 0.32, 0.36, "#d3263a"), (0, -0.34, 0.17, 0.24, "#d3263a"), (0, 0.42, 0.36, 0.10, "#4f9334"), (-0.16, 0.1, 0.04, 0.06, "#f8d98a"), (0.14, 0.06, 0.04, 0.06, "#f8d98a"), (0, -0.16, 0.04, 0.06, "#f8d98a"), (-0.12, -0.3, 0.04, 0.06, "#f8d98a"), (0.12, -0.32, 0.04, 0.06, "#f8d98a")]), "#c92a38")


@icon(yaw=-0.15, tilt=0.04)
def chili_sauce(t):
    t.lathe((0, 0, 0), [(0, 0.45), (0.13, 0.42), (0.16, 0.36), (0.36, 0.05), (0.40, -0.15), (0.40, -0.90), (0.34, -1.0), (0, -1.0)], "#cf2a1a", finish="gem")
    t.lathe((0, 0, 0), [(0.15, 0.62), (0.165, 0.42), (0.40, 0.08), (0.44, -0.12), (0.44, -0.92), (0.37, -1.05), (0, -1.05)], "#dcecf0", finish="glass")
    t.lathe((0, 0, 0), [(0, 1.02), (0.05, 1.01), (0.09, 0.86), (0.18, 0.80), (0.20, 0.72), (0.20, 0.58), (0, 0.57)], "#4f9a3f", finish="ceramic")
    def mark(c, u, w):
        x = u * math.cos(0.7) + w * math.sin(0.7)
        y = -u * math.sin(0.7) + w * math.cos(0.7) + 0.35 * x ** 2 - 0.05
        k = 0.17 * np.sqrt(np.clip(1 - (x / 0.62) ** 2, 0, 1)) * np.clip(1.1 - x, 0, 1.4)
        c = blend(c, "#d3301f", (np.abs(y) < k) * 1.0)
        return disc_mark(c, u, w, [(-0.42, -0.44, 0.13, 0.10, "#4f9334")])
    label(t, 0.447, -0.46, 0.66, mark, 1.0)
    toy = made("chili")
    t.more(toy, (0.46, -0.84, 0.42), (0.2, 0, 0.0), 0.42)


@icon(yaw=-0.15, tilt=0.05)
def goat_milk(t):
    first.ICONS["milk"][0](t)
    for finish in ("cloth", "satin"):  # other colors on the cap, another animal on the label
        for i, (p, n, f, c, l) in enumerate(t.parts[finish]):
            if finish == "cloth" and len(p) > 5000:
                blue = c[:, 2] > c[:, 0] + 0.05
                k = np.clip((hexa("#f1ead9")[0] - c[:, 0]) / 0.7, 0, 1)
                t.parts[finish][i] = (p, n, f, blend("#f1ead9", "#4f9a55", k), l)
    t.parts.pop("satin")
    s, v = np.meshgrid(np.linspace(-1, 1, 80), np.linspace(-0.95, 0.95, 160), indexing="ij")
    q = np.stack([np.sin(v) * 0.457, -0.42 + s * 0.235, np.cos(v) * 0.457], -1)
    u, w = v * 0.457 / 0.235, s
    c = blend(hexa("#e7cfa4") + 0 * q, "#4f9a55", step(np.abs(s), 0.80, 0.83) * (1 - step(np.abs(s), 0.90, 0.93)))
    e = [(-0.50, 0.12, 0.26, 0.10, "#d9c3a0"), (0.50, 0.12, 0.26, 0.10, "#d9c3a0"), (0, 0.05, 0.28, 0.42, "#fbf5e8"), (0, -0.30, 0.20, 0.24, "#fbf5e8"), (0, -0.62, 0.08, 0.16, "#e3d3b6"), (-0.17, 0.56, 0.07, 0.24, "#8a6a4a"), (0.17, 0.56, 0.07, 0.24, "#8a6a4a"), (-0.14, 0.12, 0.05, 0.07, "#1f1512"), (0.14, 0.12, 0.05, 0.07, "#1f1512"), (0, -0.34, 0.09, 0.06, "#c98a7a")]
    t.surface(q, disc_mark(c, u, w, e), 0.012, "satin")


@icon(yaw=-0.2, tilt=0.08)
def perfume(t):
    fruit(t, [(0, 0.36), (0.16, 0.36), (0.30, 0.28), (0.62, 0.02), (0.72, -0.32), (0.60, -0.68), (0.34, -0.82), (0, -0.82)], lambda p, a, y: blend("#a565c9", "#e6a8d6", step(y, -0.8, 0.35)), finish="gem", wobble=0, shape=lambda p, a, y: p * np.array((1.07, 1.06, 0.76)))
    fruit(t, [(0, 0.44), (0.18, 0.44), (0.34, 0.34), (0.70, 0.05), (0.80, -0.32), (0.67, -0.74), (0.38, -0.90), (0, -0.90)], "#eadcf3", finish="glass", wobble=0, shape=lambda p, a, y: p * np.array((1.0, 1.0, 0.76)))
    t.tube((0, 0.50, 0), 0.20, 0.20, 0.16, "#ffd268", soft=0.04, finish="gold")
    t.ring((0, 0.43, 0), 0.205, 0.035, "#ffd268", finish="gold")
    t.lathe((0, 0.58, 0), [(0, 0.52), (0.10, 0.50), (0.22, 0.38), (0.255, 0.22), (0.20, 0.06), (0.12, 0.0), (0, 0.0)], "#f0c0e0", finish="gem")
    rose_head(t, (0.0, -0.28, 0.58), 0.40, "#d9487a", (0, 0.1, 1))
    for s in (-1, 1):
        t.leaf((s * 0.12, -0.34, 0.60), (s * 0.34, -0.06, 0.02), 0.18, LEAF, up=(0, 0, 1), veins=4)


@icon(yaw=-0.4, tilt=0.16)
def lavender_soap(t):
    for i in range(5):
        plank(t, (-0.80 + i * 0.40, -0.36, 0), (0.33, 0.10, 1.2), mix("#a9713f", "#c08a50", shuffle(i)))
    for z in (-0.42, 0.42):
        plank(t, (0, -0.46, z), (2.0, 0.12, 0.14), "#8a5730")
    for y, rot, c in ((-0.10, 0.10, "#b79adf"), (0.30, -0.16, "#cdb6ec")):
        with t.at((0, y, 0), (0, rot, 0)):
            t.box((0, 0, 0), (1.40, 0.38, 0.90), c, soft=0.13, finish="cream")
    with t.at((0, 0.30, 0), (0, -0.16, 0)):
        t.ring((0, 0, 0), 0.01, 0.005, "#e3cfa0")
        t.box((0, 0, 0), (0.24, 0.40, 0.92), "#ecd9ae", soft=0.12, finish="bread")
        for s in (-1, 1):
            t.path([(s * 0.06, -0.20, 0.40), (s * 0.06, 0.20, 0.44), (s * 0.06, 0.212, 0), (s * 0.06, 0.20, -0.44)], 0.014, "#8a5a34", "cloth", soft=False)
    toy = made("lavender")
    t.more(toy, (0.02, 0.62, 0.12), (-1.2, 0, 1.2), 0.52)
    for x, y, z, r in ((-0.86, 0.10, 0.50, 0.24), (-0.70, 0.36, 0.52, 0.14), (0.84, 0.36, 0.40, 0.18), (0.95, 0.02, 0.44, 0.28), (-0.98, -0.10, 0.60, 0.15)):
        t.ball((x, y, z), r, "#dbe9f3", finish="glass")
