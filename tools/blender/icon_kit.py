"""The workshop behind every item picture: natural materials, one soft studio, one camera.
Places are as in the game: x right, y up, z to the viewer. Turns are as Godot's Basis.from_euler (radians).
Every shape brings its own exact normals, so no polygon edge is ever visible."""
import ctypes, math, os, sys
import bpy
import numpy as np
from mathutils import geometry

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
ART = os.path.join(ROOT, "client", "art")
SIZE = 256
FILL = 0.93
PI, TAU = math.pi, math.tau


def quiet():
    """Leaves the computer to its user."""
    try:
        ctypes.windll.kernel32.SetPriorityClass(ctypes.c_void_p(-1), 0x4000)
    except Exception:
        pass


# ---------------------------------------------------------------- colors and turns

def hexa(color):
    """'#rrggbb' or (r, g, b) as on the screen -> three numbers as on the screen."""
    if isinstance(color, str):
        color = color.lstrip("#")
        return np.array([int(color[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    return np.array(color[:3], float)


def linear(c):
    c = np.clip(np.asarray(c, float), 0, 1)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def screen(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


def mix(a, b, t):
    return hexa(a) * (1 - t) + hexa(b) * t


def light(a, t):
    return mix(a, "#ffffff", t)


def dark(a, t):
    return mix(a, "#000000", t)


def turn(e):
    if e is None:
        return np.eye(3)
    e = np.asarray(e, float)
    if e.shape == (3, 3):
        return e
    cx, sx, cy, sy, cz, sz = math.cos(e[0]), math.sin(e[0]), math.cos(e[1]), math.sin(e[1]), math.cos(e[2]), math.sin(e[2])
    rx = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    ry = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    rz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return ry @ rx @ rz


def toward(a, b):
    """Turns up (y) into the direction from a to b."""
    y = np.asarray(b, float) - np.asarray(a, float)
    y = y / max(np.linalg.norm(y), 1e-9)
    side = np.array([0, 0, 1.0]) if abs(y[2]) < 0.9 else np.array([1.0, 0, 0])
    x = np.cross(y, side)
    x /= np.linalg.norm(x)
    return np.stack([x, y, np.cross(x, y)], 1)


def smooth(points, steps=10, closed=False):
    """A soft curve through all points (Catmull-Rom). Works for any number of columns."""
    p = np.asarray(points, float)
    n = len(p)
    out = []
    for i in range(n if closed else n - 1):
        a, b, c, d = (p[(i + k) % n] if closed else p[min(max(i + k, 0), n - 1)] for k in (-1, 0, 1, 2))
        for t in np.arange(steps) / steps:
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    if not closed:
        out.append(p[-1])
    return np.array(out)


def noise(p, seed=0.0):
    """Soft and random, from 0 to 1, for painting."""
    p = np.asarray(p, float) + seed
    i = np.floor(p)
    f = p - i
    f = f * f * (3 - 2 * f)
    out = 0
    for corner in range(8):
        a = np.array([corner & 1, corner >> 1 & 1, corner >> 2 & 1])
        h = np.sin((i + a) @ np.array([12.9898, 78.233, 37.719])) * 43758.5453
        out = out + np.prod(np.where(a, f, 1 - f), axis=-1) * (h - np.floor(h))
    return out


def fuzz(p, seed=0.0):
    return (noise(p, seed) * 4 + noise(np.asarray(p) * 2.1, seed + 5) * 2 + noise(np.asarray(p) * 4.3, seed + 9)) / 7


def blend(a, b, t):
    """Colors for many points: from a to b, t is one number for each."""
    a = np.asarray(a if not isinstance(a, str) else hexa(a), float)
    b = np.asarray(b if not isinstance(b, str) else hexa(b), float)
    t = np.clip(t, 0, 1)[..., None]
    return a * (1 - t) + b * t


def step(x, low, high):
    t = np.clip((x - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- outlines, for things cut from a thick sheet

def circle(r=1.0, at=(0, 0), n=48, start=0.0, end=TAU):
    a = np.linspace(start, end, n, endpoint=abs(end - start) < TAU - 1e-6)
    return np.stack([at[0] + np.cos(a) * r, at[1] + np.sin(a) * r], 1)


def star(points=5, r=1.0, inner=0.5, spin=PI / 2):
    a = spin + np.arange(points * 2) * PI / points
    rr = np.where(np.arange(points * 2) % 2, inner, r)
    return np.stack([np.cos(a) * rr, np.sin(a) * rr], 1)


def heart(size=1.0, n=72):
    t = np.linspace(0, TAU, n, endpoint=False)
    x = 16 * np.sin(t) ** 3
    y = 13 * np.cos(t) - 5 * np.cos(2 * t) - 2 * np.cos(3 * t) - np.cos(4 * t)
    return np.stack([x, y + 2.5], 1) * size / 33


def rect(w, h, r=0.0, at=(0, 0), n=8):
    if r <= 0:
        return np.array([[-w / 2, -h / 2], [w / 2, -h / 2], [w / 2, h / 2], [-w / 2, h / 2]]) + at
    out = []
    for k, (sx, sy) in enumerate([(1, -1), (1, 1), (-1, 1), (-1, -1)]):
        for t in np.linspace(0, PI / 2, n):
            a = -PI / 2 + k * PI / 2 + t
            out.append((sx * (w / 2 - r) + math.cos(a) * r, sy * (h / 2 - r) + math.sin(a) * r))
    return np.array(out) + at


def polygon_distance(x, y, points):
    """Below zero inside."""
    p = np.asarray(points, float)
    best = np.full(x.shape, 1e9)
    odd = np.zeros(x.shape, bool)
    for i in range(len(p)):
        a, b = p[i], p[(i + 1) % len(p)]
        ab = b - a
        length = ab @ ab
        if length < 1e-14:
            continue
        t = np.clip(((x - a[0]) * ab[0] + (y - a[1]) * ab[1]) / length, 0, 1)
        best = np.minimum(best, (x - a[0] - t * ab[0]) ** 2 + (y - a[1] - t * ab[1]) ** 2)
        if a[1] != b[1]:
            odd ^= ((a[1] > y) != (b[1] > y)) & (x < (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1]) + a[0])
    best = np.sqrt(best)
    return np.where(odd, -best, best)


# ---------------------------------------------------------------- shapes with exact normals

_made = {}


def _grid_faces(rows, columns, wrap=True):
    i, j = np.meshgrid(np.arange(rows - 1), np.arange(columns if wrap else columns - 1), indexing="ij")
    k = (j + 1) % columns
    return np.stack([i * columns + j, i * columns + k, (i + 1) * columns + k, (i + 1) * columns + j], -1).reshape(-1, 4)


def _sphere(columns=40, rows=22):
    if (columns, rows) not in _made:
        a = np.linspace(0, PI, rows)[:, None]
        b = np.arange(columns)[None] * TAU / columns
        p = np.stack([np.sin(a) * np.cos(b), np.cos(a) * np.ones_like(b), np.sin(a) * np.sin(b)], -1).reshape(-1, 3)
        _made[(columns, rows)] = (p, _grid_faces(rows, columns))
    return _made[(columns, rows)]


def _rounded(k=6):
    """A sphere cut in eight, so a box can be pushed in between."""
    if ("box", k) not in _made:
        lat = np.concatenate([np.linspace(0, PI / 2, k), np.linspace(PI / 2, PI, k)])
        up = np.repeat([1.0, -1.0], k)
        lon = np.concatenate([np.linspace(q * PI / 2, (q + 1) * PI / 2, k) for q in range(4)])
        sx = np.repeat([1.0, -1, -1, 1], k)
        sz = np.repeat([1.0, 1, -1, -1], k)
        n = np.stack([np.sin(lat)[:, None] * np.cos(lon)[None], np.repeat(np.cos(lat)[:, None], 4 * k, 1), np.sin(lat)[:, None] * np.sin(lon)[None]], -1).reshape(-1, 3)
        sign = np.stack([np.tile(sx, 2 * k), np.repeat(up, 4 * k), np.tile(sz, 2 * k)], 1)
        faces = _grid_faces(2 * k, 4 * k)
        caps = [[0, k, 2 * k, 3 * k], [(2 * k - 1) * 4 * k + q * k for q in range(4)]]
        _made[("box", k)] = (n, sign, np.concatenate([faces, np.array(caps)]))
    return _made[("box", k)]


def _lathe(profile, columns=56):
    """profile: (radius, height, normal out, normal up) rows, from the top down."""
    pr = np.asarray(profile, float)
    b = np.arange(columns) * TAU / columns
    c, s = np.cos(b)[None], np.sin(b)[None]
    p = np.stack([pr[:, :1] * c, np.repeat(pr[:, 1:2], columns, 1), pr[:, :1] * s], -1).reshape(-1, 3)
    n = np.stack([pr[:, 2:3] * c, np.repeat(pr[:, 3:4], columns, 1), pr[:, 2:3] * s], -1).reshape(-1, 3)
    return p, n, _grid_faces(len(pr), columns)


class Toy:
    """Collects shapes. Everything has a color of its own, and one of a few finishes."""

    def __init__(self):
        self.parts = {}  # finish -> [(points, normals, faces, colors)]
        self.finish = "gloss"
        self.pose = []  # places everything that is added while it lasts
        self.fur = []  # (strands: count x points x 3, colors, thickness)

    # -- where things go

    def at(self, move=(0, 0, 0), rot=None, size=1.0):
        toy = self

        class Placed:
            def __enter__(self):
                toy.pose.append((np.asarray(move, float), turn(rot), size))

            def __exit__(self, *_):
                toy.pose.pop()
        return Placed()

    def add(self, points, normals, faces, colors, finish=None, local=None):
        if len(points) == 0:
            return self
        local = points if local is None else local
        for move, basis, size in reversed(self.pose):
            points = (points * size) @ basis.T + move
            normals = (normals / size) @ basis.T
        length = np.linalg.norm(normals, axis=1, keepdims=True)
        normals = normals / np.maximum(length, 1e-9)
        if isinstance(colors, str) or np.ndim(colors) == 1:
            colors = np.repeat(hexa(colors)[None], len(points), 0)
        self.parts.setdefault(finish or self.finish, []).append((points, normals, np.asarray(faces), colors, local))
        return self

    def _put(self, p, n, faces, at, rot, color, finish, grain=1):
        """grain: which of its own directions the fibres of wood run along."""
        basis = turn(rot)
        seed = np.asarray(at, float) * 7.31
        if callable(color):
            color = color(p)
        return self.add(p @ basis.T + np.asarray(at, float), n @ basis.T, faces, color, finish, local=np.roll(p, -grain, 1) + seed)

    # -- shapes

    def ball(self, at, size, color, rot=None, finish=None, detail=1.0):
        size = np.broadcast_to(np.asarray(size, float), 3)
        p, faces = _sphere(int(40 * detail), int(22 * detail))
        return self._put(p * size / 2, p / np.maximum(size, 1e-6), faces, at, rot, color, finish)

    def box(self, at, size, color, rot=None, soft=None, finish=None):
        size = np.asarray(size, float)
        soft = min(size.min() * 0.499, soft if soft is not None else min(0.06, size.min() * 0.36))
        n, sign, faces = _rounded()
        return self._put(sign * (size / 2 - soft) + n * soft, n, faces, at, rot, color, finish, int(np.argmax(size)))

    def tube(self, at, low, high, tall, color, rot=None, soft=None, finish=None, hollow=0.0):
        """low and high are how wide it is there. hollow is how deep it is open from above."""
        least = min(max(low, high), tall)
        soft = min(tall * 0.49, max(low, high) * 0.8, soft if soft is not None else min(0.05, least * 0.3))
        lean = math.atan2(low - high, tall)
        rows = []
        if hollow > 0:
            wall = max(soft * 2.0, 0.03)
            bottom = high + (low - high) * hollow / tall
            rows += [(0, tall / 2 - hollow, 0, 1), (max(bottom - wall - 0.02, 0), tall / 2 - hollow, 0, 1), (bottom - wall, tall / 2 - hollow + 0.02, -1, 0.2), (high - wall, tall / 2 - wall / 2, -1, 0)]
            for t in np.linspace(PI, 0, 9):
                rows.append((high - wall / 2 + math.cos(t) * wall / 2, tall / 2 - wall / 2 + math.sin(t) * wall / 2, math.cos(t), math.sin(t)))
        else:
            s = min(soft, high)
            rows.append((0, tall / 2, 0, 1))
            for t in np.linspace(PI / 2, lean, 8):
                rows.append((max(high - s * math.cos(lean) + math.cos(t) * s, 0), tall / 2 - s + math.sin(t) * s, math.cos(t), math.sin(t)))
        s = min(soft, low)
        for t in np.linspace(lean, -PI / 2, 8):
            rows.append((max(low - s * math.cos(lean) + math.cos(t) * s, 0), -tall / 2 + s + math.sin(t) * s, math.cos(t), math.sin(t)))
        rows.append((0, -tall / 2, 0, -1))
        p, n, faces = _lathe(rows)
        return self._put(p, n, faces, at, rot, color, finish)

    def lathe(self, at, profile, color, rot=None, finish=None, steps=8, sharp=False):
        """Turned on a wheel: (radius, height) from the top down, softened to a curve. color may be a function of height."""
        pr = np.asarray(profile, float)
        pr = pr if sharp else smooth(pr, steps)
        pr[:, 0] = np.maximum(pr[:, 0], 0)
        d = np.gradient(pr, axis=0)
        n = np.stack([-d[:, 1], d[:, 0]], 1)
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        p, normals, faces = _lathe(np.concatenate([pr, n], 1), 64)
        if callable(color):
            color = np.array([hexa(color(y)) for y in np.repeat(pr[:, 1], 64)])
        return self._put(p, normals, faces, at, rot, color, finish)

    def capsule(self, at, r, tall, color, rot=None, finish=None):
        up = turn(rot) @ np.array([0, max(tall / 2 - r, 0), 0])
        return self.path([np.asarray(at) - up, np.asarray(at) + up], r, color, finish=finish, soft=False)

    def ring(self, at, r, thick, color, rot=None, finish=None, flat=1.0):
        """Lies flat unless turned."""
        a = np.linspace(0, TAU, 25)
        rows = np.stack([r + np.cos(a) * thick, np.sin(a) * thick * flat, np.cos(a), np.sin(a) / flat], 1)[::-1]
        p, n, faces = _lathe(rows, 72)
        return self._put(p, n, faces, at, rot, color, finish)

    def path(self, points, r, color, finish=None, soft=True, steps=10, closed=False, flat=None):
        """A round bar along the points, with round ends. r may be a list, one for each point. flat: (direction, how thin)."""
        points = np.asarray(points, float)
        r = np.broadcast_to(np.asarray(r, float), len(points))
        line = np.concatenate([points, r[:, None]], 1)
        if soft and (len(points) > 2 or closed):
            line = smooth(line, steps, closed)
        p, rr = line[:, :3], np.maximum(line[:, 3], 1e-4)
        along = np.gradient(p, axis=0) if not closed else np.roll(p, -1, 0) - np.roll(p, 1, 0)
        along /= np.maximum(np.linalg.norm(along, axis=1, keepdims=True), 1e-9)
        side = np.cross(along[0], [0, 0, 1.0] if abs(along[0][2]) < 0.9 else [1.0, 0, 0])
        k = 20
        ang = np.arange(k) * TAU / k
        rows_p, rows_n = [], []

        def row(c, axis, u, w, radius, tilt):
            out = np.cos(ang)[:, None] * u + np.sin(ang)[:, None] * w
            n = out * math.cos(tilt) + axis * math.sin(tilt)
            rows_p.append(c + n * radius)
            rows_n.append(n)
        n = len(p)
        for i in range(n):
            side = side - along[i] * (side @ along[i])
            side /= max(np.linalg.norm(side), 1e-9)
            w = np.cross(along[i], side)
            if i == 0 and not closed:
                for t in np.linspace(-PI / 2, 0, 7)[:-1]:
                    row(p[i], along[i], side, w, rr[i], t)
            row(p[i], along[i], side, w, rr[i], 0.0)
            if i == n - 1 and not closed:
                for t in np.linspace(0, PI / 2, 7)[1:]:
                    row(p[i], along[i], side, w, rr[i], t)
        if closed:
            rows_p.append(rows_p[0]), rows_n.append(rows_n[0])
        pp, nn = np.concatenate(rows_p), np.concatenate(rows_n)
        if flat is not None:
            axis, thin = np.asarray(flat[0], float), flat[1]
            axis = axis / np.linalg.norm(axis)
            centers = np.repeat(np.concatenate([np.repeat(p[:1], 0 if closed else 6, 0), p, np.repeat(p[-1:], 1 if closed else 6, 0)]) if not closed else np.concatenate([p, p[:1]]), k, 0)
            off = pp - centers
            pp = centers + off - np.outer(off @ axis, axis) * (1 - thin)
            nn = nn + np.outer(nn @ axis, axis) * (1 / thin - 1)
        return self.add(pp, nn, _grid_faces(len(rows_p), k), color, finish)

    def surface(self, points, colors, thick=0.02, finish=None, back=None, local=None):
        """A thin skin over a grid of points, rows x columns x 3, with closed soft edges. back: the color behind."""
        p = np.asarray(points, float)
        rows, columns = p.shape[:2]
        n = np.cross(np.gradient(p, axis=1), np.gradient(p, axis=0))
        n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-12)
        r = np.minimum(np.arange(rows), np.arange(rows)[::-1])[:, None]
        c = np.minimum(np.arange(columns), np.arange(columns)[::-1])[None]
        edge = np.sqrt(1 - (1 - np.clip(np.minimum(r, c) / 2.0, 0, 1)) ** 2)[..., None]
        colors = np.broadcast_to(hexa(colors) if isinstance(colors, str) or np.ndim(colors) == 1 else colors, p.shape)
        behind = colors if back is None else np.broadcast_to(hexa(back) if isinstance(back, str) else back, p.shape)
        faces = _grid_faces(rows, columns, False)
        l = p if local is None else local
        for side, paint in ((1, colors), (-1, behind)):
            self.add((p + n * side * thick / 2 * edge).reshape(-1, 3), (n * side).reshape(-1, 3), faces.copy(), paint.reshape(-1, 3), finish, l.reshape(-1, 3))
        return self

    def leaf(self, at, reach, width, color, up=(0, 1, 0), bend=0.12, fold=0.25, veins=6, wave=0.0, finish="leaf", vein=None, shape=1.0, blunt=0.75, edge=None, thick=0.016, seed=0.0, twist=0.0, detail=1.0):
        """From its stem to its tip. up is where its face looks, bend how it curls down, fold how its halves rise, wave how its edge ruffles.
        shape moves its widest place toward the stem (below 1) or the tip; blunt makes its ends rounder when small."""
        at, reach = np.asarray(at, float), np.asarray(reach, float)
        long = np.linalg.norm(reach)
        y = reach / max(long, 1e-9)
        z = np.asarray(up, float) - y * (np.asarray(up, float) @ y)
        if np.linalg.norm(z) < 0.05:
            z = np.array([0, 0, 1.0]) - y * y[2]
        z /= np.linalg.norm(z)
        x = np.cross(y, z)
        rows, columns = int(64 * detail), int(41 * detail) | 1
        t, v = np.meshgrid(np.linspace(0, 1, rows), np.linspace(-1, 1, columns), indexing="ij")
        w = np.maximum(np.sin(PI * t ** shape), 0) ** blunt * width / 2 + long * 0.002
        rib = np.exp(-(v * w / (width * 0.035 * (1.15 - t))) ** 2)
        run = t * veins - np.abs(v) * w / long * veins * 1.1
        side = np.exp(-((run - np.rint(run)) / 0.1) ** 2) * np.abs(v) ** 0.3 * (1 - np.abs(v) ** 4) * step(t, 0.03, 0.12) if veins else 0 * t
        lift = fold * np.abs(v) ** 1.3 * w + bend * long * (np.sin(PI * t * 0.5) * 0.9 - 2.4 * t * t * 0.62)
        lift = lift - 0.02 * width * rib - 0.012 * width * side + wave * w * np.sin(t * 17 + seed * 5 + np.sign(v) * 1.3) * np.abs(v) ** 3
        a = twist * t
        px, pz = v * w * np.cos(a) - lift * np.sin(a), v * w * np.sin(a) + lift * np.cos(a)
        p = at + x * px[..., None] + y * (t * long)[..., None] + z * pz[..., None]
        base = hexa(color)
        c = blend(dark(base, 0.22), light(base, 0.1), t * 0.8 + 0.2 * np.abs(v))
        c = blend(c, vein if vein is not None else mix(light(base, 0.35), "#d9e88a", 0.3), np.maximum(rib * 0.75, side * 0.35))
        if edge is not None:
            c = blend(c, edge, step(np.abs(v), 0.8, 1.0) * 0.8)
        place = np.stack([t * long, v * w, 0 * t], -1) + np.sin(at * 9.1) * 5
        return self.surface(p, c, thick * min(1.0, width / 0.2), finish, back=blend(c, light(base, 0.2), 0.4 + 0 * t), local=place)

    def plate(self, outline, depth, color, at=(0, 0, 0), rot=None, soft=0.04, cell=None, finish=None, holes=(), dome=0.0, wide=None):
        """Cut from a thick sheet, all edges round. With dome it swells like a cushion, wide is how far in the swelling goes on."""
        pts = np.asarray(outline, float)
        low, high = pts.min(0), pts.max(0)
        cell = cell or max((high - low).max() / 110, 0.004)
        soft = min(soft, depth * 0.499)
        half = depth / 2
        wide = wide or (high - low).min() * 0.3
        pad = cell * 3
        gx = np.arange(low[0] - pad, high[0] + pad + cell, cell)
        gy = np.arange(low[1] - pad, high[1] + pad + cell, cell)
        x, y = np.meshgrid(gx, gy, indexing="ij")
        d = polygon_distance(x, y, pts)
        for hole in holes:
            d = np.maximum(d, -polygon_distance(x, y, hole))
        top = half + dome
        zc = min(cell, max(top * 2 / 10, cell * 0.3))
        gz = np.arange(-top - zc * 3, top + zc * 4, zc)
        swell = dome * np.sqrt(np.clip(1 - (1 - np.clip(-d / wide, 0, 1)) ** 2, 0, 1)) if dome else np.zeros_like(d)
        dd, zz, sw = d[..., None], np.abs(gz)[None, None], swell[..., None]
        ax, az = dd + soft, zz - half - sw + soft
        field = np.minimum(np.maximum(ax, az), 0) + np.sqrt(np.maximum(ax, 0) ** 2 + np.maximum(az, 0) ** 2) - soft
        p, n, faces = nets(field, np.array([gx[0], gy[0], gz[0]]), np.array([cell, cell, zc]))
        if callable(color):
            color = color(p)
        return self._put(p, n, faces, at, rot, color, finish)

    def more(self, other, move=(0, 0, 0), rot=None, size=1.0):
        with self.at(move, rot, size):
            for finish, parts in other.parts.items():
                for p, n, f, c, l in parts:
                    self.add(p, n, f, c, finish, l)
        return self

    def bounds(self):
        every = np.concatenate([p for parts in self.parts.values() for p, *_ in parts])
        return every.min(0), every.max(0)


# ---------------------------------------------------------------- clay: shapes that melt into each other

def nets(field, origin, cell):
    """The skin where the field is zero, made of small squares."""
    inside = field < 0
    n = np.array(field.shape)
    c = np.zeros(n - 1, np.int8)
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                c += inside[dx:n[0] - 1 + dx, dy:n[1] - 1 + dy, dz:n[2] - 1 + dz]
    cells = np.argwhere((c > 0) & (c < 8))
    if len(cells) == 0:
        return np.zeros((0, 3)), np.zeros((0, 3)), np.zeros((0, 4), int)
    number = np.full(n - 1, -1, np.int64)
    number[tuple(cells.T)] = np.arange(len(cells))
    middle, count = np.zeros((len(cells), 3)), np.zeros(len(cells))
    for corner in range(8):
        a = np.array([corner & 1, corner >> 1 & 1, corner >> 2 & 1])
        va = field[tuple((cells + a).T)]
        for axis in range(3):
            if a[axis]:
                continue
            b = a.copy()
            b[axis] = 1
            vb = field[tuple((cells + b).T)]
            cross = (va < 0) != (vb < 0)
            t = np.where(cross, va / np.where(cross, va - vb, 1), 0)
            spot = np.repeat(a[None].astype(float), len(cells), 0)
            spot[:, axis] += t
            middle += spot * cross[:, None]
            count += cross
    p = cells + middle / count[:, None]
    slope = [np.gradient(field, axis=i) / cell[i] for i in range(3)]

    def sample(g, q):
        i = np.clip(np.floor(q).astype(int), 0, n - 2)
        f = q - i
        out = 0
        for corner in range(8):
            a = np.array([corner & 1, corner >> 1 & 1, corner >> 2 & 1])
            w = np.prod(np.where(a, f, 1 - f), axis=1)
            out = out + g[tuple((i + a).T)] * w
        return out
    normals = np.stack([sample(g, p) for g in slope], 1)
    for _ in range(2):
        length = np.maximum((normals ** 2).sum(1), 1e-9)
        p = p - np.clip(sample(field, p)[:, None] * normals / length[:, None] / cell, -0.5, 0.5)
    normals = np.stack([sample(g, p) for g in slope], 1)
    quads = []
    for axis in range(3):
        u, w = (axis + 1) % 3, (axis + 2) % 3
        one = np.moveaxis(inside, axis, 0)
        change = np.argwhere(one[:-1] != one[1:])
        at = np.zeros((len(change), 3), int)
        rest = [i for i in range(3) if i != axis]
        at[:, axis], at[:, rest[0]], at[:, rest[1]] = change[:, 0], change[:, 1], change[:, 2]
        at = at[(at[:, u] > 0) & (at[:, w] > 0) & (at[:, u] < n[u] - 1) & (at[:, w] < n[w] - 1)]
        out = inside[tuple(at.T)]
        du, dw = np.eye(3, dtype=int)[u], np.eye(3, dtype=int)[w]
        q = np.stack([number[tuple((at - s).T)] for s in (0 * du, du, du + dw, dw)], 1)
        q[~out] = q[~out][:, ::-1]
        quads.append(q)
    return p * cell + origin, normals, np.concatenate(quads)


class Clay:
    """Eggs and limbs that flow into one skin, and can be painted."""

    def __init__(self, cell=0.012):
        self.cell, self.shapes, self.paints = cell, [], []
        self.lump_size, self.lump_depth, self.puff = 0.0, 0.0, 0.0
        self.clip, self.tint = None, None

    def ball(self, at, size, color, melt=0.06, rot=None, woolly=False, cut=False):
        size = np.broadcast_to(np.asarray(size, float), 3)
        self.shapes.append(dict(kind="egg", at=np.asarray(at, float), inv=turn(rot).T, r=size / 2, color=hexa(color), melt=melt, woolly=woolly, dig=cut, reach=size.max() / 2))
        return self

    def limb(self, a, b, ra, rb, color, melt=0.05, woolly=False, flat=False, cut=False):
        a, b = np.asarray(a, float), np.asarray(b, float)
        self.shapes.append(dict(kind="limb", a=a, ab=b - a, ra=ra, rb=rb, flat=flat, color=hexa(color), melt=melt, woolly=woolly, dig=cut, at=(a + b) / 2, reach=np.linalg.norm(b - a) / 2 + max(ra, rb)))
        return self

    def line(self, points, radii, color, melt=0.03, woolly=False):
        """A bent limb."""
        line = smooth(np.concatenate([np.asarray(points, float), np.broadcast_to(radii, len(points))[:, None]], 1), 6)
        for i in range(len(line) - 1):
            self.limb(line[i, :3], line[i + 1, :3], line[i, 3], line[i + 1, 3], color, melt if i == 0 else 0.004, woolly)
        return self

    def box(self, at, size, color, melt=0.03, rot=None, soft=0.04, cut=False):
        size = np.asarray(size, float)
        self.shapes.append(dict(kind="box", at=np.asarray(at, float), inv=turn(rot).T, r=size / 2 - soft, soft=soft, color=hexa(color), melt=melt, woolly=False, dig=cut, reach=np.linalg.norm(size) / 2))
        return self

    def paint(self, at, size, color, soft=0.12, rot=None, ragged=0.0):
        size = np.broadcast_to(np.asarray(size, float), 3)
        self.paints.append(dict(at=np.asarray(at, float), inv=turn(rot).T, r=size / 2, color=hexa(color), soft=soft, ragged=ragged))
        return self

    @staticmethod
    def _one(s, p):
        if s["kind"] == "limb":
            ab = s["ab"]
            along = ((p - s["a"]) @ ab) / max(ab @ ab, 1e-12)
            t = np.clip(along, 0, 1)
            d = np.linalg.norm(p - s["a"] - t[..., None] * ab, axis=-1) - (s["ra"] + (s["rb"] - s["ra"]) * t)
            return np.maximum(d, (along - 1) * np.linalg.norm(ab)) if s["flat"] else d
        q = (p - s["at"]) @ s["inv"].T
        if s["kind"] == "box":
            a = np.abs(q) - s["r"]
            return np.linalg.norm(np.maximum(a, 0), axis=-1) + np.minimum(a.max(-1), 0) - s["soft"]
        k0 = np.linalg.norm(q / s["r"], axis=-1)
        k1 = np.linalg.norm(q / s["r"] ** 2, axis=-1)
        return np.where(k1 > 1e-4, k0 * (k0 - 1) / np.maximum(k1, 1e-4), -s["r"].min())

    def _lump(self, p):
        q = p / self.lump_size
        base = np.floor(q)
        near = np.full(q.shape[:-1], 9.0)
        for x in (-1, 0, 1):
            for y in (-1, 0, 1):
                for z in (-1, 0, 1):
                    c = base + (x, y, z)
                    h = np.sin(c @ np.array([12.99, 78.23, 37.72])) * 43758.5
                    at = c + 0.5 + (np.stack([h % 1, h * 7.3 % 1, h * 13.7 % 1], -1) - 0.5) * 0.75
                    near = np.minimum(near, ((q - at) ** 2).sum(-1))
        return self.lump_depth * (1 - np.minimum(near * 1.5, 1.4))

    def skin(self, toy, finish=None):
        cell = self.cell
        solid = [s for s in self.shapes if not s["dig"]]
        low = np.min([s["at"] - s["reach"] for s in solid], 0) - self.puff - self.lump_depth - cell * 3
        high = np.max([s["at"] + s["reach"] for s in solid], 0) + self.puff + self.lump_depth + cell * 3
        if self.clip is not None:
            low, high = np.maximum(low, np.asarray(self.clip[0]) - cell * 3), np.minimum(high, np.asarray(self.clip[1]) + cell * 3)
        n = np.ceil((high - low) / cell).astype(int) + 1
        axes = [low[i] + np.arange(n[i]) * cell for i in range(3)]
        far = 0.12 + self.puff + self.lump_depth
        field = np.full(n, far, np.float32)
        for s in self.shapes:
            pad = s["melt"] + self.puff + self.lump_depth + cell * 3
            a = np.clip(np.floor((s["at"] - s["reach"] - pad - low) / cell).astype(int), 0, n)
            b = np.clip(np.ceil((s["at"] + s["reach"] + pad - low) / cell).astype(int) + 1, 0, n)
            if (b <= a).any():
                continue
            box = tuple(slice(a[i], b[i]) for i in range(3))
            p = np.stack(np.meshgrid(*[axes[i][box[i]] for i in range(3)], indexing="ij"), -1)
            one = self._one(s, p)
            if s["woolly"] and self.lump_depth:
                near = np.abs(one) < 0.2
                one[near] -= self._lump(p[near])
            d, melt = field[box], max(s["melt"], 1e-4)
            if s["dig"]:
                h = np.maximum(melt - np.abs(d + one), 0) / melt
                field[box] = np.maximum(d, -one) + h * h * melt * 0.25
            else:
                h = np.maximum(melt - np.abs(d - one), 0) / melt
                field[box] = np.minimum(d, one) - h * h * melt * 0.25
        field = field - self.puff
        if self.clip is not None:
            g = np.meshgrid(*axes, indexing="ij")
            for i in range(3):
                field = np.maximum(field, np.maximum(self.clip[0][i] - g[i], g[i] - self.clip[1][i]))
        p, normals, faces = nets(field.astype(np.float64), low, np.full(3, cell))
        colors = self.color(p)
        toy.add(p, normals, faces, colors, finish)
        return toy

    def color(self, p):
        total, weight = np.zeros((len(p), 3)), np.zeros(len(p))
        for s in self.shapes:
            near = np.linalg.norm(p - s["at"], axis=1) < s["reach"] + 0.1 + self.puff
            if near.any():
                d = self._one(s, p[near])
                w = np.exp(-np.maximum(-d if s["dig"] else d, -0.02) / 0.006)
                total[near] += s["color"] * w[:, None]
                weight[near] += w
        c = total / np.maximum(weight, 1e-30)[:, None]
        for s in self.paints:
            q = np.linalg.norm(((p - s["at"]) @ s["inv"].T) / s["r"], axis=1)
            if s["ragged"]:
                x, y, z = p.T
                q = q + s["ragged"] * (np.sin(x * 17 + y * 9) + np.sin(z * 15 - y * 13 + 1) + np.sin(x * 11 - z * 19)) / 3
            t = np.clip((q - 1 + s["soft"]) / max(2 * s["soft"], 1e-4), 0, 1)
            t = 1 - t * t * (3 - 2 * t)
            c = c * (1 - t[:, None]) + s["color"] * t[:, None]
        return self.tint(p, c) if self.tint else c


# ---------------------------------------------------------------- the studio

def _nodes(material):
    material.use_nodes = True
    tree = material.node_tree
    tree.nodes.clear()
    return tree


# rough and coat: how it shines. deep: light that goes under the skin. vary: how uneven its color is, in patches of 1 / patch.
# bump: how uneven its surface is, in grains of 1 / grain. stretch: patches and grains are this much longer along the fibres.
FINISHES = {
    "gloss": dict(rough=0.42, coat=0.25, deep=0.06, vary=0.05, patch=2.5),
    "satin": dict(rough=0.5, coat=0.08, deep=0.05, vary=0.05, patch=2.5),
    "soft": dict(rough=0.78, sheen=0.25, deep=0.08, vary=0.06, patch=3.0, bump=0.12, grain=40),
    "skin": dict(rough=0.36, coat=0.22, deep=0.16, vary=0.09, patch=4.0, bump=0.05, grain=26),
    "root": dict(rough=0.5, coat=0.08, deep=0.14, vary=0.10, patch=5.0, bump=0.12, grain=30),
    "leaf": dict(rough=0.46, coat=0.06, deep=0.12, vary=0.12, patch=4.0, bump=0.08, grain=24),
    "shell": dict(rough=0.52, coat=0.05, deep=0.14, vary=0.05, patch=6.0, bump=0.05, grain=70),
    "wood": dict(rough=0.55, coat=0.08, vary=0.28, patch=7.0, bump=0.22, grain=16, stretch=9.0),
    "stone": dict(rough=0.8, vary=0.16, patch=6.0, bump=0.3, grain=14),
    "clay": dict(rough=0.7, coat=0.04, vary=0.1, patch=5.0, bump=0.14, grain=30),
    "ceramic": dict(rough=0.22, coat=0.4, deep=0.05, vary=0.03, patch=3.0),
    "cloth": dict(rough=0.85, sheen=0.5, vary=0.07, patch=5.0, bump=0.2, grain=55),
    "wool": dict(rough=0.95, sheen=0.5, deep=0.15, vary=0.06, patch=5.0, bump=0.45, grain=22),
    "gold": dict(rough=0.32, metal=0.75, vary=0.04, patch=3.0, bump=0.03, grain=30),
    "pale": dict(rough=0.36, metal=0.55, coat=0.2, vary=0.03),
    "metal": dict(rough=0.3, metal=0.95, vary=0.08, patch=3.0, bump=0.03, grain=30),
    "gem": dict(rough=0.12, coat=0.8, deep=0.35, vary=0.22, patch=2.2),
    "cream": dict(rough=0.4, coat=0.15, deep=0.3, vary=0.03, patch=4.0),
    "bread": dict(rough=0.62, coat=0.1, deep=0.12, vary=0.16, patch=5.0, bump=0.2, grain=26),
    "glow": dict(rough=0.4, coat=0.3, deep=0.1, glow=0.7),
    "glass": dict(rough=0.06, coat=1.0),
    "eye": dict(rough=0.08, coat=1.0),
    "leather": dict(rough=0.5, coat=0.12, vary=0.16, patch=4.0, bump=0.16, grain=34),
    "straw": dict(rough=0.6, coat=0.05, deep=0.06, vary=0.14, patch=6.0, bump=0.12, grain=30),
    "earth": dict(rough=0.92, vary=0.22, patch=7.0, bump=0.6, grain=16),
    "face": dict(rough=0.48, coat=0.06, deep=0.22, vary=0.03, patch=3.0),
    "hairy": dict(rough=0.42, coat=0.1, vary=0.14, patch=5.0, bump=0.25, grain=18, stretch=5.0),
    "lit": dict(rough=0.3, coat=0.4, glow=0.55),
    "cloud": dict(rough=0.9, deep=0.35, sheen=0.2, glow=0.06),
    "moonlit": dict(rough=0.6, coat=0.1, deep=0.15, glow=0.18, vary=0.06, patch=3.0, bump=0.12, grain=12),
    "citrus": dict(rough=0.42, coat=0.15, deep=0.12, vary=0.05, patch=4.0, bump=0.22, grain=34),
    "husk": dict(rough=0.75, deep=0.04, vary=0.1, patch=6.0, bump=0.2, grain=24),
    "petal": dict(rough=0.6, coat=0.03, deep=0.22, vary=0.06, patch=4.0, sheen=0.15),
    "glazed": dict(rough=0.3, coat=0.35, deep=0.12, vary=0.12, patch=5.0, bump=0.14, grain=18),
    "fishskin": dict(rough=0.3, coat=0.35, metal=0.15, vary=0.06, patch=4.0),
    "goldfish": dict(rough=0.26, coat=0.4, metal=0.45, vary=0.05, patch=3.0),
    "finned": dict(rough=0.4, coat=0.15, deep=0.15, vary=0.10, patch=6.0),
    "crumbs": dict(rough=0.7, coat=0.08, deep=0.1, vary=0.22, patch=9.0, bump=0.6, grain=16),
    "paper": dict(rough=0.42, coat=0.25, vary=0.05, patch=3.0),
    "burlap": dict(rough=0.88, sheen=0.3, vary=0.12, patch=5.0, bump=0.4, grain=60),
    "knit": dict(rough=0.92, sheen=0.5, deep=0.05, vary=0.06, patch=5.0, bump=0.3, grain=34),
    "foliage": dict(rough=0.72, deep=0.10, vary=0.14, patch=6.0, bump=0.35, grain=20, sheen=0.2),
    "sun": dict(rough=0.4, coat=0.2, deep=0.15, glow=0.32, vary=0.05, patch=2.0),
    "hair": dict(rough=0.55, deep=0.0, sheen=0.1),
}


def _material(finish):
    of = dict(rough=0.5, coat=0.0, metal=0.0, deep=0.0, sheen=0.0, vary=0.0, patch=3.0, bump=0.0, grain=20.0, stretch=1.0, glow=0.0)
    of.update(FINISHES[finish])
    material = bpy.data.materials.new(finish)
    tree = _nodes(material)
    new, link = tree.nodes.new, tree.links.new
    out, skin, color = new("ShaderNodeOutputMaterial"), new("ShaderNodeBsdfPrincipled"), new("ShaderNodeAttribute")
    color.attribute_name = "Paint"
    put = lambda name, value: setattr(skin.inputs[name], "default_value", value)
    place = new("ShaderNodeAttribute")
    place.attribute_name = "Local"

    def noise(scale, detail, rough=0.55):
        spread_ = new("ShaderNodeMapping")
        spread_.inputs["Scale"].default_value = (scale / of["stretch"], scale, scale)
        n = new("ShaderNodeTexNoise")
        n.inputs["Scale"].default_value, n.inputs["Detail"].default_value, n.inputs["Roughness"].default_value = 1.0, detail, rough
        link(place.outputs["Vector"], spread_.inputs["Vector"]), link(spread_.outputs["Vector"], n.inputs["Vector"])
        return n.outputs["Fac"]

    def ramp(value, low, high):
        r = new("ShaderNodeMapRange")
        r.inputs["From Min"].default_value, r.inputs["From Max"].default_value = 0.3, 0.7
        r.inputs["To Min"].default_value, r.inputs["To Max"].default_value = low, high
        link(value, r.inputs["Value"])
        return r.outputs["Result"]
    painted = color.outputs["Color"]
    if of["vary"]:
        tint = new("ShaderNodeHueSaturation")
        n = noise(of["patch"], 5)
        link(painted, tint.inputs["Color"]), link(ramp(n, 1 - of["vary"], 1 + of["vary"]), tint.inputs["Value"])
        link(ramp(n, 0.5 - of["vary"] * 0.06, 0.5 + of["vary"] * 0.06), tint.inputs["Hue"])
        painted = tint.outputs["Color"]
        link(ramp(n, of["rough"] * 0.88, min(of["rough"] * 1.12, 1)), skin.inputs["Roughness"])
    else:
        put("Roughness", of["rough"])
    link(painted, skin.inputs["Base Color"])
    if of["bump"]:
        rise = new("ShaderNodeBump")
        rise.inputs["Strength"].default_value, rise.inputs["Distance"].default_value = of["bump"], 0.03
        link(noise(of["grain"], 3), rise.inputs["Height"]), link(rise.outputs["Normal"], skin.inputs["Normal"])
    link(painted, skin.inputs["Emission Color"])
    put("Emission Strength", of["glow"]), put("Metallic", of["metal"])
    put("Coat Weight", of["coat"]), put("Coat Roughness", 0.16 if of["coat"] < 0.6 else 0.05)
    put("Sheen Weight", of["sheen"]), put("Sheen Roughness", 0.45)
    put("Subsurface Weight", of["deep"]), put("Subsurface Radius", (0.16, 0.08, 0.05)), put("Subsurface Scale", 1.0)
    if finish == "glass":
        # Clear in the middle, bright at the edges, without the noise of real refraction.
        clear, edge, scale, blend = new("ShaderNodeBsdfTransparent"), new("ShaderNodeLayerWeight"), new("ShaderNodeMapRange"), new("ShaderNodeMixShader")
        edge.inputs["Blend"].default_value = 0.3
        scale.inputs["To Min"].default_value, scale.inputs["To Max"].default_value = 0.1, 0.75
        link(edge.outputs["Facing"], scale.inputs["Value"]), link(scale.outputs["Result"], blend.inputs["Fac"])
        link(clear.outputs[0], blend.inputs[1]), link(skin.outputs[0], blend.inputs[2]), link(blend.outputs[0], out.inputs["Surface"])
    else:
        link(skin.outputs[0], out.inputs["Surface"])
    return material


def _lamp(name, at, size, power, color):
    from mathutils import Vector
    data = bpy.data.lights.new(name, "AREA")
    data.shape, data.size, data.energy, data.color = "DISK", size, power, color
    lamp = bpy.data.objects.new(name, data)
    x, y, z = at
    lamp.location = (x, -z, y)
    lamp.rotation_euler = (-Vector(lamp.location)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(lamp)


PITCH = 0.32  # how far the camera looks down
DISTANCE = 9.0


def studio(samples=20, size=SIZE * 2):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    c = scene.cycles
    c.samples, c.use_adaptive_sampling, c.adaptive_threshold = samples, True, 0.04
    c.use_denoising, c.denoiser = True, "OPENIMAGEDENOISE"
    c.max_bounces, c.diffuse_bounces, c.glossy_bounces, c.transparent_max_bounces = 5, 3, 2, 8
    c.sample_clamp_indirect = 3.0
    r = scene.render
    r.resolution_x = r.resolution_y = size
    r.film_transparent = True
    r.image_settings.file_format, r.image_settings.color_mode, r.image_settings.color_depth = "PNG", "RGBA", "16"
    looks = [i.identifier for i in scene.view_settings.bl_rna.properties["view_transform"].enum_items]
    try:
        scene.view_settings.view_transform = "Khronos PBR Neutral"
    except TypeError:
        print("views:", looks)
        scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("Sky")
    scene.world = world
    tree = _nodes(world)
    nodes, link = tree.nodes, tree.links.new
    out, back = nodes.new("ShaderNodeOutputWorld"), nodes.new("ShaderNodeBackground")
    place, split, ramp = nodes.new("ShaderNodeTexCoord"), nodes.new("ShaderNodeSeparateXYZ"), nodes.new("ShaderNodeValToRGB")
    scale = nodes.new("ShaderNodeMapRange")
    scale.inputs["From Min"].default_value = -1
    link(place.outputs["Generated"], split.inputs[0]), link(split.outputs["Z"], scale.inputs["Value"]), link(scale.outputs["Result"], ramp.inputs["Fac"])
    stops = ramp.color_ramp.elements
    stops[0].position, stops[0].color = 0.1, (0.42, 0.33, 0.29, 1)
    stops[1].position, stops[1].color = 0.95, (1.0, 1.0, 1.05, 1)
    middle = stops.new(0.5)
    middle.color = (0.5, 0.52, 0.6, 1)
    link(ramp.outputs["Color"], back.inputs["Color"]), link(back.outputs[0], out.inputs["Surface"])
    back.inputs["Strength"].default_value = 0.75
    _lamp("key", (-3.6, 5.4, 4.6), 3.6, 520, (1.0, 0.95, 0.87))
    _lamp("front", (3.2, 1.2, 7.0), 5.0, 90, (0.95, 0.96, 1.0))
    _lamp("rim", (3.6, 3.6, -4.6), 2.6, 420, (1.0, 0.88, 0.72))
    _lamp("edge", (-4.8, 1.6, -3.6), 2.4, 220, (0.82, 0.9, 1.0))
    camera = bpy.data.objects.new("Eye", bpy.data.cameras.new("Eye"))
    camera.rotation_euler = (PI / 2 - PITCH, 0, 0)
    camera.location = (0, -DISTANCE * math.cos(PITCH), DISTANCE * math.sin(PITCH))
    scene.collection.objects.link(camera)
    scene.camera = camera
    return scene


def _strands(toy, basis, middle, scale):
    """Real hair, one curve each."""
    longest = max(part[0].shape[1] for part in toy.fur)

    def evened(line):
        """The same strands with as many points as the longest ones."""
        n = line.shape[1]
        if n == longest:
            return line
        q = np.linspace(0, n - 1, longest)
        i = np.minimum(q.astype(int), n - 2)
        return line[:, i] + (line[:, i + 1] - line[:, i]) * (q - i)[None, :, None]
    toy.fur = [(evened(part[0]), *part[1:]) for part in toy.fur]
    p, c, thick = (np.concatenate([part[i] for part in toy.fur]) for i in range(3))
    n, k = p.shape[:2]
    p = ((p.reshape(-1, 3) - middle) @ basis.T) * scale
    hair = bpy.data.hair_curves.new("Hair")
    hair.add_curves([k] * n)
    hair.attributes["position"].data.foreach_set("vector", np.stack([p[:, 0], -p[:, 2], p[:, 1]], 1).astype(np.float32).ravel())
    radius = hair.attributes.get("radius") or hair.attributes.new("radius", "FLOAT", "POINT")
    radius.data.foreach_set("value", (thick[:, None] * np.linspace(1, 0.15, k)[None] * scale).astype(np.float32).ravel())
    paint = hair.attributes.new("Paint", "FLOAT_COLOR", "CURVE")
    paint.data.foreach_set("color", np.concatenate([linear(c), np.ones((n, 1))], 1).astype(np.float32).ravel())
    if "hair" not in _paints:
        _paints["hair"] = _material("hair")
    hair.materials.append(_paints["hair"])
    thing = bpy.data.objects.new("Hair", hair)
    bpy.context.scene.collection.objects.link(thing)
    return thing


_paints = {}


def _build(toy, basis, middle, scale):
    objects = []
    for finish, parts in toy.parts.items():
        first, points, normals, faces, colors, local = 0, [], [], [], [], []
        for p, n, f, c, l in parts:
            local.append(l * scale)
            points.append(((p - middle) @ basis.T) * scale), normals.append(n @ basis.T), faces.append(f + first), colors.append(c)
            first += len(p)
        p, n, f, c = np.concatenate(points), np.concatenate(normals), np.concatenate(faces), np.concatenate(colors)
        ab, cd = p[f[:, 2]] - p[f[:, 0]], p[f[:, 3]] - p[f[:, 1]]
        wrong = (np.cross(ab, cd) * n[f].sum(1)).sum(1) < 0
        f[wrong] = f[wrong][:, ::-1]
        mesh = bpy.data.meshes.new(finish)
        mesh.vertices.add(len(p)), mesh.loops.add(f.size), mesh.polygons.add(len(f))
        mesh.vertices.foreach_set("co", np.stack([p[:, 0], -p[:, 2], p[:, 1]], 1).astype(np.float32).ravel())
        mesh.loops.foreach_set("vertex_index", f.astype(np.int32).ravel())
        mesh.polygons.foreach_set("loop_start", np.arange(0, f.size, f.shape[1], dtype=np.int32))
        mesh.polygons.foreach_set("use_smooth", np.ones(len(f), bool))
        paint = mesh.attributes.new("Paint", "FLOAT_COLOR", "POINT")
        paint.data.foreach_set("color", np.concatenate([linear(c), np.ones((len(c), 1))], 1).astype(np.float32).ravel())
        place = mesh.attributes.new("Local", "FLOAT_VECTOR", "POINT")
        place.data.foreach_set("vector", np.concatenate(local).astype(np.float32).ravel())
        mesh.update()
        out = np.stack([n[:, 0], -n[:, 2], n[:, 1]], 1).astype(np.float32)
        mesh.normals_split_custom_set_from_vertices(out)
        if finish not in _paints:
            _paints[finish] = _material(finish)
        mesh.materials.append(_paints[finish])
        thing = bpy.data.objects.new(finish, mesh)
        bpy.context.scene.collection.objects.link(thing)
        objects.append(thing)
    if toy.fur:
        objects.append(_strands(toy, basis, middle, scale))
    return objects


def shoot(toy, file, yaw=0.0, tilt=0.0, roll=0.0, scratch=None, fill=FILL, frame=None):
    """Renders a toy into a picture that it fills. yaw, tilt and roll turn it in front of the camera, never the light.
    frame: (low, high) corners of a box to look at instead of everything, for portraits."""
    scene = bpy.context.scene
    basis = turn((0, 0, roll)) @ turn((tilt, 0, 0)) @ turn((0, yaw, 0))
    every = np.concatenate([p for parts in toy.parts.values() for p, *_ in parts])
    if toy.fur:  # the hair fits in too, but for a few stray ends
        ends = np.concatenate([part[0][:, -1] for part in toy.fur])
        seen = (ends @ basis.T)[:, :2]
        low, high = np.quantile(seen, 0.004, axis=0), np.quantile(seen, 0.996, axis=0)
        every = np.concatenate([every, ends[((seen >= low) & (seen <= high)).all(1)]])
    if frame is not None:
        corner = np.array([[frame[(i >> k) & 1][k] for k in range(3)] for i in range(8)], float)
    else:
        corner = every
    q = corner @ basis.T
    middle = basis.T @ ((q.min(0) + q.max(0)) / 2)
    scale = 2.0 / (q.max(0) - q.min(0)).max()
    objects = _build(toy, basis, middle, scale)
    q = ((corner - middle) @ basis.T) * scale
    c, s = math.cos(PITCH), math.sin(PITCH)
    y, z = q[:, 1] * c - q[:, 2] * s, DISTANCE - (q[:, 1] * s + q[:, 2] * c)
    u, v = q[:, 0] / z, y / z
    wide = max(u.max() - u.min(), v.max() - v.min()) / fill
    lens = scene.camera.data
    lens.sensor_width, lens.lens = 36.0, 36.0 / wide
    lens.shift_x, lens.shift_y = (u.max() + u.min()) / 2 / wide, (v.max() + v.min()) / 2 / wide
    raw = os.path.join(scratch, "raw.png")
    scene.render.filepath = raw
    bpy.ops.render.render(write_still=True)
    for thing in objects:
        data = thing.data
        bpy.data.objects.remove(thing)
        (bpy.data.meshes if isinstance(data, bpy.types.Mesh) else bpy.data.hair_curves).remove(data)
    finish(load(raw), file)


# ---------------------------------------------------------------- pictures

def load(file):
    picture = bpy.data.images.load(file, check_existing=False)
    picture.colorspace_settings.name = "Non-Color"
    picture.alpha_mode = "CHANNEL_PACKED"
    w, h = picture.size
    data = np.empty(w * h * 4, np.float32)
    picture.pixels.foreach_get(data)
    bpy.data.images.remove(picture)
    return data.reshape(h, w, 4)[::-1].astype(np.float64)


def save(data, file):
    h, w = data.shape[:2]
    picture = bpy.data.images.new("out", w, h, alpha=True)
    picture.colorspace_settings.name = "Non-Color"
    picture.alpha_mode = "CHANNEL_PACKED"
    picture.pixels.foreach_set(np.clip(data[::-1], 0, 1).astype(np.float32).ravel())
    picture.filepath_raw, picture.file_format = file, "PNG"
    picture.save()
    bpy.data.images.remove(picture)


def blur(a, sigma):
    r = int(sigma * 3) + 1
    k = np.exp(-(np.arange(-r, r + 1) / sigma) ** 2 / 2)
    k /= k.sum()
    for axis in (0, 1):
        pad = [(0, 0)] * a.ndim
        pad[axis] = (r, r)
        big = np.pad(a, pad)
        a = sum(w * np.take(big, np.arange(i, i + a.shape[axis]), axis) for i, w in enumerate(k))
    return a


def spread(alpha, r):
    """Grows what is there by r points, with a soft edge."""
    out = alpha.copy()
    reach = int(r) + 1
    h, w = alpha.shape
    big = np.pad(alpha, reach)
    for dy in range(-reach, reach + 1):
        for dx in range(-reach, reach + 1):
            k = np.clip(r + 0.5 - math.hypot(dx, dy), 0, 1)
            if k > 0:
                out = np.maximum(out, big[reach + dy:reach + dy + h, reach + dx:reach + dx + w] * k)
    return out


def finish(data, file):
    """Half the size, and nothing else than a breath of contrast."""
    color, alpha = data[..., :3], data[..., 3:]
    gray = (color @ [0.3, 0.59, 0.11])[..., None]
    color = np.clip(gray + (color - gray) * 1.05, 0, 1)
    color = color + 0.035 * np.sin((color - 0.5) * TAU)
    step = data.shape[0] // SIZE
    small = lambda a: a.reshape(SIZE, step, SIZE, step, -1).mean((1, 3))
    a = small(alpha)
    save(np.concatenate([small(color * alpha) / np.maximum(a, 1e-5), a], -1), file)


def sheet(files, target, columns=10, size=256, ground="#fff3da", gap=8):
    rows = math.ceil(len(files) / columns)
    side = size + gap
    page = np.ones((rows * side + gap, columns * side + gap, 4))
    page[..., :3] = hexa(ground)
    for i, file in enumerate(files):
        if not os.path.exists(file):
            continue
        a = load(file)
        n = a.shape[0]
        if n != size:
            pre = np.concatenate([a[..., :3] * a[..., 3:], a[..., 3:]], -1)
            edge = np.linspace(0, n, size + 1)
            total = np.pad(pre.cumsum(0).cumsum(1), ((1, 0), (1, 0), (0, 0)))
            k = np.rint(edge).astype(int)
            if n % size == 0 or n > size:
                area = (np.diff(k)[:, None] * np.diff(k)[None])[..., None]
                pre = (total[k[1:]][:, k[1:]] - total[k[:-1]][:, k[1:]] - total[k[1:]][:, k[:-1]] + total[k[:-1]][:, k[:-1]]) / area
            else:
                pick = np.minimum((np.arange(size) * n / size).astype(int), n - 1)
                pre = pre[pick][:, pick]
        else:
            pre = np.concatenate([a[..., :3] * a[..., 3:], a[..., 3:]], -1)
        y, x = gap + i // columns * side, gap + i % columns * side
        spot = page[y:y + size, x:x + size]
        spot[..., :3] = pre[..., :3] + spot[..., :3] * (1 - pre[..., 3:])
    save(page, target)
