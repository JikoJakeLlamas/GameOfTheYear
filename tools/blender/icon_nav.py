"""More pictures for buttons, and the weather."""
from icon_kit import *
import icon_first as first
from icon_first import facing, shuffle
from icon_ui import BRASS, IRON, STEEL, WOOD, PALEWOOD, bush, ear_of_wheat, farmer, house, made, plank, soil_heap, stitches, straw_hat, tiles, window, buckle, wicker

ICONS = {}
F = facing()
TAN = "#d99c6c"


def icon(yaw=0.0, tilt=0.0, roll=0.0, **more):
    def keep(make):
        ICONS[make.__name__.strip("_")] = (make, dict(yaw=yaw, tilt=tilt, roll=roll, **more))
        return make
    return keep


def checked(p, size, a, b, turn_=0.0):
    """Woven squares for shirts, from two colors."""
    x, y = p[:, 0] * math.cos(turn_) - p[:, 1] * math.sin(turn_), p[:, 0] * math.sin(turn_) + p[:, 1] * math.cos(turn_)
    k = (np.floor(x / size) % 2 + np.floor(y / size) % 2) / 2
    return blend(a, b, k)


# ---------------------------------------------------------------- hands and heads

@icon(yaw=-0.25, roll=0.12)
def greet(t):
    c = Clay(0.013)
    c.box((0, 0, 0), (0.80, 0.82, 0.30), TAN, 0.03, soft=0.14)
    c.ball((0, -0.32, 0), (0.70, 0.5, 0.32), TAN, 0.10)
    for i, (x, lean, long, r) in enumerate(((-0.31, 0.20, 0.58, 0.105), (-0.105, 0.06, 0.72, 0.115), (0.105, -0.06, 0.70, 0.115), (0.305, -0.20, 0.54, 0.10))):
        a = np.array((x, 0.30, 0.0))
        d = np.array((-math.sin(lean), math.cos(lean), 0.06))
        c.limb(a, a + d * long, r * 1.06, r * 0.9, TAN, 0.045)
        c.paint(a + d * (long + r * 0.3) + (0, 0, 0.05), (0.2, 0.26, 0.3), mix(TAN, "#e8705a", 0.3), 0.8)
    c.line([(0.24, -0.26, 0.03), (0.50, -0.10, 0.10), (0.66, 0.16, 0.12)], [0.17, 0.135, 0.105], TAN, 0.06)
    c.ball((0.2, -0.2, 0.13), (0.42, 0.46, 0.2), TAN, 0.08)
    c.ball((-0.24, -0.16, 0.12), (0.26, 0.5, 0.16), TAN, 0.08)
    c.paint((0, 0.0, 0.16), (0.6, 0.5, 0.2), mix(TAN, "#e8806a", 0.25), 0.9)
    c.limb((0, -0.4, 0), (0, -0.8, 0), 0.24, 0.23, TAN, 0.06)
    c.skin(t, "face")
    for pts in ([(-0.30, 0.10, 0.165), (-0.05, 0.13, 0.155), (0.22, 0.24, 0.16)], [(-0.32, -0.03, 0.18), (-0.05, 0.0, 0.15), (0.12, 0.09, 0.16)]):
        t.path(pts, [0.004, 0.011, 0.004], mix(TAN, "#8a4a30", 0.55), "satin")
    s = Clay(0.02)
    s.limb((0, -0.72, 0), (0, -1.3, 0), 0.32, 0.38, "#b8382f", 0.02, flat=True)
    s.tint = lambda p, c: checked(p, 0.105, "#a92f28", "#efe0c0", 0.0)
    s.skin(t, "cloth")
    t.tube((0, -0.75, 0), 0.355, 0.35, 0.2, "#c8463a", soft=0.05, finish="cloth")
    t.ball((-0.10, -0.75, 0.345), (0.09, 0.09, 0.04), BRASS, finish="gold")
    for hand in (-1, 1):
        for i in (0, 1):
            r = 0.98 + i * 0.2
            pts = [(hand * math.sin(a) * r * (0.92 if hand < 0 else 1.02), 0.12 + math.cos(a) * r, 0) for a in np.linspace(0.72, 1.12, 6)]
            t.path(pts, [0.02, 0.036, 0.042, 0.042, 0.036, 0.02], "#f2c14e", "satin")


@icon(yaw=0.0, tilt=0.04)
def friends_add(t):
    with t.at((-0.12, 0, 0), (0, 0.18, 0.02)):
        farmer(t, TAN, "#4a2a1a", shirt="#4f8f5a", bib="#8a5a34", ribbon="#3f7fa0")
    with t.at((0.72, -0.72, 0.55)):
        t.tube((0, 0, 0), 0.40, 0.40, 0.18, "#4fa03a", F, 0.06, "ceramic")
        t.ring((0, 0, 0.05), 0.39, 0.055, BRASS, F, "gold")
        for size in ((0.44, 0.13, 0.12), (0.13, 0.44, 0.12)):
            t.box((0, 0, 0.12), size, "#fff6e0", soft=0.045, finish="ceramic")


@icon(yaw=-0.2)
def dress(t):
    t.path([(0, 0.62, 0), (0, 0.84, 0), (0.10, 0.95, 0), (0.05, 1.10, 0), (-0.08, 1.06, 0)], 0.03, STEEL, "metal")
    t.path([(-0.62, 0.36, 0), (-0.3, 0.52, 0), (0, 0.63, 0), (0.3, 0.52, 0), (0.62, 0.36, 0)], 0.06, "#b5793f", "wood")
    side = [(0.17, 0.60), (0.44, 0.50), (0.68, 0.36), (0.98, -0.02), (0.72, -0.22), (0.56, -0.05), (0.57, -0.95)]
    out = [(x, y) for x, y in side] + [(0.3, -0.985), (-0.3, -0.985)] + [(-x, y) for x, y in side[::-1]] + [(-0.09, 0.46), (0, 0.42), (0.09, 0.46)]
    c1, c2 = "#2f7fa8", "#f3e6c8"
    t.plate(smooth(out, 5, True), 0.16, lambda p: checked(p, 0.125, c1, c2), soft=0.07, dome=0.07, wide=0.25, finish="cloth")
    for s in (-1, 1):
        t.plate([(s * 0.0, 0.42), (s * 0.2, 0.63), (s * 0.30, 0.50), (s * 0.14, 0.27)], 0.08, "#256a90", at=(0, 0, 0.13), soft=0.03, finish="cloth")
        t.box((s * 0.83, -0.12, 0), (0.34, 0.12, 0.24), "#256a90", (0, 0, s * 0.72), 0.05, "cloth")
    t.box((0, -0.32, 0.145), (0.11, 1.18, 0.04), "#256a90", soft=0.018, finish="cloth")
    for i in range(5):
        t.ball((0, 0.14 - i * 0.235, 0.17), (0.075, 0.075, 0.04), "#fff3d8", finish="ceramic")
    t.plate(rect(0.30, 0.30, 0.05), 0.06, lambda p: checked(p, 0.125, c1, c2, 0.785), at=(0.32, 0.02, 0.145), soft=0.02, finish="cloth")


# ---------------------------------------------------------------- brass and iron

