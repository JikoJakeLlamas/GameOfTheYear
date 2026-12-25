"""The farmer: his head, short messy hair, and the shirt with vest, on the skeleton of Avatar.JOINTS.
  tools/blender/run.sh people.py      makes art_src/people.blend and build/people.glb
  godot --headless --path client -s ../tools/art/take_people.gd      brings them into client/art/people
Red of a vertex is the part of a person it belongs to (Avatar's list), green how much light gets there."""
import math, os, random
import bpy
from mathutils import Matrix, Vector as V
from mathutils.bvhtree import BVHTree
from kit import ROOT, SOURCES

SKIN, FACE, HAIR, BROW, SHIRT, TRIM, PANTS, SEAM, THREAD, METAL, SHOE, SOLE, WHITE, DARK, STRAW, ACCENT = range(16)
HIPS, SPINE, HEAD, ARM_L, FOREARM_L, ARM_R, FOREARM_R, THIGH_L, SHIN_L, THIGH_R, SHIN_R = range(11)
BROAD = 0.03
JOINTS = [((0, 0.84, 0), -1), ((0, 0.95, 0), HIPS), ((0, 1.36, -0.005), SPINE), ((0.152 + BROAD, 1.222, -0.005), SPINE), ((0.235 + BROAD, 1.0, -0.012), ARM_L), ((-0.152 - BROAD, 1.222, -0.005), SPINE), ((-0.235 - BROAD, 1.0, -0.012), ARM_R),
          ((0.078, 0.8, 0), HIPS), ((0.087, 0.44, 0.008), THIGH_L), ((-0.078, 0.8, 0), HIPS), ((-0.087, 0.44, 0.008), THIGH_R)]


def mix(a, b, t):
    return a + (b - a) * t


def smooth(a, b, x):
    t = min(max((x - a) / (b - a), 0), 1)
    return t * t * (3 - 2 * t)


def curve(points, t):
    """A soft line through points."""
    x = t * (len(points) - 1)
    i = min(int(x), len(points) - 2)
    p0, p1, p2, p3 = points[max(i - 1, 0)], points[i], points[i + 1], points[min(i + 2, len(points) - 1)]
    x -= i
    return p1 + (p2 - p0) * 0.5 * x + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * 0.5 * x * x + (p1 * 3 - p0 - p2 * 3 + p3) * 0.5 * x ** 3


