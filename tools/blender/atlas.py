"""Paints client/art/world/atlas.png, which every building and prop shares.

Each shingle, stone, plank and straw is modelled here and drawn from straight above in soft light, so its
shade and its worn edges end up in the picture. In the game that costs one texture and no triangles.
  tools/blender/run.sh atlas.py cell,cell     paints those cells
  tools/blender/run.sh atlas.py               puts all cells together
"""
import math, os, sys
import bpy
import numpy as np

SIZE, GRID, EDGE = 2048, 4, 16          # pixels, cells per side, and how far each cell runs on around itself
CELL = SIZE // GRID
INNER = CELL - 2 * EDGE
METERS = 3.0                            # one cell of wall
ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "client", "art", "world", "atlas.png")
rng = np.random.default_rng(7)


def lin(hexa):
    c = np.array([int(hexa[i:i + 2], 16) / 255 for i in (1, 3, 5)])
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def vary(color, light=0.12, warm=0.04):
    k = 1 + rng.uniform(-light, light)
    w = rng.uniform(-warm, warm)
    return np.clip(np.asarray(color) * k * np.array([1 + w, 1, 1 - w]), 0, 1)


class Pile:
    """Collects shapes, and makes one mesh of them. Everything lies in x and y and rises to z."""

    def __init__(self):
        self.verts, self.faces, self.colors = [], [], []

    def add(self, verts, faces, color):
        first = len(self.verts)
        self.verts.extend(verts)
        self.faces.extend([tuple(first + i for i in f) for f in faces])
        self.colors.extend([color] * len(verts) if np.ndim(color) == 1 else color)

    def pillow(self, x, y, w, h, high, z=0.0, color=(1, 1, 1), square=5.0, rough=0.02, soft=0.05, tilt=(0, 0), turn=0.0, around=28, dome=0.25):
        """A stone or a board: a rounded outline with soft edges. square: 2 is an ellipse, 10 nearly a rectangle."""
        a = np.linspace(0, 2 * math.pi, around, endpoint=False) + math.pi / around
        r = (np.abs(np.cos(a)) ** square + np.abs(np.sin(a)) ** square) ** (-1 / square)
        waves = sum(rng.uniform(-1, 1) * np.sin(a * k + rng.uniform(0, 7)) for k in (2, 3, 5)) * rough / max(min(w, h), 0.01)
        ox, oy = np.cos(a) * r * (1 + waves), np.sin(a) * r * (1 + waves)
        verts, faces = [], []
        s = min(soft / (min(w, h) / 2), 0.9)
        rings = [(1.0, -0.6), (1.0, 0.35), (1 - s * 0.3, 0.75), (1 - s, 1.0), ((1 - s) * 0.5, 1 + dome * 0.75), (0.02, 1 + dome)]
        c, sn = math.cos(turn), math.sin(turn)
        for k, up in rings:
            for i in range(around):
                # the soft edge is as wide on the long side as on the short one
                px = ox[i] * (w / 2 - (1 - k) * min(w, h) / 2 if k > 0.6 else w / 2 * k)
                py = oy[i] * (h / 2 - (1 - k) * min(w, h) / 2 if k > 0.6 else h / 2 * k)
                zz = z + up * high + px * tilt[0] + py * tilt[1]
                verts.append((x + px * c - py * sn, y + px * sn + py * c, zz))
        for j in range(len(rings) - 1):
            for i in range(around):
                n = (i + 1) % around
                faces.append((j * around + i, j * around + n, (j + 1) * around + n, (j + 1) * around + i))
        faces.append(tuple((len(rings) - 1) * around + i for i in range(around)))
        self.add(verts, faces, color)

    def rod(self, a, b, r, color, sides=6):
        a, b = np.array(a, float), np.array(b, float)
        way = (b - a) / np.linalg.norm(b - a)
        side = np.cross(way, (0, 0, 1))
        side /= max(np.linalg.norm(side), 1e-6)
        up = np.cross(side, way)
        verts = [tuple(p + (side * math.cos(t) + up * math.sin(t)) * r) for p in (a, b) for t in np.linspace(0, 2 * math.pi, sides, endpoint=False)]
        self.add(verts, [(i, (i + 1) % sides, sides + (i + 1) % sides, sides + i) for i in range(sides)], color)

    def build(self, look, smooth=True):
        mesh = bpy.data.meshes.new("pile")
        mesh.from_pydata([tuple(map(float, v)) for v in self.verts], [], self.faces)
        layer = mesh.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
        layer.data.foreach_set("color", np.hstack([np.array(self.colors, float), np.ones((len(self.verts), 1))]).ravel())
        mesh.polygons.foreach_set("use_smooth", [smooth] * len(mesh.polygons))
        mesh.materials.append(look)
        thing = bpy.data.objects.new("pile", mesh)
        bpy.context.scene.collection.objects.link(thing)
        return thing