@icon(yaw=-0.3, tilt=0.05)
def settings(t):
    n, r = 9, 0.76
    out = []
    for i in range(n):
        a = i * TAU / n
        for d, q in ((-0.225, r), (-0.15, 1.0), (0.15, 1.0), (0.225, r)):
            out.append((math.cos(a + d) * q, math.sin(a + d) * q))
    t.plate(out, 0.34, "#f0bd52", soft=0.05, holes=[circle(0.30)], finish="gold")
    t.ring((0, 0, 0.16), 0.60, 0.045, "#ffdc88", F, "gold")
    t.plate(circle(0.52), 0.14, "#d79a34", at=(0, 0, 0.10), soft=0.03, holes=[circle(0.30)], finish="gold")
    t.ring((0, 0, 0.17), 0.34, 0.075, "#ffdc88", F, "gold")
    for i in range(6):
        a = i * TAU / 6 + 0.3
        t.ball((math.cos(a) * 0.47, math.sin(a) * 0.47, 0.165), (0.09, 0.09, 0.06), "#ffe6a6", finish="gold")


@icon(yaw=-0.35, tilt=0.04)
def lock(t):
    t.path([(-0.40, 0.0, 0), (-0.42, 0.42, 0), (-0.28, 0.78, 0), (0, 0.92, 0), (0.28, 0.78, 0), (0.42, 0.42, 0), (0.40, 0.0, 0)], 0.105, STEEL, "metal")
    t.plate(smooth([(-0.66, 0.12), (0, 0.2), (0.66, 0.12), (0.72, -0.35), (0.52, -0.82), (0, -1.0), (-0.52, -0.82), (-0.72, -0.35)], 8, True), 0.42, "#e9b24a", soft=0.10, dome=0.05, wide=0.3, finish="gold")
    t.plate(smooth([(-0.52, 0.02), (0, 0.08), (0.52, 0.02), (0.57, -0.35), (0.40, -0.72), (0, -0.86), (-0.40, -0.72), (-0.57, -0.35)], 8, True), 0.05, "#c9882c", at=(0, 0, 0.245), soft=0.02, finish="gold")
    t.tube((0, -0.28, 0.275), 0.15, 0.15, 0.04, "#2e1f16", F, 0.01, "satin")
    t.plate([(-0.055, 0), (0.055, 0), (0.10, -0.32), (-0.10, -0.32)], 0.04, "#2e1f16", at=(0, -0.34, 0.275), soft=0.012, finish="satin")
    for x, y in ((-0.5, -0.02), (0.5, -0.02), (0, -0.86)):
        t.ball((x, y, 0.24), (0.11, 0.11, 0.08), "#ffe0a0", finish="gold")


@icon(yaw=-0.3, roll=-0.75, tilt=0.05)
def search(t):
    t.ring((0, 0.42, 0), 0.60, 0.095, "#efbb50", F, "gold")
    t.tube((0, 0.42, 0), 0.57, 0.57, 0.05, lambda p: blend("#7cc4e2", "#d9f3fb", step(p[..., 0] * -0.6 + p[..., 2] * -0.8, -0.35, 0.45)), F, 0.02, "ceramic")
    t.path([(-0.36, 0.62, 0.10), (-0.24, 0.76, 0.11), (-0.06, 0.83, 0.11)], [0.015, 0.035, 0.015], "#ffffff", "glow")
    t.tube((0, -0.27, 0), 0.10, 0.115, 0.22, "#efbb50", soft=0.03, finish="gold")
    t.lathe((0, 0, 0), [(0, -0.36), (0.115, -0.37), (0.13, -0.45), (0.115, -0.6), (0.14, -0.9), (0.165, -1.15), (0.13, -1.32), (0, -1.36)], "#9a5a30", finish="wood")


@icon(yaw=-0.3, roll=-0.7)
def edit(t):
    n = 6
    six = circle(0.23, n=n)
    t.more(_pencil(six))


def _pencil(six):
    t = Toy()
    with t.at((0, 0, 0), (PI / 2, 0, 0)):
        t.plate(six, 1.3, lambda p: blend("#f0b02e", "#d98a1c", (np.floor((np.arctan2(p[:, 1], p[:, 0]) / TAU + 1) * 6) % 2)), soft=0.02, finish="satin")
    t.tube((0, 0.72, 0), 0.235, 0.235, 0.18, STEEL, soft=0.02, finish="metal")
    for y in (0.67, 0.77):
        t.ring((0, y, 0), 0.235, 0.02, STEEL, finish="metal")
    t.tube((0, 0.93, 0), 0.22, 0.215, 0.28, "#e2736e", soft=0.08, finish="soft")
    t.lathe((0, 0, 0), [(0.225, -0.64), (0.215, -0.67), (0.13, -0.9), (0.07, -1.06), (0.0, -1.06)], "#ecc58f", finish="wood", sharp=True)
    t.lathe((0, 0, 0), [(0.075, -1.045), (0.03, -1.17), (0.0, -1.19)], "#3a3036", finish="satin", sharp=True)
    return t


@icon(yaw=-0.2)
def check(t):
    pts = [(-0.95, -0.02), (-0.66, 0.26), (-0.30, -0.12), (0.62, 0.86), (0.95, 0.58), (-0.28, -0.74)]
    t.plate(smooth([p for a, b in zip(pts, pts[1:] + pts[:1]) for p in (np.array(a) * 0.93 + np.array(b) * 0.07, np.array(a) * 0.5 + np.array(b) * 0.5, np.array(a) * 0.07 + np.array(b) * 0.93)], 4, True), 0.30, "#58b03a", soft=0.09, dome=0.06, wide=0.16, finish="ceramic")


# ---------------------------------------------------------------- letters and maps

@icon(yaw=-0.25, roll=0.08)
def mail(t):
    w, h = 1.9, 1.24
    paper = "#f3dfb4"
    t.plate(rect(w, h, 0.05), 0.10, lambda p: blend(paper, "#dcbd84", step(fuzz(p * 5), 0.5, 0.8) * 0.4), soft=0.03, finish="bread")
    for s in (-1, 1):
        t.plate([(s * (w / 2 - 0.02), -h / 2 + 0.03), (s * (w / 2 - 0.02), h / 2 - 0.03), (s * 0.12, -0.02)], 0.035, "#ecd3a0", at=(0, 0, 0.06), soft=0.012, finish="bread")
    t.plate([(-w / 2 + 0.03, -h / 2 + 0.02), (w / 2 - 0.03, -h / 2 + 0.02), (0.08, 0.10), (-0.08, 0.10)], 0.035, "#f3dfb4", at=(0, 0, 0.085), soft=0.012, finish="bread")
    t.plate(smooth([(-w / 2 + 0.02, h / 2 - 0.02), (-0.5, 0.18), (-0.12, -0.13), (0, -0.17), (0.12, -0.13), (0.5, 0.18), (w / 2 - 0.02, h / 2 - 0.02), (0, h / 2 - 0.01)], 5, True), 0.045, "#f8e8c4", at=(0, 0, 0.12), rot=(0.05, 0, 0), soft=0.015, finish="bread")
    wax(t, (0, -0.10, 0.16), 1.35, heart_=True)
    t.box((0.62, 0.0, -0.02), (0.05, 0.05, 0.05), paper)