class Part:
    def __init__(self, name):
        self.name, self.verts, self.faces, self.tags, self.holds = name, [], [], [], []

    def grid(self, rows, tag, hold, round=True, flip=False, caps=(False, False)):
        """rows of points. hold(point) -> {bone: weight}. round: the last column meets the first."""
        first, n = len(self.verts), len(rows[0])
        for row in rows:
            for p in row:
                self.verts.append(V(p))
                self.holds.append(hold(V(p)) if callable(hold) else {hold: 1.0})
        def face(f):
            self.faces.append(f[::-1] if flip else f)
            self.tags.append(tag)
        for j in range(len(rows) - 1):
            for i in range(n if round else n - 1):
                k = (i + 1) % n
                face((first + j * n + i, first + j * n + k, first + (j + 1) * n + k, first + (j + 1) * n + i))
        if caps[0]:
            face(tuple(first + i for i in range(n))[::-1])
        if caps[1]:
            face(tuple(first + (len(rows) - 1) * n + i for i in range(n)))

    def tube(self, path, radii, tag, hold, sides=12, ahead=(0, 0, 1), caps=(True, True), square=2.0):
        """A limb from one point to the next. radii: a number or (across, ahead)."""
        rows = []
        path = [V(p) for p in path]
        for j, p in enumerate(path):
            way = (path[min(j + 1, len(path) - 1)] - path[max(j - 1, 0)]).normalized()
            side = way.cross(V(ahead)).normalized()
            front = side.cross(way).normalized()
            r = radii[j] if isinstance(radii[j], tuple) else (radii[j], radii[j])
            row = []
            for i in range(sides):
                a = math.tau * i / sides
                c, s = math.cos(a), math.sin(a)
                k = (abs(c) ** square + abs(s) ** square) ** (-1 / square)
                row.append(p + side * c * k * r[0] + front * s * k * r[1])
            rows.append(row)
        self.grid(rows, tag, hold, True, True, caps)

    def rings(self, levels, tag, hold, sides=20, caps=(False, False), start=0.0, cover=math.tau, square=2.3):
        """Around the body, from below: (y, half width, front, back, middle z)."""
        rows = []
        whole = cover >= math.tau - 1e-4
        n = sides if whole else sides + 1
        for y, w, f, b, z in levels:
            row = []
            for i in range(n):
                a = start + cover * i / sides
                s, c = math.sin(a), math.cos(a)
                k = (abs(c) ** square + abs(s) ** square) ** (-1 / square)
                row.append(V((s * k * w, y, z + c * k * (f if c > 0 else b))))
            rows.append(row)
        self.grid(rows, tag, hold, whole, False, caps)

    def ball(self, at, size, tag, hold, sides=8, rows=5):
        at = V(at)
        self.grid([[at + V((math.sin(a) * math.cos(u) * size[0], math.sin(u) * size[1], math.cos(a) * math.cos(u) * size[2])) for a in (math.tau * i / sides for i in range(sides))]
                   for u in (math.pi * ((j + 0.5) / rows - 0.5) for j in range(rows))], tag, hold, True, False, (True, True))

    def lock(self, points, wide, thick, tag=HAIR, hold=HEAD, steps=6, start=0.7, out=None, middle=V((0, 1.56, -0.02))):
        """One lock of hair: flat below, round on top, and pointed."""
        points = [V(p) for p in points]
        rows = []
        for j in range(steps + 1):
            t = j / steps
            p = curve(points, t)
            way = (curve(points, min(t + 0.03, 1)) - curve(points, max(t - 0.03, 0))).normalized()
            up = (p - middle).normalized()
            side = way.cross(up).normalized()
            up = side.cross(way).normalized()
            k = mix(start, 1, smooth(0, 0.35, t)) * (1 - max(t - 0.35, 0) / 0.65) ** 0.75 if t < 1 else 0.03
            w, h = wide * max(k, 0.03), thick * max(k, 0.03)
            rows.append([p + side * w * x + up * h * y for x, y in ((-1, -0.25), (-0.62, 0.55), (0, 1), (0.62, 0.55), (1, -0.25), (0, -0.7))])
        self.grid(rows, tag, hold, True, True, (True, False))

    def build(self, tall=1.7, rig=None, shade=0.75, reach=0.16):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata([(p.x, -p.z, p.y) for p in self.verts], [], self.faces)
        mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
        mesh.validate()
        tree = BVHTree.FromPolygons([v.co for v in mesh.vertices], [p.vertices for p in mesh.polygons], epsilon=0.0)
        ways = [(math.cos(i * 2.39996) * math.sqrt(1 - y * y), math.sin(i * 2.39996) * math.sqrt(1 - y * y), y) for i, y in ((i, 1 - (i + 0.5) / 36) for i in range(36))]
        light = []
        for v in mesh.vertices:
            spin = V((0, 0, 1)).rotation_difference(v.normal).to_matrix()
            dark = 0.0
            for w in ways:
                hit = tree.ray_cast(v.co + v.normal * 0.004, spin @ V(w), reach)
                if hit[0] is not None:
                    dark += 1 - hit[3] / reach
            light.append(max(1 - dark / 36 * shade * 1.5, 0.3))
        layer = mesh.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
        for poly, tag in zip(mesh.polygons, self.tags):
            for loop, index in zip(poly.loop_indices, poly.vertices):
                layer.data[loop].color = (tag / 255, light[index], 0, 1)
        thing = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(thing)
        for bone in range(11):
            thing.vertex_groups.new(name=f"bone_{bone}")
        for i, hold in enumerate(self.holds):
            total = sum(hold.values())
            for bone, w in hold.items():
                if w > 0:
                    thing.vertex_groups[bone].add([i], w / total, "REPLACE")
        thing.parent = rig
        thing.modifiers.new("rig", "ARMATURE").object = rig
        print(f"{self.name}: {sum(len(p.vertices) - 2 for p in mesh.polygons)} triangles")
        return thing