def paint(grain=(3, 3), strength=0.25, bump=0.3, stains=0.12, glow=0.0):
    """Vertex color with brush strokes that run along the longer way of `grain`."""
    m = bpy.data.materials.new("paint")
    m.use_nodes = True
    t = m.node_tree
    n, l = t.nodes, t.links
    n.clear()
    out, bsdf = n.new("ShaderNodeOutputMaterial"), n.new("ShaderNodeBsdfDiffuse")
    col, geo = n.new("ShaderNodeVertexColor"), n.new("ShaderNodeNewGeometry")
    col.layer_name = "Col"
    loops = []

    def strokes(scale, detail, wobble):
        """Noise that repeats after one cell: two circles in four dimensions."""
        sep = n.new("ShaderNodeSeparateXYZ")
        l.new(geo.outputs["Position"], sep.inputs[0])
        parts = []
        for axis, s in ((0, scale[0]), (1, scale[1])):
            turn = n.new("ShaderNodeMath"); turn.operation = "MULTIPLY"; turn.inputs[1].default_value = 2 * math.pi / METERS
            l.new(sep.outputs[axis], turn.inputs[0])
            for f in ("SINE", "COSINE"):
                w = n.new("ShaderNodeMath"); w.operation = f
                l.new(turn.outputs[0], w.inputs[0])
                k = n.new("ShaderNodeMath"); k.operation = "MULTIPLY"; k.inputs[1].default_value = s * METERS / (2 * math.pi)
                l.new(w.outputs[0], k.inputs[0])
                parts.append(k.outputs[0])
        mix = n.new("ShaderNodeCombineXYZ")
        for i in range(3):
            l.new(parts[i], mix.inputs[i])
        noise = n.new("ShaderNodeTexNoise")
        noise.noise_dimensions = "4D"
        noise.inputs["Scale"].default_value = 1.0
        noise.inputs["Detail"].default_value = detail
        noise.inputs["Distortion"].default_value = wobble
        l.new(mix.outputs[0], noise.inputs["Vector"])
        l.new(parts[3], noise.inputs["W"])
        return noise.outputs[0]

    def between(value, low, high):
        r = n.new("ShaderNodeMapRange")
        r.inputs["From Min"].default_value, r.inputs["From Max"].default_value = 0.3, 0.7
        r.inputs["To Min"].default_value, r.inputs["To Max"].default_value = low, high
        l.new(value, r.inputs["Value"])
        return r.outputs[0]

    fine = strokes(grain, 5.0, 0.6)
    wide = strokes((1.3, 1.3), 2.0, 0.3)
    both = n.new("ShaderNodeMath"); both.operation = "MULTIPLY"
    l.new(between(fine, 1 - strength, 1 + strength), both.inputs[0])
    l.new(between(wide, 1 - stains, 1 + stains), both.inputs[1])
    shade = n.new("ShaderNodeVectorMath"); shade.operation = "SCALE"
    l.new(col.outputs[0], shade.inputs[0]); l.new(both.outputs[0], shade.inputs["Scale"])
    if glow:
        e = n.new("ShaderNodeEmission")
        l.new(shade.outputs[0], e.inputs[0]); e.inputs[1].default_value = glow
        l.new(e.outputs[0], out.inputs[0])
        return m
    b = n.new("ShaderNodeBump"); b.inputs["Strength"].default_value = bump; b.inputs["Distance"].default_value = 0.02
    l.new(fine, b.inputs["Height"]); l.new(b.outputs[0], bsdf.inputs["Normal"])
    l.new(shade.outputs[0], bsdf.inputs[0]); l.new(bsdf.outputs[0], out.inputs[0])
    return m