def wax(t, at, size, heart_=False):
    with t.at(at, None, size):
        c = Clay(0.011)
        c.limb((0, 0, 0), (0, 0, 0.05), 0.13, 0.12, "#c62f28", 0.03)
        for i in range(9):
            a = i * TAU / 9
            c.ball((math.cos(a) * 0.17, math.sin(a) * 0.17, 0.02), (0.15, 0.15 + 0.05 * shuffle(i), 0.1), "#c62f28", 0.05)
        c.ball((0, 0, 0.20), (0.29, 0.29, 0.14), "#b52722", 0.012, cut=True)
        c.skin(t, "ceramic")
        t.plate(heart(0.17) if heart_ else star(5, 0.095, 0.045), 0.05, "#d8453a", at=(0, 0, 0.13), soft=0.02, finish="ceramic")


def pin(t, at, size, color="#d3392f", rot=None):
    with t.at(at, rot, size):
        t.lathe((0, 0, 0), [(0, 1.35), (0.18, 1.32), (0.36, 1.16), (0.42, 0.93), (0.36, 0.70), (0.2, 0.42), (0.08, 0.15), (0, 0)], color, finish="ceramic")
        t.ball((0, 0.93, 0.32), (0.36, 0.36, 0.24), "#fff3d8", finish="ceramic")


@icon(yaw=-0.3, tilt=0.55)
def map(t):
    s, v = np.meshgrid(np.linspace(-1, 1, 200), np.linspace(-1, 1, 150), indexing="ij")
    fold = np.abs(((s + 1) * 2) % 2 - 1)
    p = np.stack([s * 1.0, fold * 0.17 - 0.08, v * 0.74], -1)
    n = fuzz(np.stack([s * 3, v * 3, 0 * s], -1), 4)
    c = blend("#8fbf5a", "#78ab4a", step(n, 0.45, 0.6))
    c = blend(c, "#d9bd7a", step(noise(np.stack([s * 2.4, v * 2.4, 0 * s], -1), 9), 0.6, 0.66))
    river = np.abs(v - 0.35 * np.sin(s * 3.2) + 0.25)
    c = blend(c, "#4f9fd0", 1 - step(river, 0.09, 0.115))
    road = np.abs(s - 0.25 * np.sin(v * 3 + 1) - 0.1)
    c = blend(c, "#f3dfb0", 1 - step(road, 0.035, 0.05))
    path = np.hypot(s + 0.55, (v - 0.35))
    c = blend(c, "#c9553f", (1 - step(np.abs(path - 0.2), 0.015, 0.03)) * (np.sin(np.arctan2(v - 0.35, s + 0.55) * 7) > 0))
    c = blend(c, "#f0dcae", step(np.maximum(np.abs(s), np.abs(v)), 0.90, 0.92))
    t.surface(p, c, 0.02, "bread")
    for x, z in ((-0.62, -0.42), (-0.45, -0.5), (0.7, 0.45), (0.55, 0.3)):
        t.lathe((x, 0.02, z), [(0, 0.34), (0.06, 0.24), (0.12, 0.08), (0, 0.06)], "#3f8a3a", finish="leaf")
    pin(t, (0.16, 0.05, 0.10), 1.0, rot=(-0.72, 0, 0))


@icon(yaw=-0.35, tilt=0.05)
def calendar(t):
    t.plate(rect(1.6, 1.62, 0.1), 0.20, "#f6e8c8", soft=0.04, finish="bread", at=(0, -0.05, 0))
    t.plate(rect(1.64, 0.46, 0.1), 0.24, "#c8402f", at=(0, 0.58, 0), soft=0.05, finish="ceramic")
    for x in (-0.45, 0.45):
        t.path([(x, 0.60, 0.13), (x, 0.92, 0.12), (x, 0.96, 0), (x, 0.90, -0.12)], 0.055, STEEL, "metal")
    for i in range(4):
        for j in range(3):
            if (i, j) == (2, 1):
                t.plate(star(5, 0.21, 0.10), 0.06, "#eda928", at=(-0.54 + i * 0.36, 0.13 - j * 0.33, 0.12), soft=0.02, finish="ceramic")
            else:
                t.box((-0.54 + i * 0.36, 0.13 - j * 0.33, 0.105), (0.22, 0.2, 0.04), "#c9a877", soft=0.015, finish="satin")


# ---------------------------------------------------------------- the clock, dice and music

@icon(yaw=-0.3, tilt=0.03)
def clock(t):
    t.tube((0, 0, 0), 0.82, 0.82, 0.42, "#c8402f", F, 0.12, "ceramic")
    t.ring((0, 0, 0.2), 0.76, 0.075, BRASS, F, "gold")
    t.tube((0, 0, 0.19), 0.71, 0.71, 0.06, "#fff3d8", F, 0.01, "ceramic")
    for i in range(12):
        a = i * TAU / 12
        t.box((math.sin(a) * 0.58, math.cos(a) * 0.58, 0.225), (0.055, 0.14 if i % 3 == 0 else 0.07, 0.03), "#5a3a26", (0, 0, -a), 0.012, "satin")
    t.path([(0, 0, 0.26), (-0.24, 0.24, 0.26)], 0.042, "#3a2a22", "satin", soft=False)
    t.path([(0, 0, 0.29), (0.30, 0.36, 0.29)], 0.032, "#3a2a22", "satin", soft=False)
    t.ball((0, 0, 0.29), (0.14, 0.14, 0.08), BRASS, finish="gold")
    for s in (-1, 1):
        with t.at((s * 0.47, 0.84, 0), (0, 0, -s * 0.5)):
            t.lathe((0, 0, 0), [(0, 0.21), (0.16, 0.18), (0.27, 0.06), (0.29, -0.03), (0.0, -0.04)], BRASS, finish="gold")
        t.path([(s * 0.52, -0.62, 0), (s * 0.66, -0.96, 0)], [0.09, 0.055], BRASS, "gold", soft=False)
    t.path([(-0.1, 0.94, 0), (-0.09, 1.1, 0), (0.09, 1.1, 0), (0.1, 0.94, 0)], 0.035, BRASS, "gold")


@icon(yaw=-0.55, tilt=0.18)
def dice(t):
    def die(at, rot, color, dots):
        with t.at(at, rot):
            t.box((0, 0, 0), (1, 1, 1), color, soft=0.16, finish="ceramic")
            grid = {1: [(0, 0)], 2: [(-1, -1), (1, 1)], 3: [(-1, -1), (0, 0), (1, 1)], 4: [(-1, -1), (1, 1), (-1, 1), (1, -1)], 5: [(-1, -1), (1, 1), (-1, 1), (1, -1), (0, 0)], 6: [(-1, -1), (-1, 0), (-1, 1), (1, -1), (1, 0), (1, 1)]}
            for face, axis, side in ((5, 2, 1), (3, 0, 1), (6, 1, 1), (2, 0, -1), (4, 2, -1), (1, 1, -1)):
                for u, v in grid[face]:
                    q, s = np.zeros(3), np.array((0.17, 0.17, 0.17))
                    q[axis], q[(axis + 1) % 3], q[(axis + 2) % 3] = side * 0.495, u * 0.25, v * 0.25
                    s[axis] = 0.04
                    t.ball(q, s, dots, finish="ceramic")
    die((-0.42, 0.18, -0.2), (0.12, 0.25, 0.14), "#cf3f34", "#fff3d8")
    die((0.52, -0.22, 0.42), (0.0, -0.45, -0.05), "#f6ead0", "#7a4128")


