"""Portraits of the animals: head and shoulders, with real fur."""
from icon_kit import *

ICONS = {}


def pet(yaw=0.45, tilt=0.0, roll=0.0, **more):
    def keep(make):
        ICONS[make.__name__.strip("_")] = (make, dict(yaw=yaw, tilt=tilt, roll=roll, **more))
        return make
    return keep


def grow(t, part, count, long, comb, stand=0.35, thick=0.006, uneven=0.1, seed=1, points=5, sag=0.0):
    """Hair on a skin. long(p) and comb(p, n) say how long it is and which way it lies; stand how far it sticks out."""
    p, n, f, c, _ = part
    rng = np.random.default_rng(seed)
    a, b, d = p[f[:, 0]], p[f[:, 1]], p[f[:, 2]]
    area = np.linalg.norm(np.cross(d - a, p[f[:, 3]] - b), axis=1)
    pick = f[rng.choice(len(f), count, p=area / area.sum())]
    u, v = rng.random((2, count, 1))
    weights = [(1 - u) * (1 - v), u * (1 - v), u * v, (1 - u) * v]
    at = lambda q: sum(w * q[pick[:, i]] for i, w in enumerate(weights))
    root, out, paint = at(p), at(n), at(c)
    out /= np.linalg.norm(out, axis=1, keepdims=True)
    reach = long(root)
    keep = reach > 0.002
    root, out, paint, reach = root[keep], out[keep], paint[keep], reach[keep]
    way = comb(root, out)
    way = way - out * (way * out).sum(1, keepdims=True)
    way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-6)
    tuft = noise(root * 9, seed)[:, None] - 0.5
    way = way + np.cross(out, way) * tuft * 0.9 + rng.normal(0, 0.12, way.shape)
    reach = reach * rng.uniform(0.7, 1.15, len(reach)) * (0.85 + 0.3 * noise(root * 7, seed + 3))
    s = np.linspace(0, 1, points)[None, :, None]
    line = root[:, None] - out[:, None] * 0.004 + reach[:, None, None] * (out[:, None] * stand * (s - 0.45 * s * s) + way[:, None] * (0.35 * s + 0.65 * s * s))
    line[..., 1] -= sag * reach[:, None] * s[..., 0] ** 2
    lines = 1 + uneven * (fuzz(root * np.array([22, 5, 22]), seed)[:, None] * 2 - 1) + rng.normal(0, uneven * 0.4, (len(root), 1))
    t.fur.append((line, np.clip(paint * lines, 0, 1), np.full(len(root), thick)))


def eye(t, at, size, way, iris="#6b3d1f", lid=None):
    """Big, wet and friendly. way is where it looks, as (up, side)."""
    b = turn((way[0], way[1], 0))
    at = np.asarray(at, float)
    put = lambda q: at + b @ np.asarray(q, float) * size
    t.ball(at, np.array((1.0, 1.06, 0.8)) * size, "#1c110d", rot=b, finish="eye")
    t.ball(put((0, -0.02, 0.08)), np.array((0.80, 0.84, 0.70)) * size, iris, rot=b, finish="eye")
    t.ball(put((0, -0.13, 0.105)), np.array((0.60, 0.50, 0.66)) * size, light(iris, 0.28), rot=b, finish="eye")
    t.ball(put((0, 0.0, 0.14)), np.array((0.46, 0.50, 0.66)) * size, "#0a0605", rot=b, finish="eye")
    t.ball(put((-0.16, 0.2, 0.40)), np.array((0.24, 0.24, 0.12)) * size, "#ffffff", rot=b, finish="glow")
    t.ball(put((0.16, -0.18, 0.42)), np.array((0.1, 0.1, 0.06)) * size, "#fff1dc", rot=b, finish="glow")


def band(t, at, r, lean, color, gem=None, wide=0.075):
    """A collar with a tag."""
    b = turn((lean, 0, 0))
    t.lathe(at, [(r * 0.97, wide), (r * 1.03, wide * 0.85), (r * 1.045, 0), (r * 1.03, -wide * 0.85), (r * 0.97, -wide)], color, rot=b, finish="cloth")
    front = np.asarray(at) + b @ np.array((0, -wide * 1.0, r * 1.09))
    t.ring(front, 0.045, 0.012, "#e8b34a", rot=(PI / 2, 0, 0), finish="gold")
    t.tube(front - (0, 0.115, -0.015), 0.085, 0.085, 0.035, "#e8b34a", rot=(PI / 2 - 0.15, 0, 0), finish="gold", soft=0.012)


@pet(yaw=0.5)
def dog_golden(t):
    main, pale, deep = "#d6963f", "#f0cf98", "#b06d2b"
    c = Clay(0.016)
    c.ball((0, 0.12, 0), (0.98, 0.9, 0.98), main, 0.05)
    c.ball((0, -0.06, 0.1), (0.94, 0.62, 0.8), main, 0.12)
    c.limb((0, -0.08, 0.3), (0, -0.15, 0.72), 0.27, 0.205, main, 0.1)
    for s in (-1, 1):
        c.ball((s * 0.115, -0.2, 0.74), (0.3, 0.27, 0.34), pale, 0.05)
        c.ball((s * 0.21, 0.32, 0.33), (0.3, 0.22, 0.26), main, 0.09)
        c.ball((s * 0.215, 0.135, 0.47), (0.22, 0.22, 0.16), main, 0.03, cut=True)
        c.paint((s * 0.21, 0.36, 0.44), (0.24, 0.13, 0.3), pale, 0.5)
    c.limb((0, -0.36, 0.42), (0, -0.375, 0.66), 0.15, 0.115, pale, 0.03)
    c.paint((0, -0.22, 0.75), (0.8, 0.55, 0.85), pale, 0.4)
    c.paint((0, 0.3, 0.45), (0.17, 0.75, 0.4), pale, 0.7)
    c.paint((0, -0.3, 0.35), (0.86, 0.34, 0.8), pale, 0.5)
    c.skin(t, "satin")
    head = t.parts["satin"][-1]
    body = Clay(0.022)
    body.limb((0, -0.1, -0.16), (0, -0.82, -0.12), 0.4, 0.5, main, 0.05)
    body.ball((0, -1.02, -0.02), (1.24, 0.96, 0.96), main, 0.15)
    body.ball((0, -1.12, 0.17), (0.8, 0.86, 0.62), pale, 0.12)
    body.paint((0, -0.98, 0.45), (0.85, 1.25, 0.8), pale, 0.35)
    body.skin(t, "satin")
    chest = t.parts["satin"][-1]
    ears = Clay(0.016)
    for s in (-1, 1):
        ears.line([(s * 0.4, 0.4, -0.08), (s * 0.56, 0.24, -0.02), (s * 0.6, -0.08, 0.06), (s * 0.53, -0.36, 0.12)], [0.09, 0.14, 0.165, 0.09], deep, 0.02)
    ears.skin(t, "satin")
    ear = t.parts["satin"][-1]
    flat = ear[0][:, 0] > 0
    for s, side in ((1, flat), (-1, ~flat)):  # flaps are thin
        ear[0][side, 0] = s * 0.5 + (ear[0][side, 0] - s * 0.5) * 0.62
    # Bare places stay bare: nose, lips, around the eyes.
    def bare(p):
        d = np.minimum(np.linalg.norm((p - (0, -0.02, 0.93)) / (1.25, 1, 1), axis=1) - 0.13, 9)
        for s in (-1, 1):
            d = np.minimum(d, np.linalg.norm(p - (s * 0.215, 0.135, 0.47), axis=1) - 0.12)
        return step(d, 0.0, 0.08)
    down = lambda p, n: np.stack([p[:, 0] * 0.9, -0.55 - 0 * p[:, 1], -1.0 + 0.5 * step(-p[:, 2], 0, 0.4)], 1)
    grow(t, head, 42000, lambda p: (0.05 + 0.075 * step(0.55 - p[:, 2], 0, 0.7)) * bare(p), down, 0.32, 0.0052, seed=1)
    grow(t, ear, 15000, lambda p: 0.11 + 0.08 * step(-p[:, 1], 0, 0.35), lambda p, n: np.stack([0 * p[:, 0], -1 + 0 * p[:, 1], -0.25 + 0 * p[:, 2]], 1), 0.22, 0.0058, 0.14, seed=2)
    grow(t, chest, 30000, lambda p: (0.2 + 0.05 * noise(p * 5)) * (0.12 + 0.88 * step(np.abs(p[:, 1] + 0.14 * p[:, 2] + 0.60), 0.08, 0.20)), lambda p, n: np.stack([p[:, 0] * -0.1, -1 + 0 * p[:, 1], 0.1 + 0 * p[:, 2]], 1), 0.3, 0.0068, 0.13, seed=3)
    # Nose, mouth and tongue.
    k = Clay(0.008)
    k.ball((0, -0.02, 0.925), (0.25, 0.175, 0.16), "#2b1f1d", 0.02)
    k.ball((0, -0.075, 0.935), (0.11, 0.12, 0.11), "#2b1f1d", 0.03)
    for s in (-1, 1):
        k.ball((s * 0.062, -0.035, 1.0), (0.07, 0.055, 0.08), "#120c0c", 0.015, cut=True)
    k.skin(t, "skin")
    t.path([(0, -0.1, 0.945), (0, -0.2, 0.935)], 0.011, "#4a2c24", "soft", soft=False)
    for s in (-1, 1):
        t.path([(0, -0.2, 0.935), (s * 0.08, -0.265, 0.90), (s * 0.18, -0.265, 0.80), (s * 0.245, -0.215, 0.66)], [0.012, 0.012, 0.011, 0.005], "#4a2c24", "soft")
        eye(t, (s * 0.212, 0.135, 0.405), 0.2, (0.02, s * 0.3))
    tongue = Clay(0.008)
    tongue.line([(0, -0.27, 0.74), (0, -0.315, 0.86), (0, -0.40, 0.90)], [0.085, 0.09, 0.07], "#e07b83", 0.01)
    tongue.skin(t, "skin")
    q = t.parts["skin"][-1][0]
    q[:, 2] = 0.84 + (q[:, 2] - 0.84) * 0.75
    band(t, (0, -0.62, -0.08), 0.56, 0.14, "#2f6fae", wide=0.07)


# ---------------------------------------------------------------- all the others, from the sculptures of the game

class Beast:
    """Clay in the measures of the game's own animals (make_animals.gd, make_premium_pets.gd), brought to one size."""

    def __init__(self, t, origin, k, cell=0.016):
        self.t, self.o, self.k, self.cell = t, np.asarray(origin, float), k, cell
        self.clay = Clay(cell)

    def p(self, q):
        return (np.asarray(q, float) - self.o) * self.k

    def ball(self, at, size, color, melt=0.05, rot=None, woolly=False, cut=False):
        self.clay.ball(self.p(at), np.asarray(size, float) * self.k, color, melt * self.k, rot, woolly, cut)

    def limb(self, a, b, ra, rb, color, melt=0.03, woolly=False, flat=False, cut=False):
        self.clay.limb(self.p(a), self.p(b), ra * self.k, rb * self.k, color, melt * self.k, woolly, flat, cut)

    def line(self, points, radii, color, melt=0.03, woolly=False):
        q = smooth(np.concatenate([self.p(points), np.asarray(radii, float)[:, None] * self.k], 1), 5)
        for i in range(len(q) - 1):
            self.clay.limb(q[i, :3], q[i + 1, :3], max(q[i, 3], 0.002), max(q[i + 1, 3], 0.002), color, melt * self.k if i == 0 else 0.004, woolly)

    def paint(self, at, size, color, soft=0.12, ragged=0.0, rot=None):
        self.clay.paint(self.p(at), np.asarray(size, float) * self.k, color, soft, rot, ragged)

    def lumps(self, size, depth):
        self.clay.lump_size, self.clay.lump_depth = size * self.k, depth * self.k

    def tint(self, f):
        self.clay.tint = lambda p, c: f(p / self.k + self.o, c)

    def skin(self, finish="satin", cell=None):
        if cell:
            self.clay.cell = cell
        self.clay.skin(self.t, finish)
        self.clay = Clay(self.cell)
        return self.t.parts[finish][-1]