def skeleton():
    data = bpy.data.armatures.new("skeleton")
    rig = bpy.data.objects.new("skeleton", data)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for i, ((x, y, z), parent) in enumerate(JOINTS):
        bone = data.edit_bones.new(f"bone_{i}")
        bone.head, bone.tail = (x, -z, y), (x, -z, y + 0.1)
        if parent >= 0:
            bone.parent = data.edit_bones[f"bone_{parent}"]
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


# ------------------------------------------------------------------ the head

HEAD_ROWS = [  # y, half width, front, back
    (1.346, 0.018, 0.092, -0.04), (1.353, 0.036, 0.108, -0.015), (1.372, 0.062, 0.119, 0.02), (1.402, 0.09, 0.127, 0.055), (1.432, 0.11, 0.131, 0.085), (1.465, 0.125, 0.135, 0.112), (1.500, 0.138, 0.138, 0.132),
    (1.540, 0.146, 0.144, 0.147), (1.580, 0.147, 0.144, 0.153), (1.620, 0.137, 0.131, 0.146), (1.655, 0.115, 0.106, 0.124), (1.682, 0.079, 0.07, 0.086), (1.698, 0.034, 0.028, 0.038)]


def face_front(x, y):
    for a, b in zip(HEAD_ROWS, HEAD_ROWS[1:]):
        if a[0] <= y <= b[0]:
            t = (y - a[0]) / (b[0] - a[0])
            w, f = mix(a[1], b[1], t), mix(a[2], b[2], t)
            return f * max(1 - (abs(x) / w) ** 2.35, 0) ** (1 / 2.35)
    return 0.1


def head(rig, who):
    p = Part("head_" + who)
    rows = []
    n = 36
    for y, w, f, b in HEAD_ROWS:
        if who == "woman":  # a softer, narrower jaw
            w *= mix(0.9, 1.0, smooth(1.4, 1.5, y))
        row = []
        for i in range(n):
            a = math.tau * i / n
            s, c = math.sin(a), math.cos(a)
            q = 2.35 if c > 0 else 2.0
            k = (abs(c) ** q + abs(s) ** q) ** (-1 / q)
            at = V((s * k * w, y, c * k * (f if c > 0 else b)))
            if c > 0:
                x = abs(at.x)
                at.z += (0.017 if who == "man" else 0.013) * math.exp(-(x / 0.0125) ** 2) * math.exp(-((y - 1.467) / 0.02) ** 2)  # nose
                at.z -= 0.006 * math.exp(-((x - 0.062) / 0.03) ** 2) * math.exp(-((y - 1.515) / 0.024) ** 2)  # eyes lie a little deeper
                at.z += 0.003 * math.exp(-(x / 0.03) ** 2) * math.exp(-((y - 1.42) / 0.012) ** 2)
            row.append(at)
        rows.append(row)
    p.grid(rows, FACE, HEAD, True, False, (True, True))
    for side in (-1, 1):  # ears
        outline = [(-0.026, 0.03), (-0.008, 0.042), (0.016, 0.03), (0.015, 0.004), (0.005, -0.028), (-0.008, -0.034), (-0.02, -0.012)]
        base = V((side * 0.138, 1.498, -0.014))
        out = V((side, 0, 0.35)).normalized()
        rows = []
        for depth, k in ((0.0, 0.8), (0.017, 1.0), (0.021, 0.9), (0.012, 0.55)):
            rows.append([base + out * depth + V((0, y * k, -z * k * 0.9)) for z, y in outline])
        p.grid(rows, SKIN, HEAD, True, side > 0, (False, True))
    p.build(rig=rig, shade=0.35, reach=0.08)