def around(places, reach=0.7):
    """The same things again on the other sides, so that the cell continues into itself."""
    for p in places:
        for dx in (-METERS, 0, METERS):
            for dy in (-METERS, 0, METERS):
                x, y = p[0] + dx, p[1] + dy
                if -reach < x < METERS + reach and -reach < y < METERS + reach:
                    yield (x, y) + tuple(p[2:])


def floor(color, z=0.0, grain=(4, 4), look=None):
    p = Pile()
    p.add([(-1, -1, z), (4, -1, z), (4, 4, z), (-1, 4, z)], [(0, 1, 2, 3)], np.asarray(color))
    p.build(look or paint(grain, 0.3))


# ------------------------------------------------------------ what is in each cell

def shingles():
    p, rows, columns = Pile(), 11, 9
    tall, wide = METERS / rows, METERS / columns
    places = []
    for r in range(rows):
        for c in range(columns):
            places.append(((c + 0.5 * (r % 2) + 0.25) * wide, (r + 0.5) * tall, vary((0.62, 0.64, 0.67), 0.3, 0.05), rng.uniform(-0.02, 0.02), wide * rng.uniform(0.9, 0.985), rng.uniform(-0.03, 0.03)))
    for x, y, color, drop, w, turn in around(places):
        p.pillow(x, y - tall * 0.2 + drop, w, tall * 1.55, 0.03, 0.05, color, square=7, rough=0.012, soft=0.035, tilt=(0, -0.28), turn=turn, dome=0.1)
    p.build(paint((9, 3), 0.28, 0.5, 0.16))
    floor((0.05, 0.05, 0.06), -0.1)


def _courses(rows, lengths, gap, square, high, colors, rough, soft):
    p, tall, places = Pile(), METERS / rows, []
    for r in range(rows):
        cuts = np.array([rng.uniform(*lengths) for _ in range(40)])
        n = int(np.argmin(np.abs(np.cumsum(cuts) - METERS))) + 1
        cuts = cuts[:n] * METERS / cuts[:n].sum()
        x = rng.uniform(0, 1)
        for w in cuts:
            places.append(((x + w / 2) % METERS, (r + 0.5) * tall, w, vary(lin(colors[rng.integers(len(colors))]), 0.16, 0.05), rng.uniform(0.75, 1.15), rng.uniform(-0.04, 0.04)))
            x += w
    seeds = rng.integers(0, 1 << 30, len(places))
    for i, pl in enumerate(places):
        for x, y, w, color, up, turn in around([pl]):
            global_state = rng.bit_generator.state
            rng.bit_generator.state = np.random.default_rng(int(seeds[i])).bit_generator.state
            p.pillow(x, y, w - gap, tall - gap, high * up, 0, color, square=square, rough=rough, soft=soft, turn=turn, dome=0.35)
            rng.bit_generator.state = global_state
    return p


def stones():
    _courses(8, (0.32, 0.72), 0.035, 4.2, 0.07, ["#b3a58f", "#a59a8a", "#c4b59b", "#958c80", "#ad9a7e", "#bdb3a4"], 0.03, 0.06).build(paint((3, 3), 0.22, 0.6, 0.15))
    floor(lin("#6d6153"), 0.0)


def bricks():
    _courses(18, (0.3, 0.4), 0.022, 9, 0.035, ["#a85a44", "#98503d", "#b5694f", "#8c4a3b", "#b2725a"], 0.01, 0.022).build(paint((5, 5), 0.2, 0.4, 0.15))
    floor(lin("#8d7a68"), 0.0)