def on(part, x, y, out=0.0, near=0.025):
    """The point of a skin in front of (x, y)."""
    p, n = part[0], part[1]
    d = np.hypot(p[:, 0] - x, p[:, 1] - y)
    pick = np.where(d < near)[0]
    i = pick[np.argmax(p[pick, 2])] if len(pick) else np.argmin(d - 0.05 * p[:, 2])
    return p[i] + n[i] * out


def nostril(t, part, at, size, color, side):
    """A dark hollow that lies on the skin in front of at."""
    q = on(part, at[0], at[1])
    t.ball(q, (*size, 0.045), color, (0, side, 0), "soft")


def trace(t, part, points, r, color, finish="soft"):
    q = np.array([on(part, x, y) for x, y in points])
    if len(q) > 3:
        q[1:-1] = (q[:-2] + 2 * q[1:-1] + q[2:]) / 4
    t.path(q, r, color, finish)


def bare(spots_, wide=0.08):
    def of(p):
        d = np.full(len(p), 9.0)
        for at, r in spots_:
            d = np.minimum(d, np.linalg.norm(p - at, axis=1) - r)
        return step(d, 0.0, wide)
    return of


def away(nose, down=0.35, back=1.0):
    """Fur lies away from the nose and a little down."""
    def way(p, n):
        d = p - nose
        d = d / np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-6)
        return d * back + np.array((0, -down, 0))
    return way


def hang(p, n):
    return np.stack([p[:, 0] * 0.05, -1 + 0 * p[:, 1], 0.08 + 0 * p[:, 2]], 1)


def up_ear(p, n):
    return np.stack([0.15 * np.sign(p[:, 0]), 1 + 0 * p[:, 0], 0 * p[:, 0]], 1)


def bust(t, main, bib=None, wide=1.0, long=0.2, neck=0.40, hair=26000, y=0.0, tint=None, thick=0.0066, collar=None, seed=3, stand=0.3):
    """Shoulders and chest under a head that is one wide."""
    c = Clay(0.022)
    c.limb((0, -0.1 + y, -0.16), (0, -0.82 + y, -0.12), neck, neck * 1.22 * wide, main, 0.05)
    c.ball((0, -1.02 + y, -0.02), (1.24 * wide, 0.96, 0.96), main, 0.15)
    if bib:
        c.ball((0, -1.12 + y, 0.17), (0.8 * wide, 0.86, 0.62), bib, 0.12)
        c.paint((0, -0.98 + y, 0.45), (0.85 * wide, 1.25, 0.8), bib, 0.35)
    c.tint = tint
    c.skin(t, "satin")
    chest = t.parts["satin"][-1]
    low = chest[0][:, 1].min()
    under = (lambda p: 1.0) if collar is None else (lambda p: 0.12 + 0.88 * step(np.abs(p[:, 1] + 0.14 * p[:, 2] - collar - 0.02), 0.08, 0.20))
    grow(t, chest, hair, lambda p: long * (0.95 + 0.3 * noise(p * 5)) * under(p) * (0.45 + 0.55 * step(p[:, 1], low, low + 0.3)), hang, stand, thick, 0.12, seed=seed)
    return chest


def snout(t, at, wide, color="#2b1f1d"):
    """A dog's nose."""
    at, w = np.asarray(at, float), wide
    k = Clay(0.008)
    k.ball(at, (w, w * 0.70, w * 0.64), color, 0.02)
    k.ball(at + (0, -w * 0.22, w * 0.04), (w * 0.44, w * 0.48, w * 0.44), color, 0.03)
    for s in (-1, 1):
        k.ball(at + (s * w * 0.25, -w * 0.06, w * 0.30), (w * 0.28, w * 0.22, w * 0.32), "#120c0c", 0.015, cut=True)
    k.skin(t, "skin")


def dog_face(t, head, nose, wide, mouth, eyes, iris="#6b3d1f", size=0.2, line="#4a2c24", side=0.3):
    """nose: where; mouth: (how low, how wide)."""
    snout(t, nose, wide)
    y0 = nose[1]
    low, w = mouth
    trace(t, head, [(0, y0 - wide * 0.4), (0, (y0 + low) / 2), (0, low)], 0.011, line)
    for s in (-1, 1):
        trace(t, head, [(0, low), (s * w * 0.3, low - w * 0.22), (s * w * 0.65, low - w * 0.24), (s * w, low - w * 0.02)], [0.012, 0.012, 0.011, 0.005], line)
        eye(t, (s * eyes[0], eyes[1], eyes[2]), size, (0.02, s * side), iris)
    lip = on(head, 0, low - w * 0.15)
    c = Clay(0.008)
    c.line([lip + (0, -0.02, -0.10), lip + (0, -0.055, -0.005), lip + (0, -0.135, 0.02)], [0.075, 0.08, 0.06], "#e07b83", 0.01)
    c.skin(t, "skin")


def leash(t, y, r, color):
    band(t, (0, y, -0.08), r, 0.14, color, wide=0.07)


def head_fur(t, head, long, eyes, nose, seed=1, count=42000, down=0.35, stand=0.3, thick=0.0052, cheek=1.6, eye_r=0.12, nose_r=0.13, uneven=0.1, more=()):
    free = bare([(np.array((s * eyes[0], eyes[1], eyes[2] + 0.06)), eye_r) for s in (-1, 1)] + [(np.asarray(nose, float), nose_r)] + list(more))
    grow(t, head, count, lambda p: long * (0.55 + (cheek - 0.55) * step(0.5 - p[:, 2], 0, 0.7)) * free(p), away(np.asarray(nose, float) + (0, 0.05, 0), down), stand, thick, uneven, seed=seed)


def pointed(b, ears, r, color, inner, cell=0.012):
    """Ears that stand up, hollow in front."""
    for low, high in ears:
        low, high = np.array(low), np.array(high)
        long, lean = np.linalg.norm(high - low), (0, 0, -math.atan2(high[0] - low[0], high[1] - low[1]))
        for i in range(25):  # a flat cone
            q = i / 24
            w = r * (1 - q) ** 0.8 + 0.006
            b.ball(low + (high - low) * q, (2 * w, long * 0.30, 1.15 * w + 0.012), color, 0.003, lean)
        for i in range(24):
            q = i / 24
            w = r * 0.54 * (1 - q) ** 0.8 + 0.003
            b.ball(low + (high - low) * (0.02 + q * 0.92) + (0, 0, r * 0.62 * (1 - q) ** 0.8 + 0.004), (2 * w, long * 0.27, w * 1.1), inner, 0.002, lean, cut=True)
    return b.skin(cell=cell)


def ear_fur(b, long, holes, r):
    holes = [(b.p(p), b.p(q)) for p, q in holes]

    def of(p):
        d = np.full(len(p), 9.0)
        for a, c in holes:
            u = np.clip(((p - a) @ (c - a)) / ((c - a) @ (c - a)), 0, 1)
            d = np.minimum(d, np.linalg.norm(p - a - u[:, None] * (c - a), axis=1) - r * b.k * (1 - 0.7 * u))
        return long * step(d, -0.02, 0.05)
    return of


def mutt(coat, main, under, ear, collar):
    def make(t):
        b = Beast(t, (0, 0.83, 0.36), 2.65)
        b.ball((0, 0.87, 0.36), (0.37, 0.34, 0.36), main)
        b.ball((0, 0.81, 0.42), (0.33, 0.24, 0.28), main, 0.06)
        b.limb((0, 0.81, 0.46), (0, 0.79, 0.61), 0.095, 0.076, under, 0.05)
        for s in (-1, 1):
            b.ball((s * 0.038, 0.775, 0.615), (0.1, 0.09, 0.11), under, 0.025)
            b.ball((s * 0.085, 0.9, 0.545), (0.085, 0.085, 0.06), main, 0.015, cut=True)
            b.paint((s * 0.165, 0.77, 0.45), (0.14, 0.16, 0.2), under, 0.25)
            b.paint((s * 0.075, 0.99, 0.5), (0.085, 0.05, 0.1), under, 0.35)
        b.limb((0, 0.735, 0.55), (0, 0.735, 0.62), 0.042, 0.032, under, 0.02)
        if coat == "patch":
            b.paint((0.12, 0.92, 0.42), (0.24, 0.30, 0.36), ear, 0.08, 0.08)
        else:
            b.paint((0, 0.98, 0.5), (0.05, 0.26, 0.2), under, 0.35)
        head = b.skin()
        for s in (-1, 1):
            b.line([(s * 0.12, 0.98, 0.32), (s * 0.165, 1.09, 0.33), (s * 0.195, 1.10, 0.38), (s * 0.215, 1.02, 0.44)], [0.075, 0.060, 0.050, 0.020], ear)
        ears = b.skin()
        eyes, nose = b.p((0.087, 0.9, 0.512)), b.p((0, 0.832, 0.672))
        head_fur(t, head, 0.058, eyes, nose)
        grow(t, ears, 12000, lambda p: 0.065 + 0 * p[:, 0], lambda p, n: np.stack([0.3 * np.sign(p[:, 0]), 0 * p[:, 0] - 0.3, 0.9 + 0 * p[:, 0]], 1), 0.25, 0.0052, seed=2)
        dog_face(t, head, nose, 0.22, (b.p((0, 0.75, 0))[1], 0.21), eyes)
        bust(t, main, under, 0.95, 0.12, collar=-0.60)
        leash(t, -0.60, 0.53, collar)
    ICONS["dog_" + coat] = (make, dict(yaw=0.5))


mutt("tan", "#cf9152", "#f7e6c8", "#99602f", "#d8432f")
mutt("patch", "#f6f1e6", "#fffaf0", "#3a312d", "#3f8fd2")
mutt("choco", "#744930", "#d9a56c", "#4d2d1c", "#f0b63a")


@pet(yaw=0.42)
def dog_shihtzu(t):
    white, caramel = "#fcf6ea", "#b8763a"
    b = Beast(t, (0, 0.69, 0.36), 2.55)
    b.ball((0, 0.72, 0.36), (0.38, 0.34, 0.34), white)
    for s in (-1, 1):
        b.ball((s * 0.06, 0.655, 0.51), (0.15, 0.12, 0.12), white, 0.03)
        b.ball((s * 0.095, 0.755, 0.53), (0.085, 0.085, 0.06), white, 0.015, cut=True)
        b.paint((s * 0.13, 0.80, 0.4), (0.18, 0.26, 0.34), caramel, 0.14)
    b.limb((0, 0.6, 0.48), (0, 0.55, 0.48), 0.05, 0.03, white)
    b.limb((0, 0.86, 0.38), (0, 0.93, 0.36), 0.075, 0.04, white)
    b.paint((0, 0.82, 0.5), (0.07, 0.4, 0.3), white, 0.3)
    head = b.skin()
    for s in (-1, 1):
        b.line([(s * 0.15, 0.82, 0.32), (s * 0.215, 0.74, 0.34), (s * 0.235, 0.62, 0.35), (s * 0.225, 0.54, 0.36)], [0.05, 0.068, 0.062, 0.030], caramel)
    ears = b.skin()
    eyes, nose = b.p((0.093, 0.755, 0.498)), b.p((0, 0.707, 0.580))
    free = bare([(np.array((s * eyes[0], eyes[1], eyes[2] + 0.06)), 0.13) for s in (-1, 1)] + [(nose, 0.10)])

    def drape(p, n):  # parted down the middle, falling to both sides
        up = step(p[:, 1], 0.28, 0.42)
        side = np.sign(p[:, 0]) * (0.35 + 0.5 * np.abs(p[:, 0]))
        return np.stack([side * (1 - up), -1 + 2.2 * up, 0.25 * (1 - up)], 1)
    grow(t, head, 40000, lambda p: (0.10 + 0.16 * step(-p[:, 1], -0.15, 0.25) + 0.10 * step(0.2 - p[:, 2], 0, 0.4)) * free(p), drape, 0.22, 0.0062, 0.10, seed=1, points=6)
    grow(t, ears, 17000, lambda p: 0.24 + 0 * p[:, 0], hang, 0.18, 0.0066, 0.14, seed=2, points=6)
    knot = Clay(0.014)  # the topknot, held by a pink bow
    knot.limb((0, 0.52, 0.03), (0, 0.66, 0.0), 0.085, 0.10, white, 0.02)
    knot.skin(t, "satin")
    grow(t, t.parts["satin"][-1], 9000, lambda p: 0.26 + 0 * p[:, 0], lambda p, n: np.stack([p[:, 0] * 7, 1.0 - 12 * np.abs(p[:, 0]), p[:, 2] * 5], 1), 0.5, 0.0062, 0.1, seed=5, points=7, sag=0.75)
    for s in (-1, 1):
        t.ball((s * 0.125, 0.55, 0.17), (0.23, 0.18, 0.10), "#ef5f8f", (0, 0, s * 0.35), "cloth")
        t.ball((s * 0.125, 0.55, 0.205), (0.12, 0.08, 0.06), "#c93c6e", (0, 0, s * 0.35), "cloth")
    t.ball((0, 0.55, 0.20), 0.09, "#e8b34a", finish="gold")
    dog_face(t, head, nose, 0.17, (b.p((0, 0.635, 0))[1], 0.13), eyes, size=0.205)
    bust(t, white, None, 1.0, 0.30)


