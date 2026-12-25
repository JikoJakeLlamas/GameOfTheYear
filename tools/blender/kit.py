"""Builds low-poly models that wear client/art/world/atlas.png. Places are as in the game: x right, y up, z to the viewer, in meters.
Shade between things is worked out here and kept in the vertex colors, so the game does not need real shadows for it.
The alpha of a vertex color says what the player can paint: 0.75 the roof, 0.5 the walls. 0.25 are lit windows and lamps."""
import math, os
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "client", "art", "world")
SOURCES = os.path.join(ROOT, "art_src")
METERS, GUTTER = 3.0, 16 / 2048
CELLS = {"shingles": (0, 0), "stones": (1, 0), "plaster": (2, 0), "red_planks": (3, 0), "white_planks": (0, 1), "beams": (1, 1), "hay": (2, 1), "cobbles": (3, 1),
         "door_barrel": (0, 2), "windows": (1, 2), "soil": (2, 2), "rock": (3, 2), "brown_planks": (0, 3), "bricks": (1, 3), "bark": (2, 3), "swatches": (3, 3)}
ROOF, WALLS, GLOW, PLAIN = 0.75, 0.5, 0.25, 1.0
V = Vector


def atlas_uv(cell, u, v):
    """u and v in meters within one cell, v from the bottom. Blender counts v from the bottom of the picture too."""
    column, row = CELLS[cell]
    inner = 0.25 - 2 * GUTTER
    return column * 0.25 + GUTTER + u / METERS * inner, 1 - (row * 0.25 + 0.25 - GUTTER) + v / METERS * inner


def swatch(x, y):
    """One plain color of the atlas: column and row from the top."""
    return atlas_uv("swatches", (x + 0.5) * METERS / 8, METERS - (y + 0.5) * METERS / 8)


def _cut(points, axis, at, keep_less):
    out = []
    for i in range(len(points)):
        a, b = points[i], points[(i + 1) % len(points)]
        da, db = a[1][axis] - at, b[1][axis] - at
        if keep_less:
            da, db = -da, -db
        if da >= -1e-7:
            out.append(a)
        if (da > 1e-7 and db < -1e-7) or (da < -1e-7 and db > 1e-7):
            t = da / (da - db)
            out.append((a[0].lerp(b[0], t), (a[1][0] + (b[1][0] - a[1][0]) * t, a[1][1] + (b[1][1] - a[1][1]) * t)))
    return out


