"""Cabbage, tomato and corn in four stages, the plowed earth and the stones around a bed. tools/blender/run.sh crops.py
Leaves and fruit wear client/art/world/plants.png, which is painted here too."""
import math, os, random
import numpy as np
import kit
from kit import *

N = 512
SHEET = os.path.join(OUT, "plants.png")
AREAS = {"cabbage": (0, 0, 0.5, 0.5), "corn": (0.5, 0, 0.25, 0.5), "cob": (0.75, 0, 0.25, 0.25), "husk": (0.75, 0.25, 0.25, 0.25), "heart": (0, 0.5, 0.5, 0.5), "tomato": (0.5, 0.5, 0.25, 0.25),
         "stem": (0.75, 0.5, 0.125, 0.25), "wood": (0.875, 0.5, 0.125, 0.25), "sprout": (0.5, 0.75, 0.25, 0.25), "plain": (0.75, 0.75, 0.25, 0.25)}


def mix(a, b, t):
    return a + (b - a) * np.clip(t, 0, 1)[..., None]


def hexa(c):
    return np.array([int(c[i:i + 2], 16) / 255 for i in (1, 3, 5)])


def veins(x, y, count, reach):
    """How close a point is to the ribs of a leaf whose stalk is at the bottom, 0 to 1."""
    rib = np.exp(-(np.abs(x) / (0.045 * (1.1 - y))) ** 2)
    for i in range(count):
        for side in (-1, 1):
            start = 0.04 + i * 0.8 / count
            bend = start + np.abs(x) * (1.25 - 0.5 * start) + 0.25 * x ** 2
            rib = np.maximum(rib, np.exp(-((y - bend) / 0.016) ** 2) * (x * side > 0) * np.clip(1.15 - np.abs(x) / reach, 0, 1) * 0.8)
    return rib