@pet(yaw=0.42)
def dog_husky(t):
    main, deep, white = "#6a7480", "#3b424c", "#fbfaf6"
    b = Beast(t, (0, 0.93, 0.37), 2.45)
    b.ball((0, 0.96, 0.37), (0.4, 0.34, 0.36), main)
    for s in (-1, 1):
        b.ball((s * 0.12, 0.89, 0.39), (0.2, 0.22, 0.24), white)
        b.ball((s * 0.093, 0.978, 0.555), (0.085, 0.08, 0.06), white, 0.015, cut=True)
    b.limb((0, 0.9, 0.46), (0, 0.875, 0.65), 0.095, 0.066, white, 0.045)
    b.limb((0, 0.83, 0.55), (0, 0.825, 0.64), 0.045, 0.034, white, 0.02)
    b.paint((0, 0.88, 0.52), (0.46, 0.25, 0.34), white, 0.1)
    b.paint((0, 1.1, 0.4), (0.44, 0.24, 0.42), deep, 0.14)
    b.paint((0, 1.0, 0.56), (0.07, 0.26, 0.2), deep, 0.3)
    for s in (-1, 1):
        b.paint((s * 0.085, 1.045, 0.53), (0.115, 0.075, 0.12), white, 0.25, rot=(0, 0, s * 0.3))
    head = b.skin()
    ears = pointed(b, [((s * 0.115, 1.07, 0.33), (s * 0.150, 1.28, 0.33)) for s in (-1, 1)], 0.078, deep, "#f3e6dc")
    eyes, nose = b.p((0.093, 0.978, 0.523)), b.p((0, 0.912, 0.712))
    head_fur(t, head, 0.075, eyes, nose, cheek=1.9)
    grow(t, ears, 12000, ear_fur(b, 0.055, [((s * 0.120, 1.09, 0.39), (s * 0.148, 1.24, 0.37)) for s in (-1, 1)], 0.042), up_ear, 0.25, 0.0052, seed=2)
    dog_face(t, head, nose, 0.20, (b.p((0, 0.84, 0))[1], 0.17), eyes, "#4fb4ee")
    bust(t, main, white, 1.0, 0.21, collar=-0.62)
    leash(t, -0.62, 0.55, "#c8342f")


@pet(yaw=0.45)
def dog_corgi(t):
    main, white = "#dc8330", "#fdf7ea"
    b = Beast(t, (0, 0.74, 0.48), 2.55)
    b.ball((0, 0.76, 0.48), (0.38, 0.32, 0.35), main)
    b.ball((0, 0.7, 0.53), (0.34, 0.22, 0.26), white, 0.06)
    b.limb((0, 0.71, 0.57), (0, 0.69, 0.74), 0.088, 0.058, white, 0.05)
    b.limb((0, 0.645, 0.64), (0, 0.64, 0.725), 0.038, 0.03, white, 0.02)
    for s in (-1, 1):
        b.ball((s * 0.093, 0.785, 0.663), (0.083, 0.08, 0.06), main, 0.015, cut=True)
    b.paint((0, 0.68, 0.68), (0.36, 0.2, 0.3), white, 0.14)
    b.paint((0, 0.84, 0.64), (0.075, 0.36, 0.24), white, 0.22)
    head = b.skin()
    ears = pointed(b, [((s * 0.125, 0.87, 0.42), (s * 0.205, 1.12, 0.41)) for s in (-1, 1)], 0.092, main, "#f4bda6")
    eyes, nose = b.p((0.093, 0.785, 0.630)), b.p((0, 0.728, 0.792))
    head_fur(t, head, 0.055, eyes, nose, cheek=1.8)
    grow(t, ears, 14000, ear_fur(b, 0.05, [((s * 0.135, 0.90, 0.48), (s * 0.20, 1.08, 0.45)) for s in (-1, 1)], 0.045), up_ear, 0.22, 0.0052, seed=2)
    dog_face(t, head, nose, 0.195, (b.p((0, 0.655, 0))[1], 0.18), eyes)
    bust(t, main, white, 1.0, 0.18, collar=-0.60)
    leash(t, -0.60, 0.545, "#2e8f6d")


def spots(p, size, wide):
    q = p / size
    base, best = np.floor(q), np.zeros(len(p))
    for x in (-1, 0, 1):
        for y in (-1, 0, 1):
            for z in (-1, 0, 1):
                c = base + (x, y, z)
                h = np.sin(c @ np.array([12.99, 78.23, 37.72])) * 43758.5 % 1
                at = c + 0.5 + (np.stack([h, h * 7.3 % 1, h * 13.7 % 1], -1) - 0.5) * 0.8
                best = np.maximum(best, 1 - np.linalg.norm(q - at, axis=1) / (wide * (0.7 + 0.6 * (h * 31 % 1))))
    return best


@pet(yaw=0.48)
def dog_dalmatian(t):
    white, black = "#fbf8f1", "#2b2725"
    b = Beast(t, (0, 1.075, 0.42), 3.0)
    b.ball((0, 1.11, 0.42), (0.31, 0.29, 0.34), white)
    b.ball((0, 1.05, 0.47), (0.27, 0.21, 0.26), white)
    b.limb((0, 1.055, 0.52), (0, 1.03, 0.71), 0.083, 0.063, white, 0.045)
    for s in (-1, 1):
        b.ball((s * 0.032, 1.015, 0.71), (0.085, 0.08, 0.1), white, 0.025)
        b.ball((s * 0.079, 1.135, 0.596), (0.075, 0.075, 0.05), white, 0.012, cut=True)
    b.limb((0, 0.975, 0.62), (0, 0.97, 0.7), 0.036, 0.028, white, 0.02)
    b.tint(lambda p, c: blend(c, black, step(spots(p + (0.31, 0, 0), 0.085, 0.36), 0.0, 0.10) * step(0.68 - p[:, 2], 0, 0.06)))
    head = b.skin()
    for s in (-1, 1):
        b.line([(s * 0.115, 1.2, 0.38), (s * 0.18, 1.15, 0.4), (s * 0.19, 1.03, 0.43), (s * 0.175, 0.97, 0.45)], [0.036, 0.052, 0.050, 0.022], black, 0.018)
    ears = b.skin()
    eyes, nose = b.p((0.079, 1.135, 0.566)), b.p((0, 1.064, 0.772))
    head_fur(t, head, 0.022, eyes, nose, count=52000, thick=0.0046, cheek=1.2)
    grow(t, ears, 15000, lambda p: 0.026 + 0 * p[:, 0], hang, 0.2, 0.0046, seed=2)
    dog_face(t, head, nose, 0.215, (b.p((0, 0.985, 0))[1], 0.18), eyes, "#7a4a26")
    bust(t, white, None, 0.92, 0.030, neck=0.36, hair=52000, thick=0.0046, tint=lambda p, c: blend(c, black, step(spots(p, 0.30, 0.36), 0.0, 0.08)))
    leash(t, -0.60, 0.485, "#c8252f")


# ---------------------------------------------------------------- cats

def cat_eye(t, at, size, side, iris, slit=True):
    b = turn((0.02, side * 0.32, 0))
    at = np.asarray(at, float)
    put = lambda q: at + b @ np.asarray(q, float) * size
    t.ball(at, np.array((1.06, 1.06, 0.8)) * size, "#1c110d", rot=b, finish="eye")
    t.ball(put((0, 0, 0.07)), np.array((0.92, 0.92, 0.74)) * size, iris, rot=b, finish="eye")
    t.ball(put((0, -0.15, 0.095)), np.array((0.70, 0.56, 0.70)) * size, light(iris, 0.35), rot=b, finish="eye")
    t.ball(put((0, 0.0, 0.13)), np.array((0.34 if slit else 0.52, 0.72 if slit else 0.56, 0.68)) * size, "#0a0605", rot=b, finish="eye")
    t.ball(put((-0.17, 0.2, 0.40)), np.array((0.24, 0.24, 0.12)) * size, "#ffffff", rot=b, finish="glow")
    t.ball(put((0.17, -0.2, 0.41)), np.array((0.1, 0.1, 0.06)) * size, "#fff1dc", rot=b, finish="glow")


def small_nose(t, nose, pink):
    k = Clay(0.007)
    k.ball(nose, (0.125, 0.060, 0.07), pink, 0.02)
    k.ball(np.asarray(nose) - (0, 0.028, 0), (0.055, 0.060, 0.065), pink, 0.03)
    k.skin(t, "skin")


def cat_face(t, head, nose, mouth, eyes, iris, size=0.24, pink="#e58d8c", slit=True, long=0.55, line="#7a4a42"):
    y0 = nose[1]
    small_nose(t, nose, pink)
    trace(t, head, [(0, y0 - 0.05), (0, (y0 + mouth) / 2 - 0.01), (0, mouth)], 0.009, line)
    for s in (-1, 1):
        trace(t, head, [(0, mouth), (s * 0.045, mouth - 0.035), (s * 0.10, mouth - 0.035), (s * 0.15, mouth + 0.005)], [0.010, 0.010, 0.009, 0.004], line)
        cat_eye(t, (s * eyes[0], eyes[1], eyes[2]), size, s, iris, slit)
        for i in range(4):
            root = on(head, s * (0.10 + 0.02 * (i % 2)), mouth + 0.075 - i * 0.022)
            far = root + (s * long, 0.09 - i * 0.065, 0.02 - 0.03 * i)
            t.path([root, (root + far) / 2 + (0, 0.035, 0.05), far], [0.0065, 0.005, 0.0015], "#ffffff", "satin")


def cat(name, origin, k, sculpt, ears, eyes, nose, mouth, iris, main, bib=None, collar="#3f8fd2", long=0.06, cheek=1.6, inner="#f3b1a6", ear=0.066, ear_color=None, chest=0.13, tint=None, slit=True, size=0.24, wide=0.85, neck=0.36, chest_tint=None, ear_tint=None, pink="#e58d8c", yaw=0.4, whisk=0.5, down=0.35, more=None):
    def make(t):
        b = Beast(t, origin, k)
        sculpt(b)
        e, nz = b.p(eyes), b.p(nose)
        for s in (-1, 1):
            b.clay.ball((s * e[0], e[1], e[2] + size * 0.42), (size * 1.12, size * 1.10, size * 0.7), main, 0.03, cut=True)
        if tint:
            b.tint(tint)
        head = b.skin()
        both = [((-x, y, z), (-x2, y2, z2)) for (x, y, z), (x2, y2, z2) in ears] + list(ears)
        if ear_tint:
            b.tint(ear_tint)
        flaps = pointed(b, both, ear, ear_color or main, inner)
        head_fur(t, head, long, e, nz, cheek=cheek, eye_r=size * 0.60, nose_r=0.075, down=down)
        hole = [(tuple(np.array(a) + (0, 0, ear * 0.62)), tuple(np.array(a) + (np.array(c) - np.array(a)) * 0.8 + (0, 0, ear * 0.2))) for a, c in both]
        grow(t, flaps, 13000, ear_fur(b, min(long, 0.05) * 0.9, hole, ear * 0.46), up_ear, 0.22, 0.005, seed=2)
        cat_face(t, head, nz, b.p((0, mouth, 0))[1], e, iris, size, pink, slit, whisk)
        bust(t, main, bib, wide, chest, neck, collar=-0.60 if collar else None, tint=chest_tint)
        if collar:
            leash(t, -0.60, neck * 1.24 + 0.055 + chest * 0.18, collar)
        if more:
            more(t, b)
    ICONS["cat_" + name] = (make, dict(yaw=yaw))