class Model:
    def __init__(self, name):
        self.name = name
        self.verts, self.faces, self.uvs, self.alphas, self.smooth = [], [], [], [], []
        self.move = Matrix.Identity(4)

    def face(self, points, uvs, alpha=PLAIN, smooth=False):
        first = len(self.verts)
        self.verts += [self.move @ V(p) for p in points]
        self.faces.append(tuple(range(first, first + len(points))))
        self.uvs.append(uvs)
        self.alphas.append(alpha)
        self.smooth.append(smooth)

    def poly(self, points, cell, along, up=None, start=None, shift=(0, 0), alpha=PLAIN, piece=0.9, squeeze=(1, 1)):
        """A flat shape with the picture laid over it. along: the way u runs. Cut where the picture starts again, and into
        pieces small enough for the baked shade."""
        points = [V(p) for p in points]
        normal = V((0, 0, 0))
        for i in range(1, len(points) - 1):
            normal += (points[i] - points[0]).cross(points[i + 1] - points[0])
        normal.normalize()
        along = V(along).normalized()
        up = V(up).normalized() if up else normal.cross(along)
        start = V(start) if start else points[0]
        flat = [(p, ((p - start).dot(along) * squeeze[0] + shift[0], (p - start).dot(up) * squeeze[1] + shift[1])) for p in points]
        steps = []
        for axis in (0, 1):
            low, high = min(f[1][axis] for f in flat), max(f[1][axis] for f in flat)
            cuts = set()
            n = max(1, round((high - low) / piece / squeeze[axis]))
            for i in range(n + 1):
                cuts.add(low + (high - low) * i / n)
            k = math.ceil(low / METERS + 1e-6)
            while k * METERS < high - 1e-6:
                near = [c for c in cuts if abs(c - k * METERS) < piece * 0.45 and low + 1e-6 < c < high - 1e-6]
                cuts -= set(near)
                cuts.add(k * METERS)
                k += 1
            steps.append(sorted(cuts))
        for i in range(len(steps[0]) - 1):
            strip = _cut(_cut(flat, 0, steps[0][i], False), 0, steps[0][i + 1], True)
            if len(strip) < 3:
                continue
            for j in range(len(steps[1]) - 1):
                bit = _cut(_cut(strip, 1, steps[1][j], False), 1, steps[1][j + 1], True)
                if len(bit) < 3:
                    continue
                bu = math.floor((steps[0][i] + steps[0][i + 1]) / 2 / METERS) * METERS
                bv = math.floor((steps[1][j] + steps[1][j + 1]) / 2 / METERS) * METERS
                self.face([b[0] for b in bit], [atlas_uv(cell, min(max(b[1][0] - bu, 0), METERS), min(max(b[1][1] - bv, 0), METERS)) for b in bit], alpha)

    def quad(self, corner, right, up, cell, shift=(0, 0), alpha=PLAIN, piece=0.9, squeeze=(1, 1)):
        c, r, u = V(corner), V(right), V(up)
        self.poly([c, c + r, c + r + u, c + u], cell, r, u, c, shift, alpha, piece, squeeze)

    def picture(self, corner, right, up, cell, area, alpha=PLAIN):
        """Exactly this area (u, v, width, height in meters) of a cell, stretched over a rectangle."""
        c, r, u = V(corner), V(right), V(up)
        x, y, w, h = area
        self.face([c, c + r, c + r + u, c + u], [atlas_uv(cell, x, y), atlas_uv(cell, x + w, y), atlas_uv(cell, x + w, y + h), atlas_uv(cell, x, y + h)], alpha)

    def box(self, middle, size, cell, shift=(0, 0), turn=(0, 0, 0), alpha=PLAIN, skip="", piece=0.9, squeeze=(1, 1)):
        """skip: sides that nobody sees, of x X y Y z Z (small is the lower side)."""
        w, h, d = (s / 2 for s in size)
        spin = Matrix.Rotation(turn[1], 3, "Y") @ Matrix.Rotation(turn[0], 3, "X") @ Matrix.Rotation(turn[2], 3, "Z")
        m = V(middle)
        for name, corner, right, up in (("Z", (-w, -h, d), (2 * w, 0, 0), (0, 2 * h, 0)), ("z", (w, -h, -d), (-2 * w, 0, 0), (0, 2 * h, 0)), ("X", (w, -h, d), (0, 0, -2 * d), (0, 2 * h, 0)),
                                        ("x", (-w, -h, -d), (0, 0, 2 * d), (0, 2 * h, 0)), ("Y", (-w, h, d), (2 * w, 0, 0), (0, 0, -2 * d)), ("y", (-w, -h, -d), (2 * w, 0, 0), (0, 0, 2 * d))):
            if name not in skip:
                self.quad(m + spin @ V(corner), spin @ V(right), spin @ V(up), cell, shift, alpha, piece, squeeze)

    def beam(self, a, b, wide, thick, tone=0, out=(0, 0, 1), start=0.0, ends=True, back=False):
        """A timber from a to b. out: where its front faces. tone: which of the six painted timbers."""
        a, b, out = V(a), V(b), V(out).normalized()
        way = b - a
        long = way.length
        way.normalize()
        side = out.cross(way).normalized()
        out = way.cross(side).normalized()
        for face, across, w, t in ((out, side, wide, thick), (side, -out, thick, wide), (-side, out, thick, wide)) + (((-out, -side, wide, thick),) if back else ()):
            corner = a + face * t / 2 - across * w / 2
            at = 0.0
            s = start % METERS
            while at < long - 1e-6:
                run = min(METERS - s, long - at)
                p = corner + way * at
                n = max(1, round(run / 1.2))
                for i in range(n):
                    q0, q1 = p + way * run * i / n, p + way * run * (i + 1) / n
                    s0, s1 = s + run * i / n, s + run * (i + 1) / n
                    self._facing([q0, q1, q1 + across * w, q0 + across * w], [atlas_uv("beams", s0, tone * 0.5 + 0.02), atlas_uv("beams", s1, tone * 0.5 + 0.02), atlas_uv("beams", s1, tone * 0.5 + 0.48), atlas_uv("beams", s0, tone * 0.5 + 0.48)], face)
                at += run
                s = 0.0
        if ends:
            for p, face in ((a, -way), (b, way)):
                c = [p + side * wide / 2 * x + out * thick / 2 * y for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
                self._facing(c, [atlas_uv("beams", 0.2 + x * wide, tone * 0.5 + 0.1 + y * 0.25) for x, y in ((0, 0), (1, 0), (1, 1), (0, 1))], face)

    def _facing(self, points, uvs, out, alpha=PLAIN):
        if (points[1] - points[0]).cross(points[2] - points[0]).dot(out) < 0:
            points, uvs = points[::-1], uvs[::-1]
        self.face(points, uvs, alpha)

    def lathe(self, middle, profile, around, uv, alpha=PLAIN, smooth=True, turn=0.0, squash=1.0, open_from=0.0, cover=1.0):
        """profile: [(radius, height)] from below. uv(part of the way around, index in the profile) -> uv, or one plain color."""
        m = V(middle)
        for j in range(len(profile) - 1):
            for i in range(around):
                pts, uvs = [], []
                for ii, jj in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)):
                    a = turn + math.tau * (open_from + cover * ii / around)
                    r, y = profile[jj]
                    pts.append(m + V((math.sin(a) * r, y, math.cos(a) * r * squash)))
                    uvs.append(uv(ii / around, jj) if callable(uv) else uv)
                if profile[j][0] < 1e-5:
                    pts, uvs = pts[1:], uvs[1:]
                elif profile[j + 1][0] < 1e-5:
                    pts, uvs = pts[:3], uvs[:3]
                self.face(pts, uvs, alpha, smooth)

    def rod(self, a, b, r0, r1, sides, cell="bark", scale=1.0, uv=None, shift=0.0):
        """A round branch or pole. The picture runs along it."""
        a, b = V(a), V(b)
        way = (b - a)
        long = way.length
        way.normalize()
        side = way.cross(V((0, 0, 1)) if abs(way.z) < 0.9 else V((1, 0, 0))).normalized()
        other = way.cross(side)
        for i in range(sides):
            pts, uvs = [], []
            for ii, end in ((i, 0), (i + 1, 0), (i + 1, 1), (i, 1)):
                t = -math.tau * ii / sides
                pts.append((b if end else a) + (side * math.cos(t) + other * math.sin(t)) * (r1 if end else r0))
                uvs.append(uv or atlas_uv(cell, (shift + ii / sides * max(1.0, round(r0 * 6.28 * scale)) * 0.5) % 2.99 if ii < sides or True else 0, min(end * long * scale, 2.95)))
            self.face(pts, uvs, PLAIN, True)

    def stone(self, middle, size, seed=1, cell="rock", rough=0.16, detail=2, flat=0.0):
        """A boulder: a ball that was pushed in here and there, with some flat sides."""
        import random
        import bmesh
        dice = random.Random(seed)
        ball = bmesh.new()
        bmesh.ops.create_icosphere(ball, subdivisions=detail, radius=1.0)
        planes = [(V((dice.uniform(-1, 1), dice.uniform(-0.2, 1), dice.uniform(-1, 1))).normalized(), dice.uniform(0.68, 0.9)) for _ in range(9)]
        waves = [(V((dice.uniform(-2, 2), dice.uniform(-2, 2), dice.uniform(-2, 2))), dice.uniform(0, 6)) for _ in range(4)]
        spots = {}
        for v in ball.verts:
            p = v.co * (1 + rough * sum(math.sin(w.dot(v.co) + o) for w, o in waves) / 3)
            for n, d in planes:
                over = p.dot(n) - d
                if over > 0:
                    p -= n * over * 0.85
            p.y = max(p.y, -0.35 if flat == 0 else -flat)
            spots[v.index] = p
        spin = Matrix.Rotation(dice.uniform(0, 6), 3, "Y")
        for f in ball.faces:
            pts = [V(middle) + spin @ V((spots[v.index].x * size[0] / 2, spots[v.index].y * size[1] / 2, spots[v.index].z * size[2] / 2)) for v in f.verts]
            n = (pts[1] - pts[0]).cross(pts[2] - pts[0])
            a, b = ((0, 2) if abs(n.y) > max(abs(n.x), abs(n.z)) else (2, 1) if abs(n.x) > abs(n.z) else (0, 1))
            self.face(pts, [atlas_uv(cell, min(max(0.2 + (p[a] - middle[a] + size[a] / 2) * 0.9, 0), 3), min(max(0.2 + (p[b] - middle[b] + size[b] / 2) * 0.9, 0), 3)) for p in pts], PLAIN, True)
        ball.free()

    # ------------------------------------------------------------------ out of here

    def build(self, shade=0.62, reach=1.3, rays=40, ground=True, hidden=None):
        """Makes the mesh and works out how much light gets everywhere."""
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata([(v.x, -v.z, v.y) for v in self.verts], [], self.faces)
        layer = mesh.uv_layers.new(name="UVMap")
        for poly, uvs in zip(mesh.polygons, self.uvs):
            for loop, uv in zip(poly.loop_indices, uvs):
                layer.data[loop].uv = uv
        mesh.polygons.foreach_set("use_smooth", self.smooth)
        # Light at each corner of each face, seen from a little above it.
        tree = BVHTree.FromPolygons([v.co for v in mesh.vertices], [p.vertices for p in mesh.polygons], epsilon=0.0)
        ways = []
        for i in range(rays):
            y = 1 - (i + 0.5) / rays
            t = i * 2.39996
            ways.append(V((math.cos(t) * math.sqrt(1 - y * y), math.sin(t) * math.sqrt(1 - y * y), y)))
        colors = mesh.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
        known = {}
        for poly, alpha in zip(mesh.polygons, self.alphas):
            n = poly.normal
            spin = V((0, 0, 1)).rotation_difference(n).to_matrix()
            middle = poly.center
            for loop, index in zip(poly.loop_indices, poly.vertices):
                p = mesh.vertices[index].co
                key = (round(p.x, 3), round(p.y, 3), round(p.z, 3), round(n.x, 1), round(n.y, 1), round(n.z, 1))
                if key not in known:
                    start = p.lerp(middle, 0.06) + n * 0.012
                    dark = 0.0
                    for w in ways:
                        way = spin @ w
                        hit = tree.ray_cast(start, way, reach)
                        far = hit[3] if hit[0] is not None else None
                        if ground and way.z < -0.01 and start.z > 0:
                            under = -start.z / way.z
                            if under < reach and (far is None or under < far):
                                far = under
                        if far is not None:
                            dark += 1 - (far / reach) ** 1.2 * 0.85
                    known[key] = dark / rays
                k = known[key] * shade
                # shade is a little cooler than light
                colors.data[loop].color = (1 - k * 1.06, 1 - k * 1.0, 1 - k * 0.86, alpha)
        # Points that are the same become one, except where the picture or the edge needs two: the exporter splits those again.
        import bmesh
        b = bmesh.new()
        b.from_mesh(mesh)
        bmesh.ops.remove_doubles(b, verts=b.verts, dist=0.0004)
        b.to_mesh(mesh)
        b.free()
        mesh.color_attributes.active_color = mesh.color_attributes["Col"]
        mesh.materials.append(look())
        thing = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(thing)
        print(f"{self.name}: {sum(len(p.vertices) - 2 for p in mesh.polygons)} triangles")
        return thing


