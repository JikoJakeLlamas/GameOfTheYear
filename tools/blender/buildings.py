"""The farmhouse, the barn with its silo, and what stands around them. tools/blender/run.sh buildings.py"""
import math
from kit import *


def roof(m, ridge_a, ridge_b, down, drop, flare, thick=0.13, alpha=ROOF, shift=0.0, trim=3, ends=(True, True)):
    """One side of a roof below its ridge. down: how far out it goes, as (x, z) and drop how far down. It swings out a little at the eaves."""
    a, b = V(ridge_a), V(ridge_b)
    out = V((down[0], 0, down[1]))
    steps = [0.0, 0.36, 0.7, 1.0]
    sink = [0.0, 0.42 + flare * 0.2, 0.78 + flare * 0.24, 1.0]
    line = [(out * s - V((0, drop * k, 0))) for s, k in zip(steps, sink)]
    along = (b - a).normalized()
    way = 0.0
    total = sum((line[i + 1] - line[i]).length for i in range(3))
    for i in range(3):
        p, q = line[i], line[i + 1]
        normal = along.cross((q - p)).normalized()
        if normal.y < 0:
            normal = -normal
        lift = normal * thick / 2
        long = (q - p).length
        pts = [a + q + lift, b + q + lift, b + p + lift, a + p + lift]
        if (pts[1] - pts[0]).cross(pts[2] - pts[0]).dot(normal) < 0:
            pts = [pts[1], pts[0], pts[3], pts[2]]
        u = (pts[1] - pts[0]).normalized()
        m.poly(pts, "shingles", u, (p - q).normalized(), pts[0], (shift, total - way - long), alpha, 1.0)
        under = [x - lift * 2 for x in pts][::-1]
        m.poly(under, "brown_planks", along, None, under[0], (0, 0), PLAIN, 1.5)
        way += long
        for end, here, face in ((ends[0], a, -along), (ends[1], b, along)):
            if end:  # a board along the slanted edge
                m.beam(here + p + face * 0.03 - normal * 0.03, here + q + face * 0.03 - normal * 0.03, 0.2, 0.07, trim, face, ends=i == 2)
    # the lowest row of shingles, seen from the side
    q = line[3]
    face = out.normalized()
    n = max(3, round((b - a).length / 0.34))
    for i in range(n):
        s0, s1 = (i + 0.04) / n, (i + 0.96) / n
        lower = 0.02 * ((i * 7) % 3)
        c = a.lerp(b, s0) + q
        d = a.lerp(b, s1) + q
        up = V((0, thick * 0.75, 0))
        low = V((0, -thick * 0.62 - lower, 0))
        pts = [c + low + face * 0.03, d + low + face * 0.03, d + up, c + up]
        if (pts[1] - pts[0]).cross(pts[2] - pts[0]).dot(face) < 0:
            pts = [pts[1], pts[0], pts[3], pts[2]]
        s = (i * 0.333) % 2.6
        m.face(pts, [atlas_uv("shingles", s + 0.03, 0.29), atlas_uv("shingles", s + 0.3, 0.29), atlas_uv("shingles", s + 0.3, 0.42), atlas_uv("shingles", s + 0.03, 0.42)], alpha)


def ridge(m, a, b, alpha=ROOF, wide=0.2):
    a, b = V(a), V(b)
    way = (b - a).normalized()
    side = way.cross(V((0, 1, 0)))
    n = max(2, round((b - a).length / 0.36))
    for i in range(n):
        p, q = a.lerp(b, (i - 0.05) / n), a.lerp(b, (i + 0.98) / n)
        rise = V((0, 0.03 * (i % 2), 0))
        s = (i * 0.333) % 2.6
        for k in (-1, 1):
            low = side * k * wide - V((0, wide * 0.8, 0))
            m._facing([p + low + rise, q + low + rise, q + rise + V((0, 0.05, 0)), p + rise + V((0, 0.05, 0))],
                      [atlas_uv("shingles", s + 0.04, 0.3), atlas_uv("shingles", s + 0.3, 0.3), atlas_uv("shingles", s + 0.3, 0.5), atlas_uv("shingles", s + 0.04, 0.5)], side * k + V((0, 1, 0)), alpha)