def paint_sheet():
    rng = np.random.default_rng(3)
    sheet = np.zeros((N, N, 3))
    def noise(h, w, cells):
        g = rng.uniform(-1, 1, (cells + 2, cells + 2))
        yy, xx = np.meshgrid(np.linspace(0, cells, h), np.linspace(0, cells, w), indexing="ij")
        i, j = yy.astype(int), xx.astype(int)
        a, b = yy - i, xx - j
        a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
        return (g[i, j] * (1 - b) + g[i, j + 1] * b) * (1 - a) + (g[i + 1, j] * (1 - b) + g[i + 1, j + 1] * b) * a
    for name, (ax, ay, aw, ah) in AREAS.items():
        w, h = int(aw * N), int(ah * N)
        y, x = np.meshgrid(np.linspace(1, 0, h), np.linspace(-1, 1, w), indexing="ij")
        n = noise(h, w, 9) * 0.5 + noise(h, w, 23) * 0.35
        if name in ("cabbage", "heart"):
            v = veins(x, y, 6, 1.0)
            out = np.sqrt(x ** 2 + ((y - 0.45) * 1.8) ** 2)
            low, high, rim = [hexa(c) for c in (("#3f8f35", "#7cc24e", "#a9de72") if name == "cabbage" else ("#4f9f38", "#8ed05a", "#c2eb8c"))]
            c = mix(low, high, 0.25 + 0.6 * y + 0.3 * n)
            c = mix(c, rim, np.clip((out - 0.75) * 3, 0, 0.8))
            c = mix(c, low * 0.8, 0.45 * np.clip(np.roll(v, 5, 0) - v, 0, 1))
            c = mix(c, hexa("#d6f2a6"), v * 0.62)
        elif name == "corn":
            stripes = 0.5 + 0.5 * np.sin(x * 34)
            c = mix(hexa("#3c8a2e"), hexa("#74bd42"), 0.3 + 0.35 * y + 0.22 * stripes + 0.2 * n)
            c = mix(c, hexa("#c9eb94"), np.exp(-(x / 0.09) ** 2) * 0.85)
            c = mix(c, hexa("#a5d85e"), np.clip((np.abs(x) - 0.8) * 4, 0, 0.7))
        elif name == "cob":
            u, r = (x + 1) * 5, y * 11
            du, dr = u % 1 - 0.5, (r % 1) - 0.5
            grain = np.clip(1 - (du * 2) ** 4 - (dr * 2) ** 4, 0, 1)
            c = mix(hexa("#c07a12"), hexa("#ffcf32"), grain ** 0.6 * (0.9 + 0.2 * n))
            c = mix(c, hexa("#fff2a0"), np.exp(-((du + 0.1) ** 2 + (dr - 0.16) ** 2) / 0.02) * 0.8)
        elif name == "husk":
            c = mix(hexa("#6fae3a"), hexa("#cbe88c"), 0.4 + 0.3 * np.sin(x * 40) * 0.5 + 0.35 * y + 0.2 * n)
        elif name == "tomato":
            c = mix(hexa("#c41f14"), hexa("#f2452c"), y * 1.1 + 0.15 * n)
            c = mix(c, hexa("#ffb09a"), np.exp(-(((x + 0.35) / 0.16) ** 2 + ((y - 0.72) / 0.09) ** 2)) * 0.9)
            c = mix(c, hexa("#ff7a3c"), np.clip(y - 0.82, 0, 1) * 2)
        elif name == "stem":
            c = mix(hexa("#4a8a34"), hexa("#8cc858"), 0.5 - 0.5 * np.abs(x) + 0.3 * n + 0.2 * y)
        elif name == "wood":
            c = mix(hexa("#8a5c34"), hexa("#d0a068"), 0.55 - 0.4 * np.abs(x) + 0.35 * np.sin(x * 9 + n * 5) * 0.5)
        elif name == "sprout":
            c = mix(hexa("#58a83a"), hexa("#b2e56a"), y * 0.9 + 0.2 * n)
            c = mix(c, hexa("#dcf7a6"), np.exp(-(x / 0.08) ** 2) * 0.7)
        else:
            c = np.zeros((h, w, 3))
            for i, tone in enumerate(("#eccb74", "#f0dfae", "#6d4428", "#b5713c")):
                c[(i // 2) * h // 2:(i // 2 + 1) * h // 2, (i % 2) * w // 2:(i % 2 + 1) * w // 2] = hexa(tone)
        sheet[int(ay * N):int(ay * N) + h, int(ax * N):int(ax * N) + w] = np.clip(c, 0, 1)
    image = bpy.data.images.new("plants", N, N)
    image.colorspace_settings.name = "Non-Color"
    image.pixels.foreach_set(np.dstack([sheet, np.ones((N, N, 1))])[::-1].astype(np.float32).ravel())
    image.file_format, image.filepath_raw = "PNG", SHEET
    image.save()
    bpy.data.images.remove(image)


def at(name, u, v):
    x, y, w, h = AREAS[name]
    pad = 0.012
    return x + pad + min(max(u, 0), 1) * (w - 2 * pad), 1 - (y + h - pad) + min(max(v, 0), 1) * (h - 2 * pad)


def blade(m, root, turn, line, widths, name, cup=0.0, ruffle=0.0, across=2, tilt=0.0):
    """A leaf along `line`, points (out, up). widths: how wide at each. cup: how far the sides rise."""
    root = V(root)
    out, side = V((math.sin(turn), 0, math.cos(turn))), V((math.cos(turn), 0, -math.sin(turn)))
    rows = []
    for j, ((o, u), w) in enumerate(zip(line, widths)):
        row = []
        for i in range(across + 1):
            s = i / across * 2 - 1
            wave = ruffle * math.sin(i * 2.6 + j * 2.1 + turn * 3) * (abs(s) > 0.9)
            row.append(root + out * (o - abs(s) * cup * 0.4 * w) + V((0, u + abs(s) ** 1.5 * cup * w + wave + tilt * s * w, 0)) + side * s * w / 2)
        rows.append(row)
    n = len(rows) - 1
    for j in range(n):
        for i in range(across):
            pts = [rows[j][i], rows[j][i + 1], rows[j + 1][i + 1], rows[j + 1][i]]
            uvs = [at(name, i / across, j / n), at(name, (i + 1) / across, j / n), at(name, (i + 1) / across, (j + 1) / n), at(name, i / across, (j + 1) / n)]
            keep = [k for k in range(4) if all((pts[k] - pts[q]).length > 1e-4 for q in range(k))]
            m.face([pts[k] for k in keep], [uvs[k] for k in keep], PLAIN, True)


def cabbage(m, p, s, turn, ripe):
    x, z = p
    root = (x, 0.1, z)
    outer = 6 if ripe else 5
    for i in range(outer):
        a = turn + math.tau * i / outer
        k = s * (1.0 + 0.08 * (i % 2))
        blade(m, root, a, [(0.03 * k, 0.0), (0.19 * k, 0.05 * k), (0.29 * k, 0.16 * k), (0.34 * k, 0.27 * k), (0.37 * k, 0.29 * k)], [0.12 * k, 0.33 * k, 0.4 * k, 0.3 * k, 0.1 * k], "cabbage", 0.16, 0.018 * k)
    if not ripe:
        for i in range(4):
            blade(m, root, turn + 0.5 + math.tau * i / 4, [(0.02 * s, 0), (0.09 * s, 0.14 * s), (0.1 * s, 0.25 * s)], [0.08 * s, 0.2 * s, 0.1 * s], "heart", 0.15)
        return
    m.lathe((x, 0.12, z), [(0.1 * s, 0), (0.215 * s, 0.09 * s), (0.225 * s, 0.2 * s), (0.17 * s, 0.32 * s), (0.08 * s, 0.38 * s), (0, 0.39 * s)], 9, lambda t, j: at("heart", abs(t * 2 - 1), 0.2 + j * 0.14), turn=turn)
    for i in range(5):  # leaves that still hold on to the head
        a = turn + 0.6 + math.tau * i / 5
        blade(m, root, a, [(0.13 * s, 0.02 * s), (0.245 * s, 0.12 * s), (0.255 * s, 0.24 * s), (0.19 * s, 0.35 * s), (0.06 * s, 0.42 * s)], [0.16 * s, 0.3 * s, 0.33 * s, 0.25 * s, 0.06 * s], "heart", -0.2, 0.008)


def corn(m, p, tall, turn, ripe):
    x, z = p
    m.rod((x, 0.08, z), (x + 0.02, tall, z), 0.046, 0.024, 5, uv=at("stem", 0.5, 0.5))
    count = 8 if ripe else 6
    for i in range(count):
        a = turn + i * 2.5
        up = tall * (0.12 + 0.72 * i / count)
        k = (0.5 if ripe else 0.36) * (1 - 0.35 * i / count)
        blade(m, (x, up, z), a, [(0.02, 0), (0.42 * k, 0.5 * k), (0.88 * k, 0.5 * k), (1.22 * k, 0.05 * k)], [0.09, 0.27 * k + 0.05, 0.27 * k + 0.03, 0.01], "corn", 0.25)
    if ripe:
        for side in (0, 1):
            a = turn * 0.3 + side * math.pi + 0.5
            c = V((x + math.sin(a) * 0.1, tall * (0.36 + 0.17 * side), z + abs(math.cos(a)) * 0.07 + 0.03))
            m.lathe(c, [(0.07, 0), (0.112, 0.09), (0.108, 0.25), (0.066, 0.38), (0, 0.44)], 8, lambda t, j: at("cob", abs(t * 2 - 1), j / 4))
            for k in range(3):
                blade(m, c + V((0, -0.06, 0)), a + math.tau * k / 3 + 0.5, [(0.03, 0), (0.135, 0.13), (0.15, 0.3)], [0.1, 0.19, 0.02], "husk", 0.0)
        for i in range(5):
            a = i * 1.26
            blade(m, (x + 0.02, tall - 0.03, z), a, [(0, 0), (0.06, 0.16), (0.15, 0.25)], [0.04, 0.085, 0.02], "cob", across=1)


def tomato(m, p, tall, seed, ripe):
    """Stake, stem and fruit. Its leaves are painted bunches, which the game adds."""
    dice = random.Random(seed)
    x, z = p
    m.rod((x, 0, z - 0.03), (x, tall + 0.14, z - 0.03), 0.024, 0.02, 4, uv=at("wood", 0.4, 0.5))
    m.rod((x + 0.02, 0.08, z), (x, tall * 0.9, z), 0.024, 0.014, 4, uv=at("stem", 0.5, 0.5))
    if not ripe:
        return
    for i in range(7):
        a = -1.3 + 2.6 * ((i * 0.618) % 1)
        up = 0.2 + (tall - 0.26) * ((i + 0.5) / 7)
        r = dice.uniform(0.068, 0.088)
        c = V((x + math.sin(a) * 0.23, up, z + math.cos(a) * 0.2))
        m.lathe(c, [(0, -0.82 * r), (0.8 * r, -0.5 * r), (r, 0.05 * r), (0.72 * r, 0.66 * r), (0, 0.74 * r)], 7, lambda t, j: at("tomato", abs(t * 2 - 1), j / 4), turn=2.2)
        for k in range(4):
            b = k * math.tau / 4 + i
            m.face([c + V((0, 0.8 * r, 0)), c + V((math.sin(b) * 0.75 * r, 0.62 * r, math.cos(b) * 0.75 * r)), c + V((math.sin(b + 0.9) * 0.3 * r, 0.8 * r, math.cos(b + 0.9) * 0.3 * r))], [at("stem", 0.5, 0.2)] * 3)


def young(m, p, turn, stage):
    x, z = p
    if stage == 0:
        for k in range(3):
            a = k * 2.1 + turn
            m.lathe((x + math.sin(a) * 0.04, 0.1, z + math.cos(a) * 0.04), [(0.028, 0), (0.02, 0.03), (0, 0.036)], 5, at("plain", 0.75, 0.75))
        return
    for k in range(4):
        blade(m, (x, 0.09, z), turn + k * math.tau / 4, [(0.01, 0), (0.07, 0.08 if k % 2 else 0.13), (0.15, 0.08 if k % 2 else 0.17)], [0.02, 0.1, 0.02], "sprout", 0.3)


def green():
    m = bpy.data.materials.get("plants")
    if not m:
        m = look().copy()
        m.name = "plants"
        next(n for n in m.node_tree.nodes if n.type == "TEX_IMAGE").image = bpy.data.images.load(SHEET, check_existing=True)
    return m


empty()
paint_sheet()
FOUR = [(-0.24, -0.25), (0.25, -0.23), (-0.25, 0.25), (0.24, 0.24)]
TWO = [(-0.24, -0.12), (0.24, 0.1)]
for crop in ("cabbage", "tomato", "corn"):
    for stage in range(4):
        for earth in ((False,) if stage < 3 else (False,)):
            m = Model(f"{crop}_{stage}")
            places = FOUR if crop == "cabbage" or stage < 2 else TWO
            for i, p in enumerate(places):
                turn = i * 1.7 + 0.4
                if stage < 2:
                    young(m, p, turn, stage)
                elif crop == "cabbage":
                    cabbage(m, p, 0.76 if stage == 3 else 0.56, turn, stage == 3)
                elif crop == "corn":
                    corn(m, p, (1.5 if stage == 3 else 0.85) * (1 + 0.07 * (i % 2)), turn, stage == 3)
                else:
                    tomato(m, p, 0.95 if stage == 3 else 0.55, i + 2, stage == 3)
            thing = m.build(reach=0.45, shade=0.75)
            thing.data.materials[0] = green()

# Earth: two ridges to a tile, like in its picture. It repeats after three tiles, so a tile shows a third of it.
m = Model("soil")
line = [(-0.5, 0.045), (-0.375, 0.075), (-0.25, 0.115), (-0.125, 0.075), (0, 0.04), (0.125, 0.075), (0.25, 0.115), (0.375, 0.075), (0.5, 0.045)]
for (z0, y0), (z1, y1) in zip(line, line[1:]):
    for i in range(2):
        x0, x1 = -0.5 + i * 0.5, i * 0.5
        m.face([(x0, y1, z1), (x1, y1, z1), (x1, y0, z0), (x0, y0, z0)], [atlas_uv("soil", 1.5 + x, 1.25 - z) for x, z in ((x0, z1), (x1, z1), (x1, z0), (x0, z0))], PLAIN, True)
m.build(ground=False)

# Stones along one side of a tile, on its south edge.
m = Model("edge")
for i, (x, w, h) in enumerate(((-0.35, 0.31, 0.2), (0.0, 0.36, 0.23), (0.35, 0.31, 0.19))):
    d, r = 0.17, 0.055
    low = [(x - w / 2 + 0.008, 0.53 + d / 2), (x + w / 2 - 0.008, 0.53 + d / 2), (x + w / 2 - 0.008, 0.53 - d / 2), (x - w / 2 + 0.008, 0.53 - d / 2)]
    top = [(a + (r if k in (0, 3) else -r), b + (-r if k < 2 else r)) for k, (a, b) in enumerate(low)]
    tone = lambda u, v: atlas_uv("rock", 0.3 + i * 0.8 + u, 0.4 + i * 0.7 + v)
    for k in range(4):
        n = (k + 1) % 4
        a, b, c, e = low[k], low[n], top[k], top[n]
        m.face([(a[0], -0.02, a[1]), (b[0], -0.02, b[1]), (b[0], h - r, b[1]), (a[0], h - r, a[1])], [tone(0, 0), tone(0.35, 0), tone(0.35, 0.2), tone(0, 0.2)])
        m.face([(a[0], h - r, a[1]), (b[0], h - r, b[1]), (e[0], h, e[1]), (c[0], h, c[1])], [tone(0, 0.2), tone(0.35, 0.2), tone(0.32, 0.25), tone(0.03, 0.25)])
    m.face([(p[0], h, p[1]) for p in top], [tone(0.03, 0.25), tone(0.32, 0.25), tone(0.32, 0.4), tone(0.03, 0.4)])
m.build(reach=0.4)
export("crops")