def look():
    """How it looks in Blender; the game has a shader of its own."""
    m = bpy.data.materials.get("world")
    if m:
        return m
    m = bpy.data.materials.new("world")
    m.use_nodes = True
    t = m.node_tree
    bsdf = next(n for n in t.nodes if n.type == "BSDF_PRINCIPLED")
    pic, col, mul = t.nodes.new("ShaderNodeTexImage"), t.nodes.new("ShaderNodeVertexColor"), t.nodes.new("ShaderNodeMix")
    pic.image = bpy.data.images.load(os.path.join(OUT, "atlas.png"), check_existing=True)
    col.layer_name = "Col"
    mul.data_type, mul.blend_type = "RGBA", "MULTIPLY"
    mul.inputs[0].default_value = 1
    colors = [s for s in mul.inputs if s.type == "RGBA"]
    t.links.new(pic.outputs[0], colors[0])
    t.links.new(col.outputs[0], colors[1])
    t.links.new(next(s for s in mul.outputs if s.type == "RGBA"), bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.9
    return m


def empty():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def export(name, spread=True):
    """client/art/world/<name>.glb for the game, and art_src/<name>.blend to work on."""
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", export_yup=True, export_materials="NONE",
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_normals=True, export_tangents=False, export_animations=False)
    if spread:  # next to each other, to look at them
        x = 0.0
        for o in bpy.context.scene.objects:
            o.location.x = x + o.dimensions.x / 2
            x += o.dimensions.x + 0.8
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SOURCES, name + ".blend"), compress=True, relative_remap=True)
    print("saved", name)