def tabby(stripe, main, along, size=46.0):
    m = hexa(main)

    def of(p, c):
        wave = np.sin(along(p) * size + np.sin(p[:, 1] * 23 + p[:, 0] * 9) * 0.7)
        there = step(wave, 0.35, 0.75) * np.clip(1 - np.abs(c - m).max(1) * 7, 0, 1)
        return blend(c, stripe, there * 0.85)
    return of


def house_cat(name, main, under, stripe, iris, collar):
    rust, coal = "#de8b3e", "#3b3533"

    def sculpt(b):
        b.ball((0, 0.66, 0.29), (0.34, 0.29, 0.29), main)
        for s in (-1, 1):
            b.ball((s * 0.075, 0.62, 0.34), (0.17, 0.16, 0.17), main)
            b.ball((s * 0.026, 0.612, 0.425), (0.075, 0.06, 0.065), under, 0.025)
        b.ball((0, 0.585, 0.4), (0.08, 0.05, 0.07), under, 0.02)
        b.paint((0, 0.6, 0.44), (0.21, 0.13, 0.17), under, 0.18)
        if name == "calico":
            b.paint((0.13, 0.76, 0.3), (0.24, 0.27, 0.34), rust, 0.07, 0.08)
            b.paint((-0.14, 0.77, 0.28), (0.23, 0.26, 0.34), coal, 0.07, 0.08)
        else:
            for x in (-0.048, 0.0, 0.048):
                b.paint((x, 0.775, 0.37), (0.022, 0.1, 0.2), stripe, 0.35)
            for s in (-1, 1):
                for i in range(2):
                    b.paint((s * 0.15, 0.655 - i * 0.045, 0.34), (0.11, 0.02, 0.15), stripe, 0.4, rot=(0, 0, s * 0.25))
    ears_ = None
    body = tabby(stripe, main, lambda p: p[:, 1], 19.0)
    if name == "calico":
        def ears_(p, c):
            plain = np.abs(c - hexa(main)).max(1) < 0.1
            return np.where(plain[:, None], np.where(p[:, :1] > 0, hexa(rust), hexa(coal)), c)
        body = lambda p, c: blend(blend(c, rust, step(fuzz(p * 1.7, 4), 0.56, 0.60) * (p[:, 0] > 0)), coal, step(fuzz(p * 1.9, 9), 0.55, 0.59) * (p[:, 0] < 0.05))
    cat(name, (0, 0.655, 0.29), 2.9, sculpt, [((0.108, 0.745, 0.28), (0.152, 0.90, 0.28))], (0.074, 0.682, 0.383), (0, 0.634, 0.462), 0.602, iris, main, under, collar, ear=0.07, chest_tint=body, ear_tint=ears_)


house_cat("orange", "#e9994a", "#fff1dc", "#c4661f", "#8fc046", "#3f8fd2")
house_cat("gray", "#a2a8b0", "#f3f3f1", "#656b75", "#e8b93a", "#d8432f")
house_cat("calico", "#fbf5ea", "#fffaf2", "#fbf5ea", "#5fa9c9", "#d97fa6")


def _persian(b):
    cream, peach = "#fff3e0", "#eec59a"
    b.ball((0, 0.67, 0.28), (0.42, 0.33, 0.3), cream)
    for s in (-1, 1):
        b.ball((s * 0.125, 0.61, 0.3), (0.22, 0.21, 0.23), cream)
        b.ball((s * 0.03, 0.605, 0.42), (0.085, 0.066, 0.06), cream, 0.022)
    b.ball((0, 0.575, 0.4), (0.085, 0.05, 0.07), cream, 0.02)
    b.paint((0, 0.655, 0.44), (0.16, 0.13, 0.12), peach, 0.6)
    b.paint((0, 0.8, 0.34), (0.2, 0.16, 0.24), peach, 0.6)


def _siamese(b):
    cream, seal = "#f3e4cd", "#4a352e"
    b.ball((0, 0.83, 0.3), (0.28, 0.25, 0.27), cream)
    b.limb((0, 0.79, 0.36), (0, 0.765, 0.455), 0.075, 0.042, seal, 0.05)
    for s in (-1, 1):
        b.ball((s * 0.022, 0.755, 0.45), (0.062, 0.05, 0.055), seal, 0.02)
    b.ball((0, 0.73, 0.425), (0.06, 0.038, 0.06), seal, 0.02)
    b.paint((0, 0.79, 0.43), (0.26, 0.26, 0.24), seal, 0.32)


def _mainecoon(b):
    main, cream, deep = "#a4784c", "#fbeed8", "#4d3322"
    b.ball((0, 0.84, 0.36), (0.36, 0.31, 0.32), main)
    b.limb((0, 0.79, 0.42), (0, 0.775, 0.51), 0.095, 0.07, cream, 0.045)
    for s in (-1, 1):
        b.line([(s * 0.12, 0.8, 0.36), (s * 0.18, 0.74, 0.35), (s * 0.20, 0.69, 0.34)], [0.085, 0.062, 0.03], main, 0.04)
        b.paint((s * 0.2, 0.69, 0.38), (0.15, 0.16, 0.2), cream, 0.35)
        b.ball((s * 0.034, 0.765, 0.515), (0.09, 0.075, 0.08), cream, 0.025)
        for i in range(2):
            b.paint((s * 0.165, 0.84 - i * 0.05, 0.42), (0.12, 0.022, 0.16), deep, 0.4, rot=(0, 0, s * 0.3))
        b.paint((s * 0.085, 0.93, 0.48), (0.09, 0.05, 0.1), cream, 0.4)
    for x in (-0.055, 0.0, 0.055):
        b.paint((x, 0.965, 0.44), (0.026, 0.13, 0.22), deep, 0.35)
    b.ball((0, 0.73, 0.49), (0.1, 0.065, 0.08), cream, 0.02)


def _tufts(t, b):
    rng = np.random.default_rng(4)
    n = 160
    for s in (-1, 1):
        top = b.p((s * 0.170, 1.145, 0.33))
        way = np.array((s * 0.25, 1.0, 0)) + rng.normal(0, 0.10, (n, 3))
        u = np.linspace(0, 1, 5)[None, :, None]
        t.fur.append((top + rng.normal(0, 0.014, (n, 3))[:, None] - (0, 0.04, 0) + way[:, None] * u * 0.24, np.repeat(hexa("#4d3322")[None], n, 0), np.full(n, 0.006)))


def ringed(size, plain=0.62):
    def of(p, c):
        s = spots(p * (1, 1, 0.8), size, 0.52)
        keep = 1 - step(c[:, 2], 0.45, plain)
        ring_ = step(s, 0.02, 0.14) * (1 - step(s, 0.42, 0.55)) * keep
        return blend(blend(c, "#b8662a", step(s, 0.42, 0.6) * keep * 0.85), "#3a2115", ring_)
    return of


def _bengal(b):
    gold, pale, deep = "#e8a94e", "#fff0d4", "#3a2115"
    b.ball((0, 0.75, 0.33), (0.31, 0.27, 0.29), gold)
    for s in (-1, 1):
        b.ball((s * 0.068, 0.71, 0.38), (0.15, 0.14, 0.16), gold)
        b.ball((s * 0.028, 0.7, 0.465), (0.078, 0.062, 0.07), pale, 0.025)
        for i in range(2):
            b.paint((s * 0.135, 0.76 - i * 0.05, 0.39), (0.12, 0.019, 0.16), deep, 0.4, rot=(0, 0, s * 0.3))
    for i in range(4):
        b.paint(((i - 1.5) * 0.045, 0.865, 0.4), (0.021, 0.12, 0.24), deep, 0.35, rot=(0, 0, -(i - 1.5) * 0.12))
    b.ball((0, 0.672, 0.44), (0.08, 0.05, 0.07), pale, 0.02)
    b.paint((0, 0.69, 0.48), (0.2, 0.12, 0.16), pale, 0.18)


cat("persian", (0, 0.655, 0.29), 2.4, _persian, [((0.150, 0.785, 0.27), (0.195, 0.885, 0.28))], (0.090, 0.690, 0.374), (0, 0.650, 0.445), 0.605, "#d9731c", "#fff3e0", None, None, long=0.125, cheek=1.7, ear=0.052, ear_color="#eec59a", chest=0.30, slit=False, size=0.225, wide=1.0, down=0.6, whisk=0.55)
cat("siamese", (0, 0.81, 0.30), 3.35, _siamese, [((0.092, 0.90, 0.28), (0.200, 1.075, 0.28))], (0.066, 0.848, 0.377), (0, 0.778, 0.490), 0.745, "#3e9bf0", "#f3e4cd", None, "#1f5fae", long=0.028, cheek=1.2, inner="#b98078", ear=0.072, ear_color="#4a352e", chest=0.04, size=0.215, wide=0.78, neck=0.30, pink="#8d5a58", chest_tint=lambda p, c: blend(c, "#d6b891", step(-p[:, 2], 0.0, 0.4) * 0.7))
cat("mainecoon", (0, 0.815, 0.36), 2.65, _mainecoon, [((0.118, 0.935, 0.33), (0.170, 1.15, 0.33))], (0.090, 0.876, 0.472), (0, 0.808, 0.570), 0.752, "#b7c83a", "#a4784c", "#fbeed8", None, long=0.095, cheek=1.9, inner="#ecc9ac", ear=0.078, chest=0.30, size=0.235, wide=1.0, neck=0.40, pink="#c56f66", chest_tint=tabby("#4d3322", "#a4784c", lambda p: p[:, 1], 15.0), more=_tufts, whisk=0.6)
cat("bengal", (0, 0.735, 0.33), 3.15, _bengal, [((0.100, 0.835, 0.31), (0.146, 0.975, 0.31))], (0.077, 0.780, 0.420), (0, 0.731, 0.506), 0.690, "#4fc06a", "#e8a94e", "#fff0d4", "#7a2f2a", long=0.030, cheek=1.2, ear=0.066, chest=0.045, inner="#f3b8a0", size=0.25, wide=0.84, neck=0.35, pink="#c96a52", chest_tint=ringed(0.30))


# ---------------------------------------------------------------- llamas

def curls(p, n):
    return np.stack([np.sin(p[:, 1] * 15 + p[:, 2] * 8), -0.4 + np.cos(p[:, 0] * 13), np.sin(p[:, 0] * 12 + p[:, 1] * 10)], 1)


def bell(t, at, k=1.0, color="#eab93c"):
    with t.at(at, None, k):
        t.lathe((0, 0, 0), [(0, 0.12), (0.06, 0.115), (0.09, 0.05), (0.105, -0.05), (0.14, -0.10), (0.13, -0.12), (0, -0.12)], color, finish="gold")
        t.ball((0, -0.13, 0), 0.075, "#8f6417", finish="gold")


def ring_band(t, at, r, lean, color, wide=0.07):
    q = turn((lean, 0, 0))
    t.lathe(at, [(r * 0.95, wide), (r * 1.03, wide * 0.85), (r * 1.045, 0), (r * 1.03, -wide * 0.85), (r * 0.95, -wide)], color, rot=q, finish="cloth")
    return q