@icon(yaw=-0.3, roll=0.05)
def music(t):
    c = "#e9a93a"
    for x, y in ((-0.52, -0.62), (0.52, -0.42)):
        t.ball((x, y, 0), (0.62, 0.46, 0.34), c, (0, 0, 0.45), "gold")
        t.path([(x + 0.25, y + 0.06, 0), (x + 0.25, y + 1.42, 0)], 0.062, c, "gold", soft=False)
    t.plate([(-0.33, 0.56), (0.83, 0.76), (0.83, 1.06), (-0.33, 0.86)], 0.2, c, soft=0.05, finish="gold")


@icon(yaw=-0.35, tilt=0.03)
def sound(t):
    # A brass horn, as on an old gramophone.
    s, a = np.meshgrid(np.linspace(0, 1, 70), np.linspace(0, TAU, 145), indexing="ij")
    r = (0.10 + 0.74 * s ** 2.4) * (1 + 0.045 * np.cos(a * 9) * s ** 2)
    p = np.stack([-0.75 + 1.25 * s, np.cos(a) * r, np.sin(a) * r], -1)
    lines = np.cos(a * 9) ** 8
    with t.at((0, 0, 0), (0, -0.35, 0.2)):
        t.surface(p, blend("#efb548", "#ffe3a0", lines * 0.6), 0.035, "gold", back=blend("#d3922f", "#b87324", 1 - s))
        q = np.linspace(0, TAU, 145)[:-1]
        k = 0.84 * (1 + 0.045 * np.cos(q * 9))
        t.path(np.stack([np.full(144, 0.5), np.cos(q) * k, np.sin(q) * k], 1), 0.04, "#ffdc88", "gold", soft=False, closed=True)
        t.tube((-0.80, 0, 0), 0.15, 0.15, 0.2, "#8d4f2a", (0, 0, PI / 2), 0.03, "wood")
    for i in range(3):
        r = 0.32 + i * 0.27
        t.path([(0.62 + math.cos(b) * r, 0.18 + math.sin(b) * r, 0.3) for b in np.linspace(-0.62, 0.78, 9)], [0.02] + [0.05] * 7 + [0.02], "#5fb3d9", "ceramic")


# ---------------------------------------------------------------- the house, land and garden

@icon(yaw=0.42, tilt=0.03)
def logout(t):
    t.box((0, 0, -0.05), (1.10, 1.86, 0.1), "#4a3222", soft=0.02, finish="wood")
    t.box((0, 0.02, -0.02), (0.92, 1.72, 0.12), "#ffe2a0", soft=0.02, finish="lit")
    for s in (-1, 1):
        plank(t, (s * 0.52, 0, 0.02), (0.15, 1.9, 0.24), "#a9713f")
    plank(t, (0, 0.93, 0.02), (1.28, 0.17, 0.27), "#b57e45")
    plank(t, (0, -0.95, 0.08), (1.28, 0.1, 0.42), "#8f7f6c")
    with t.at((-0.44, 0, 0.1), (0, -1.0, 0)):
        for i in range(4):
            plank(t, (0.115 + i * 0.22, 0, 0), (0.212, 1.7, 0.09), mix("#3f7d8c", "#5398a6", shuffle(i)))
        for y in (0.5, -0.5):
            t.box((0.44, y, 0.055), (0.8, 0.09, 0.04), IRON, soft=0.015, finish="metal")
        t.ball((0.78, -0.05, 0.09), 0.12, BRASS, finish="gold")
    with t.at((0.42, -0.12, 0.45), (0, -0.42, 0)):
        t.plate(smooth([(-0.42, 0.13), (0.1, 0.13), (0.1, 0.33), (0.55, 0.0), (0.1, -0.33), (0.1, -0.13), (-0.42, -0.13)], 1, True), 0.17, "#e9962c", soft=0.055, finish="ceramic")


def turf(t, w, d, tall=0.34, top="#6fae3c"):
    c = Clay(0.02)
    c.box((0, 0, 0), (w, tall, d), top, 0.02, soft=0.07)
    c.tint = lambda p, _: blend(blend("#7d4f2f", "#5f3a22", fuzz(p * 8)), blend(top, dark(top, 0.2), fuzz(p * 5)), step(p[:, 1] + 0.03 * np.sin(p[:, 0] * 21) + 0.03 * np.sin(p[:, 2] * 19), tall * 0.12, tall * 0.2))
    c.skin(t, "earth")


@icon(yaw=-0.6, tilt=0.2)
def land(t):
    turf(t, 1.7, 1.7)
    for side in range(4):
        with t.at((0, 0.17, 0), (0, side * PI / 2, 0)):
            for i in range(4):
                x = -0.75 + i * 0.5
                if i < 3 or True:
                    plank(t, (x, 0.17, 0.75), (0.10, 0.46, 0.10), "#b9814a")
            for y in (0.13, 0.29):
                plank(t, (0, y, 0.76), (1.5, 0.085, 0.045), "#cf9a5c")
    t.path([(0, 0.1, 0), (0.0, 0.72, 0)], [0.05, 0.035], WOOD, "wood", soft=False)
    t.box((0, 0.66, 0.05), (0.72, 0.4, 0.07), "#d9a866", soft=0.02, finish="wood")
    t.plate(star(5, 0.15, 0.075), 0.05, "#d3392f", at=(0, 0.66, 0.10), soft=0.02, finish="ceramic")
    for i, (x, z) in enumerate(((-0.5, 0.4), (0.45, -0.3), (0.48, 0.45), (-0.45, -0.4))):
        for k in range(6):
            a = k * 1.05 + i
            t.leaf((x, 0.17, z), (math.cos(a) * 0.09, 0.2, math.sin(a) * 0.09), 0.05, "#7fbf45", veins=0, detail=0.25)


def flower(t, at, size, color, heart_="#f0b02e", up=(0, 0.3, 1), petals=8):
    at, up = np.asarray(at, float), np.asarray(up, float)
    up = up / np.linalg.norm(up)
    x = np.cross((0, 1, 0), up)
    x = x / np.linalg.norm(x) if np.linalg.norm(x) > 0.1 else np.array((1.0, 0, 0))
    y = np.cross(up, x)
    for i in range(petals):
        a = i * TAU / petals
        d = x * math.cos(a) + y * math.sin(a)
        t.leaf(at + d * size * 0.12, d * size * 0.42 + up * size * 0.06, size * 0.30, mix(color, light(color, 0.25), i % 2), up=up, veins=0, bend=0.12, fold=0.15, blunt=0.55, detail=0.35, finish="leaf", vein=light(color, 0.4))
    t.ball(at + up * size * 0.05, np.array((0.30, 0.30, 0.30)) * size, heart_, finish="earth")