def cobbles():
    # Round-cornered paving: points that push each other away, and a stone around each.
    pts = rng.uniform(0, METERS, (46, 2))
    for _ in range(160):
        d = pts[:, None] - pts[None]
        d -= METERS * np.round(d / METERS)
        far = np.linalg.norm(d, axis=2) + np.eye(len(pts)) * 9
        pts = (pts + (d / far[..., None] * np.maximum(0.5 - far, 0)[..., None] * 0.2).sum(1)) % METERS
    p = Pile()
    everyone = np.array([(x, y) for x, y in around([tuple(q) for q in pts], 1.4)])
    tint = [vary(lin(["#cdbfa8", "#bdb09c", "#d8ccb6", "#b0a595"][rng.integers(4)]), 0.1, 0.04) for _ in pts]
    for q in everyone:
        if not (-0.6 < q[0] < 3.6 and -0.6 < q[1] < 3.6):
            continue
        who = int(np.argmin(np.linalg.norm((pts - q + METERS / 2) % METERS - METERS / 2, axis=1)))
        out = []
        others = everyone[np.linalg.norm(everyone - q, axis=1) > 1e-6]
        for a in np.linspace(0, 2 * math.pi, 40, endpoint=False):
            way = np.array([math.cos(a), math.sin(a)])
            rel = others - q
            ahead = rel @ way
            reach = np.where(ahead > 1e-3, (rel ** 2).sum(1) / (2 * np.maximum(ahead, 1e-3)), 9).min()
            out.append(min(reach, 0.42))
        out = np.array(out)
        for _ in range(3):
            out = np.minimum(out, (np.roll(out, 1) + np.roll(out, -1) + out) / 3)
        verts, faces = [], []
        for k, z in ((1.0, -0.05), (1.0, 0.03), (0.93, 0.05), (0.8, 0.06), (0.4, 0.066), (0.02, 0.068)):
            for i, a in enumerate(np.linspace(0, 2 * math.pi, 40, endpoint=False)):
                verts.append((q[0] + math.cos(a) * (out[i] - 0.022) * k, q[1] + math.sin(a) * (out[i] - 0.022) * k, z))
        for j in range(5):
            faces += [(j * 40 + i, j * 40 + (i + 1) % 40, j * 40 + 40 + (i + 1) % 40, j * 40 + 40 + i) for i in range(40)]
        p.add(verts, faces, tint[who])
    p.build(paint((3, 3), 0.16, 0.5, 0.12))
    floor(lin("#6f7a45"), 0.0)


def _planks(colors, count=10, worn=None):
    p, wide = Pile(), METERS / count
    places = [((c + 0.5) * wide, 1.5, vary(lin(colors[c % len(colors)]), 0.1, 0.03), rng.uniform(0.75, 1.25)) for c in range(count)]
    for x, y, color, up in around(places, 2.0):
        p.pillow(x, y, wide - 0.014, 3.2, 0.03 * up, 0, color, square=26, rough=0.0, soft=0.018, dome=0.12)
    p.build(paint((11, 0.9), 0.26, 0.7, 0.1))
    nails = Pile()
    for x, y, color, up in around([((c + 0.5) * wide, yy, None, None) for c in range(count) for yy in (0.35, 1.85)], 0.2):
        nails.pillow(x, y, 0.028, 0.028, 0.02, 0.03, np.array([0.05, 0.045, 0.045]), square=2, rough=0, soft=0.01, around=10)
    nails.build(paint((3, 3), 0.1))
    floor(np.array(lin(colors[0])) * 0.12, -0.02)


def red_planks():
    _planks(["#b23a2e", "#a63328", "#bd4436", "#ab372b"])


def white_planks():
    _planks(["#f3ead9", "#e9dfcc", "#f8f1e3", "#eee3d0"])


def brown_planks():
    _planks(["#9a6a40", "#8c5e38", "#a87649", "#93643c"], 8)


def beams():
    """Six different timbers above each other, 0.5 m of picture for each."""
    p = Pile()
    for i, tone in enumerate(["#8a5a34", "#7c4f2d", "#96653c", "#5f3e27", "#a97a4c", "#8f6038"]):
        p.pillow(1.5, 0.25 + i * 0.5, 5.0, 0.52, 0.06, 0, lin(tone), square=60, rough=0.0, soft=0.05, dome=0.1, around=60)
    p.build(paint((0.8, 9), 0.34, 0.9, 0.14))
    floor(lin("#4a2f1c"), -0.05)