def cria(name, wool, curl, face, nose_, collar, trim, fancy, iris="#5a3520"):
    def make(t):
        b = Beast(t, (0, 1.72, 0.62), 1.95, 0.018)
        b.lumps(0.13, 0.036)
        b.limb((0, 1.12, 0.36), (0, 1.7, 0.56), 0.25, 0.165, curl, 0.05, True)
        b.ball((0, 1.10, 0.28), (0.68, 0.40, 0.56), curl, 0.12, woolly=True)
        fleece = b.skin("wool")
        b.ball((0, 1.84, 0.62), (0.35, 0.34, 0.4), face, 0.06)
        b.ball((0, 1.79, 0.82), (0.23, 0.2, 0.32), face, 0.09)
        for s in (-1, 1):
            b.ball((s * 0.149, 1.866, 0.815), (0.10, 0.11, 0.07), face, 0.012, cut=True)
            b.paint((s * 0.13, 1.76, 0.8), (0.12, 0.09, 0.14), "#f6b7a8", 0.4)
            b.ball((s * 0.045, 1.818, 0.985), (0.046, 0.034, 0.05), "#54362c", 0.01, cut=True)
        b.paint((0, 1.835, 0.985), (0.15, 0.085, 0.12), nose_, 0.25)
        head = b.skin()
        b.lumps(0.11, 0.034)
        b.ball((0, 2.03, 0.55), (0.38, 0.28, 0.36), curl, 0.04, woolly=True)
        b.ball((0, 2.02, 0.7), (0.22, 0.2, 0.18), curl, 0.05, woolly=True)
        for s in (-1, 1):
            b.ball((s * 0.155, 1.78, 0.56), (0.19, 0.28, 0.25), curl, 0.06, woolly=True)
        top = b.skin("wool")
        for s in (-1, 1):
            b.line([(s * 0.14, 2.02, 0.53), (s * 0.205, 2.20, 0.51), (s * 0.20, 2.31, 0.525), (s * 0.165, 2.40, 0.55)], [0.05, 0.062, 0.050, 0.014], wool)
            b.ball((s * 0.20, 2.20, 0.575), (0.062, 0.25, 0.07), "#efb0a4", 0.006, cut=True)
        ears = b.skin()
        nose, eyes = b.p((0, 1.84, 0.98)), b.p((0.148, 1.868, 0.772))
        for q, n in ((fleece, 26000), (top, 17000)):
            grow(t, q, n, lambda p: 0.085 + 0 * p[:, 0], curls, 0.3, 0.0075, 0.07, seed=4)
        head_fur(t, head, 0.024, eyes, nose, count=26000, eye_r=0.12, nose_r=0.10, cheek=1.2, thick=0.0045)
        grow(t, ears, 9000, ear_fur(b, 0.03, [((s * 0.17, 2.08, 0.56), (s * 0.18, 2.33, 0.56)) for s in (-1, 1)], 0.032), up_ear, 0.25, 0.0048, seed=2)
        line = "#7a5143" if name != "white" else "#a5766a"
        y = lambda v: b.p((0, v, 0))[1]
        trace(t, head, [(0, y(1.812)), (0, y(1.79)), (0, y(1.772))], 0.010, line)
        for s in (-1, 1):
            trace(t, head, [(0, y(1.772)), (s * 0.05, y(1.757)), (s * 0.12, y(1.757)), (s * 0.185, y(1.778))], [0.011, 0.011, 0.010, 0.005], line)
            eye(t, (s * eyes[0], eyes[1], eyes[2]), 0.235, (0.02, s * 0.42), iris)
            for i in range(3):  # lashes
                a = np.array((s * (eyes[0] + 0.055 + 0.022 * i), eyes[1] + 0.105 - 0.028 * i, eyes[2] + 0.05 - 0.035 * i))
                t.path([a, a + (s * 0.035, 0.030, 0.02), a + (s * 0.055, 0.070, 0.02)], [0.010, 0.007, 0.002], "#2a1a16", "satin")
        at, r = b.p((0, 1.33, 0.44)), 0.258 * b.k
        q = ring_band(t, at, r, 0.3, collar, 0.095)
        for h in (0.085, -0.085):
            t.ring(at + q @ np.array((0, h, 0)), r * 1.02, 0.018, trim, q, "cloth")
        for i in range(22):
            a = i * TAU / 22
            t.ball(at + q @ np.array((math.sin(a) * r * 1.05, 0, math.cos(a) * r * 1.05)), (0.07, 0.07, 0.03), trim if i % 2 else fancy, q @ turn((0, a, 0)), "cloth", 0.6)
        bell(t, at + q @ np.array((0, -0.10, r * 1.08)) - (0, 0.10, 0), 0.85)
        if name != "llama":  # a halter with a tassel at each ear
            t.ring(b.p((0, 1.79, 0.845)), 0.122 * b.k, 0.022, collar, (PI / 2 + 0.1, 0, 0), "cloth")
            for s in (-1, 1):
                t.path([b.p((s * 0.128, 1.79, 0.84)), b.p((s * 0.178, 1.83, 0.74)), b.p((s * 0.215, 1.93, 0.62))], 0.022, collar, "cloth")
                knot = b.p((s * 0.245, 1.95, 0.61))
                t.ball(knot, 0.11, trim, finish="gold")
                t.path([knot, knot - (0, 0.22, 0)], [0.03, 0.06], collar, "wool", soft=False)
                t.ball(b.p((s * 0.13, 1.79, 0.835)), 0.075, trim, finish="gold")
    ICONS[name if name == "llama" else "llama_" + name] = (make, dict(yaw=0.5))


cria("llama", "#ecdcbc", "#f6ead0", "#ecdcbc", "#a87562", "#cf3b32", "#ffc84a", "#2f8f9b")
cria("brown", "#6d3a22", "#7d4527", "#f6e3c4", "#5b3a2e", "#c22f3a", "#e8b34a", "#3fb0a4")
cria("white", "#fdfcfa", "#ffffff", "#fffdf8", "#c98f86", "#2450b0", "#e8b34a", "#8cc4f4")


# ---------------------------------------------------------------- the farm

def forelock(t, head, above, wide, color, count, long, thick=0.006):
    here = (head[0][:, 1] > above) & (np.abs(head[0][:, 0]) < wide)
    pick = here[head[2]].all(1)
    if pick.any():
        paint = head[3] if color is None else head[3] * 0 + hexa(color)
        grow(t, (head[0], head[1], head[2][pick], paint, None), count, lambda p: long + 0 * p[:, 0], lambda p, n: np.stack([p[:, 0], -0.25 + 0 * p[:, 0], 1 + 0 * p[:, 0]], 1), 0.45, thick, seed=6)


@pet(yaw=0.45)
def cow(t):
    white, black, pink = "#f4ede2", "#3a3431", "#f3aea4"
    b = Beast(t, (0, 1.36, 0.83), 2.05, 0.017)
    b.ball((0, 1.42, 0.83), (0.45, 0.44, 0.46), white, 0.08)
    b.ball((0, 1.31, 1.0), (0.32, 0.32, 0.36), white, 0.1)
    for s in (-1, 1):
        b.paint((s * 0.2, 1.47, 0.92), (0.26, 0.36, 0.42), black, 0.07, 0.08)
        b.ball((s * 0.155, 1.452, 1.075), (0.11, 0.11, 0.07), black, 0.012, cut=True)
    for i in range(5):
        b.ball(((i - 2) * 0.045, 1.645 - 0.012 * abs(i - 2), 0.83 + 0.03 * (i % 2)), (0.09, 0.11, 0.14), black, 0.02, (0.5, 0, (i - 2) * -0.25))
    head = b.skin()
    b.ball((0, 1.225, 1.11), (0.37, 0.26, 0.26), pink, 0.05)
    b.ball((0, 1.165, 1.09), (0.26, 0.14, 0.22), pink, 0.05)
    muzzle = b.skin("skin")
    for s in (-1, 1):
        nostril(t, muzzle, b.p((s * 0.085, 1.262, 0)), (0.125, 0.10), "#7a3b39", s * 0.35)
    for s in (-1, 1):
        lean = (0.3, s * 0.25, s * -0.15)
        b.ball((s * 0.34, 1.46, 0.74), (0.32, 0.18, 0.11), black, 0.05, lean)
        b.ball((s * 0.36, 1.452, 0.80), (0.21, 0.09, 0.07), "#eda79d", 0.01, lean, cut=True)
    ears = b.skin()
    for s in (-1, 1):
        t.path([b.p((s * 0.14, 1.60, 0.77)), b.p((s * 0.25, 1.65, 0.77)), b.p((s * 0.315, 1.74, 0.79)), b.p((s * 0.31, 1.83, 0.81))], [0.115, 0.10, 0.07, 0.02], "#e6d2a6", "root")
    eyes, nose = b.p((0.155, 1.45, 1.035)), b.p((0, 1.26, 1.24))
    head_fur(t, head, 0.026, eyes, nose, count=46000, eye_r=0.125, nose_r=0.05, cheek=1.5, thick=0.0048, more=[(b.p((0, 1.21, 1.11)), 0.37)])
    grow(t, ears, 12000, lambda p: 0.035 + 0 * p[:, 0], lambda p, n: np.stack([np.sign(p[:, 0]), -0.3 + 0 * p[:, 0], 0 * p[:, 0]], 1), 0.25, 0.005, seed=2)
    forelock(t, head, b.p((0, 1.60, 0))[1], 9, None, 3500, 0.13)
    for s in (-1, 1):
        trace(t, muzzle, [(0, nose[1] - 0.16), (s * 0.08, nose[1] - 0.205), (s * 0.18, nose[1] - 0.20), (s * 0.28, nose[1] - 0.13)], [0.013, 0.014, 0.012, 0.005], "#a5524d")
        eye(t, (s * eyes[0], eyes[1], eyes[2]), 0.225, (0.02, s * 0.35))
    bust(t, white, None, 0.95, 0.028, neck=0.44, hair=46000, thick=0.0048, tint=lambda p, c: blend(c, black, step(fuzz(p * 1.25, 6), 0.53, 0.55)))
    q = ring_band(t, (0, -0.62, -0.13), 0.55, 0.14, "#8a4c2c")
    bell(t, (0, -0.86, 0.50), 1.25)


@pet(yaw=0.5)
def goat(t):
    milky, tan = "#f8f1e4", "#b77a48"
    b = Beast(t, (0, 1.19, 0.56), 2.75)
    b.ball((0, 1.22, 0.55), (0.32, 0.32, 0.36), tan, 0.06)
    b.ball((0, 1.16, 0.7), (0.23, 0.22, 0.3), milky, 0.08)
    b.ball((0, 1.12, 0.8), (0.21, 0.17, 0.17), milky, 0.05)
    b.paint((0, 1.3, 0.72), (0.13, 0.36, 0.4), milky, 0.12)
    for s in (-1, 1):
        b.ball((s * 0.045, 1.158, 0.892), (0.045, 0.030, 0.04), "#7a4a42", 0.01, cut=True)
        b.ball((s * 0.128, 1.25, 0.705), (0.085, 0.085, 0.06), tan, 0.012, cut=True)
    b.paint((0, 1.152, 0.89), (0.12, 0.07, 0.08), "#e8a598", 0.3)
    head = b.skin()
    for s in (-1, 1):
        b.line([(s * 0.13, 1.25, 0.49), (s * 0.25, 1.23, 0.49), (s * 0.34, 1.12, 0.53)], [0.045, 0.064, 0.026], tan)
        b.ball((s * 0.27, 1.195, 0.545), (0.17, 0.075, 0.05), "#f0b2a2", 0.008, (0, 0, -s * 0.55), cut=True)
    ears = b.skin()
    for s in (-1, 1):  # ridged horns
        q = np.array([(s * 0.068, 1.345, 0.53), (s * 0.085, 1.43, 0.50), (s * 0.115, 1.50, 0.43), (s * 0.145, 1.52, 0.35), (s * 0.165, 1.49, 0.28)])
        line = smooth(np.concatenate([b.p(q), np.array([0.050, 0.044, 0.036, 0.026, 0.010])[:, None] * b.k], 1), 9)
        t.path(line[:, :3], line[:, 3], "#a89373", "root", soft=False)
        for i in range(2, len(line) - 6, 2):
            d = line[i + 1, :3] - line[i - 1, :3]
            d /= np.linalg.norm(d)
            side = np.cross(d, (1, 0, 0))
            side /= np.linalg.norm(side)
            a = np.linspace(0, TAU, 20, endpoint=False)
            t.path(line[i, :3] + (np.cos(a)[:, None] * side + np.sin(a)[:, None] * np.cross(d, side)) * line[i, 3] * 0.97, 0.013, "#c9b594", "root", soft=False, closed=True)
    eyes, nose = b.p((0.128, 1.25, 0.672)), b.p((0, 1.155, 0.895))
    head_fur(t, head, 0.045, eyes, nose, eye_r=0.125, nose_r=0.075, cheek=1.6)
    grow(t, ears, 10000, lambda p: 0.045 + 0 * p[:, 0], lambda p, n: np.stack([np.sign(p[:, 0]), -0.5 + 0 * p[:, 0], 0 * p[:, 0]], 1), 0.25, 0.005, seed=2)
    beard = Clay(0.014)
    chin = b.p((0, 1.06, 0.80))
    beard.limb(chin, chin + (0, -0.12, -0.02), 0.085, 0.05, milky, 0.03)
    beard.skin(t, "satin")
    grow(t, t.parts["satin"][-1], 4500, lambda p: 0.27 + 0 * p[:, 0], hang, 0.12, 0.0062, 0.1, seed=7)
    forelock(t, head, b.p((0, 1.345, 0))[1], 9, None, 3500, 0.15)
    trace(t, head, [(0, nose[1] - 0.04), (0, nose[1] - 0.08), (0, nose[1] - 0.12)], 0.010, "#8a5a4e")
    for s in (-1, 1):
        trace(t, head, [(0, nose[1] - 0.12), (s * 0.07, nose[1] - 0.165), (s * 0.15, nose[1] - 0.165), (s * 0.22, nose[1] - 0.11)], [0.012, 0.012, 0.011, 0.005], "#8a5a4e")
        eye(t, (s * eyes[0], eyes[1], eyes[2]), 0.225, (0.02, s * 0.35), "#8a5a26")
    bust(t, milky, None, 0.9, 0.13, neck=0.34, collar=-0.64, tint=lambda p, c: blend(c, tan, step(fuzz(p * 1.1, 3), 0.53, 0.56)))
    ring_band(t, (0, -0.64, -0.13), 0.475, 0.14, "#3f9a5c")
    bell(t, (0, -0.86, 0.50), 1.1)