@icon(tilt=0.06)
def decorate(t):
    t.lathe((0, -0.55, 0), [(0, 0.40), (0.50, 0.40), (0.545, 0.44), (0.60, 0.42), (0.61, 0.32), (0.60, 0.22), (0.53, 0.18), (0.50, 0.0), (0.42, -0.36), (0.38, -0.42), (0, -0.42)], "#c4663c", finish="clay")
    t.ring((0, -0.5, 0), 0.505, 0.022, "#f0dcae", finish="clay")
    t.ball((0, -0.17, 0), (1.0, 0.24, 1.0), "#5f3a22", finish="earth")
    bush(t, (0, 0.25, 0), (1.35, 0.85, 1.1), "#5fa03a", leaves=90)
    for i, (x, y, z, s, c) in enumerate(((-0.42, 0.42, 0.42, 0.52, "#e25a86"), (0.36, 0.30, 0.52, 0.50, "#f2f0e6"), (0.02, 0.74, 0.30, 0.54, "#e8a02c"), (-0.10, 0.12, 0.62, 0.42, "#8a5fc9"), (0.56, 0.66, 0.10, 0.44, "#e25a86"), (-0.62, 0.12, 0.25, 0.40, "#f2f0e6"))):
        flower(t, (x, y, z), s, c, up=(x * 0.6, 0.35, 1))


@icon(yaw=-0.3, tilt=0.03)
def vet(t):
    # A doctor's bag with a cross, and a paw print.
    t.plate(smooth([(-0.92, -0.62), (-0.96, 0.1), (-0.72, 0.52), (0, 0.6), (0.72, 0.52), (0.96, 0.1), (0.92, -0.62), (0, -0.68)], 8, True), 0.76, "#b5432f", soft=0.14, finish="leather")
    t.path([(-0.70, 0.55, 0), (0, 0.64, 0), (0.70, 0.55, 0)], 0.085, BRASS, "gold")
    t.path([(-0.34, 0.60, 0), (-0.32, 0.90, 0), (0, 1.0, 0), (0.32, 0.90, 0), (0.34, 0.60, 0)], 0.075, "#7a3524", "leather")
    for x in (-0.12, 0.12):
        t.ball((x, 0.70, 0.02), 0.12, BRASS, finish="gold")
    t.tube((0, -0.06, 0.38), 0.46, 0.46, 0.07, "#f8ecd2", F, 0.025, "ceramic")
    for size in ((0.58, 0.19, 0.07), (0.19, 0.58, 0.07)):
        t.box((0, -0.06, 0.43), size, "#d3392f", soft=0.025, finish="ceramic")
    for s in (-1, 1):
        stitches(t, [(s * 0.80, -0.5, 0.36), (s * 0.84, 0.05, 0.36), (s * 0.66, 0.40, 0.36)])
        t.box((s * 0.62, -0.68, 0), (0.12, 0.08, 0.6), BRASS, finish="gold")


@icon(yaw=-0.35, tilt=0.16)
def paint(t):
    # A tin of paint, its brush laid across.
    s = 0.62
    t.lathe((0, 0, 0), [(s, 0.52), (s + 0.035, 0.50), (s + 0.035, 0.44), (s, 0.42), (s, -0.60), (s + 0.03, -0.63), (s + 0.03, -0.68), (0, -0.70)], STEEL, finish="metal", sharp=True)
    t.ring((0, 0.52, 0), s - 0.01, 0.035, STEEL, finish="metal")
    t.tube((0, 0.44, 0), s - 0.04, s - 0.04, 0.1, "#e0503c", finish="ceramic", soft=0.02)
    v, u = np.meshgrid(np.linspace(-1.5, 1.7, 160), np.linspace(-1, 1, 60), indexing="ij")
    p = np.stack([np.sin(v) * (s + 0.012), -0.10 + u * 0.36, np.cos(v) * (s + 0.012)], -1)
    h = np.clip((u + 0.72) / 1.44, 0, 1)
    c = blend("#f6ead0", "#e0503c", step(0.46 * np.sqrt(h) * (1 - h) - np.abs(v) * s, -0.004, 0.008))
    t.surface(p, c, 0.012, "satin")
    drip = Clay(0.013)
    for a, low in ((-0.75, -0.05), (-0.5, 0.2), (-0.95, 0.24), (0.9, 0.12)):
        drip.limb((math.sin(a) * s * 1.03, 0.50, math.cos(a) * s * 1.03), (math.sin(a) * s * 1.05, low, math.cos(a) * s * 1.05), 0.065, 0.075, "#e0503c", 0.05)
    drip.skin(t, "ceramic")
    t.path([(-s - 0.02, 0.36, 0), (-0.70, 0.70, 0.12), (0, 1.02, 0.18), (0.70, 0.70, 0.12), (s + 0.02, 0.36, 0)], 0.022, STEEL, "metal")
    with t.at((0.30, 0.66, 0.18), (0.25, 0, -0.95), 0.92):
        t.plate(smooth([(-0.10, 0.12), (-0.085, 0.45), (-0.055, 0.75), (-0.10, 1.05), (0, 1.2), (0.10, 1.05), (0.055, 0.75), (0.085, 0.45), (0.10, 0.12)], 6, True), 0.12, "#c98f52", soft=0.05, finish="wood")
        t.box((0, 0.02, 0), (0.46, 0.27, 0.19), STEEL, soft=0.03, finish="metal")
        b = Clay(0.013)
        b.box((0, -0.26, 0), (0.44, 0.42, 0.15), "#e8cf9a", 0.02, soft=0.06)
        b.paint((0, -0.50, 0), (0.7, 0.42, 0.5), "#e0503c", 0.12, ragged=0.12)
        b.skin(t, "hairy")


@icon(yaw=-0.28, tilt=0.1)
def move(t):
    # Four carved arrows around a brass stud.
    arrow = smooth([(-0.12, 0.18), (-0.12, 0.52), (-0.33, 0.52), (0, 0.98), (0.33, 0.52), (0.12, 0.52), (0.12, 0.18)], 1, True)
    for i in range(4):
        with t.at((0, 0, 0), (0, 0, i * PI / 2)):
            t.plate(arrow, 0.22, "#3f8fb8" if i % 2 else "#e39a2e", soft=0.06, finish="ceramic")
    t.tube((0, 0, 0), 0.27, 0.27, 0.28, "#b5793f", F, 0.05, "wood")
    t.ball((0, 0, 0.14), (0.32, 0.32, 0.16), BRASS, finish="gold")


# ---------------------------------------------------------------- riches

def cup(t, metal, shade, badge=None, badge_color="#d3392f", wood="#7a4a28"):
    t.lathe((0, 0, 0), [(0.0, 0.52), (0.48, 0.56), (0.55, 0.88), (0.60, 0.92), (0.62, 0.88), (0.60, 0.60), (0.52, 0.25), (0.34, 0.0), (0.14, -0.14), (0.085, -0.24), (0.10, -0.34), (0.16, -0.40), (0.085, -0.46), (0.13, -0.56), (0.32, -0.63), (0.33, -0.68), (0, -0.70)], metal, finish="gold")
    for s in (-1, 1):
        t.path([(s * 0.57, 0.74, 0), (s * 0.82, 0.80, 0), (s * 0.95, 0.60, 0), (s * 0.80, 0.30, 0), (s * 0.44, 0.13, 0)], [0.05, 0.062, 0.066, 0.055, 0.045], metal, "gold")
    t.tube((0, -0.76, 0), 0.44, 0.40, 0.16, wood, soft=0.03, finish="wood")
    t.tube((0, -0.91, 0), 0.52, 0.50, 0.15, dark(wood, 0.15), soft=0.03, finish="wood")
    t.plate(rect(0.44, 0.13, 0.03), 0.04, metal, at=(0, -0.80, 0.42), rot=(-0.2, 0, 0), soft=0.012, finish="gold")
    if badge == "star":
        t.plate(star(5, 0.27, 0.135), 0.07, shade, at=(0, 0.46, 0.56), rot=(0.1, 0, 0), soft=0.025, dome=0.04, wide=0.1, finish="gold")


