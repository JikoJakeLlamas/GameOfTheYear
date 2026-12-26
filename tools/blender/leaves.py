"""Paints the leaves of the trees in client/art/leaves.png: every leaf is modelled, with its veins, shine and own color.
Each kind of tree has its own. The places are those of PAINTED in canopy.gd.
  tools/blender/run.sh leaves.py meadow,mango     one or more of the kinds in PLACES
  tools/blender/run.sh leaves.py                  puts them into the picture"""
import math, os, sys
import bpy
import numpy as np
from mathutils import Vector
from kit import ROOT

FILE = os.path.join(ROOT, "client", "art", "leaves.png")
PARTS = os.path.join(ROOT, "build", "leaves")
SIDE = 2048
C = 1 / 3
PLACES = {"meadow": (0, 0, C, C), "mango": (C, 0, C, C), "lime": (2 * C, 0, C, C), "blossom": (0, C, C, C), "pine": (C, C, C, C), "twigs": (2 * C, C, C, C),
          "banana": (0, 2 * C, 1, C / 2), "coconut": (0, 2.5 * C, 1, C / 2)}
dice = np.random.default_rng(11)
verts, faces, cols, spots = [], [], [], []


def rgb(text):
    v = [int(text[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return np.array([(c / 12.92 if c < 0.04045 else ((c + 0.055) / 1.055) ** 2.4) for c in v])


def leaf(at, way, face, long, wide, col, shape="oval", curl=0.25, fold=0.22, wave=0.0, veins=1.0, tip=None):
    """A leaf from `at` along `way` that bends down. face: where its upper side looks. tip: another color towards its end."""
    way, face = Vector(way).normalized(), Vector(face).normalized()
    side = way.cross(face).normalized()
    face = side.cross(way).normalized()
    first, n, ribs = len(verts), 16, 9
    luck = dice.uniform(0, 9)
    for i in range(n + 1):
        t = i / n
        if shape == "oval":
            w = math.sin(math.pi * min(t * 0.95 + 0.04, 1) ** 0.82) ** 0.8
        elif shape == "long":
            w = math.sin(math.pi * min(t * 0.95 + 0.04, 1) ** 0.95) ** 0.62
        elif shape == "petal":
            w = math.sin(math.pi * min(t * 0.8 + 0.06, 1) ** 1.25) ** 0.7
        else:  # needle
            w = (1 - t) ** 0.5
        p = Vector(at) + way * long * (t - 0.12 * curl * t * t) - face * curl * long * t * t
        for k in range(ribs):
            s = k / (ribs - 1) * 2 - 1
            edge = 1 + (0.05 * math.sin(t * 60 + luck) if shape == "oval" and abs(s) > 0.9 else 0)  # a little toothed
            verts.append(p + side * w * wide * s * edge / 2 + face * (abs(s) * w * wide * fold + wave * long * math.sin(t * 11 + luck) * abs(s) ** 2))
            c = col if tip is None else col * (1 - t) + tip * t
            cols.append((*c, 1))
            spots.append((t, s * 0.5 + 0.5, veins, 1))
    for i in range(n):
        for k in range(ribs - 1):
            a = first + i * ribs + k
            faces.append((a, a + 1, a + ribs + 1, a + ribs))


def twig(a, b, thick, col):
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    x = d.cross(Vector((0.2, 0.1, 1))).normalized()
    y = d.cross(x)
    first = len(verts)
    for p, r in ((a, thick), (b, thick * 0.55)):
        for k in range(7):
            t = math.tau * k / 6
            verts.append(p + (x * math.cos(t) + y * math.sin(t)) * r)
            cols.append((*col, 1)); spots.append((0, 0.5, 0, 1))
    for k in range(6):
        faces.append((first + k, first + k + 1, first + k + 8, first + k + 7))


def dome(count, reach, flat=0.8, lumps=0.1):
    """Places all over the outside of a round part of the crown, the far ones first."""
    for i in reversed(range(count)):
        r = math.sqrt((i + 0.5) / count)
        a = i * 2.39996 + dice.uniform(-0.25, 0.25)
        lump = 1 + lumps * math.sin(a * 5 + 1) + lumps * 0.7 * math.sin(a * 3)
        x, y = math.cos(a) * r * reach * lump, math.sin(a) * r * reach * lump
        z = flat * math.sqrt(max(0, 1 - r * r * 0.95))
        yield r, a, Vector((x, y, z)), Vector((x, y, z * 0.8 + 0.15)).normalized()


def shade(col, r, y):
    """Old leaves inside and below are dark and bluish, young ones on top light and yellow."""
    light = 0.62 + 0.42 * (y * 0.5 + 0.5) + dice.uniform(-0.12, 0.16)
    c = col * light
    return c * np.array([0.9 + 0.35 * max(y, 0) + dice.uniform(-0.05, 0.1), 1, 0.95 - 0.25 * max(y, 0)])


def rosettes(count, reach, each, long, wide, col, shape, droop, young=None, share=0.0, **how):
    """Whorls of leaves at the ends of twigs."""
    for r, a, at, out in dome(count, reach):
        new = young is not None and dice.random() < share
        across = out.cross(Vector((0.13, 1, 0.2))).normalized()
        up = out.cross(across)
        twig(at - out * 0.4, at, 0.02, rgb("6d4a2c"))
        for k in range(each):
            t = math.tau * k / each + a + dice.uniform(-0.2, 0.2)
            way = across * math.cos(t) + up * math.sin(t) + out * dice.uniform(0.15, 0.6) + Vector((0, -droop, 0))
            c = shade(young if new else col, r, at.y / reach)
            leaf(at + way * 0.02, way, out + Vector((0, 0.5, 0.35)), long * dice.uniform(0.75, 1.12) * (0.75 if new else 1), wide * dice.uniform(0.88, 1.12), c, shape, dice.uniform(0.2, 0.5), **how)


def flower(at, out, big, light):
    across = out.cross(Vector((0.1, 1, 0))).normalized()
    up = out.cross(across)
    spin = dice.uniform(0, 6)
    deep, pale = rgb("ef6fa6"), rgb("ffd9e8")
    for k in range(5):
        t = math.tau * k / 5 + spin
        way = across * math.cos(t) + up * math.sin(t) + out * 0.3
        leaf(at, way, out, big, big * 1.0, deep * light, "petal", 0.12, 0.1, 0.02, 0.35, pale * light)
    for k in range(6):
        t = math.tau * k / 6
        leaf(at + out * 0.012, across * math.cos(t) * 0.5 + up * math.sin(t) * 0.5 + out, across, big * 0.42, 0.012, rgb("fff0b8"), "needle", 0, 0, 0, 0, rgb("f2a93a"))


def make(kind):
    if kind == "meadow":
        rosettes(38, 0.76, 6, 0.3, 0.165, rgb("5da32e"), "oval", 0.35, rgb("a8cf4a"), 0.16)
    elif kind == "mango":
        rosettes(24, 0.68, 9, 0.44, 0.1, rgb("4a9430"), "long", 0.55, rgb("b9823c"), 0.08, wave=0.012)
    elif kind == "lime":
        rosettes(50, 0.82, 6, 0.215, 0.125, rgb("4c9a30"), "oval", 0.2, rgb("9ccb3c"), 0.2)
    elif kind == "blossom":
        for r, a, at, out in dome(30, 0.7):
            twig(at - out * 0.4, at, 0.016, rgb("5d3c2c"))
            for k in range(2):
                t = dice.uniform(0, 6.28)
                leaf(at - out * 0.05, Vector((math.cos(t), math.sin(t), 0.3)), out, 0.2, 0.09, rgb("7fae48") * 0.9, "oval")
            for k in range(6):
                t = math.tau * k / 6 + a
                spot = at + Vector((math.cos(t), math.sin(t), 0)) * 0.115 + out * dice.uniform(-0.03, 0.08)
                flower(spot, (out + Vector((dice.uniform(-0.45, 0.45), dice.uniform(-0.25, 0.55), 0.2))).normalized(), dice.uniform(0.085, 0.115), 0.78 + 0.22 * (at.y * 0.5 + 0.5) + dice.uniform(-0.06, 0.06))
    elif kind == "pine":
        for b in range(9):  # boughs that hang like a fan
            turn = (b - 4) * 0.2 + dice.uniform(-0.04, 0.04)
            root, tip = Vector((math.sin(turn) * 0.1, 0.62, 0.1 * (b % 2))), Vector((math.sin(turn) * 1.05, 0.62 - math.cos(turn) * 1.42, 0.25 + 0.1 * (b % 2)))
            twig(root, tip, 0.022, rgb("5a3f28"))
            for i in range(46):
                t = i / 45
                p = root.lerp(tip, t)
                for s in (-1, 1):
                    d = (tip - root).normalized()
                    way = d * 0.9 + d.cross(Vector((0, 0, 1))) * s + Vector((0, 0, dice.uniform(0.0, 0.7)))
                    for q in range(3):
                        leaf(p, way + Vector((dice.uniform(-0.35, 0.35), dice.uniform(-0.35, 0.35), dice.uniform(-0.2, 0.4))), (0, 0.3, 1), 0.2 * (1 - 0.55 * t) * dice.uniform(0.8, 1.1), 0.017,
                             shade(rgb("3c8a48").copy() * (1 - t) + rgb("8cc05a") * t, 0, 0.3), "needle", 0.1, 0, 0, 0)
    elif kind == "twigs":  # a loose spray for the edge of a crown
        for b in range(7):
            turn = (b - 3) * 0.27 + dice.uniform(-0.06, 0.06)
            root, tip = Vector((0, -0.85, 0)), Vector((math.sin(turn) * 1.0, -0.85 + math.cos(turn) * 1.45, 0.2 * (b % 2)))
            twig(root, tip, 0.022, rgb("6d4a2c"))
            for i in range(9):
                t = 0.25 + 0.75 * i / 8
                p = root.lerp(tip, t)
                d = (tip - root).normalized()
                for s in (-1, 1):
                    leaf(p, d * 0.8 + d.cross(Vector((0, 0, 1))) * s * (1.1 - 0.6 * t) + Vector((0, 0, 0.2)), (0.1 * s, 0.3, 1), 0.3 * dice.uniform(0.8, 1.1), 0.16, shade(rgb("5da32e"), 0, t), "oval")
    elif kind == "banana":  # one leaf from the left to the right, 6 long and 1 wide
        n = 150
        for s in (-1, 1):
            tears = sorted(dice.uniform(0.12, 0.95, 9))
            for i in range(n):
                t = i / n
                w = 0.47 * math.sin(math.pi * (t * 0.94 + 0.05) ** 0.8) ** 0.55
                gap = min(abs(t - x) for x in tears)
                torn = 0.55 if gap < 0.0028 * (1 + (i * 7 % 3) / 2) else 1.0  # split down to the middle by the wind
                bend = 0.05 + 0.1 * t
                x0, x1 = -2.95 + 5.9 * t, -2.95 + 5.9 * (t + 1 / n)
                first = len(verts)
                if torn < 1:
                    continue
                c = rgb("69b033") * (0.9 + 0.16 * math.sin(i * 1.7) * 0.5 + dice.uniform(-0.05, 0.05)) * (0.82 + 0.3 * t)
                for x in (x0, x1):
                    for k in range(5):
                        y = k / 4
                        edge = rgb("b9a53c") if k == 4 and dice.random() < 0.3 else c * (1.12 - 0.22 * y)
                        verts.append(Vector((x + y * w * 0.32, s * y * w, 0.14 * math.sin(y * 2.4) - 0.05 * y + 0.012 * math.sin(i * 0.9) * y)))
                        cols.append((*edge, 1)); spots.append((0, 0.5, 0, 1))
                for k in range(4):
                    a = first + k
                    faces.append((a, a + 1, a + 6, a + 5) if s < 0 else (a, a + 5, a + 6, a + 1))
        twig((-3, 0, 0.05), (2.85, 0, 0.06), 0.045, rgb("cfe08a"))
    elif kind == "coconut":  # a frond from the left to the right
        twig((-3, 0, 0.05), (2.9, 0, 0.05), 0.04, rgb("c9b45a"))
        for i in range(38):
            t = i / 37
            long = 0.62 * math.sin(math.pi * (0.1 + 0.86 * t)) ** 0.6 + 0.1
            for s in (-1, 1):
                way = Vector((0.38 + 0.75 * t, s * 0.7, 0.12))
                c = shade(rgb("4f9a34") * (1 - 0.45 * t) + rgb("9cc24a") * 0.45 * t, 0, dice.uniform(-0.3, 0.6))
                leaf((-2.85 + 5.55 * t, 0, 0.06), way, (0, 0.25 * s, 1), long * dice.uniform(0.86, 1.04) * 1.12, 0.06, c, "long", dice.uniform(0.05, 0.16), 0.3, 0, 0.6, c * np.array([1.25, 1.05, 0.7]))


def material():
    m = bpy.data.materials.new("leaf")
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    n.clear()
    new = lambda kind, **values: (lambda node: [setattr(node, k, v) for k, v in values.items()] and node or node)(n.new(kind))
    math_ = lambda op, a, b=None, c=None: node_math(n, l, op, a, b, c)
    col, spot = new("ShaderNodeVertexColor", layer_name="Col"), new("ShaderNodeVertexColor", layer_name="Spot")
    cut = new("ShaderNodeSeparateColor")
    l.new(spot.outputs[0], cut.inputs[0])
    t, s, much = cut.outputs[0], cut.outputs[1], cut.outputs[2]
    away = math_("MULTIPLY", math_("ABSOLUTE", math_("SUBTRACT", s, 0.5)), 2.0)
    middle = math_("SUBTRACT", 1.0, math_("SMOOTH_MIN", math_("DIVIDE", away, 0.09), 1.0, 0.1))
    # Side veins run out and forwards.
    along = math_("FRACT", math_("MULTIPLY", math_("SUBTRACT", t, math_("MULTIPLY", away, 0.17)), 9.0))
    near = math_("MINIMUM", along, math_("SUBTRACT", 1.0, along))
    veins = math_("MULTIPLY", math_("SUBTRACT", 1.0, math_("MINIMUM", math_("DIVIDE", near, 0.11), 1.0)), math_("SUBTRACT", 1.0, math_("MULTIPLY", away, 0.55)))
    all_ = math_("MULTIPLY", math_("MAXIMUM", middle, math_("MULTIPLY", veins, 0.55)), much)
    paler = new("ShaderNodeMix", data_type="RGBA", blend_type="MIX")
    bright = new("ShaderNodeMix", data_type="RGBA", blend_type="SCREEN")
    bright.inputs[0].default_value = 1.0
    l.new(col.outputs[0], bright.inputs[6]); bright.inputs[7].default_value = (0.24, 0.3, 0.09, 1)
    l.new(math_("MULTIPLY", all_, 0.75), paler.inputs[0]); l.new(col.outputs[0], paler.inputs[6]); l.new(bright.outputs[2], paler.inputs[7])
    bump = new("ShaderNodeBump")
    bump.inputs["Strength"].default_value, bump.inputs["Distance"].default_value = 0.6, 0.02
    l.new(math_("SUBTRACT", 1.0, all_), bump.inputs["Height"])
    d, tr, gl = new("ShaderNodeBsdfDiffuse"), new("ShaderNodeBsdfTranslucent"), new("ShaderNodeBsdfGlossy")
    gl.inputs["Roughness"].default_value = 0.42
    l.new(bump.outputs[0], d.inputs["Normal"]); l.new(bump.outputs[0], gl.inputs["Normal"])
    l.new(paler.outputs[2], d.inputs[0]); l.new(paler.outputs[2], tr.inputs[0])
    one, two, out = new("ShaderNodeMixShader"), new("ShaderNodeMixShader"), new("ShaderNodeOutputMaterial")
    one.inputs[0].default_value, two.inputs[0].default_value = 0.3, 0.06
    l.new(d.outputs[0], one.inputs[1]); l.new(tr.outputs[0], one.inputs[2])
    l.new(one.outputs[0], two.inputs[1]); l.new(gl.outputs[0], two.inputs[2]); l.new(two.outputs[0], out.inputs[0])
    return m


def node_math(n, l, op, a, b=None, c=None):
    node = n.new("ShaderNodeMath")
    node.operation = op
    for i, x in enumerate((a, b, c)):
        if x is None:
            continue
        if isinstance(x, (int, float)):
            node.inputs[i].default_value = x
        else:
            l.new(x, node.inputs[i])
    return node.outputs[0]


def render(kind):
    global verts, faces, cols, spots
    verts, faces, cols, spots = [], [], [], []
    bpy.ops.wm.read_factory_settings(use_empty=True)
    make(kind)
    mesh = bpy.data.meshes.new(kind)
    mesh.from_pydata([tuple(v) for v in verts], [], faces)
    for name, values in (("Col", cols), ("Spot", spots)):
        mesh.color_attributes.new(name, "FLOAT_COLOR", "POINT").data.foreach_set("color", np.array(values, np.float32).ravel())
    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    mesh.materials.append(material())
    s = bpy.context.scene
    s.collection.objects.link(bpy.data.objects.new(kind, mesh))
    s.render.engine = "CYCLES"
    s.cycles.samples, s.cycles.use_denoising, s.cycles.max_bounces = 40, True, 4
    s.render.film_transparent = True
    s.view_settings.view_transform = "Standard"
    x, y, w, h = PLACES[kind]
    s.render.resolution_x, s.render.resolution_y = round(w * SIDE) - 8, round(h * SIDE) - 8
    s.world = bpy.data.worlds.new("sky")
    s.world.use_nodes = True
    s.world.node_tree.nodes["Background"].inputs[0].default_value = (0.8, 0.92, 1.0, 1)
    s.world.node_tree.nodes["Background"].inputs[1].default_value = 0.75
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy, sun.data.angle, sun.data.color = 3.6, math.radians(10), (1.0, 0.95, 0.82)
    sun.rotation_euler = (math.radians(-44), math.radians(-24), 0)
    s.collection.objects.link(sun)
    eye = bpy.data.objects.new("eye", bpy.data.cameras.new("eye"))
    eye.data.type, eye.data.ortho_scale, eye.location = "ORTHO", 6.05 if w > 0.9 else 2.12, (0, 0, 5)
    s.collection.objects.link(eye)
    s.camera = eye
    s.render.filepath = os.path.join(PARTS, kind + ".png")
    s.render.image_settings.color_mode = "RGBA"
    bpy.ops.render.render(write_still=True)
    print(kind, len(faces), "faces", flush=True)


def pixels(path):
    image = bpy.data.images.load(path)
    image.colorspace_settings.name = "Non-Color"
    image.alpha_mode = "STRAIGHT"
    a = np.empty(image.size[0] * image.size[1] * image.channels, np.float32)
    image.pixels.foreach_get(a)
    return a.reshape(image.size[1], image.size[0], -1)[::-1].copy()


os.makedirs(PARTS, exist_ok=True)
if len(sys.argv) > 1 and sys.argv[1] != "sheet":
    for kind in sys.argv[1].split(","):
        render(kind)
else:
    sheet = np.zeros((SIDE, SIDE, 4))
    for kind, (x, y, w, h) in PLACES.items():
        path = os.path.join(PARTS, kind + ".png")
        if not os.path.exists(path):
            continue
        part = pixels(path)
        c, k = part[..., :3] * (part[..., 3:] > 0.5), (part[..., 3] > 0.5).astype(np.float32)
        for _ in range(16):  # the colors reach over the edge, so no dark line shows around the leaves
            near = [np.roll(k, r, (0, 1)) for r in ((0, 1), (0, -1), (1, 0), (-1, 0))]
            sums = sum(np.roll(c, r, (0, 1)) for r in ((0, 1), (0, -1), (1, 0), (-1, 0)))
            new = (k == 0) & (sum(near) > 0)
            c[new] = sums[new] / sum(near)[new][:, None]
            k[new] = 1
        r0, c0 = round(y * SIDE) + 4, round(x * SIDE) + 4
        hh, ww = k.shape
        sheet[r0:r0 + hh, c0:c0 + ww] = np.dstack([c, part[..., 3]])
    image = bpy.data.images.new("leaves", SIDE, SIDE, alpha=True)
    image.colorspace_settings.name = "Non-Color"
    image.alpha_mode = "STRAIGHT"
    image.pixels.foreach_set(sheet[::-1].astype(np.float32).ravel())
    image.file_format, image.filepath_raw = "PNG", FILE if len(sys.argv) == 1 else os.path.join(PARTS, "leaves.png")  # `sheet` only makes a sample
    image.save()
    print("saved")