@pet(yaw=0.5)
def sheep(t):
    fleece, face = "#f6eedc", "#5b4338"
    b = Beast(t, (0, 1.06, 0.60), 2.45, 0.017)
    b.ball((0, 1.1, 0.6), (0.3, 0.32, 0.32), face)
    b.limb((0, 1.07, 0.68), (0, 0.98, 0.83), 0.115, 0.085, face, 0.05)
    b.paint((0, 0.97, 0.88), (0.20, 0.11, 0.16), "#8a6a5a", 0.4)
    for s in (-1, 1):
        b.ball((s * 0.12, 1.107, 0.755), (0.085, 0.09, 0.055), face, 0.012, cut=True)
        b.ball((s * 0.036, 1.0, 0.918), (0.034, 0.024, 0.03), "#231815", 0.008, cut=True)
    head = b.skin()
    for s in (-1, 1):
        b.line([(s * 0.13, 1.16, 0.55), (s * 0.25, 1.15, 0.55), (s * 0.355, 1.06, 0.57)], [0.038, 0.060, 0.022], face)
        b.ball((s * 0.27, 1.125, 0.60), (0.16, 0.065, 0.045), "#c98f82", 0.008, (0, 0, -s * 0.5), cut=True)
    ears = b.skin()
    b.lumps(0.105, 0.036)
    b.ball((0, 1.245, 0.55), (0.35, 0.22, 0.32), fleece, 0.03, (0.25, 0, 0), True)
    b.ball((0, 1.225, 0.67), (0.2, 0.13, 0.14), fleece, 0.03, (0.4, 0, 0), True)
    b.limb((0, 0.80, 0.42), (0, 1.02, 0.50), 0.25, 0.175, fleece, 0.05, True)
    b.ball((0, 0.70, 0.46), (0.62, 0.42, 0.50), fleece, 0.10, woolly=True)
    grow(t, b.skin("wool"), 34000, lambda p: 0.075 + 0 * p[:, 0], curls, 0.3, 0.0078, 0.06, seed=4)
    eyes, nose = b.p((0.121, 1.107, 0.722)), b.p((0, 0.995, 0.92))
    head_fur(t, head, 0.024, eyes, nose, count=26000, eye_r=0.12, nose_r=0.06, cheek=1.3, thick=0.0045)
    grow(t, ears, 9000, lambda p: 0.028 + 0 * p[:, 0], lambda p, n: np.stack([np.sign(p[:, 0]), -0.5 + 0 * p[:, 0], 0 * p[:, 0]], 1), 0.25, 0.0045, seed=2)
    trace(t, head, [(0, nose[1] - 0.02), (0, nose[1] - 0.06), (0, nose[1] - 0.10)], 0.010, "#2a1b16")
    for s in (-1, 1):
        trace(t, head, [(0, nose[1] - 0.10), (s * 0.06, nose[1] - 0.135), (s * 0.13, nose[1] - 0.13), (s * 0.18, nose[1] - 0.08)], [0.011, 0.011, 0.010, 0.005], "#2a1b16")
        t.ball((s * eyes[0], eyes[1], eyes[2] - 0.012), (0.27, 0.27, 0.19), "#e9d9c4", (0.02, s * 0.4, 0), "satin")
        eye(t, (s * eyes[0], eyes[1], eyes[2] + 0.018), 0.215, (0.02, s * 0.4), "#7a4a26")
    at, r = b.p((0, 0.90, 0.455)), 0.298 * b.k
    q = ring_band(t, at, r, 0.30, "#3f7fae", 0.085)
    bell(t, at + q @ np.array((0, -0.10, r * 1.16)) - (0, 0.10, 0), 1.1)


@pet(yaw=0.42)
def pig(t):
    pink, rose, spot = "#f4b6a9", "#e98f86", "#85615a"
    b = Beast(t, (0, 0.68, 0.52), 1.85, 0.017)
    b.ball((0, 0.68, 0.5), (0.56, 0.56, 0.5), pink, 0.08)
    b.ball((0, 0.6, 0.62), (0.48, 0.38, 0.38), pink, 0.08)
    b.ball((0, 0.52, 0.66), (0.26, 0.16, 0.24), pink, 0.06)
    b.limb((0, 0.63, 0.7), (0, 0.625, 0.87), 0.135, 0.130, rose, 0.03, flat=True)
    for s in (-1, 1):
        b.ball((s * 0.138, 0.755, 0.755), (0.10, 0.10, 0.065), pink, 0.012, cut=True)
        b.paint((s * 0.2, 0.6, 0.72), (0.16, 0.13, 0.2), rose, 0.45)
    b.paint((0.2, 0.8, 0.62), (0.22, 0.24, 0.28), spot, 0.1, 0.08)
    head = b.skin("skin")
    for s in (-1, 1):
        nostril(t, head, b.p((s * 0.050, 0.635, 0)), (0.088, 0.145), "#8c4742", 0)
    for s in (-1, 1):
        b.line([(s * 0.16, 0.87, 0.46), (s * 0.235, 0.985, 0.50), (s * 0.275, 0.98, 0.60), (s * 0.275, 0.87, 0.69)], [0.075, 0.080, 0.062, 0.020], pink)
        b.paint((s * 0.25, 0.93, 0.66), (0.13, 0.20, 0.10), rose, 0.4)
    ears = b.skin("skin")
    eyes, nose = b.p((0.138, 0.757, 0.722)), b.p((0, 0.63, 0.88))
    head_fur(t, head, 0.030, eyes, nose, count=5000, eye_r=0.12, nose_r=0.27, cheek=1.6, thick=0.0035, uneven=0.05)
    grow(t, ears, 1800, lambda p: 0.035 + 0 * p[:, 0], lambda p, n: np.stack([0 * p[:, 0], -0.5 + 0 * p[:, 0], 0.7 + 0 * p[:, 0]], 1), 0.3, 0.0035, seed=2)
    forelock(t, head, b.p((0, 0.94, 0))[1], 0.12, spot, 900, 0.18)
    for s in (-1, 1):
        trace(t, head, [(0, nose[1] - 0.265), (s * 0.10, nose[1] - 0.285), (s * 0.21, nose[1] - 0.265), (s * 0.31, nose[1] - 0.19)], [0.014, 0.015, 0.013, 0.005], "#a85a54")
        eye(t, (s * eyes[0], eyes[1], eyes[2]), 0.205, (0.02, s * 0.35))
    c = Clay(0.022)
    c.limb((0, -0.2, -0.2), (0, -0.7, -0.12), 0.44, 0.50, pink, 0.05)
    c.ball((0, -0.86, -0.06), (1.22, 0.86, 0.96), pink, 0.15)
    c.paint((0.5, -0.8, 0.1), (0.7, 0.8, 0.8), spot, 0.1, None, 0.1)
    c.skin(t, "skin")
    # A checkered neckerchief.
    s, a = np.meshgrid(np.linspace(0, 1, 60), np.linspace(-PI, PI, 200), indexing="ij")
    drop = 0.14 + 0.44 * np.clip(1 - np.abs(a), 0, 1) ** 0.9
    r = 0.535 + 0.035 * np.sin(s * PI) + 0.05 * s
    y = -0.50 - s * drop + 0.05 * np.cos(a)
    line = (np.floor(a * 0.55 / 0.085) % 2 + np.floor(s * drop / 0.085) % 2) / 2
    t.surface(np.stack([np.sin(a) * r, y - 0.14 * np.cos(a) * r, np.cos(a) * r - 0.10 + 0.06 * s], -1), blend("#f6ead6", "#c8362f", line), 0.03, "cloth")


@pet(yaw=0.4)
def bunny(t):
    white, gray = "#fbf5ec", "#b9a79c"
    b = Beast(t, (0, 0.55, 0.27), 3.0)
    b.ball((0, 0.53, 0.27), (0.31, 0.29, 0.31), gray)
    for s in (-1, 1):
        b.ball((s * 0.085, 0.485, 0.32), (0.15, 0.14, 0.17), gray, 0.03)
        b.ball((s * 0.036, 0.485, 0.4), (0.092, 0.08, 0.08), white, 0.02)
        b.ball((s * 0.121, 0.565, 0.40), (0.075, 0.08, 0.055), gray, 0.012, cut=True)
    b.paint((0, 0.55, 0.42), (0.09, 0.24, 0.14), white, 0.3)
    head = b.skin()
    for s in (-1, 1):
        b.line([(s * 0.070, 0.64, 0.23), (s * 0.110, 0.80, 0.19), (s * 0.135, 0.90, 0.16), (s * 0.145, 0.96, 0.14)], [0.042, 0.056, 0.046, 0.016], gray, 0.02)
        b.ball((s * 0.115, 0.80, 0.238), (0.058, 0.25, 0.055), "#f3b1a6", 0.006, (-0.2, 0, -s * 0.17), cut=True)
    ears = b.skin(cell=0.013)
    eyes, nose = b.p((0.121, 0.565, 0.362)), b.p((0, 0.522, 0.448))
    head_fur(t, head, 0.075, eyes, nose, eye_r=0.13, nose_r=0.06, cheek=2.2, down=0.2)
    grow(t, ears, 12000, ear_fur(b, 0.06, [((s * 0.085, 0.68, 0.25), (s * 0.135, 0.90, 0.19)) for s in (-1, 1)], 0.032), up_ear, 0.3, 0.005, seed=2)
    small_nose(t, nose, "#e58d8c")
    m = nose[1] - 0.12
    trace(t, head, [(0, nose[1] - 0.05), (0, m + 0.03), (0, m)], 0.009, "#8a5a4e")
    for s in (-1, 1):
        trace(t, head, [(0, m), (s * 0.045, m - 0.03), (s * 0.10, m - 0.03), (s * 0.14, m + 0.005)], [0.010, 0.010, 0.009, 0.004], "#8a5a4e")
        eye(t, (s * eyes[0], eyes[1], eyes[2]), 0.225, (0.02, s * 0.5))
        for i in range(3):
            root = on(head, s * 0.11, m + 0.07 - i * 0.025)
            t.path([root, root + (s * 0.24, 0.05 - i * 0.03, 0.06), root + (s * 0.46, 0.05 - i * 0.07, 0.02)], [0.006, 0.005, 0.0015], "#ffffff", "satin")
    c = Clay(0.022)  # the famous wool: a white cloud below, tassels on the ears
    c.ball((0, -0.78, -0.08), (1.30, 0.95, 1.05), white, 0.1)
    c.ball((0, -0.45, -0.02), (1.02, 0.62, 0.84), white, 0.1)
    c.skin(t, "satin")
    grow(t, t.parts["satin"][-1], 34000, lambda p: 0.26 + 0 * p[:, 0], lambda p, n: np.stack([p[:, 0] * 0.8, -0.6 + 0 * p[:, 0], 0.4 * p[:, 2]], 1), 0.75, 0.0062, 0.05, seed=3, points=6)
    tip = Clay(0.014)
    for s in (-1, 1):
        tip.ball(b.p((s * 0.146, 0.945, 0.14)), 0.12, white, 0.02)
    tip.skin(t, "satin")
    grow(t, t.parts["satin"][-1], 5000, lambda p: 0.15 + 0 * p[:, 0], up_ear, 0.7, 0.0058, 0.05, seed=8)
    for s in (-1, 1):
        t.ball((s * 0.19, -0.50, 0.62), (0.33, 0.23, 0.13), "#4fa36a", (0, 0, s * 0.3), "cloth")
        t.path([(s * 0.03, -0.54, 0.65), (s * 0.10, -0.68, 0.70), (s * 0.15, -0.82, 0.70)], [0.03, 0.05, 0.055], "#4fa36a", "cloth", flat=((0, 0, 1), 0.4))
    t.ball((0, -0.50, 0.66), (0.14, 0.14, 0.12), "#6bbd85", finish="cloth")