def window(m, middle, w, h, kind=0, box=True, shutters=False):
    x, y, z = middle
    area = [(0.06, 0.06, 1.38, 1.38), (1.56, 0.06, 1.38, 1.38)][kind]
    m.picture((x - w / 2, y - h / 2, z + 0.05), (w, 0, 0), (0, h, 0), "windows", area, GLOW)
    for side in (-1, 1):
        m.beam((x + side * w / 2, y - h / 2, z + 0.04), (x + side * w / 2, y + h / 2, z + 0.04), 0.09, 0.14, 2)
        if shutters:
            m.box((x + side * (w / 2 + 0.17), y, z + 0.04), (0.26, h * 1.02, 0.06), "brown_planks", (0.1, 0.2), skip="zy", alpha=PLAIN)
    m.beam((x - w / 2 - 0.09, y + h / 2 + 0.02, z + 0.05), (x + w / 2 + 0.09, y + h / 2 + 0.02, z + 0.05), 0.12, 0.17, 2)
    m.beam((x - w / 2 - 0.1, y - h / 2 - 0.02, z + 0.07), (x + w / 2 + 0.1, y - h / 2 - 0.02, z + 0.07), 0.1, 0.22, 4)
    if box:
        m.box((x, y - h / 2 - 0.19, z + 0.17), (w + 0.08, 0.2, 0.24), "brown_planks", (0.3, 0.9), skip="zy")
        m.quad((x - w / 2, y - h / 2 - 0.1, z + 0.28), (w, 0, 0), (0, 0, -0.2), "soil")


def lantern(m, at):
    x, y, z = at
    dark = swatch(0, 0)
    m.lathe((x, y - 0.13, z), [(0.0, 0), (0.09, 0.0), (0.09, 0.03), (0.07, 0.03)], 6, dark, smooth=False)
    m.lathe((x, y - 0.1, z), [(0.062, 0), (0.078, 0.2)], 6, atlas_uv("windows", 2.2, 2.2), GLOW, smooth=False)
    m.lathe((x, y + 0.1, z), [(0.13, -0.01), (0.03, 0.1), (0.0, 0.14)], 6, dark, smooth=False)
    m.box((x, y + 0.2, z - 0.1), (0.03, 0.03, 0.24), "swatches", (0.1, 2.7), piece=9, squeeze=(0.1, 0.1))


def barrel(m, at, r=0.27, h=0.66, turn=0.0):
    def uv(t, j):
        return atlas_uv("door_barrel", 1.5 + t * 1.5, 0.05 + 2.9 * [0, 0.12, 0.33, 0.67, 0.88, 1][j])
    m.lathe(at, [(r * 0.8, 0), (r * 0.89, h * 0.12), (r, h * 0.33), (r, h * 0.67), (r * 0.89, h * 0.88), (r * 0.8, h)], 14, uv, turn=turn)
    m.lathe((at[0], at[1] + h, at[2]), [(r * 0.8, 0), (r * 0.7, 0.0), (r * 0.7, -0.05), (0, -0.05)], 14, lambda t, j: atlas_uv("brown_planks", 0.7 + 0.4 * math.sin(t * 6.28) * [1, 0.9, 0.9, 0][j], 0.8 + 0.4 * math.cos(t * 6.28) * [1, 0.9, 0.9, 0][j]), smooth=False)


def crate(m, at, s=0.6, turn=0.0):
    keep = m.move
    m.move = keep @ Matrix.Translation(V(at)) @ Matrix.Rotation(turn, 4, "Y")
    m.box((0, s / 2, 0), (s * 0.94, s * 0.94, s * 0.94), "brown_planks", (0.2, 0.4), skip="y", squeeze=(1.6, 1.0))
    h = s / 2
    for x in (-1, 1):
        for z in (-1, 1):
            m.beam((x * h * 0.93, 0, z * h * 0.93), (x * h * 0.93, s, z * h * 0.93), 0.09, 0.09, 4, (0, 0, 1), back=True)
    for y in (0.045, s - 0.045):
        for z in (-1, 1):
            m.beam((-h, y, z * h * 0.95), (h, y, z * h * 0.95), 0.09, 0.08, 2, (0, 0, z))
            m.beam((z * h * 0.95, y, -h), (z * h * 0.95, y, h), 0.09, 0.08, 2, (z, 0, 0))
    m.beam((-h * 0.8, 0.1, h * 0.95), (h * 0.8, s - 0.1, h * 0.95), 0.08, 0.05, 4)
    m.move = keep