def scalp(a, up, off=0.0):
    h = up * math.pi / 2
    return V((math.sin(a) * math.cos(h) * (0.156 + off), 1.565 + math.sin(h) * (0.15 + off), -0.018 + math.cos(a) * math.cos(h) * (0.154 + off)))


HAT_LINE = 1.63


def under_hat(p):
    """Squeezes what is above the hat line into the hat, as make_people.gd does."""
    if p.y <= HAT_LINE:
        return p
    high = HAT_LINE + (p.y - HAT_LINE) * 0.7
    t = min(max((high - HAT_LINE) / 0.115, 0), 0.97)
    flat = V((p.x, p.z + 0.02))
    most = 0.155 * math.sqrt(1 - t * t)
    if flat.length > most:
        flat *= most / flat.length
    return V((flat.x, min(high, HAT_LINE + 0.112), flat.y - 0.02))


def hair(rig, hat=False):
    dice = random.Random(12)
    p = Part("hair_short_hat" if hat else "hair_short")
    # the cap under the locks: low at the back, high above the forehead
    rows, n = [], 28
    for j in range(8):
        row = []
        for i in range(n):
            a = math.tau * i / n
            low = mix(0.40, -0.62, smooth(0.75, 1.75, abs((a + math.pi) % math.tau - math.pi)))
            up = mix(low, 0.985, j / 7)
            q = scalp(a, up, 0.004)
            if up < -0.1:
                k = 1 - 0.26 * (-0.1 - up)
                q = V((q.x * k, q.y, (q.z + 0.018) * k - 0.018))
            row.append(q)
        rows.append(row)
    p.grid(rows, HAIR, HEAD, True, False, (False, True))
    # fringe: locks that fall over the forehead, longer at the sides
    for i in range(9):
        t = i / 8
        a = mix(-1.0, 1.0, t)
        tip_up = [-0.1, 0.08, 0.02, 0.14, 0.05, 0.17, 0.08, 0.11, -0.12][i]
        lean = [-0.12, -0.2, 0.1, -0.16, 0.12, 0.2, -0.05, 0.18, 0.1][i]
        p.lock([scalp(a * 0.45 + 0.1, 0.84, 0.004), scalp(a * 0.8, 0.62, 0.032), scalp(a, 0.34, 0.036), scalp(a + lean, tip_up, 0.016)], 0.046 + 0.008 * (i % 2), 0.02, steps=7)
    for side in (-1, 1):  # in front of the ears
        p.lock([scalp(side * 1.05, 0.5, 0.012), scalp(side * 1.25, 0.2, 0.024), scalp(side * 1.3, -0.12, 0.014), scalp(side * 1.22, -0.42, 0.0)], 0.034, 0.018, steps=6)
        p.lock([scalp(side * 1.35, 0.55, 0.012), scalp(side * 1.6, 0.25, 0.03), scalp(side * 1.75, 0.0, 0.03), scalp(side * 1.85, -0.18, 0.026)], 0.042, 0.022, steps=6)
    # the top: tousled, thrown to one side and up
    for i in range(17):
        a = i * 2.39996
        up = 0.94 - 0.5 * ((i + 0.5) / 17) ** 0.9
        turn = 0.55 + dice.uniform(-0.25, 0.35)
        long = dice.uniform(0.22, 0.32)
        lift = dice.uniform(0.034, 0.052)
        p.lock([scalp(a, up, -0.004), scalp(a + turn * 0.4, up - long * 0.35, 0.03), scalp(a + turn * 0.7, up - long * 0.8, lift), scalp(a + turn, up - long * 1.15, lift + 0.024)], dice.uniform(0.044, 0.06), 0.026, steps=5)
    # around the back, in three layers
    for ring, (up, count, long, out) in enumerate(((0.5, 8, 0.46, 0.026), (0.22, 9, 0.46, 0.015), (-0.06, 9, 0.46, 0.003))):
        for i in range(count):
            a = mix(1.5, math.tau - 1.5, (i + 0.5 * (ring % 2)) / (count - 0.5))
            bend = dice.uniform(-0.12, 0.12)
            pts = [scalp(a, up + 0.14, 0.0), scalp(a, up - long * 0.3, out), scalp(a + bend * 0.5, up - long * 0.75, out), scalp(a + bend, up - long * 1.1, out + 0.012 - 0.012 * ring)]
            if ring == 2:
                pts = [V((q.x * mix(1, 0.8, k / 3), q.y, (q.z + 0.018) * mix(1, 0.84, k / 3) - 0.018)) for k, q in enumerate(pts)]
            p.lock(pts, 0.056, 0.022, steps=5)
    if hat:
        p.verts = [under_hat(q) for q in p.verts]
    p.build(rig=rig, shade=0.4, reach=0.05)