def hay():
    p = Pile()
    tones = [lin(c) for c in ("#e9bf52", "#d9a93d", "#f3d272", "#c8942f", "#f7dd8a")]
    for i in range(2600):
        x, y, a, long = rng.uniform(0, 3), rng.uniform(0, 3), rng.normal(0, 0.5), rng.uniform(0.2, 0.55)
        z = i / 2600 * 0.16
        dx, dy = math.cos(a) * long / 2, math.sin(a) * long / 2
        color = vary(tones[rng.integers(5)], 0.15) * (0.55 + 0.5 * i / 2600)
        for qx, qy in around([(x, y)], 0.4):
            p.rod((qx - dx, qy - dy, z + rng.uniform(-0.02, 0.02)), (qx + dx, qy + dy, z + rng.uniform(-0.02, 0.02)), rng.uniform(0.007, 0.012), color, 5)
    p.build(paint((3, 3), 0.1, 0.0))
    floor(lin("#a87a28"), -0.03)


def plaster():
    p = Pile()
    n = 90
    xs = np.linspace(-0.3, 3.3, n)
    verts = [(x, y, 0) for y in xs for x in xs]
    p.add(verts, [(j * n + i, j * n + i + 1, j * n + n + i + 1, j * n + n + i) for j in range(n - 1) for i in range(n - 1)], np.array([0.86, 0.85, 0.83]))
    p.build(paint((2.2, 2.6), 0.09, 0.5, 0.09))
    dabs = Pile()  # where the trowel went
    for x, y, w, h, t in around([(rng.uniform(0, 3), rng.uniform(0, 3), rng.uniform(0.2, 0.6), rng.uniform(0.08, 0.2), rng.uniform(-0.7, 0.7)) for _ in range(46)]):
        dabs.pillow(x, y, w, h, 0.0025, 0.0, np.array([0.88, 0.87, 0.85]), square=2.4, rough=0.006, soft=0.04, turn=t, dome=0.6)
    dabs.build(paint((2.2, 2.6), 0.07, 0.3, 0.07))


def _frame(p, x, y, w, h, thick, tone, high=0.07, z=0.0):
    for px, py, pw, ph in ((x, y + h / 2, w + thick, thick), (x, y - h / 2, w + thick * 1.6, thick * 1.1), (x - w / 2, y, thick, h), (x + w / 2, y, thick, h)):
        p.pillow(px, py, pw, ph, high, z, vary(lin(tone), 0.05), square=24, rough=0, soft=0.02, dome=0.1)


def door_barrel():
    """Left: a door of 1.5 by 3 of the picture. Right: the outside of a barrel, once around."""
    p = Pile()
    for i in range(5):
        p.pillow(0.22 + i * 0.265, 1.42, 0.255, 2.6, 0.04, 0, vary(lin("#a86838"), 0.12), square=26, rough=0, soft=0.02, dome=0.1)
    for y in (0.55, 2.05):
        p.pillow(0.75, y, 1.3, 0.2, 0.05, 0.05, lin("#8a5229"), square=20, rough=0, soft=0.03)
    _frame(p, 0.75, 1.45, 1.36, 2.72, 0.14, "#6d4224", 0.12)
    p.build(paint((10, 0.9), 0.26, 0.6, 0.1))
    glass = Pile()
    glass.pillow(0.75, 2.42 - 0.14, 0.62, 0.6, 0.02, 0.09, np.array([1.0, 0.52, 0.1]), square=3, rough=0, soft=0.05)
    glass.build(paint((3, 3), 0.18, glow=1.0))
    iron = Pile()
    dark = np.array([0.045, 0.04, 0.045])
    iron.pillow(0.75, 2.28, 0.045, 0.66, 0.03, 0.13, lin("#6d4224"), square=12, rough=0, soft=0.01)
    iron.pillow(0.75, 2.28, 0.68, 0.045, 0.03, 0.13, lin("#6d4224"), square=12, rough=0, soft=0.01)
    a = np.linspace(0, 2 * math.pi, 25)
    for i in range(24):
        iron.rod((0.75 + 0.34 * math.cos(a[i]), 2.28 + 0.33 * math.sin(a[i]), 0.14), (0.75 + 0.34 * math.cos(a[i + 1]), 2.28 + 0.33 * math.sin(a[i + 1]), 0.14), 0.04, lin("#6d4224"), 8)
    for y in (0.55, 2.05):
        iron.pillow(0.45, y, 0.62, 0.075, 0.02, 0.12, dark, square=4, rough=0, soft=0.02)
    iron.pillow(1.17, 1.3, 0.1, 0.1, 0.06, 0.08, lin("#e0a63a"), square=2, rough=0, soft=0.04)
    iron.build(paint((4, 4), 0.15))
    barrel = Pile()
    for i in range(-1, 9):
        barrel.pillow(1.5 + (i + 0.5) * 1.5 / 8, 1.5, 1.5 / 8 - 0.01, 3.2, 0.04, 0, vary(lin("#a06c3c"), 0.14), square=26, rough=0, soft=0.02, dome=0.2) if 0 <= i < 8 else None
    barrel.build(paint((10, 0.9), 0.28, 0.6, 0.12))
    bands = Pile()
    for y in (0.35, 0.95, 2.05, 2.65):
        bands.pillow(2.25, y, 1.6, 0.17, 0.03, 0.05, lin("#5d5a5c"), square=30, rough=0, soft=0.02, around=40)
    bands.build(paint((2, 5), 0.2))
    floor((0.03, 0.02, 0.015), -0.02)