def bale(m, at, turn=0.0, size=(0.92, 0.56, 0.62)):
    keep = m.move
    m.move = keep @ Matrix.Translation(V(at)) @ Matrix.Rotation(turn, 4, "Y")
    w, h, d = (s / 2 for s in size)
    r = 0.07
    ring = [(-d + r, 0), (-d, r), (-d, 2 * h - r), (-d + r, 2 * h), (d - r, 2 * h), (d, 2 * h - r), (d, r), (d - r, 0)]
    far = [0]
    for i in range(8):
        far.append(far[-1] + math.dist(ring[i], ring[(i + 1) % 8]))
    for i in range(1, 7):
        a, b = ring[i], ring[i + 1] if i < 7 else ring[0]
        for x0, x1 in ((-w, 0), (0, w)):
            pts = [V((x0, a[1], a[0])), V((x1, a[1], a[0])), V((x1, b[1], b[0])), V((x0, b[1], b[0]))]
            m._facing(pts, [atlas_uv("hay", 0.3 + x + w, 0.2 + f) for x, f in ((x0, far[i]), (x1, far[i]), (x1, far[i + 1]), (x0, far[i + 1]))], V((0, (a[1] + b[1]) / 2 - h, (a[0] + b[0]) / 2)))
    for side in (-1, 1):
        pts = [V((side * w, y, z)) for z, y in ring]
        m._facing(pts, [atlas_uv("hay", 1.8 + z, 1.5 + y) for z, y in ring], V((side, 0, 0)))
        for i in range(1, 6):  # a cord around it
            a, b = ring[i], ring[i + 1]
            out = lambda p: V((0, p[1] - h, p[0])) * 0.02 + V((side * w * 0.5, p[1], p[0]))
            m._facing([out(a) - V((0.022, 0, 0)), out(a) + V((0.022, 0, 0)), out(b) + V((0.022, 0, 0)), out(b) - V((0.022, 0, 0))], [swatch(7, 5)] * 4, V((0, (a[1] + b[1]) / 2 - h, (a[0] + b[0]) / 2)))
    m.move = keep