@icon(yaw=-0.25, tilt=0.06)
def trophy(t):
    cup(t, "#f7c04a", "#fff0b8", "star")


def small_coin(t, at, rot, r=0.24):
    with t.at(at, rot, r):
        t.tube((0, 0, 0), 1, 1, 0.26, "#f5bd48", soft=0.08, finish="gold")
        t.ring((0, 0.12, 0), 0.82, 0.07, "#ffdc86", finish="gold")
        t.plate(star(5, 0.5, 0.25), 0.12, "#ffeaa8", at=(0, 0.12, 0), rot=(-PI / 2, 0, 0), soft=0.03, finish="gold", cell=0.03)


@icon(yaw=-0.2, tilt=0.12)
def bag_money(t):
    c = Clay(0.017)
    sack = "#c98f4e"
    c.ball((0, -0.28, 0), (1.46, 1.18, 1.18), sack, 0.05)
    c.ball((0, 0.05, 0), (1.10, 0.9, 0.92), sack, 0.2)
    c.limb((0, 0.3, 0), (0, 0.56, 0), 0.36, 0.23, sack, 0.12)
    for i in range(9):
        a = i * TAU / 9
        c.limb((math.cos(a) * 0.16, 0.60, math.sin(a) * 0.14), (math.cos(a) * 0.42, 0.90 + 0.05 * math.sin(i * 2.3), math.sin(a) * 0.34), 0.10, 0.085, light(sack, 0.08), 0.05)
    c.clip = ((-3, -0.80, -3), (3, 3, 3))
    c.skin(t, "cloth")
    t.ring((0, 0.58, 0), 0.245, 0.055, "#a83a2c", finish="cloth")
    t.path([(0.1, 0.56, 0.26), (0.22, 0.40, 0.46), (0.30, 0.22, 0.52)], 0.04, "#a83a2c", "cloth")
    t.path([(0.06, 0.56, 0.27), (0.02, 0.40, 0.46), (0.05, 0.24, 0.55)], 0.04, "#a83a2c", "cloth")
    t.plate(star(5, 0.31, 0.155), 0.08, "#f7c04a", at=(-0.10, -0.25, 0.585), rot=(-0.08, -0.12, 0), soft=0.03, dome=0.04, wide=0.1, finish="gold")
    for at, rot in (((0.62, -0.72, 0.48), (0, 0.4, 0)), ((0.66, -0.655, 0.46), (0.05, 1.0, 0.05)), ((0.60, -0.59, 0.50), (0, 2.0, -0.04)), ((0.24, -0.72, 0.68), (0, 1.4, 0)), ((-0.62, -0.60, 0.52), (1.15, 0.2, 0.35)), ((-0.30, -0.73, 0.72), (0, 0.3, 0))):
        small_coin(t, at, rot)


@icon(yaw=-0.45, tilt=0.12)
def bank(t):
    stone, warm = "#e9d9b6", "#d3b888"
    for i in range(3):
        t.box((0, -0.72 + i * 0.09, 0.05 - i * 0.03), (1.95 - i * 0.14, 0.1, 1.35 - i * 0.12), warm, soft=0.02, finish="stone")
    t.box((0, -0.02, -0.08), (1.40, 1.0, 0.85), stone, soft=0.02, finish="clay")
    for i in range(4):
        x = -0.66 + i * 0.44
        t.lathe((x, 0, 0.42), [(0.125, 0.44), (0.125, 0.38), (0.092, 0.35), (0.10, -0.38), (0.125, -0.42), (0.125, -0.5), (0, -0.5)], "#f3e6c8", finish="clay", sharp=True)
    t.box((0, 0.49, 0.0), (1.75, 0.13, 1.14), warm, soft=0.025, finish="stone")
    t.plate([(-0.92, 0), (0.92, 0), (0, 0.48)], 1.12, "#c05a3a", at=(0, 0.55, 0), soft=0.03, finish="clay")
    t.plate([(-0.70, 0.05), (0.70, 0.05), (0, 0.40)], 0.05, stone, at=(0, 0.57, 0.56), soft=0.015, finish="clay")
    small_coin(t, (0, 0.74, 0.60), (PI / 2, 0, 0), 0.13)
    t.box((0, -0.18, 0.36), (0.36, 0.66, 0.06), "#7a4a28", soft=0.015, finish="wood")
    t.ball((0.1, -0.2, 0.41), 0.06, BRASS, finish="gold")
    for x in (-0.44, 0.44):
        t.box((x, 0.0, 0.36), (0.22, 0.4, 0.05), "#ffe0a0", soft=0.015, finish="lit")


@icon(yaw=-0.15, roll=-0.5)
def leaf(t):
    t.leaf((0, -0.75, 0), (0, 1.7, 0), 1.05, "#62ad38", up=(0, 0, 1), bend=0.08, fold=0.22, veins=7, shape=0.85, blunt=0.75, detail=1.6, thick=0.05)
    t.path([(0, -0.72, 0.0), (0.02, -0.95, -0.02), (0.08, -1.12, -0.04)], [0.035, 0.045, 0.06], "#86b84e", "leaf")


@icon(yaw=-0.25)
def gem_star(t):
    pts = star(5, 1.0, 0.54)
    t.plate(pts, 0.34, "#f0b440", soft=0.08, finish="gold")
    inner = star(5, 0.80, 0.42)
    n = len(inner)
    for i in range(n):
        a, b = inner[i], inner[(i + 1) % n]
        q = np.array([[*a, 0.16], [*b, 0.16], [0, 0, 0.42]])
        m = np.cross(q[1] - q[0], q[2] - q[0])
        q = np.concatenate([q, q[2:]])
        t.add(q, np.repeat(m[None], 4, 0), np.array([[0, 1, 2, 3]]), ("#3f9fd9", "#6fc3ee")[i % 2], "gem")


# ---------------------------------------------------------------- work and doors

@icon(yaw=-0.35, tilt=0.06)
def work(t):
    t.plate(rect(1.86, 1.18, 0.16), 0.52, "#b5713c", at=(0, -0.12, 0), soft=0.10, finish="leather")
    t.plate(smooth([(-0.94, 0.48), (0.94, 0.48), (0.94, 0.0), (0.5, -0.16), (0, -0.2), (-0.5, -0.16), (-0.94, 0.0)], 5, True), 0.10, "#955528", at=(0, 0, 0.25), soft=0.04, finish="leather")
    stitches(t, [(-0.86, 0.36, 0.31), (-0.86, 0.04, 0.31), (-0.46, -0.09, 0.31), (0, -0.13, 0.31), (0.46, -0.09, 0.31), (0.86, 0.04, 0.31), (0.86, 0.36, 0.31)])
    t.path([(-0.34, 0.46, 0), (-0.32, 0.76, 0), (-0.2, 0.84, 0), (0.2, 0.84, 0), (0.32, 0.76, 0), (0.34, 0.46, 0)], 0.075, "#6f3d22", "leather")
    t.plate(rect(0.34, 0.30, 0.06), 0.10, BRASS, at=(0, -0.16, 0.32), soft=0.03, finish="gold")
    t.ball((0, -0.18, 0.375), (0.1, 0.1, 0.03), "#6a4420", finish="satin")
    for x in (-0.34, 0.34):
        t.ring((x, 0.47, 0), 0.07, 0.03, BRASS, F, "gold")
    for sx in (-1, 1):
        for sy in (-1, 1):
            t.box((sx * 0.86, -0.12 + sy * 0.52, 0), (0.2, 0.2, 0.56), BRASS, soft=0.05, finish="gold")