# ---------------------------------------------------------------- horses

def steed(name, base, mane, mark, yaw=0.62):
    sock = "#f5ecdd"

    def make(t):
        b = Beast(t, (0, 1.84, 0.88), 1.95, 0.017)
        b.limb((0, 1.32, 0.46), (0, 1.62, 0.7), 0.25, 0.18, base, 0.06)
        b.limb((0, 1.62, 0.7), (0, 1.88, 0.86), 0.18, 0.135, base, 0.06)
        b.ball((0, 1.30, 0.42), (0.56, 0.34, 0.54), base, 0.12)
        b.ball((0, 1.92, 0.93), (0.31, 0.34, 0.38), base, 0.06)
        b.limb((0, 1.9, 0.98), (0, 1.68, 1.24), 0.135, 0.092, base, 0.06)
        b.ball((0, 1.65, 1.27), (0.21, 0.2, 0.19), dark(base, 0.3), 0.05)
        b.paint((0, 1.88, 1.16), (0.095, 0.44, 0.3), sock, 0.14)
        for s in (-1, 1):
            b.ball((s * 0.095, 1.84, 0.95), (0.14, 0.24, 0.24), base, 0.04)
            b.ball((s * 0.066, 1.685, 1.352), (0.042, 0.05, 0.05), "#1b1110", 0.012, cut=True)
            b.ball((s * 0.150, 1.925, 1.058), (0.075, 0.085, 0.06), base, 0.010, cut=True)
        if mark == "dapples":
            b.tint(lambda p, c: blend(c, "#f2f3f6", step(spots(p, 0.10, 0.42), 0.0, 0.35) * step(1.62 - p[:, 1], 0, 0.15) * 0.8))
        elif mark == "patches":
            b.tint(lambda p, c: blend(c, sock, step(fuzz(p * 2.7, 5), 0.47, 0.50) * step(1.90 - p[:, 1], 0, 0.06)))
        head = b.skin()
        ears = pointed(b, [((s * 0.082, 2.03, 0.86), (s * 0.108, 2.26, 0.875)) for s in (-1, 1)], 0.052, base, "#c99a80")
        eyes, nose = b.p((0.143, 1.925, 1.022)), b.p((0, 1.66, 1.36))
        head_fur(t, head, 0.017, eyes, nose, count=60000, eye_r=0.09, nose_r=0.08, cheek=1.2, thick=0.0042, uneven=0.07)
        grow(t, ears, 8000, ear_fur(b, 0.02, [((s * 0.086, 2.06, 0.90), (s * 0.106, 2.21, 0.885)) for s in (-1, 1)], 0.026), up_ear, 0.2, 0.0042, seed=2)
        near = lambda a: head[0][np.argmin(np.linalg.norm(head[0] - b.p(a), axis=1))]
        for s in (-1, 1):
            eye(t, (s * eyes[0], eyes[1], eyes[2]), 0.18, (0.02, s * 0.75), "#5a3018")
            t.path([near(a) for a in ((s * 0.02, 1.595, 1.352), (s * 0.06, 1.592, 1.33), (s * 0.092, 1.60, 1.28), (s * 0.100, 1.622, 1.22))], [0.010, 0.011, 0.010, 0.005], "#1b1110", "soft")
        # Mane and forelock, hair by hair.
        rng = np.random.default_rng(3)
        n = 9000
        u = rng.random(n)
        low, high = b.p((0, 1.46, 0.40)), b.p((0, 2.09, 0.80))
        root = low + (high - low) * u[:, None]
        root[:, 2] += -0.09 * np.sin(u * PI) - 0.02
        root[:, 1] += 0.06 * np.sin(u * PI) + 0.03
        side = np.where(rng.random(n) < 0.72, 1.0, -1.0)
        root += rng.normal(0, 0.018, (n, 3)) + np.stack([side * 0.035, 0 * u, 0 * u], 1)
        long = 0.62 * rng.uniform(0.7, 1.1, n) * (1 - 0.25 * u)
        s_ = np.linspace(0, 1, 8)[None]
        wave = np.sin(s_ * 5 + u[:, None] * 34) * 0.035 * s_
        wide = b.k * (0.215 - 0.045 * u[:, None])
        x = side[:, None] * (0.03 + wide * np.minimum(1.0, 1.25 * np.sin(np.clip(s_ * 1.9, 0, PI / 2)))) + wave
        y = 0.07 * np.sin(np.clip(s_ * 4, 0, PI)) - long[:, None] * np.clip(s_ - 0.12, 0, 1) ** 1.1
        z = 0.10 * s_ + 0.05 * wave
        line = root[:, None] + np.stack([x + rng.normal(0, 0.012, (n, 1)), y, z + rng.normal(0, 0.02, (n, 1))], -1)
        lock = np.sin(u * 90 + side) * 0.10
        t.fur.append((line, np.clip(hexa(mane) * (1.08 + lock[:, None] + rng.normal(0, 0.07, (n, 1))), 0, 1), np.full(n, 0.0078)))
        n = 2200
        x0 = rng.normal(0, 0.045, n)
        root = b.p((0, 2.09, 0.88)) + np.stack([x0, rng.normal(0, 0.02, n), rng.normal(0, 0.03, n)], 1)
        long = 0.36 * rng.uniform(0.6, 1.1, n)
        x = x0[:, None] * s_ * 1.6 + 0.05 * s_ ** 2
        y = 0.05 * np.sin(np.clip(s_ * 4, 0, PI)) - long[:, None] * s_ ** 1.6
        z = 0.30 * np.sin(np.clip(s_ * 1.9, 0, PI / 2)) + 0.06 * s_
        t.fur.append((root[:, None] + np.stack([x, y, z + 0 * x], -1), np.clip(hexa(mane) * (1.1 + rng.normal(0, 0.08, (n, 1))), 0, 1), np.full(n, 0.0075)))
        crest = Clay(0.02)
        for i in range(8):
            crest.ball(b.p(np.array((0, 1.46, 0.36)) + np.array((0, 0.62, 0.40)) * i / 7), (0.20, 0.26, 0.24), dark(mane, 0.1), 0.05)
        crest.skin(t, "satin")
        strap, r = "#b8372f", 0.131 * b.k  # a red halter with brass rings
        t.lathe(b.p((0, 1.755, 1.155)), [(r * 0.96, 0.045), (r * 1.03, 0.035), (r * 1.04, 0), (r * 1.05, -0.035), (r * 0.98, -0.045)], strap, rot=(-0.85, 0, 0), finish="leather")
        for s in (-1, 1):
            t.path([b.p((s * 0.130, 1.76, 1.13)), b.p((s * 0.172, 1.83, 1.0)), b.p((s * 0.172, 1.93, 0.90)), b.p((s * 0.13, 2.05, 0.83))], 0.030, strap, "leather", flat=((1, 0, 0), 0.5))
            t.ring(b.p((s * 0.139, 1.76, 1.13)), 0.05, 0.016, "#eab93c", (0, 0, PI / 2), "gold")
    ICONS[name] = (make, dict(yaw=yaw))


steed("horse", "#a4602f", "#4a2a1c", "")
steed("horse_chestnut", "#a4602f", "#4a2a1c", "")
steed("horse_black", "#45403e", "#211d1f", "")
steed("horse_gray", "#c4c7cd", "#666b75", "dapples")
steed("horse_golden", "#dfa651", "#f7ead0", "")
steed("horse_pinto", "#8a5632", "#3a241a", "patches")


# ---------------------------------------------------------------- birds

def plumage(t, part, count, long, wide, comb, color=None, where=None, seed=1, detail=0.3, vein=None):
    """Feathers like tiles over a skin."""
    p, n, f, c, _ = part
    rng = np.random.default_rng(seed)
    pool = np.arange(len(p)) if where is None else np.where(where(p))[0]
    chosen, q = [], np.empty((0, 3))
    for i in rng.permutation(pool)[:6000]:  # none too near to another
        if len(chosen) >= count:
            break
        if len(q) == 0 or np.linalg.norm(q - p[i], axis=1).min() > wide * 0.52:
            chosen.append(i)
            q = p[chosen]
    for i, d in zip(chosen, comb(p[chosen], n[chosen])):
        o = n[i] / max(np.linalg.norm(n[i]), 1e-6)
        d = d - o * (d @ o)
        d /= max(np.linalg.norm(d), 1e-6)
        k = rng.uniform(0.88, 1.12)
        shade = np.asarray(c[i] if color is None else hexa(color(p[i])))
        t.leaf(p[i] + o * 0.012, (d + o * 0.16) * long * k, wide * k, np.clip(shade * rng.uniform(0.94, 1.05), 0, 1), up=o, veins=0, bend=0.10, fold=0.10, blunt=0.5, shape=0.8, detail=detail, finish="petal", thick=0.012, vein=vein if vein is not None else light(shade, 0.12))


def fall(p, n):
    return np.stack([p[:, 0] * 0.3, -1 + 0 * p[:, 0], 0.05 - 0.4 * (p[:, 2] < 0)], 1)


@pet(yaw=0.6)
def chicken(t):
    white, red = "#f7f0e4", "#de3029"
    b = Beast(t, (0, 0.72, 0.21), 3.7)
    b.ball((0, 0.76, 0.21), (0.23, 0.22, 0.23), white)
    b.limb((0, 0.5, 0.13), (0, 0.72, 0.2), 0.155, 0.105, white, 0.05)
    b.ball((0, 0.47, 0.08), (0.38, 0.26, 0.42), white, 0.08)
    for s in (-1, 1):
        b.paint((s * 0.1, 0.775, 0.285), (0.10, 0.12, 0.12), "#e8544a", 0.25)
        b.ball((s * 0.092, 0.79, 0.300), (0.055, 0.058, 0.035), "#e8544a", 0.008, cut=True)
    body = b.skin()
    for i in range(5):
        b.ball((0, (0.865, 0.915, 0.935, 0.915, 0.865)[i], 0.292 - i * 0.05), (0.042, (0.10, 0.14, 0.155, 0.14, 0.10)[i], 0.066), red, 0.016, (0.35 - i * 0.22, 0, 0))
    b.ball((0, 0.86, 0.20), (0.045, 0.06, 0.24), red, 0.02)
    for s in (-1, 1):
        b.ball((s * 0.035, 0.645, 0.318), (0.055, 0.12, 0.05), red, 0.01)
    b.skin("skin")
    b.limb((0, 0.752, 0.30), (0, 0.735, 0.40), 0.044, 0.008, "#f4a32c", 0.006)
    b.limb((0, 0.725, 0.30), (0, 0.718, 0.365), 0.032, 0.008, "#e08c1c", 0.004)
    b.skin("ceramic")
    eyes, nose = b.p((0.090, 0.79, 0.283)), b.p((0, 0.74, 0.34))
    free = bare([(np.array((s * eyes[0], eyes[1], eyes[2] + 0.02)), 0.15) for s in (-1, 1)] + [(nose, 0.12)], 0.06)
    grow(t, body, 24000, lambda p: 0.06 * free(p) * step(p[:, 1], -0.40, -0.25), away(nose, 0.5), 0.25, 0.0062, 0.05, seed=1)
    plumage(t, body, 130, 0.30, 0.20, fall, where=lambda p: (p[:, 1] < -0.28) & (p[:, 1] > -1.15), seed=2)
    plumage(t, body, 60, 0.22, 0.12, fall, where=lambda p: (p[:, 1] < -0.10) & (p[:, 1] > -0.42), seed=3)
    for s in (-1, 1):
        eye(t, (s * eyes[0], eyes[1], eyes[2]), 0.20, (0.02, s * 0.75), "#a8561c")