def house():
    m = Model("house_1")
    wide, back, front, eaves, top = 2.34, -1.7, 0.95, 2.72, 4.55
    middle = (back + front) / 2
    bay, bay_front, bay_top, bay_eaves = 1.28, 1.42, 4.5, 2.66
    base = 0.92
    # walls: stone below, plaster above
    for x0, x1, z in ((-wide, -bay, front), (bay, wide, front), (-bay, bay, bay_front)):
        m.quad((x0, 0, z), (x1 - x0, 0, 0), (0, base, 0), "stones", (x0 + 3, 0), piece=0.6)
        m.quad((x0, base, z), (x1 - x0, 0, 0), (0, eaves - base, 0), "plaster", (x0 + 3, 0.4), WALLS, 0.6)
        m.beam((x0, base, z + 0.02), (x1, base, z + 0.02), 0.13, 0.1, 0, ends=False)
    m.poly([(-bay, eaves, bay_front), (bay, eaves, bay_front), (0, bay_top - 0.12, bay_front)], "plaster", (1, 0, 0), None, None, (0.3, 0.2), WALLS, 0.6)
    for side in (-1, 1):
        for z0, z1, x in ((back, front, side * wide), (front, bay_front, side * bay)):
            for y0, y1, cell, alpha in ((0, base, "stones", PLAIN), (base, eaves, "plaster", WALLS)):
                c, r = ((x, y0, z1), (0, 0, z0 - z1)) if side > 0 else ((x, y0, z0), (0, 0, z1 - z0))
                m.quad(c, r, (0, y1 - y0, 0), cell, (0.4, y0), alpha, 0.7)
        m.poly([V((side * wide, eaves, front)), V((side * wide, eaves, back)), V((side * wide, top - 0.1, middle))][::side], "plaster", (0, 0, -side), None, None, (0, 0), WALLS, 0.8)
        m.beam((side * (wide + 0.02), base, back), (side * (wide + 0.02), base, front), 0.13, 0.1, 0, (side, 0, 0), ends=False)
        for z in (back + 0.08, middle, front - 0.08):
            m.beam((side * (wide + 0.02), base, z), (side * (wide + 0.02), eaves, z), 0.15, 0.1, 1, (side, 0, 0), ends=False)
    m.quad((wide, 0, back), (-2 * wide, 0, 0), (0, eaves, 0), "plaster", (0, 0), WALLS, 1.5)
    # timber frame
    for x, z in ((-wide + 0.07, front), (wide - 0.07, front), (-bay + 0.08, bay_front), (bay - 0.08, bay_front)):
        m.beam((x, base - 0.05, z + 0.03), (x, eaves, z + 0.03), 0.18, 0.13, 1, start=x + 3, ends=False)
    m.beam((-bay - 0.05, eaves, bay_front + 0.04), (bay + 0.05, eaves, bay_front + 0.04), 0.18, 0.16, 0, start=0.4)
    for side in (-1, 1):
        m.beam((side * 0.66, eaves + 0.05, bay_front + 0.03), (side * 0.66, eaves + 0.68, bay_front + 0.03), 0.11, 0.08, 1, ends=False)
        m.beam((side * (bay - 0.12), eaves - 0.55, bay_front + 0.03), (side * (bay - 0.5), eaves - 0.08, bay_front + 0.03), 0.11, 0.08, 1, ends=False)
        m.beam((side * (wide - 0.12), base + 0.1, front + 0.02), (side * (wide - 0.12), base + 0.12, front + 0.02), 0.1, 0.06, 1)
        # brackets that carry the gable
        m.beam((side * (bay + 0.02), eaves - 0.5, bay_front + 0.05), (side * (bay + 0.02), eaves - 0.02, bay_front + 0.36), 0.11, 0.11, 0, (side, 0, 0))
    m.beam((0, bay_top - 0.95, bay_front + 0.05), (0, bay_top - 0.1, bay_front + 0.05), 0.13, 0.1, 0, ends=False)
    m.beam((-0.5, bay_top - 0.78, bay_front + 0.06), (0.5, bay_top - 0.78, bay_front + 0.06), 0.13, 0.1, 0)
    # door with its lamp and steps
    m.picture((-0.52, 0.3, bay_front + 0.06), (1.04, 0, 0), (0, 2.08, 0), "door_barrel", (0.02, 0.05, 1.46, 2.8), GLOW)
    for side in (-1, 1):
        m.beam((side * 0.55, 0.3, bay_front + 0.06), (side * 0.55, 2.38, bay_front + 0.06), 0.13, 0.16, 5, ends=False)
    m.beam((-0.68, 2.4, bay_front + 0.08), (0.68, 2.4, bay_front + 0.08), 0.17, 0.2, 5)
    lantern(m, (-0.92, 1.92, bay_front + 0.17))
    for i, (w, d) in enumerate(((2.0, 0.94), (1.72, 0.66), (1.46, 0.38))):
        m.box((0, 0.05 + i * 0.1, bay_front + d / 2 - 0.02), (w, 0.11, d), "stones", (0.2 + i * 0.4, 0.06 + i * 0.375), skip="yz", piece=0.7)
    # windows
    for x in (-1.8, 1.8):
        window(m, (x, 1.62, front), 0.74, 0.84, 0)
    window(m, (0, 3.2, bay_front), 0.78, 0.7, 1, False)
    # roofs
    over = 0.2
    for side, reach in ((1, front - middle + over), (-1, middle - back + over)):
        roof(m, (-wide - 0.26, top, middle), (wide + 0.26, top, middle), (0, side * reach), top - eaves + 0.06, 0.8)
    ridge(m, (-wide - 0.3, top + 0.1, middle), (wide + 0.3, top + 0.1, middle))
    for side in (-1, 1):
        roof(m, (0, bay_top, middle + 0.2), (0, bay_top, bay_front + 0.36), (side * (bay + 0.3), 0), bay_top - bay_eaves + 0.14, 0.9, shift=1.1, ends=(False, True))
    ridge(m, (0, bay_top + 0.1, middle + 0.1), (0, bay_top + 0.1, bay_front + 0.42))
    # chimney
    c = V((-1.73, 0, -0.9))
    m.box((c.x, 4.35, c.z), (0.62, 2.3, 0.6), "stones", (0.7, 0.2), skip="yY", piece=0.6)
    m.box((c.x, 5.52, c.z), (0.78, 0.14, 0.76), "rock", (0.4, 0.6), piece=0.8)
    m.lathe((c.x, 5.58, c.z), [(0.18, 0), (0.15, 0.24), (0.11, 0.24), (0.11, 0.1), (0, 0.1)], 9, swatch(7, 5))
    # what always stands by the wall
    barrel(m, (2.0, 0, 1.3), 0.25, 0.62)
    crate(m, (-2.02, 0, 1.28), 0.42, 0.25)
    m.build()


