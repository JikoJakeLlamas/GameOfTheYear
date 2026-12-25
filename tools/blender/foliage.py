"""Paints the bunches of leaves in client/art/paint_foliage.png. Each is modelled leaf by leaf and drawn in soft light from above.
Only light and dark are kept: the game gives every plant its own color. The places are those of PAINTED in foliage.gd.
  tools/blender/run.sh foliage.py broad,small     one or more of broad, blossom, small, grass
  tools/blender/run.sh foliage.py                 puts them into the picture"""
import math, os, sys
import bpy
import numpy as np
from mathutils import Matrix, Vector
from kit import ROOT

FILE = os.path.join(ROOT, "client", "art", "paint_foliage.png")
PARTS = os.path.join(ROOT, "build", "foliage")
WIDE, TALL = 1024, 1536
PLACES = {"broad": (0.01, 0.005, 0.48, 0.32), "blossom": (0.505, 0.003, 0.49, 0.327), "small": (0.505, 0.338, 0.49, 0.325), "grass": (0.005, 0.67, 0.49, 0.325)}
dice = np.random.default_rng(4)
verts, faces, tones = [], [], []


def leaf(at, way, face, long, wide, tone, curl=0.25, fold=0.25):
    """A pointed leaf from `at` along `way`, that bends down towards its tip. face: where its upper side looks."""
    way, face = Vector(way).normalized(), Vector(face).normalized()
    side = way.cross(face).normalized()
    face = side.cross(way).normalized()
    first = len(verts)
    n = 7
    for i in range(n + 1):
        t = i / n
        w = wide * math.sin(math.pi * min(t * 0.93 + 0.05, 1) ** 0.8) ** 0.85
        p = Vector(at) + way * long * t - face * curl * long * t * t
        for s in (-1, -0.5, 0, 0.5, 1):
            verts.append(p + side * w * s / 2 + face * abs(s) * w * fold)
            tones.append(tone * (1.16 if s == 0 else 1.0) * (0.88 + 0.2 * t))
    for i in range(n):
        for k in range(4):
            a = first + i * 5 + k
            faces.append((a, a + 1, a + 6, a + 5))


def bunch(count, long, wide, spread=0.93):
    """Leaves that lie over each other like on the outside of a crown, with a loose edge."""
    twigs = []
    for i in range(count):
        r = math.sqrt((i + 0.5) / count)
        a = i * 2.39996 + dice.uniform(-0.3, 0.3)
        twigs.append((r, a))
    for r, a in sorted(twigs, reverse=True):
        reach = spread - long * 0.72
        lump = 1 + 0.09 * math.sin(a * 5 + 1) + 0.07 * math.sin(a * 3)
        x, y = math.cos(a) * r * reach * lump, math.sin(a) * r * reach * lump
        z = 0.75 * math.sqrt(max(0, 1 - r * r * 0.94))
        out = Vector((x, y, z * 0.8 + 0.12)).normalized()
        for k in range(3):  # three leaves on each twig
            turn = a + (k - 1) * 0.95 + dice.uniform(-0.3, 0.3)
            way = Vector((math.cos(turn), math.sin(turn) - 0.42, 0.18 - 0.3 * r))
            tone = dice.uniform(0.6, 1.0) * (0.72 + 0.3 * (1 - r) + 0.16 * y)
            leaf((x, y, z + 0.02 * k), way, out + Vector((dice.uniform(-0.35, 0.35), dice.uniform(-0.1, 0.45), 0.35)), long * dice.uniform(0.75, 1.15), wide * dice.uniform(0.85, 1.15), tone)


def blossoms():
    for i in range(150):  # flowers with five round petals each
        r = math.sqrt((i + 0.5) / 150) * 0.83
        a = i * 2.39996 + dice.uniform(-0.3, 0.3)
        lump = 1 + 0.1 * math.sin(a * 5) + 0.06 * math.sin(a * 3 + 2)
        x, y = math.cos(a) * r * lump, math.sin(a) * r * lump
        z = 0.7 * math.sqrt(max(0, 1 - r * r)) + dice.uniform(-0.06, 0.06)
        out = Vector((x * 0.8 + dice.uniform(-0.35, 0.35), y * 0.8 + 0.2 + dice.uniform(-0.35, 0.35), 0.8)).normalized()
        across = out.cross(Vector((0, 1, 0))).normalized()
        tone = dice.uniform(0.75, 1.0) * (0.84 + 0.16 * y)
        big = dice.uniform(0.085, 0.125)
        for k in range(5):
            t = math.tau * k / 5 + i
            way = across * math.cos(t) + out.cross(across) * math.sin(t) + out * 0.25
            leaf(Vector((x, y, z)), way, out, big, big * 1.0, tone, 0.1, 0.1)
        leaf(Vector((x, y, z + 0.02)) - across * 0.018, across, out, 0.036, 0.036, 0.45, 0, 0)