@pet(yaw=0.6)
def duck(t):
    white, bill = "#faf5ea", "#f2a02c"
    b = Beast(t, (0, 0.70, 0.27), 3.6)
    b.ball((0, 0.77, 0.27), (0.23, 0.22, 0.25), white)
    b.limb((0, 0.44, 0.2), (0, 0.7, 0.25), 0.125, 0.082, white, 0.05)
    b.ball((0, 0.42, 0.14), (0.38, 0.26, 0.42), white, 0.08)
    for s in (-1, 1):
        b.paint((s * 0.1, 0.735, 0.33), (0.07, 0.06, 0.09), "#f7b6a0", 0.4)
        b.ball((s * 0.092, 0.80, 0.350), (0.055, 0.058, 0.035), white, 0.008, cut=True)
    body = b.skin()
    b.ball((0, 0.765, 0.39), (0.125, 0.085, 0.12), bill, 0.02)
    b.ball((0, 0.750, 0.47), (0.165, 0.040, 0.18), bill, 0.03, (-0.12, 0, 0))
    b.skin("ceramic")
    b.ball((0, 0.716, 0.44), (0.125, 0.030, 0.17), dark(bill, 0.2), 0.006, (0.14, 0, 0))
    b.skin("ceramic")
    for s in (-1, 1):
        t.ball(b.p((s * 0.030, 0.787, 0.448)), (0.05, 0.03, 0.07), "#9a5a16", finish="satin")
    eyes, nose = b.p((0.090, 0.80, 0.335)), b.p((0, 0.76, 0.42))
    free = bare([(np.array((s * eyes[0], eyes[1], eyes[2] + 0.02)), 0.12) for s in (-1, 1)] + [(nose, 0.22)], 0.06)
    grow(t, body, 34000, lambda p: 0.055 * free(p) * step(p[:, 1], -0.60, -0.45), away(nose, 0.4), 0.25, 0.006, 0.05, seed=1)
    plumage(t, body, 110, 0.30, 0.20, fall, where=lambda p: (p[:, 1] < -0.55) & (p[:, 1] > -1.3), seed=2)
    for i in range(3):
        t.leaf(b.p((0, 0.87, 0.24)), ((i - 1) * 0.10, 0.20, -0.14 - 0.05 * (i % 2)), 0.08, white, up=(0, 0.5, -1), veins=0, bend=-0.2, detail=0.4, finish="petal")
    for s in (-1, 1):
        eye(t, (s * eyes[0], eyes[1], eyes[2]), 0.20, (0.02, s * 0.7), "#7a4a26")
    blue, at, r = "#3f8fd2", b.p((0, 0.585, 0.228)), 0.118 * b.k
    ring_band(t, at, r, 0.2, blue, 0.055)
    front = at + (0, -0.09, r * 1.06)
    for s in (-1, 1):
        t.ball(front + (s * 0.15, 0.01, 0.0), (0.27, 0.19, 0.11), blue, (0, 0, s * 0.25), "cloth")
        t.path([front + (0, -0.02, 0), front + (s * 0.08, -0.15, 0.03), front + (s * 0.12, -0.28, 0.03)], [0.025, 0.045, 0.05], dark(blue, 0.08), "cloth", flat=((0, 0, 1), 0.4))
    t.ball(front + (0, 0, 0.03), (0.12, 0.12, 0.11), light(blue, 0.18), finish="cloth")


def hooked(t, b, top, tip, color, tip_color, k=1.0):
    """A parrot's beak: top is where it starts, tip where its point is."""
    c = Clay(0.010)
    a, z = b.p(top), b.p(tip)
    c.line([a, (a + z) / 2 + (0, 0.05, 0.10), z + (0, 0.09, 0.015), z], [0.185 * k, 0.165 * k, 0.085 * k, 0.012], color, 0.02)
    c.tint = lambda p, q: blend(tip_color, q, step(p[:, 1], z[1], z[1] + 0.16))
    c.skin(t, "ceramic")


@pet(yaw=0.62)
def bird_parrot(t):
    red, blue, yellow = "#e2261f", "#1f62c9", "#ffc928"
    b = Beast(t, (0, 0.585, 0.10), 3.7)
    b.ball((0, 0.62, 0.1), (0.235, 0.24, 0.25), red)
    b.limb((0, 0.42, 0.05), (0, 0.58, 0.09), 0.115, 0.1, red, 0.05)
    b.ball((0, 0.36, 0.03), (0.30, 0.26, 0.29), red, 0.08)
    for s in (-1, 1):
        b.paint((s * 0.095, 0.612, 0.165), (0.10, 0.145, 0.16), "#fdf5ea", 0.12)
        b.ball((s * 0.098, 0.657, 0.180), (0.05, 0.053, 0.032), "#fdf5ea", 0.006, cut=True)
    body = b.skin()
    eyes, nose = b.p((0.095, 0.655, 0.162)), b.p((0, 0.62, 0.24))
    white_ = lambda p: np.minimum.reduce([np.linalg.norm((p - b.p((s * 0.095, 0.612, 0.165))) / (0.20, 0.29, 0.32), axis=1) for s in (-1, 1)])
    free = bare([(nose, 0.17)], 0.06)
    grow(t, body, 28000, lambda p: 0.055 * free(p) * step(white_(p), 0.95, 1.1) * step(p[:, 1], -0.45, -0.3), away(nose, 0.3), 0.25, 0.0062, 0.06, seed=1)
    near = lambda a: body[0][np.argmin(np.linalg.norm(body[0] - b.p(a), axis=1))]
    for s in (-1, 1):  # fine red lines on bare cheeks
        for i in range(4):
            t.path([near((s * x, 0.60 - i * 0.017 + d, z)) for x, d, z in ((0.095, 0, 0.20), (0.108, -0.004, 0.17), (0.112, -0.002, 0.14))], [0.006, 0.008, 0.004], red, "soft")
        eye(t, (s * eyes[0], eyes[1], eyes[2]), 0.18, (0.02, s * 0.85), "#d9a92e")
    hooked(t, b, (0, 0.640, 0.215), (0, 0.515, 0.295), "#fbeed2", "#4a3a34")
    t.ball(b.p((0, 0.555, 0.215)), (0.28, 0.20, 0.27), "#35302f", finish="ceramic")

    def dye(p):
        if abs(p[0]) > 0.36 or p[2] < -0.25:
            return red if p[1] > -0.62 else yellow if p[1] > -0.86 else blue
        return red
    plumage(t, body, 150, 0.27, 0.17, fall, color=dye, where=lambda p: (p[:, 1] < -0.32) & (p[:, 1] > -1.15), seed=2)


@pet(yaw=0.55)
def bird_cockatoo(t):
    white, gold = "#fffcf4", "#ffc91f"
    b = Beast(t, (0, 0.60, 0.08), 3.4)
    b.ball((0, 0.63, 0.08), (0.25, 0.25, 0.26), white)
    b.limb((0, 0.42, 0.04), (0, 0.59, 0.07), 0.125, 0.11, white, 0.05)
    b.ball((0, 0.36, 0.02), (0.32, 0.26, 0.30), white, 0.08)
    for s in (-1, 1):
        b.ball((s * 0.075, 0.585, 0.13), (0.12, 0.13, 0.13), white, 0.02)
        b.paint((s * 0.12, 0.595, 0.12), (0.06, 0.10, 0.12), "#ffe08a", 0.5)
        b.ball((s * 0.098, 0.667, 0.175), (0.052, 0.055, 0.032), white, 0.006, cut=True)
    body = b.skin()
    eyes, nose = b.p((0.093, 0.665, 0.158)), b.p((0, 0.62, 0.22))
    free = bare([(np.array((s * eyes[0], eyes[1], eyes[2] + 0.02)), 0.11) for s in (-1, 1)] + [(nose, 0.17)], 0.06)
    grow(t, body, 30000, lambda p: 0.06 * free(p) * step(p[:, 1], -0.45, -0.3), away(nose, 0.3), 0.28, 0.0062, 0.04, seed=1)
    hooked(t, b, (0, 0.637, 0.195), (0, 0.530, 0.262), "#57525a", "#2b282c", 0.92)
    t.ball(b.p((0, 0.562, 0.20)), (0.22, 0.17, 0.22), "#3b383d", finish="ceramic")
    for i in range(7):  # the open crest
        lean = 0.45 - 1.35 * i / 6
        root = b.p((0, 0.735 - 0.002 * i * i, 0.13 - i * 0.024))
        out = np.array((0, math.cos(lean), math.sin(lean)))
        for s in (-1, 1):
            t.leaf(root + (s * 0.02, 0, 0), out * (0.58 - 0.025 * abs(i - 2.5)) + (s * 0.05, 0, 0.12), 0.17, gold if i % 2 else "#ffd94a", up=(s * 1.0, 0, 0.35), veins=0, bend=0.05, detail=0.6, blunt=0.7, finish="petal")
    for s in (-1, 1):
        eye(t, (s * eyes[0], eyes[1], eyes[2]), 0.185, (0.02, s * 0.75), "#4a2f22")
    plumage(t, body, 140, 0.28, 0.18, fall, where=lambda p: (p[:, 1] < -0.32) & (p[:, 1] > -1.1), seed=2)


@pet(yaw=0.35)
def bird_owl(t):
    brown, cream, deep = "#8c6238", "#f8e8c8", "#4a3120"
    b = Beast(t, (0, 0.585, 0.02), 2.75)
    b.ball((0, 0.6, 0.02), (0.38, 0.3, 0.32), brown)
    b.ball((0, 0.40, 0.0), (0.37, 0.34, 0.33), brown, 0.06)
    b.ball((0, 0.40, 0.06), (0.28, 0.32, 0.26), cream, 0.05)
    for s in (-1, 1):
        b.ball((s * 0.082, 0.605, 0.125), (0.19, 0.21, 0.09), cream, 0.018, (0, s * 0.32, 0))
        b.paint((s * 0.165, 0.6, 0.1), (0.05, 0.27, 0.2), deep, 0.3, rot=(0, 0, s * 0.12))
        b.ball((s * 0.081, 0.612, 0.190), (0.105, 0.105, 0.05), cream, 0.01, cut=True)
    b.paint((0, 0.69, 0.13), (0.06, 0.14, 0.14), deep, 0.3)
    b.tint(lambda p, c: blend(c, "#c99a5e", step(spots(p, 0.055, 0.4), 0.1, 0.4) * (1 - step(c[:, 2], 0.3, 0.55)) * 0.7))
    body = b.skin()
    for s in (-1, 1):
        b.line([(s * 0.10, 0.70, 0.07), (s * 0.165, 0.78, 0.05), (s * 0.215, 0.87, 0.03)], [0.045, 0.032, 0.008], deep, 0.02)
    ears = b.skin()
    eyes = b.p((0.081, 0.612, 0.150))
    free = bare([(np.array((s * eyes[0], eyes[1], eyes[2] + 0.05)), 0.17) for s in (-1, 1)] + [(b.p((0, 0.565, 0.19)), 0.07)], 0.06)

    def ray(p, n):  # around each eye, like a sun
        s = np.sign(p[:, 0:1])
        return p - np.concatenate([s * eyes[0], 0 * s + eyes[1], 0 * s + eyes[2]], 1) + np.array((0, -0.05, 0))
    grow(t, body, 34000, lambda p: 0.085 * free(p) * step(p[:, 1], -0.38, -0.22), ray, 0.25, 0.0062, 0.10, seed=1)
    grow(t, ears, 5000, lambda p: 0.10 + 0 * p[:, 0], up_ear, 0.25, 0.006, 0.12, seed=2)
    for s in (-1, 1):
        cat_eye(t, (s * eyes[0], eyes[1], eyes[2]), 0.285, s * 0.8, "#ffb01f", False)
    hooked(t, b, (0, 0.585, 0.170), (0, 0.525, 0.205), "#4a3830", "#2a1f1a", 0.42)

    def dye(p):
        if abs(p[0]) < 0.34 and p[2] > 0.0:
            return mix(cream, "#e2c491", 0.35 * (math.sin(p[1] * 40) > 0.2))
        return mix("#7a5330", "#5c3f27", 0.5 + 0.5 * math.sin(p[1] * 31 + p[0] * 9))
    plumage(t, body, 150, 0.23, 0.16, fall, color=dye, where=lambda p: (p[:, 1] < -0.28) & (p[:, 1] > -0.95), seed=2, vein="#6a4527")