def barn():
    m = Model("barn_1")
    w, z0, z1, eaves, knee, top, kx = 2.45, -2.1, 1.75, 2.55, 4.05, 4.85, 1.62
    open_w, open_h = 1.05, 2.15
    red, white = "red_planks", "white_planks"
    # front with an open door
    for side in (-1, 1):
        x0, x1 = (-w, -open_w) if side < 0 else (open_w, w)
        m.quad((x0, 0.24, z1), (x1 - x0, 0, 0), (0, eaves - 0.24, 0), red, (x0 + 3, 0), piece=0.7)
    m.quad((-open_w, open_h, z1), (2 * open_w, 0, 0), (0, eaves - open_h, 0), red, (3 - open_w, open_h - 0.24), piece=0.7)
    m.poly([(-w, eaves, z1), (w, eaves, z1), (kx, knee, z1), (0, top, z1), (-kx, knee, z1)], red, (1, 0, 0), None, None, (3 - w, eaves - 0.24), piece=0.9)
    m.poly([(w, eaves, z0), (-w, eaves, z0), (-kx, knee, z0), (0, top, z0), (kx, knee, z0)], red, (-1, 0, 0), None, None, (0, 0), piece=1.5)
    m.quad((w, 0, z0), (-2 * w, 0, 0), (0, eaves, 0), red, piece=1.5)
    for side in (-1, 1):
        c, r = ((w, 0.24, z1), (0, 0, z0 - z1)) if side > 0 else ((-w, 0.24, z0), (0, 0, z1 - z0))
        m.quad(c, r, (0, eaves - 0.24, 0), red, piece=0.9)
        for z in (z0 + 0.07, (z0 + z1) / 2, z1 - 0.05):
            m.box((side * (w + 0.02), 1.4, z), (0.07, 2.3, 0.13), white, (0.32, 0), skip="yY", piece=1.2)
    # stone foot
    for x0, x1 in ((-w - 0.06, -open_w), (open_w, w + 0.06)):
        m.box(((x0 + x1) / 2, 0.13, z1 - 0.1), (x1 - x0, 0.28, 0.32), "stones", (0.4, 0.02), skip="yz", piece=0.8)
    for side in (-1, 1):
        m.box((side * (w - 0.02), 0.13, (z0 + z1) / 2), (0.18, 0.28, z1 - z0), "stones", (0.1, 0.02), skip="yzZ", piece=0.9)
    # inside: dark boards, straw on the ground and bales
    m.quad((-open_w - 0.5, 0, 0.3), (2 * open_w + 1, 0, 0), (0, 2.5, 0), "brown_planks", piece=0.9)
    for side in (-1, 1):
        c, r = ((open_w + 0.02, 0, 0.3), (0, 0, 1.4)) if side > 0 else ((-open_w - 0.02, 0, 1.7), (0, 0, -1.4))
        m.quad(c, r, (0, 2.4, 0), "brown_planks", (0.5, 0), piece=0.8)
    m.quad((-open_w, 0.03, 2.0), (2 * open_w, 0, 0), (0, 0, -1.7), "hay", (0.4, 0.4), piece=0.6)
    bale(m, (-0.5, 0.03, 0.85), 0.1)
    bale(m, (0.52, 0.03, 0.8), -0.15)
    bale(m, (0.0, 0.58, 0.72), 0.05)
    # white frame
    f = z1 + 0.04
    def board(a, b, wide=0.15, out=(0, 0, 1), thick=0.08):
        a, b = V(a), V(b)
        way = (b - a).normalized()
        o = V(out)
        side = o.cross(way).normalized()
        n = max(1, round((b - a).length / 1.3))
        for i in range(n):
            p, q = a.lerp(b, i / n), a.lerp(b, (i + 1) / n)
            for face, across, ww, t in ((o, side, wide, thick), (side, -o, thick, wide), (-side, o, thick, wide)):
                k = p + face * t / 2 - across * ww / 2
                e = q + face * t / 2 - across * ww / 2
                l = (q - p).length
                m._facing([k, e, e + across * ww, k + across * ww], [atlas_uv(white, 0.32, 0.1), atlas_uv(white, 0.32, 0.1 + l), atlas_uv(white, 0.58, 0.1 + l), atlas_uv(white, 0.58, 0.1)], face)
    for side in (-1, 1):
        board((side * (w - 0.05), 0.26, f), (side * (w - 0.05), eaves, f), 0.17)
        board((side * (open_w + 0.07), 0.0, f), (side * (open_w + 0.07), open_h + 0.1, f), 0.15)
        # a door, standing open
        turn = side * 0.62
        keep = m.move
        m.move = Matrix.Translation(V((side * (open_w + 0.1), 0.06, f + 0.05))) @ Matrix.Rotation(-turn, 4, "Y")
        k = 1.12 * side
        a, b = min(0, k), max(0, k)
        m.box(((a + b) / 2, 1.03, 0), (b - a, 2.04, 0.07), red, (0.6, 0), piece=1.1)
        for y in (0.08, 1.98):
            board((a, y, 0.05), (b, y, 0.05), 0.15, thick=0.06)
        for x in (a + 0.07, b - 0.07):
            board((x, 0, 0.05), (x, 2.06, 0.05), 0.14, thick=0.06)
        board((a + 0.1, 0.12, 0.05), (b - 0.1, 1.94, 0.05), 0.12, thick=0.05)
        board((a + 0.1, 1.94, 0.045), (b - 0.1, 0.12, 0.045), 0.12, thick=0.05)
        m.move = keep
        lantern(m, (side * 1.8, 1.75, f + 0.12))
    board((-w, eaves + 0.02, f), (w, eaves + 0.02, f), 0.16)
    board((-open_w - 0.14, open_h + 0.08, f + 0.01), (open_w + 0.14, open_h + 0.08, f + 0.01), 0.16)
    # hatch of the loft
    m.picture((-0.52, 2.85, f + 0.02), (1.04, 0, 0), (0, 1.04, 0), "windows", (0.08, 1.6, 1.36, 1.34))
    board((-0.4, 3.0, f + 0.05), (0.4, 3.76, f + 0.05), 0.09, thick=0.04)
    board((0.4, 3.0, f + 0.05), (-0.4, 3.76, f + 0.05), 0.09, thick=0.04)
    m.beam((0, 4.5, z1 - 0.1), (0, 4.5, z1 + 0.62), 0.13, 0.13, 3, (0, 1, 0), back=True)
    # the roof with its two slopes
    o = 0.3
    for side in (-1, 1):
        for (xa, ya), (xb, yb), shift in (((0, top + 0.06), (kx + 0.06, knee + 0.05), 0), ((kx - 0.02, knee + 0.06), (w + 0.34, eaves - 0.22), 1.4)):
            roof(m, (side * xa, ya, z0 - o), (side * xa, ya, z1 + o), (side * (xb - xa), 0), ya - yb, 0.0 if shift == 0 else 0.35, shift=shift, trim=2)
        for (xa, ya), (xb, yb) in (((0, top), (kx, knee)), ((kx, knee), (w + 0.24, eaves - 0.12))):
            board((side * xa, ya - 0.05, z1 + o + 0.06), (side * xb, yb - 0.05, z1 + o + 0.06), 0.2, thick=0.05)
    ridge(m, (0, top + 0.16, z0 - o), (0, top + 0.16, z1 + o))
    # a small tower with a weather vane
    t = V((0, top + 0.1, -0.5))
    m.box(t + V((0, 0.2, 0)), (0.7, 0.55, 0.7), white, (0.3, 0), skip="yY")
    for k in range(4):
        a = math.tau * k / 4 + math.pi / 4
        b = a + math.tau / 4
        p = [t + V((math.sin(x) * 0.68, 0.44, math.cos(x) * 0.68)) for x in (a, b)] + [t + V((0, 1.0, 0))]
        m._facing(p, [atlas_uv("shingles", 0.2, 0.2), atlas_uv("shingles", 1.1, 0.2), atlas_uv("shingles", 0.65, 0.9)], V((math.sin((a + b) / 2), 0.7, math.cos((a + b) / 2))), ROOF)
    dark = swatch(0, 0)
    m.lathe(t + V((0, 0.95, 0)), [(0.02, 0), (0.02, 0.62)], 5, dark)
    m.lathe(t + V((0, 1.52, 0)), [(0, 0), (0.045, 0.04), (0, 0.09)], 6, swatch(6, 7))
    shape = [(-0.3, 0.2), (-0.12, 0.1), (0.1, 0.1), (0.22, 0.3), (0.32, 0.34), (0.2, 0.42), (0.08, 0.26), (-0.1, 0.24), (-0.24, 0.44), (-0.34, 0.36)]
    for face in (1, -1):
        m.face([t + V((x, 1.05 + y, 0.012 * face)) for x, y in shape[::face]], [dark] * len(shape))
    m.build()