@icon(yaw=-0.4, tilt=0.03)
def outside(t):
    t.box((0, 0.0, -0.12), (0.98, 1.72, 0.06), "#9fd6ee", soft=0.01, finish="lit")
    c = Clay(0.016)
    c.ball((-0.25, -0.72, -0.05), (1.1, 0.6, 0.12), "#6fb03e", 0.02)
    c.ball((0.35, -0.8, -0.03), (0.9, 0.7, 0.12), "#8cc453", 0.02)
    c.clip = ((-0.5, -0.86, -1), (0.5, 0.9, 1))
    c.skin(t, "leaf")
    t.ball((0.22, 0.45, -0.07), (0.32, 0.32, 0.06), "#ffd75a", finish="glow")
    for s in (-1, 1):
        plank(t, (s * 0.55, 0, 0), (0.16, 1.9, 0.26), "#b57e45")
    plank(t, (0, 0.94, 0), (1.34, 0.18, 0.30), "#c98f52")
    plank(t, (0, -0.95, 0.12), (1.34, 0.12, 0.5), "#a39583")
    with t.at((0.47, 0, 0.1), (0, 1.05, 0)):
        for i in range(4):
            plank(t, (-0.12 - i * 0.225, 0, 0), (0.217, 1.7, 0.09), mix("#c0472f", "#d8604a", shuffle(i)))
        for y in (0.5, -0.5):
            t.box((-0.45, y, 0.055), (0.82, 0.09, 0.04), IRON, soft=0.015, finish="metal")
        t.ball((-0.80, -0.05, 0.09), 0.13, BRASS, finish="gold")


@icon(yaw=-0.25)
def remove(t):
    a, b = 1.0, 0.24
    q = [turned for i in range(4) for turned in [(np.array([[math.cos(i * PI / 2 + PI / 4), -math.sin(i * PI / 2 + PI / 4)], [math.sin(i * PI / 2 + PI / 4), math.cos(i * PI / 2 + PI / 4)]]) @ np.array(p)) for p in ((a - 0.10, -b), (a - 0.03, -b + 0.03), (a, -b + 0.10), (a, b - 0.10), (a - 0.03, b - 0.03), (a - 0.10, b), (b + 0.04, b), (b, b + 0.04))]]
    t.plate(q, 0.32, "#d5382e", soft=0.09, dome=0.05, wide=0.2, finish="ceramic")


# ---------------------------------------------------------------- weather

def cloud(t, at=(0, 0, 0), size=1.0, color="#f6f3ec", under="#b9cbe0"):
    with t.at(at, None, size):
        c = Clay(0.02)
        for x, y, z, r in ((0, 0.12, 0, 1.0), (-0.52, -0.05, 0.05, 0.74), (0.55, -0.02, 0.02, 0.80), (-0.20, 0.26, 0.10, 0.70), (0.30, 0.30, -0.05, 0.66), (-0.86, -0.20, 0, 0.44), (0.92, -0.18, 0, 0.46), (0.10, -0.12, 0.25, 0.74), (-0.42, -0.18, 0.24, 0.54), (0.52, -0.18, 0.22, 0.54)):
            c.ball((x, y, z), r, color, 0.045)
        c.clip = None
        c.box((0, -0.62, 0), (4, 0.5, 3), color, 0.10, soft=0.01, cut=True)
        c.tint = lambda p, k: blend(under, color, step(p[:, 1], -0.36, 0.30))
        c.skin(t, "cloud")


@icon(tilt=0.02)
def cloudy(t):
    with t.at((0.42, 0.40, -0.55), None, 0.74):
        _sun(t)
    cloud(t, (-0.05, -0.1, 0), 1.0)


def _sun(t):
    from icon_ui import ICONS as ui
    ui["sunny"][0](t)


def drop(t, at, size, lean=0.0, color="#4aa3e0"):
    t.lathe(at, np.array([(0, 0.62), (0.05, 0.50), (0.14, 0.26), (0.225, 0.02), (0.2, -0.14), (0.10, -0.235), (0, -0.25)]) * size, color, (0, 0, lean), "gem")


@icon()
def rain(t):
    cloud(t, (0, 0.42, 0), 1.0, "#dfe6ee", "#8fa6c2")
    for i, (x, y) in enumerate(((-0.62, -0.32), (-0.20, -0.52), (0.24, -0.30), (0.64, -0.54), (-0.42, -0.92), (0.06, -1.0), (0.46, -0.96))):
        drop(t, (x, y, 0.1), 0.52, -0.12)


@icon()
def storm(t):
    cloud(t, (0, 0.42, 0), 1.0, "#8d9ab0", "#566680")
    toy = Toy()
    first.ICONS["energy"][0](toy)
    t.more(toy, (0.08, -0.50, 0.22), (0, 0, -0.05), 0.62)
    for x, y in ((-0.62, -0.34), (-0.40, -0.86), (0.70, -0.40), (0.52, -0.92)):
        drop(t, (x, y, 0.05), 0.46, -0.15)


@icon(yaw=-0.25, roll=0.12)
def moon(t):
    c = Clay(0.013)
    c.ball((0, 0, 0), (1.9, 1.9, 0.80), "#f6dc94", 0.02)
    c.ball((0.52, 0.18, 0.0), (1.46, 1.46, 2.2), "#f0cb78", 0.05, cut=True)
    for x, y, r in ((-0.70, 0.12, 0.2), (-0.60, -0.36, 0.26), (-0.18, -0.76, 0.17), (-0.52, 0.50, 0.14)):
        z = 0.40 * math.sqrt(max(1 - (x * x + y * y) / 0.9025, 0))
        c.ball((x, y, z + 0.04), (r, r, 0.12), "#e0b45c", 0.03, cut=True)
    c.skin(t, "moonlit")
    for x, y, r in ((0.42, 0.42, 0.25), (0.72, -0.10, 0.15), (0.24, -0.12, 0.12)):
        t.plate(star(5, r, r * 0.52), 0.09, "#ffd75a", at=(x, y, 0.1), rot=(0, 0, 0.2), soft=0.03, dome=0.03, wide=0.08, finish="sun")