def windows():
    """Four windows of 1.5 by 1.5: square and lit, tall and lit, a hatch full of hay, and the glass of a lantern."""
    def lit(x, y, w, h, bars):
        g = Pile()
        n = 12
        verts = [(x + (i / n - 0.5) * w, y + (j / n - 0.5) * h, 0.0) for j in range(n + 1) for i in range(n + 1)]
        warm = []
        for vx, vy, _ in verts:
            d = math.hypot((vx - x) / w, (vy - y + h * 0.12) / h)
            warm.append(np.array([1.0, 0.62, 0.14]) * (1 - min(d, 0.75)) + np.array([0.75, 0.17, 0.015]) * min(d, 0.75))
        g.add(verts, [(j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i) for j in range(n) for i in range(n)], np.array(warm))
        g.build(paint((2, 2), 0.1, glow=1.0))
        c = Pile()
        for side in (-1, 1):  # curtains
            for k in range(3):
                c.pillow(x + side * w * (0.45 - k * 0.07), y + h * (0.05 + k * 0.05), w * 0.09, h * (0.95 - k * 0.12), 0.02, 0.02, vary((0.86, 0.42, 0.12), 0.1), square=6, rough=0, soft=0.02)
        c.build(paint((9, 1), 0.1, glow=0.8))
        f = Pile()
        _frame(f, x, y, w, h, 0.13, "#8a5a34", 0.1)
        for k in range(1, bars[0]):
            f.pillow(x + (k / bars[0] - 0.5) * w, y, 0.055, h, 0.05, 0.04, lin("#8a5a34"), square=20, rough=0, soft=0.015)
        for k in range(1, bars[1]):
            f.pillow(x, y + (k / bars[1] - 0.5) * h, w, 0.055, 0.05, 0.04, lin("#8a5a34"), square=20, rough=0, soft=0.015)
        f.build(paint((5, 5), 0.24, 0.5))
    lit(0.75, 0.75, 1.2, 1.2, (2, 2))
    lit(2.25, 0.75, 1.2, 1.2, (3, 3))
    s = Pile()
    for i in range(260):
        a = rng.uniform(0.2, 2.9)
        x, y = 0.75 + rng.uniform(-0.55, 0.55), 1.5 + rng.uniform(0.1, 0.75)
        s.rod((x, y, 0.02), (x + math.cos(a) * 0.35, y + math.sin(a) * 0.3, 0.05), 0.012, vary(lin("#d9a93d"), 0.3), 5)
    s.build(paint((3, 3), 0.1, 0.0))
    f = Pile()
    _frame(f, 0.75, 2.25, 1.24, 1.24, 0.17, "#f3ead9", 0.1)
    f.build(paint((5, 5), 0.2, 0.5))
    d = Pile()
    d.add([(1.5, 1.5, -0.01), (3.2, 1.5, -0.01), (3.2, 3.2, -0.01), (1.5, 3.2, -0.01)], [(0, 1, 2, 3)], np.array([1.0, 0.6, 0.18]))
    d.build(paint((2, 2), 0.12, glow=1.15))
    floor((0.035, 0.02, 0.012), -0.02)