def silo():
    m = Model("silo")
    def uv(cell, lap=2.0):
        return lambda t, j: atlas_uv(cell, (t * 6.0) % 3.0 if t < 0.999 else 3.0, [0, 0.45, 2.3, 3.0][min(j, 3)])
    n = 18
    r = 0.93
    m.lathe((0, 0, 0), [(r + 0.08, 0), (r + 0.06, 0.45)], n, lambda t, j: atlas_uv("stones", (t * n % 9) / 9 * 3 if t * n % 9 else (0.0 if t < 0.4 or 0.45 < t < 0.55 else 3.0), j * 0.45))
    for i in range(n):  # boards, cell by cell so that the picture never jumps back
        a, b = math.tau * i / n, math.tau * (i + 1) / n
        u0 = (i % 9) / 3 % 3
        for y0, y1, v0 in ((0.45, 2.6, 0.2), (2.6, 4.75, 0.7)):
            m.face([(math.sin(x) * r, y, math.cos(x) * r) for x, y in ((a, y0), (b, y0), (b, y1), (a, y1))], [atlas_uv("red_planks", u, v) for u, v in ((u0, v0), (u0 + 0.33, v0), (u0 + 0.33, v0 + 2.15), (u0, v0 + 2.15))], PLAIN, True)
    for y in (0.5, 1.55, 2.6, 3.65, 4.68):
        m.lathe((0, y, 0), [(r, -0.05), (r + 0.045, -0.04), (r + 0.045, 0.04), (r, 0.05)], n, lambda t, j: atlas_uv("white_planks", 0.32 + 0.05 * j, 0.3 + (t * 12 % 2)))
    dome = [(r + 0.1, 4.72), (r + 0.06, 4.86), (0.8, 5.25), (0.52, 5.52), (0.2, 5.66), (0.16, 5.7), (0.14, 5.86), (0, 5.92)]
    for j in range(len(dome) - 1):
        for i in range(n):
            a, b = math.tau * i / n, math.tau * (i + 1) / n
            tone = swatch(3 if i % 2 else 4, 0) if j < 4 else swatch(2, 0)
            pts = [(math.sin(x) * q[0], q[1], math.cos(x) * q[0]) for x, q in ((a, dome[j]), (b, dome[j]), (b, dome[j + 1]), (a, dome[j + 1]))]
            m.face(pts if dome[j + 1][0] else pts[:3], [tone] * (4 if dome[j + 1][0] else 3), PLAIN, True)
    for x in (-0.17, 0.17):
        m.box((x, 2.55, r + 0.1), (0.05, 4.4, 0.05), "white_planks", (0.35, 0), skip="yz", piece=2.2)
    for i in range(12):
        m.box((0, 0.6 + i * 0.35, r + 0.1), (0.32, 0.05, 0.05), "white_planks", (0.3, 0.4), skip="xXyz")
    m.build()