@icon(yaw=-0.15)
def windy(t):
    def gust(y, start, end, r, up, wide, color):
        side = 1 if up else -1
        pts = [(start, y, 0), ((start + end) / 2, y + 0.05 * side, 0), (end, y, 0)]
        for k in np.linspace(-PI / 2, PI * 0.95, 14)[1:]:
            q = r * (1 - 0.35 * max(k, 0) / PI)
            pts.append((end + math.cos(k) * q, y + side * (r + math.sin(k) * q), 0))
        n = len(pts)
        t.path(pts, np.interp(np.arange(n), [0, 2, n - 4, n - 1], [0.02, wide, wide, wide * 0.55]), color, "ceramic", flat=((0, 0, 1), 1.0))
    gust(0.22, -1.0, 0.30, 0.31, True, 0.095, "#8fd0ea")
    gust(-0.06, -0.8, 0.66, 0.24, True, 0.085, "#c4e6f2")
    gust(-0.34, -0.95, 0.12, 0.27, False, 0.095, "#6fbfe2")
    for i, (x, y, r, s) in enumerate(((-0.62, 0.62, 0.6, 0.42), (0.62, -0.55, -0.5, 0.38), (-0.50, -0.78, 2.4, 0.32))):
        d = np.array((math.cos(r), math.sin(r), 0.1))
        t.leaf((x, y, 0.15), d * s, s * 0.5, ("#6fb53f", "#e0912e", "#8cc04a")[i], up=(0.2, 0.2, 1), bend=0.2, veins=4)


@icon(yaw=0.42, tilt=0.06)
def plow(t):
    """A wooden hand plow with its steel blade in the earth, going to the left."""
    oak, dark_oak = "#d6ab70", "#8a5228"
    c = Clay(0.02)
    c.lump_size, c.lump_depth = 0.13, 0.03
    earth = "#8f5733"
    c.ball((0.10, -0.80, 0.04), (2.35, 0.46, 1.35), earth, 0.03, woolly=True)
    c.limb((0.15, -0.66, 0.42), (1.00, -0.68, 0.46), 0.17, 0.15, earth, 0.08, woolly=True)  # turned over to both sides
    c.limb((0.10, -0.68, -0.34), (1.00, -0.68, -0.38), 0.14, 0.14, earth, 0.08, woolly=True)
    for i in range(9):
        a, r = shuffle(i, 1), shuffle(i, 2)
        c.ball((0.18 + 0.85 * a, -0.55 + 0.05 * r, 0.44 + 0.14 * (shuffle(i, 3) - 0.5)), 0.13 + 0.12 * r, earth, 0.03, woolly=True)
    c.limb((-0.05, -0.66, 0.05), (1.25, -0.66, 0.05), 0.15, 0.15, "#6b3d22", 0.05, cut=True)
    c.tint = lambda p, k: blend(blend(k, "#b9784a", step(p[:, 1], -0.62, -0.42) * 0.6), "#6b3d22", step(fuzz(p * 7), 0.52, 0.75) * 0.5)
    c.skin(t, "earth")
    # The blade: a curved sheet of steel that lifts the earth and lays it over.
    u, v = np.meshgrid(np.linspace(0, 1, 70), np.linspace(0, 1, 40), indexing="ij")
    low = np.stack([-0.74 + 0.98 * u, -0.70 + 0.02 * u, 0.04 + 0.30 * u], -1)
    high = np.stack([-0.60 + 1.02 * u, -0.62 + 0.76 * u ** 0.72, 0.02 + 0.34 * u ** 2], -1)
    p = low + (high - low) * v[..., None]
    p[..., 2] -= 0.10 * np.sin(PI * v) * u
    t.surface(p, blend("#dfe6ee", "#aebac8", step(v, 0.25, 0.32) * 0.75), 0.05, "metal")
    t.box((-0.06, -0.64, -0.03), (1.05, 0.12, 0.14), dark_oak, soft=0.03, finish="wood")
    for i, (x, y) in enumerate(((0.02, -0.36), (0.16, -0.20))):
        t.ball((x, y, 0.06 + 0.08 * i), 0.07, "#8a96a4", finish="metal")
    t.path([(-0.10, -0.62, -0.03), (-0.14, -0.20, -0.03), (-0.20, 0.30, -0.03)], [0.10, 0.095, 0.085], oak, "wood", flat=((0, 0, 1), 0.8))
    # The beam in front, with an iron hook.
    t.path([(0.42, 0.08, -0.03), (0.0, 0.16, -0.03), (-0.45, 0.33, -0.03), (-1.02, 0.30, -0.03)], [0.115, 0.135, 0.125, 0.10], oak, "wood")
    t.tube((-1.02, 0.30, -0.03), 0.12, 0.12, 0.17, "#8a96a4", (0, 0, PI / 2), 0.03, "metal")
    t.ring((-1.19, 0.28, -0.03), 0.095, 0.032, "#b9c4d0", F, "metal")
    # Two handles, bent for the hands.
    for s in (-1, 1):
        t.path([(0.24, -0.34, s * 0.05 - 0.08), (0.48, 0.06, s * 0.13 - 0.05), (0.80, 0.62, s * 0.25 - 0.03), (1.02, 0.83, s * 0.28 - 0.03), (1.24, 0.84, s * 0.28 - 0.03)], [0.10, 0.10, 0.09, 0.085, 0.08], oak, "wood")
        t.path([(1.05, 0.845, s * 0.28 - 0.03), (1.29, 0.835, s * 0.28 - 0.03)], 0.092, "#b8432f", "leather", soft=False)
    t.path([(0.62, 0.34, -0.24), (0.62, 0.34, 0.18)], 0.055, dark_oak, "wood", soft=False)


@icon(yaw=-0.2, tilt=0.05)
def chat(t):
    """A speech bubble: cream, in a wooden rim, with three dots."""
    def outline(w, h, tail):
        q = []
        for a in np.linspace(0, TAU, 720, endpoint=False):
            x, y = math.cos(a), math.sin(a)
            q.append((w * math.copysign(abs(x) ** 0.66, x), h * math.copysign(abs(y) ** 0.66, y) + 0.14))
        q = np.array(q)
        left, right = (np.argmin(np.hypot(*(q - p).T)) for p in ((-w * 0.86, 0.14 - h * 0.62), (-w * 0.22, 0.14 - h)))
        q = np.concatenate([q[:left], np.linspace(q[left], tail, 60), np.linspace(tail, q[right], 60), q[right:]])
        long = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(np.concatenate([q, q[:1]]), axis=0), axis=1))])
        u = np.linspace(0, long[-1], 160, endpoint=False)
        q = np.stack([np.interp(u, long, np.append(q[:, i], q[0, i])) for i in (0, 1)], 1)
        for _ in range(3):
            q = (np.roll(q, 1, 0) + 2 * q + np.roll(q, -1, 0)) / 4
        return q
    big, small = outline(1.0, 0.78, (-0.80, -1.08)), outline(0.84, 0.62, (-0.665, -0.80))
    t.plate(big, 0.42, "#94592c", soft=0.13, finish="wood")
    t.path(np.concatenate([small * 1.01, np.full((len(small), 1), 0.205)], 1), 0.046, BRASS, "gold", soft=False, closed=True)
    t.plate(small, 0.20, "#fdf1d6", at=(0, 0, 0.17), soft=0.09, finish="ceramic", dome=0.13, wide=0.42)
    for x in (-0.46, 0.0, 0.46):
        t.ball((x, 0.14, 0.40), (0.34, 0.34, 0.22), "#7a4422", finish="ceramic")