# ------------------------------------------------------------------ the clothes

MAN_ARM = [V((0.182, 1.222, -0.005)), V((0.265, 1.0, -0.012)), V((0.318, 0.81, 0.02))]
LEG = [V((0.078, 0.8, -0.002)), V((0.087, 0.44, 0.008)), V((0.092, 0.07, -0.008))]


def on(line, t, side):
    p = line[0].lerp(line[1], t) if t <= 1 else line[1].lerp(line[2], t - 1)
    return V((p.x * side, p.y, p.z))


def arm_hold(side, out_by=0.0):
    up, low = (ARM_L, FOREARM_L) if side > 0 else (ARM_R, FOREARM_R)
    def hold(p):
        bend = smooth(1.05, 0.95, p.y)
        x = abs(p.x) - out_by
        body = smooth(0.19, 0.14, x) * smooth(1.1, 1.2, p.y)
        return {SPINE: body, up: (1 - bend) * (1 - body), low: bend * (1 - body)}
    return hold


def leg_hold(side):
    up, low = (THIGH_L, SHIN_L) if side > 0 else (THIGH_R, SHIN_R)
    def hold(p):
        bend = smooth(0.49, 0.39, p.y)
        hip = smooth(0.76, 0.86, p.y)
        return {HIPS: hip, up: (1 - bend) * (1 - hip), low: bend}
    return hold


def body_hold(p):
    t = smooth(0.92, 1.02, p.y)
    return {HIPS: 1 - t, SPINE: t}