def props():
    m = Model("bales")
    for x, y, z, t in ((-0.98, 0, 0.0, 0.05), (0.0, 0, 0.06, -0.06), (0.98, 0, -0.02, 0.1), (-0.5, 0.56, 0.02, -0.1)):
        bale(m, (x, y, z), t)
    m.beam((0.75, 0.0, 0.5), (0.45, 1.35, 0.12), 0.05, 0.05, 4, back=True)
    for x in (-0.09, 0, 0.09):
        m.box((0.4 + x, 1.5, 0.08), (0.022, 0.3, 0.022), "swatches", (0.12, 2.75), piece=9, squeeze=(0.05, 0.05))
    m.box((0.41, 1.36, 0.1), (0.22, 0.03, 0.03), "swatches", (0.12, 2.75), piece=9, squeeze=(0.05, 0.05))
    m.build()

    m = Model("barrels")
    barrel(m, (-0.32, 0, 0.0), 0.32, 0.78)
    barrel(m, (0.34, 0, -0.08), 0.32, 0.78, 1.0)
    barrel(m, (0.98, 0, 0.16), 0.28, 0.66, 2.0)
    crate(m, (0.05, 0.78, -0.05), 0.5, 0.2)
    crate(m, (-0.98, 0, 0.12), 0.6, -0.2)
    m.build()

    m = Model("lamp")
    dark, light = swatch(0, 0), swatch(1, 0)
    m.lathe((0, 0, 0), [(0.2, 0), (0.2, 0.08), (0.14, 0.12), (0.11, 0.3), (0.06, 0.38), (0.05, 1.0), (0.085, 1.04), (0.085, 1.1), (0.045, 1.14), (0.04, 1.86), (0.13, 1.96), (0.13, 2.0)], 10, lambda t, j: light if j in (6, 7, 10) else dark)
    m.lathe((0, 2.0, 0), [(0.11, 0), (0.17, 0.34)], 6, lambda t, j: atlas_uv("windows", 1.8 + t, 1.8 + j), GLOW, smooth=False)
    for i in range(6):
        a = math.tau * i / 6
        m.beam((math.sin(a) * 0.115, 2.0, math.cos(a) * 0.115), (math.sin(a) * 0.178, 2.34, math.cos(a) * 0.178), 0.026, 0.026, 3, (math.sin(a), 0, math.cos(a)), ends=False)
    m.lathe((0, 2.34, 0), [(0.27, -0.03), (0.25, 0.03), (0.1, 0.17), (0.05, 0.2), (0.05, 0.24), (0, 0.3)], 6, dark, smooth=False)
    m.build(reach=0.5)

    # One stretch of fence, 1.6 m from post to post along x. The post at its start belongs to it.
    m = Model("fence")
    for i, y in enumerate((0.36, 0.68)):
        m.beam((-0.08, y + 0.015, 0.0), (1.68, y - 0.015 * (1 - 2 * i), 0.0), 0.12, 0.06, 2 if i else 4, start=0.7 * i, back=True)
    m.build(reach=0.8)
    m = Model("post")
    m.box((0, 0.43, 0), (0.17, 0.86, 0.17), "beams", (0.3, 1.02), skip="yY", squeeze=(1, 0.5))
    m.lathe((0, 0.86, 0), [(0.12, 0), (0.12, 0.03), (0, 0.11)], 4, lambda t, j: atlas_uv("beams", 0.4 + t, 2.1 + 0.1 * j), smooth=False, turn=math.pi / 4)
    m.build(reach=0.8)
    m = Model("gatepost")
    m.box((0, 0.52, 0), (0.2, 1.04, 0.2), "white_planks", (0.32, 0), skip="y")
    m.lathe((0, 1.02, 0), [(0, 0), (0.09, 0.03), (0.115, 0.1), (0.09, 0.18), (0, 0.21)], 10, swatch(0, 1))
    m.build(reach=0.8)

    m = Model("tub")
    m.lathe((0, 0, 0), [(0.36, 0), (0.46, 0.06), (0.5, 0.3), (0.5, 0.36), (0.43, 0.36), (0.4, 0.27)], 16, lambda t, j: atlas_uv("rock", 0.1 + abs(t * 2 - 1) * 2.8, 0.3 + 0.2 * j))
    m.lathe((0, 0.29, 0), [(0.43, 0), (0.3, 0.004), (0, 0.006)], 16, lambda t, j: [swatch(2, 4), swatch(0, 4), swatch(1, 4)][j])
    m.build()

    for i, (size, detail) in enumerate((((1.25, 1.0, 1.05), 2), ((0.8, 0.62, 0.7), 2), ((0.42, 0.34, 0.4), 1))):
        m = Model(f"rock_{i + 1}")
        m.stone((0, size[1] * 0.2, 0), size, 5 + i * 3, detail=detail)
        m.build(reach=0.9)