def soil():
    p = Pile()
    n = 150
    xs = np.linspace(-0.3, 3.3, n)
    X, Y = np.meshgrid(xs, xs)
    Z = 0.075 * np.cos(Y * 2 * math.pi / 0.5)  # rows, two for each tile
    verts = np.stack([X, Y, Z], -1).reshape(-1, 3)
    shade = (0.75 + 0.35 * (Z.reshape(-1, 1) / 0.075 * 0.5 + 0.5))
    p.add([tuple(v) for v in verts], [(j * n + i, j * n + i + 1, j * n + n + i + 1, j * n + n + i) for j in range(n - 1) for i in range(n - 1)], lin("#7a4d2e")[None] * shade)
    p.build(paint((4, 6), 0.35, 1.0, 0.12))
    c = Pile()
    for i in range(520):
        x, y, s = rng.uniform(0, 3), rng.uniform(0, 3), abs(rng.normal(0, 0.035)) + 0.022
        color = vary(lin(["#6d4327", "#8a5936", "#5c3820", "#94633f"][rng.integers(4)]), 0.15)
        for qx, qy in around([(x, y)], 0.2):
            c.pillow(qx, qy, s * 1.7, s * 1.4, s * 0.6, 0.075 * math.cos(qy * 2 * math.pi / 0.5), color, square=2.6, rough=0.012, soft=s * 0.6, turn=x * 9, around=12)
    c.build(paint((5, 5), 0.25, 0.8))


def rock():
    p = Pile()
    n = 80
    xs = np.linspace(-0.3, 3.3, n)
    p.add([(x, y, 0) for y in xs for x in xs], [(j * n + i, j * n + i + 1, j * n + n + i + 1, j * n + n + i) for j in range(n - 1) for i in range(n - 1)], lin("#b5aca0"))
    p.build(paint((2.0, 2.4), 0.24, 0.9, 0.16))
    c = Pile()
    for x, y, w, h, t in around([(rng.uniform(0, 3), rng.uniform(0, 3), rng.uniform(0.3, 0.9), rng.uniform(0.15, 0.5), rng.uniform(0, 3)) for _ in range(34)], 0.9):
        c.pillow(x, y, w, h, 0.012, 0, vary(lin("#bbb2a6"), 0.08), square=3, rough=0.012, soft=0.09, turn=t, dome=0.8)
    c.build(paint((2.0, 2.4), 0.2, 0.7, 0.14))


def bark():
    p = Pile()
    for i in range(210):
        x, y = rng.uniform(0, 3), rng.uniform(0, 3)
        color, w, h, t, up = vary(lin(["#7a5638", "#6b4a30", "#8a6644"][rng.integers(3)]), 0.14), rng.uniform(0.12, 0.24), rng.uniform(0.4, 1.0), rng.normal(0, 0.1), rng.uniform(0.6, 1.2)
        for qx, qy in around([(x, y)], 0.6):
            p.pillow(qx, qy, w, h, 0.05 * up, 0.0, color, square=2.6, rough=0.03, soft=0.05, turn=t, dome=0.4)
    p.build(paint((8, 1.4), 0.3, 0.8, 0.12))
    floor(lin("#3d2a1c"), 0.0)


SWATCHES = [["#33343a", "#4a4a50", "#6e7278", "#a9b1b8", "#d5dbe0", "#ffffff", "#f7efe2", "#e8dcc4"],
            ["#d63f31", "#a82c24", "#e2574c", "#f07fb4", "#ffc0d8", "#a987e0", "#7a5ac0", "#5c80c8"],
            ["#ffd23c", "#f6b62c", "#f28322", "#d96a14", "#ffe9a0", "#fff6d8", "#c98f3a", "#8a5a34"],
            ["#4c9a35", "#79c043", "#a6d85c", "#d3ecab", "#2f6b2a", "#1f4a1d", "#5a9c3f", "#8fbf4f"],
            ["#58bfe0", "#8edcf0", "#2f8fbf", "#c9f0fa", "#1f6a94", "#3c5488", "#2c3440", "#20242c"],
            ["#5f3a22", "#8a5733", "#6d4428", "#3a2416", "#c79a5c", "#e6c566", "#f0dfae", "#b5713c"],
            ["#e6a27c", "#f3cfae", "#d9a37a", "#b57a50", "#7c4d32", "#d9776a", "#c2474a", "#8c2b3a"],
            ["#000000", "#1a1410", "#2a2322", "#ffe09a", "#ffb648", "#ff8a2c", "#e8b83c", "#b98a24"]]