def grass():
    for i in range(62):
        x = dice.normal(0, 0.24)
        lean = x * 1.5 + dice.uniform(-0.25, 0.25)
        long = dice.uniform(0.8, 1.7) * (1 - 0.35 * abs(x))
        leaf((x * 0.9, -0.98, dice.uniform(-0.2, 0.2)), (lean * 0.55, 1, dice.uniform(-0.1, 0.1)), (lean * 0.8, 0.35, 1), long, dice.uniform(0.05, 0.085), dice.uniform(0.55, 1.0), 0.0, 0.3)
        for k in range(1, 6):  # they bend outwards
            pass


def render(name):
    global verts, faces, tones
    bpy.ops.wm.read_factory_settings(use_empty=True)
    {"broad": lambda: bunch(74, 0.31, 0.155), "small": lambda: bunch(120, 0.225, 0.12), "blossom": blossoms, "grass": grass}[name]()
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(v) for v in verts], [], faces)
    layer = mesh.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    layer.data.foreach_set("color", np.repeat(np.array(tones), 4).astype(np.float32))
    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    m = bpy.data.materials.new("leaf")
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    n.clear()
    out, d, tr, mix, col = n.new("ShaderNodeOutputMaterial"), n.new("ShaderNodeBsdfDiffuse"), n.new("ShaderNodeBsdfTranslucent"), n.new("ShaderNodeMixShader"), n.new("ShaderNodeVertexColor")
    col.layer_name = "Col"
    mix.inputs[0].default_value = 0.25
    l.new(col.outputs[0], d.inputs[0]); l.new(col.outputs[0], tr.inputs[0])
    l.new(d.outputs[0], mix.inputs[1]); l.new(tr.outputs[0], mix.inputs[2]); l.new(mix.outputs[0], out.inputs[0])
    mesh.materials.append(m)
    s = bpy.context.scene
    s.collection.objects.link(bpy.data.objects.new(name, mesh))
    s.render.engine = "CYCLES"
    s.cycles.samples, s.cycles.use_denoising, s.cycles.max_bounces = 48, True, 3
    s.render.film_transparent = True
    s.view_settings.view_transform = "Standard"
    x, y, w, h = PLACES[name]
    s.render.resolution_x, s.render.resolution_y = round(w * WIDE), round(h * TALL)
    s.world = bpy.data.worlds.new("sky")
    s.world.use_nodes = True
    s.world.node_tree.nodes["Background"].inputs[1].default_value = 0.42
    s.world.node_tree.nodes["Background"].inputs[0].default_value = (1, 1, 1, 1)
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy, sun.data.angle = 2.3, math.radians(16)
    sun.rotation_euler = (math.radians(-44), math.radians(-24), 0)
    s.collection.objects.link(sun)
    eye = bpy.data.objects.new("eye", bpy.data.cameras.new("eye"))
    eye.data.type, eye.data.ortho_scale, eye.location = "ORTHO", 2.04, (0, 0, 5)
    s.collection.objects.link(eye)
    s.camera = eye
    s.render.filepath = os.path.join(PARTS, name + ".png")
    s.render.image_settings.color_mode = "RGBA"
    bpy.ops.render.render(write_still=True)
    print(name, len(faces), "faces")
    verts, faces, tones = [], [], []


def pixels(path):
    image = bpy.data.images.load(path)
    image.colorspace_settings.name = "Non-Color"
    image.alpha_mode = "STRAIGHT"
    a = np.empty(image.size[0] * image.size[1] * image.channels, np.float32)
    image.pixels.foreach_get(a)
    return a.reshape(image.size[1], image.size[0], -1)[::-1].copy()


os.makedirs(PARTS, exist_ok=True)
if len(sys.argv) > 1:
    for name in sys.argv[1].split(","):
        render(name)
else:
    sheet = pixels(FILE)
    for name, (x, y, w, h) in PLACES.items():
        part = pixels(os.path.join(PARTS, name + ".png"))
        gray, alpha = part[..., 0], part[..., 3]
        low, high = np.percentile(gray[alpha > 0.9], (2, 98))
        gray = np.clip((gray - low) / (high - low), 0, 1) * 0.94 + 0.04
        # what is see-through takes the tone of the leaves next to it, or the edges turn dark from afar
        solid = alpha > 0.5
        g, k = np.where(solid, gray, 0), solid.astype(np.float32)
        for _ in range(12):
            g2 = sum(np.roll(g, r, (0, 1)) for r in ((0, 1), (0, -1), (1, 0), (-1, 0)))
            k2 = sum(np.roll(k, r, (0, 1)) for r in ((0, 1), (0, -1), (1, 0), (-1, 0)))
            new = (k == 0) & (k2 > 0)
            g[new], k[new] = (g2[new] / k2[new]), 1
        r, c = round(y * TALL), round(x * WIDE)
        hh, ww = gray.shape
        # nothing of the old bunch may stay in the space around it
        sheet[r:r + hh, c:c + ww] = np.dstack([g, g, g, alpha])
    image = bpy.data.images.new("foliage", WIDE, TALL, alpha=True)
    image.colorspace_settings.name = "Non-Color"
    image.alpha_mode = "STRAIGHT"
    image.pixels.foreach_set(sheet[::-1].astype(np.float32).ravel())
    image.file_format, image.filepath_raw = "PNG", FILE
    image.save()
    print("saved")