def trunk():
    """A thick old trunk with roots and arms that reach into the leaves. The tree is about three meters tall."""
    import random
    for name, seed, sides in (("trunk_1", 3, 9), ("trunk_2", 8, 9)):
        dice = random.Random(seed)
        m = Model(name)
        spine = [V((0, 0, 0)), V((0.03, 0.28, 0.02)), V((-0.05, 0.7, 0.0)), V((0.04, 1.15, 0.03)), V((0.0, 1.6, 0.0))]
        radius = [0.27, 0.19, 0.15, 0.13, 0.07]
        if seed == 8:
            spine = [V((-p.x * 1.6, p.y, p.z + 0.04 * i)) for i, p in enumerate(spine)]
        def uv(s, j):
            return atlas_uv("bark", abs(s * 2 - 1) * 1.4 + 0.3, 0.15 + j * 0.55)
        for j in range(4):
            for i in range(sides):
                pts, uvs = [], []
                for ii, jj in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)):
                    a = math.tau * ii / sides
                    r = radius[jj] * (1 + (0.24 * math.cos(a * 5 + seed) if jj == 0 else 0.06 * math.cos(a * 3)))
                    pts.append(spine[jj] + V((math.sin(a) * r, 0, math.cos(a) * r)))
                    uvs.append(uv(ii / sides, jj))
                m.face(pts, uvs, PLAIN, True)
        for i in range(5):  # roots
            a = math.tau * i / 5 + seed * 0.3
            way = V((math.sin(a), 0, math.cos(a)))
            m.rod(way * 0.1 + V((0, 0.2, 0)), way * (0.4 + 0.08 * (i % 2)) + V((0, -0.03, 0)), 0.1, 0.035, 5, scale=0.8, shift=i * 0.3)
        for i in range(5):  # arms
            a = math.tau * i / 5 + 0.6 + seed
            p = spine[2].lerp(spine[3], 0.4 + 0.12 * i)
            q = p + V((math.sin(a) * 0.42, 0.42 + 0.05 * (i % 2), math.cos(a) * 0.42))
            m.rod(p, q, 0.075, 0.05, 5, scale=0.8, shift=i * 0.2)
            m.rod(q, q + V((math.sin(a + 0.4) * 0.3, 0.32, math.cos(a + 0.4) * 0.3)), 0.05, 0.02, 4, scale=0.8, shift=i * 0.2)
        m.build(reach=0.8)


empty()
house()
barn()
silo()
props()
trunk()
export("farm")