def outfit(rig, who):
    p = Part(who + "_vest")
    woman = who == "woman"
    thin = 0.82 if woman else 1.0
    out_by = -0.047 if woman else 0.0
    ARM = [q + V((out_by, 0, 0)) for q in MAN_ARM]
    def shape(levels):
        """A woman's waist and shoulders are narrower and her hips wider."""
        if not woman:
            return levels
        def wide(y):
            return mix(mix(1.07, 0.84, smooth(0.9, 1.03, y)), 0.8, smooth(1.05, 1.2, y)) if y < 1.25 else mix(0.8, 0.92, smooth(1.25, 1.28, y))
        return [(y, w * wide(y), f * 0.93 + 0.016 * math.exp(-((y - 1.13) / 0.045) ** 2), b * 0.92, z) for y, w, f, b, z in levels]
    # neck
    p.tube([(0, 1.2, -0.014), (0, 1.29, -0.014), (0, 1.4, -0.012)], [0.052 * (0.88 if woman else 1), 0.045 * (0.86 if woman else 1), 0.045 * (0.86 if woman else 1)], SKIN, lambda q: {SPINE: 1 - smooth(1.27, 1.36, q.y), HEAD: smooth(1.27, 1.36, q.y)}, 14, caps=(False, False))
    # shirt
    shirt = [(0.90, 0.122, 0.09, 0.088, 0), (0.96, 0.120, 0.09, 0.084, 0), (1.02, 0.124, 0.096, 0.086, 0), (1.09, 0.138, 0.105, 0.094, 0), (1.15, 0.152, 0.109, 0.098, -0.002), (1.20, 0.158, 0.1, 0.095, -0.005), (1.24, 0.142, 0.08, 0.082, -0.01), (1.268, 0.096, 0.062, 0.066, -0.012), (1.285, 0.06, 0.052, 0.052, -0.012)]
    shirt = shape(shirt)
    p.rings(shirt, SHIRT, body_hold, 24)
    # vest: open in front, a little wider than the shirt, with a hem
    grow = lambda r, k, more=0.0: (r[0], r[1] + k + more, r[2] + k + more, r[3] + k + more, r[4])
    vest = [grow(shirt[0], 0.026, 0.006), grow(shirt[1], 0.02), grow(shirt[2], 0.014), grow(shirt[3], 0.014), grow(shirt[4], 0.013), *shape([(1.2, 0.166, 0.112, 0.108, -0.005), (1.238, 0.148, 0.093, 0.095, -0.01), (1.262, 0.112, 0.076, 0.08, -0.012)])]
    vest[0] = (0.885,) + vest[0][1:]
    gaps = [0.62, 0.42, 0.36, 0.36, 0.42, 0.52, 0.66, 0.85]
    n = 26
    outer = []
    for (y, w, f, b, z), gap in zip(vest, gaps):
        row = []
        for i in range(n + 1):
            a = gap + (math.tau - 2 * gap) * i / n
            s, c = math.sin(a), math.cos(a)
            k = (abs(c) ** 2.3 + abs(s) ** 2.3) ** (-1 / 2.3)
            row.append(V((s * k * w, y - (0.022 * smooth(0.9, 0.5, a if a < math.pi else math.tau - a) if y < 0.89 else 0), z + c * k * (f if c > 0 else b))))
        outer.append(row)
    p.grid(outer, SHOE, body_hold, False)
    inner = [[q + (V((0, q.y, -0.005)) - q) * 0.075 for q in row] for row in outer]
    for column, turned in ((0, True), (n, False)):  # the thick edges in front, darker
        edge = [[inner[j][column], outer[j][column] + V((0, 0, 0.004))] for j in range(len(outer))]
        wide = [[outer[j][column] + V((0, 0, 0.004)), outer[j][column] + (outer[j][1 if column == 0 else n - 1] - outer[j][column]) * 0.55 + V((0, 0, 0.005))] for j in range(len(outer))]
        p.grid(edge, SOLE, body_hold, False, not turned)
        p.grid(wide, SOLE, body_hold, False, not turned)
    p.grid([inner[0], outer[0]], SOLE, body_hold, False)
    def on_vest(x, y):
        for a, b in zip(vest, vest[1:]):
            if a[0] <= y <= b[0]:
                t = (y - a[0]) / (b[0] - a[0])
                w, f = mix(a[1], b[1], t), mix(a[2], b[2], t)
                return f * max(1 - (abs(x) / w) ** 2.3, 0) ** (1 / 2.3)
        return 0.1
    for y in (0.965, 1.035, 1.105):
        x = 0.049 + 0.006 * (y - 0.96) * 10
        p.ball((x, y, on_vest(x, y) + 0.003), (0.0095, 0.0095, 0.006), METAL, SPINE, 7, 4)
    for side in (-1, 1):  # pockets of the vest
        x = side * (0.074 if woman else 0.09)
        p.grid([[V((x + dx, y, on_vest(x + dx, y) + 0.004)) for dx in (-0.026, 0, 0.026)] for y in (1.0, 1.016)], SOLE, SPINE, False, False)
    # sleeves, rolled up below the elbow, then bare arm and glove
    for side in (-1, 1):
        hold = arm_hold(side, out_by)
        stops = [(-0.2, 0.034), (-0.1, 0.05), (0.03, 0.06), (0.14, 0.0635), (0.3, 0.063), (0.5, 0.058), (0.75, 0.056), (0.95, 0.058), (1.1, 0.056), (1.22, 0.06), (1.3, 0.057)]
        p.tube([on(ARM, max(t, 0), side) + V((side * min(t, 0) * 0.34, min(t, 0) * 0.02 - 0.004, 0)) for t, r in stops], [r * thin for t, r in stops], SHIRT, hold, 14, caps=(True, True))
        cuff = [(1.23, 0.0585), (1.235, 0.066), (1.31, 0.065), (1.335, 0.062), (1.337, 0.05)]
        p.tube([on(ARM, t, side) for t, r in cuff], [r * thin for t, r in cuff], TRIM, hold, 14, caps=(False, True))
        fore = [(1.25, 0.043), (1.5, 0.041), (1.75, 0.034), (1.8, 0.033)]
        p.tube([on(ARM, t, side) for t, r in fore], [r * thin for t, r in fore], SKIN, hold, 12, caps=(False, False))
        glove = [(1.66, 0.04), (1.67, 0.046), (1.74, 0.045), (1.84, 0.036), (1.95, 0.0345), (2.0, 0.034)]
        p.tube([on(ARM, t, side) for t, r in glove], [r * thin for t, r in glove], SHOE, hold, 12)
        p.tube([on(ARM, t, side) for t in (1.655, 1.66, 1.71, 1.715)], [0.042 * thin, 0.0495 * thin, 0.049 * thin, 0.045 * thin], SOLE, hold, 12)
        bone = FOREARM_L if side > 0 else FOREARM_R
        wrist = on(ARM, 2, side)
        down = (wrist - on(ARM, 1, side)).normalized()
        ahead = (V((0, 0, 1)) - down * down.z).normalized()
        out = V((side, 0, 0))
        p.tube([wrist - down * 0.012, wrist + down * 0.015, wrist + down * 0.045, wrist + down * 0.074], [(0.024, 0.031), (0.024, 0.036), (0.0235, 0.041), (0.019, 0.038)], SHOE, bone, 12, tuple(ahead))
        for i in range(4):
            root = wrist + down * 0.066 + ahead * (0.0285 - i * 0.019)
            long = [0.046, 0.053, 0.049, 0.039][i]
            mid = root + down * long * 0.55 - out * 0.004
            p.tube([root, mid, mid + (down - out * 0.4).normalized() * long * 0.5], [0.0125, 0.0118, 0.0085], SHOE, bone, 7)
        thumb = wrist + down * 0.022 + ahead * 0.03
        p.tube([thumb, thumb + down * 0.028 + ahead * 0.018, thumb + down * 0.058 + ahead * 0.019], [0.0155, 0.0135, 0.0095], SHOE, bone, 7)
    # trousers
    p.rings(shape([(0.745, 0.06, 0.06, 0.065, 0), (0.765, 0.13, 0.082, 0.092, -0.002), (0.8, 0.152, 0.092, 0.104, -0.003), (0.85, 0.147, 0.097, 0.107, -0.004), (0.9, 0.132, 0.092, 0.097, -0.002), (0.935, 0.124, 0.091, 0.089, 0)]), PANTS, HIPS, 24, caps=(True, False))
    for side in (-1, 1):
        hold = leg_hold(side)
        stops = [(-0.06, 0.06, 0.078), (0.08, 0.0735, 0.087), (0.35, 0.071, 0.079), (0.7, 0.064, 0.067), (0.95, 0.06, 0.063), (1.05, 0.059, 0.062), (1.25, 0.063, 0.068), (1.36, 0.064, 0.069)]
        p.tube([on(LEG, max(t, 0), side) + V((0, 0.02 if t < 0 else 0, 0)) for t, a, b in stops], [(a, b) for t, a, b in stops], PANTS, hold, 16)
        shaft = [(1.30, 0.068, 0.073), (1.31, 0.075, 0.08), (1.38, 0.074, 0.079), (1.385, 0.066, 0.071)]
        p.tube([on(LEG, t, side) for t, a, b in shaft], [(a, b) for t, a, b in shaft], SOLE, hold, 16)
        boot = [(1.36, 0.066, 0.071), (1.5, 0.063, 0.069), (1.7, 0.054, 0.06), (1.86, 0.05, 0.056), (2.0, 0.052, 0.06)]
        p.tube([on(LEG, t, side) for t, a, b in boot], [(a, b) for t, a, b in boot], SHOE, hold, 16)
        strap = [(1.8, 0.05, 0.056), (1.805, 0.057, 0.063), (1.86, 0.056, 0.063), (1.865, 0.05, 0.056)]
        p.tube([on(LEG, t, side) for t, a, b in strap], [(a, b) for t, a, b in strap], SOLE, hold, 14)
        p.ball(on(LEG, 1.833, side) + V((side * 0.057, 0, 0.012)), (0.007, 0.011, 0.011), METAL, SHIN_L if side > 0 else SHIN_R, 6, 4)
    # belt with buckle and a small bag
    p.rings(shape([(0.917, 0.128, 0.094, 0.095, 0), (0.918, 0.137, 0.103, 0.104, 0), (0.95, 0.135, 0.102, 0.1, 0), (0.951, 0.124, 0.09, 0.09, 0)]), DARK, HIPS, 26)
    p.tube([(0, 0.934, 0.1), (0, 0.934, 0.112)], [(0.026, 0.021), (0.023, 0.018)], METAL, HIPS, 12, (0, 1, 0), square=6)
    p.tube([(0, 0.934, 0.111), (0, 0.934, 0.114)], [(0.014, 0.0105), (0.014, 0.0105)], DARK, HIPS, 10, (0, 1, 0), square=6)
    p.tube([(-0.137, 0.93, 0.03), (-0.148, 0.9, 0.032), (-0.152, 0.86, 0.034), (-0.147, 0.845, 0.034)], [(0.03, 0.016), (0.036, 0.023), (0.036, 0.025), (0.03, 0.017)], SOLE, HIPS, 10, (1, 0, 0), square=4)
    # neckerchief: a thick roll, a point in front and a knot
    for turn, (y, r, thick) in enumerate(((1.276, 0.074, 0.0215), (1.306, 0.062, 0.0185))):
        rows = []
        for i in range(20):
            a = math.tau * i / 20
            c = V((math.sin(a) * r, y - 0.013 * math.cos(a) + 0.003 * math.sin(a * 3 + turn), math.cos(a) * r * 0.98 - 0.006))
            o = V((math.sin(a), 0, math.cos(a)))
            k = thick * (1 + 0.12 * math.sin(a * 5 + turn * 2))
            rows.append([c + o * math.cos(b) * k + V((0, math.sin(b) * k * 0.95, 0)) for b in (math.tau * q / 8 for q in range(8))])
        rows.append(rows[0])
        p.grid(rows, ACCENT, SPINE, True, True)
    cloth = []
    for j, (y, w, z) in enumerate(((1.275, 0.085, 0.082), (1.235, 0.074, 0.116), (1.195, 0.052, 0.128), (1.155, 0.026, 0.131), (1.128, 0.004, 0.129))):
        cloth.append([V((w * s, y + 0.012 * abs(s), z - 0.055 * abs(s) ** 2 * w / 0.085 + 0.005 * math.cos(s * 6))) for s in (-1, -0.6, -0.2, 0.2, 0.6, 1)])
    p.grid(cloth, ACCENT, SPINE, False, True)
    p.grid([[q - V((0, 0, 0.004)) for q in row] for row in cloth], ACCENT, SPINE, False, False)
    p.build(rig=rig, shade=0.8, reach=0.12)


bpy.ops.wm.read_factory_settings(use_empty=True)
rig = skeleton()
for who in ("man", "woman"):
    head(rig, who)
    outfit(rig, who)
hair(rig)
hair(rig, True)
os.makedirs(os.path.join(ROOT, "build"), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, "build", "people.glb"), export_format="GLB", export_yup=True, export_materials="NONE", export_vertex_color="ACTIVE",
                          export_normals=True, export_skins=True, export_animations=False, export_all_influences=False, export_def_bones=False)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SOURCES, "people.blend"), compress=True)