CELLS = {  # name: (column, row from the top, does it go on into itself)
    "shingles": (0, 0, shingles, True), "stones": (1, 0, stones, True), "plaster": (2, 0, plaster, True), "red_planks": (3, 0, red_planks, True),
    "white_planks": (0, 1, white_planks, True), "beams": (1, 1, beams, True), "hay": (2, 1, hay, True), "cobbles": (3, 1, cobbles, True),
    "door_barrel": (0, 2, door_barrel, False), "windows": (1, 2, windows, False), "soil": (2, 2, soil, True), "rock": (3, 2, rock, True),
    "brown_planks": (0, 3, brown_planks, True), "bricks": (1, 3, bricks, True), "bark": (2, 3, bark, True), "swatches": (3, 3, None, False),
}


def render(make):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.samples, s.cycles.use_denoising = 40, True
    s.cycles.max_bounces = 3
    s.view_settings.view_transform = "Standard"
    s.render.resolution_x = s.render.resolution_y = INNER * 2 if INNER < 300 else INNER
    s.world = bpy.data.worlds.new("sky")
    s.world.use_nodes = True
    s.world.node_tree.nodes["Background"].inputs[0].default_value = (0.93, 0.96, 1.0, 1)
    s.world.node_tree.nodes["Background"].inputs[1].default_value = 0.72
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy, sun.data.angle, sun.data.color = 1.15, math.radians(50), (1.0, 0.95, 0.86)
    sun.rotation_euler = (math.radians(-46), math.radians(-14), 0)  # from the top edge of the picture
    s.collection.objects.link(sun)
    eye = bpy.data.objects.new("eye", bpy.data.cameras.new("eye"))
    eye.data.type, eye.data.ortho_scale, eye.location = "ORTHO", METERS, (METERS / 2, METERS / 2, 5)
    s.collection.objects.link(eye)
    s.camera = eye
    make()
    path = os.path.join(bpy.app.tempdir, "cell.png")
    s.render.filepath = path
    bpy.ops.render.render(write_still=True)
    image = bpy.data.images.load(path)
    image.colorspace_settings.name = "Non-Color"
    a = np.empty(image.size[0] * image.size[1] * 4, np.float32)
    image.pixels.foreach_get(a)
    return a.reshape(image.size[1], image.size[0], 4)[::-1, :, :3]  # first row on top


def main():
    """Without names: puts the painted cells together. With names: paints those, so several can be painted at once."""
    parts = os.path.join(ROOT, "build", "atlas")
    os.makedirs(parts, exist_ok=True)
    wanted = sys.argv[1].split(",") if len(sys.argv) > 1 else []
    global rng
    for i, (name, (column, row, make, repeats)) in enumerate(CELLS.items()):
        if name in wanted:
            rng = np.random.default_rng(100 + i)
            cell = render(make)
            np.save(os.path.join(parts, name + ".npy"), cell)
            print(name, "painted, middle brightness", round(float(cell.mean()), 2), flush=True)
    if wanted:
        return
    sheet = np.zeros((SIZE, SIZE, 3), np.float32)
    for name, (column, row, make, repeats) in CELLS.items():
        if make is None:
            each = INNER // 8
            cell = np.zeros((INNER, INNER, 3), np.float32)
            for y in range(8):
                for x in range(8):
                    c = SWATCHES[y][x]
                    cell[y * each:(y + 1) * each, x * each:(x + 1) * each] = [int(c[k:k + 2], 16) / 255 for k in (1, 3, 5)]
        else:
            cell = np.load(os.path.join(parts, name + ".npy"))
        sheet[row * CELL:(row + 1) * CELL, column * CELL:(column + 1) * CELL] = np.pad(cell, ((EDGE, EDGE), (EDGE, EDGE), (0, 0)), "wrap" if repeats else "edge")
    image = bpy.data.images.new("atlas", SIZE, SIZE)
    image.colorspace_settings.name = "Non-Color"
    image.pixels.foreach_set(np.dstack([sheet, np.ones((SIZE, SIZE, 1), np.float32)])[::-1].astype(np.float32).ravel())
    image.file_format = "PNG"
    image.filepath_raw = OUT
    image.save()
    print("saved", OUT)


if __name__ == "__main__":
    main()
