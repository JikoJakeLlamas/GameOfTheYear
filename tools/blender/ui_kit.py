"""The panels, boards and buttons of the game as real things: carved wood, paper, brass and paint.
Run: tools/blender/run.sh ui_kit.py <output folder> [names, split by commas]
One unit is 100 points of the 1280 x 720 screen, seen from above. Each picture is made at twice its size."""
import ctypes, math, os, random, sys
import bpy

try:
    ctypes.windll.kernel32.SetPriorityClass(ctypes.c_void_p(-1), 0x4000)  # leaves the computer to its user
except Exception:
    pass

SCALE = 2.0
PAINTS = {"green": "#5fa52a", "blue": "#2f86bd", "orange": "#e08a1e", "red": "#c9402f", "purple": "#7a4bb8", "tan": "#b98a54", "grey": "#8d8272"}


def lin(hexa, k=1.0):
    h = hexa.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255 * k for i in (0, 2, 4)]
    return [min(1, x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4) for x in c] + [1]


def node(tree, kind, **inputs):
    n = tree.nodes.new(kind)
    for key, value in inputs.items():
        n.inputs[key.replace("_", " ")].default_value = value
    return n


def material(name):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    return m, m.node_tree, next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")


_wood = {}


def wood(light="#c07f3c", deep="#6e3a14", along="x", rough=0.5):
    """Planed and oiled wood. The grain runs along x or y."""
    key = (light, deep, along)
    if key in _wood:
        return _wood[key]
    m, t, b = material("wood")
    place = t.nodes.new("ShaderNodeTexCoord")
    info = t.nodes.new("ShaderNodeObjectInfo")
    move = t.nodes.new("ShaderNodeVectorMath")
    move.operation = "ADD"
    spread = t.nodes.new("ShaderNodeVectorMath")
    spread.operation = "SCALE"
    spread.inputs["Scale"].default_value = 37.0
    t.links.new(info.outputs["Random"], spread.inputs[0])
    t.links.new(place.outputs["Object"], move.inputs[0])
    t.links.new(spread.outputs[0], move.inputs[1])
    stretch = t.nodes.new("ShaderNodeMapping")
    stretch.inputs["Scale"].default_value = (0.55, 7.0, 3.0) if along == "x" else (7.0, 0.55, 3.0)
    t.links.new(move.outputs[0], stretch.inputs["Vector"])
    big = node(t, "ShaderNodeTexNoise", Scale=1.3, Detail=5.0, Roughness=0.55, Distortion=0.8)
    fine = node(t, "ShaderNodeTexNoise", Scale=6.0, Detail=6.0, Roughness=0.7)
    for n in (big, fine):
        t.links.new(stretch.outputs[0], n.inputs["Vector"])
    ramp = t.nodes.new("ShaderNodeValToRGB")
    e = ramp.color_ramp.elements
    e[0].position, e[1].position = 0.32, 0.7
    e[0].color, e[1].color = lin(deep), lin(light)
    t.links.new(big.outputs["Fac"], ramp.inputs["Fac"])
    lines = t.nodes.new("ShaderNodeValToRGB")
    e = lines.color_ramp.elements
    e[0].position, e[1].position = 0.36, 0.52
    e[0].color, e[1].color = (0.45, 0.4, 0.36, 1), (1, 1, 1, 1)
    t.links.new(fine.outputs["Fac"], lines.inputs["Fac"])
    both = t.nodes.new("ShaderNodeMixRGB")
    both.blend_type = "MULTIPLY"
    both.inputs["Fac"].default_value = 0.7
    t.links.new(ramp.outputs["Color"], both.inputs["Color1"])
    t.links.new(lines.outputs["Color"], both.inputs["Color2"])
    t.links.new(both.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rough
    b.inputs["Coat Weight"].default_value = 0.25
    b.inputs["Coat Roughness"].default_value = 0.35
    bump = node(t, "ShaderNodeBump", Strength=0.35, Distance=0.02)
    t.links.new(fine.outputs["Fac"], bump.inputs["Height"])
    t.links.new(bump.outputs["Normal"], b.inputs["Normal"])
    _wood[key] = m
    return m


def plain(color, rough=0.45, metal=0.0, coat=0.0, bump=0.0, spots=0.0):
    m, t, b = material("plain")
    b.inputs["Base Color"].default_value = lin(color)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Specular IOR Level"].default_value = 0.6
    b.inputs["Metallic"].default_value = metal
    b.inputs["Coat Weight"].default_value = coat
    b.inputs["Coat Roughness"].default_value = 0.2
    if bump or spots:
        n = node(t, "ShaderNodeTexNoise", Scale=5.0, Detail=6.0, Roughness=0.65)
        place = t.nodes.new("ShaderNodeTexCoord")
        t.links.new(place.outputs["Object"], n.inputs["Vector"])
        if bump:
            k = node(t, "ShaderNodeBump", Strength=bump, Distance=0.03)
            t.links.new(n.outputs["Fac"], k.inputs["Height"])
            t.links.new(k.outputs["Normal"], b.inputs["Normal"])
        if spots:
            ramp = t.nodes.new("ShaderNodeValToRGB")
            e = ramp.color_ramp.elements
            e[0].position, e[1].position = 0.3, 0.7
            e[0].color, e[1].color = lin(color, 1.0 - spots), lin(color)
            t.links.new(n.outputs["Fac"], ramp.inputs["Fac"])
            t.links.new(ramp.outputs["Color"], b.inputs["Base Color"])
    return m


def slab(w, h, radius, thick, mat, x=0, y=0, z=0, bevel=0.05, turn=0.0, hole=0.0):
    """A plate with round corners and a round edge. z: where it lies. hole: how wide the rim is, for a frame."""
    curve = bpy.data.curves.new("slab", "CURVE")
    curve.dimensions = "2D"
    curve.fill_mode = "BOTH"
    curve.extrude = max(thick / 2 - bevel, 0.0005)
    curve.bevel_depth = bevel
    curve.bevel_resolution = 6

    def ring(w, h, r):
        w, h = w / 2, h / 2
        r = max(min(r, w, h), 0.001)
        points = []
        for cx, cy, a in ((w - r, h - r, 0), (r - w, h - r, 90), (r - w, r - h, 180), (w - r, r - h, 270)):
            for i in range(17):
                g = math.radians(a + 90 * i / 16)
                points.append((cx + r * math.cos(g), cy + r * math.sin(g)))
        s = curve.splines.new("POLY")
        s.points.add(len(points) - 1)
        for p, q in zip(s.points, points):
            p.co = (q[0], q[1], 0, 1)
        s.use_cyclic_u = True

    ring(w - 2 * bevel, h - 2 * bevel, radius - bevel)
    if hole:
        ring(w - 2 * hole + 2 * bevel, h - 2 * hole + 2 * bevel, max(radius - hole, 0.02) + bevel)
    o = bpy.data.objects.new("slab", curve)
    o.location = (x, y, z + thick / 2)
    o.rotation_euler.z = turn
    o.data.materials.append(mat)
    bpy.context.scene.collection.objects.link(o)
    return o


def ball(x, y, z, r, mat, flat=1.0):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=16, radius=r, location=(x, y, z))
    o = bpy.context.object
    o.scale.z = flat
    bpy.ops.object.shade_smooth()
    o.data.materials.append(mat)
    return o


def brass():
    return plain("#e3b04b", 0.3, 1.0, bump=0.04)


def leaf(x, y, z, size, turn, mat, tilt=0.35):
    verts, faces = [], []
    n = 12
    for i in range(n + 1):
        t = i / n
        wide = 0.34 * math.sin(math.pi * min(t ** 0.75, 1)) * (1 - 0.25 * t)
        for k in (-1, -0.5, 0, 0.5, 1):
            verts.append((t, k * wide, 0.14 * math.sin(math.pi * t) - 0.05 * t * 3 * t + abs(k) * 0.09 * (0.4 + math.sin(math.pi * t))))
    for i in range(n):
        for k in range(4):
            a = i * 5 + k
            faces.append((a, a + 1, a + 6, a + 5))
    mesh = bpy.data.meshes.new("leaf")
    mesh.from_pydata(verts, [], faces)
    mesh.materials.append(mat)
    for p in mesh.polygons:
        p.use_smooth = True
    o = bpy.data.objects.new("leaf", mesh)
    o.location, o.scale = (x, y, z), (size, size, size)
    o.rotation_euler = (0, -tilt, turn)
    bpy.context.scene.collection.objects.link(o)
    thick = o.modifiers.new("s", "SOLIDIFY")
    thick.thickness = 0.03
    o.modifiers.new("d", "SUBSURF").render_levels = 2


def flower(x, y, z, size, color, seed=0):
    petal, heart = plain(color, 0.55, spots=0.1), plain("#f3b51e", 0.6, bump=0.5)
    for i in range(6):
        a = i * math.tau / 6 + seed
        o = ball(x + math.cos(a) * size * 0.55, y + math.sin(a) * size * 0.55, z, size * 0.42, petal, 0.35)
        o.rotation_euler = (math.sin(a) * -0.4, math.cos(a) * 0.4, 0)
    ball(x, y, z + size * 0.12, size * 0.3, heart, 0.6)


# ---------------------------------------------------------------- the pieces

def panel():
    """384 x 384, corners 96. A wooden frame around paper."""
    slab(3.5, 3.5, 0.12, 0.05, plain("#f7e7c6", 0.9, spots=0.035), z=0, bevel=0.01)
    a, b = wood(), wood(along="y")
    for y in (1.72, -1.72):
        slab(3.8, 0.32, 0.1, 0.3, a, y=y, z=0.03, bevel=0.07)
    for x in (1.72, -1.72):
        slab(0.32, 3.4, 0.08, 0.26, b, x=x, z=0.0, bevel=0.07)
    slab(3.2, 3.2, 0.1, 0.1, plain("#8a5a2c", 0.5), z=0.0, bevel=0.02, hole=0.045)
    for x in (1.72, -1.72):
        for y in (1.72, -1.72):
            ball(x, y, 0.33, 0.062, brass(), 0.55)


def sign():
    """480 x 104, ends 90. The board with the title."""
    slab(4.6, 0.86, 0.24, 0.2, wood("#8a5529", "#4f2c13"), z=0, bevel=0.07)
    slab(4.36, 0.62, 0.17, 0.16, wood("#c78f52", "#8a5628"), z=0.09, bevel=0.03)
    for x in (2.05, -2.05):
        ball(x, 0, 0.27, 0.06, brass(), 0.55)


def button(paint):
    """160 x 72, corners 32. A painted board in a dark rim."""
    slab(1.54, 0.68, 0.24, 0.16, plain("#5a2f0e", 0.45, coat=0.3), z=0, bevel=0.06)
    slab(1.42, 0.54, 0.2, 0.22, plain(PAINTS[paint], 0.38, coat=0.35, spots=0.05), y=0.02, z=0.05, bevel=0.1)


def pushed(paint):
    slab(1.54, 0.68, 0.24, 0.16, plain("#3a210f", 0.5), z=0, bevel=0.06)
    slab(1.42, 0.54, 0.2, 0.14, plain(PAINTS[paint], 0.5, spots=0.05), z=0.03, bevel=0.05)


def disc(paint=None):
    """112 x 112. A brass ring around a dish of dark walnut or paint."""
    slab(1.04, 1.04, 0.52, 0.16, brass(), z=0.02, bevel=0.045, hole=0.085)
    slab(0.94, 0.94, 0.47, 0.05, wood("#5f3514", "#2c1606") if paint is None else plain(PAINTS[paint], 0.42, coat=0.3, spots=0.08), z=0, bevel=0.01)


def slot(on=False):
    """88 x 88, corners 28. A place on the tray."""
    slab(0.82, 0.82, 0.18, 0.14, brass() if on else wood("#a8713c", "#6d4120"), z=0.02, bevel=0.045, hole=0.075)
    slab(0.72, 0.72, 0.12, 0.04, plain("#f4dda9" if on else "#3a2415", 0.8, spots=0.06), z=0, bevel=0.01)


def tray():
    """240 x 104, corners 40."""
    slab(2.32, 0.98, 0.26, 0.2, wood("#94602f", "#573316"), z=0, bevel=0.08)


def plate():
    """200 x 48, corners 22. For coins, the clock and names."""
    slab(1.94, 0.44, 0.22, 0.14, brass(), z=0.02, bevel=0.035, hole=0.05)
    slab(1.88, 0.38, 0.19, 0.05, wood("#54341c", "#2b190d"), z=0, bevel=0.01)


PAPERS = {"": ("#d9b679", "#fff8e6"), "_on": ("#6fb12f", "#eef8d4"), "_dim": ("#c9ab7a", "#ead8b2"), "_fine": ("#8a55c9", "#f6ecff")}


def card(kind=""):
    """144 x 144, corners 30. A sheet of paper on the panel."""
    slab(1.34, 1.34, 0.17, 0.07, plain(PAPERS[kind][0], 0.7), z=0, bevel=0.03)
    slab(1.26, 1.26, 0.14, 0.05, plain(PAPERS[kind][1], 0.85, spots=0.02), y=0.015, z=0.04, bevel=0.02)


def swatch():
    """64 x 56, corners 24. White, to be tinted."""
    slab(0.58, 0.5, 0.17, 0.2, plain("#ffffff", 0.4, coat=0.3), z=0, bevel=0.09)


def frame():
    """64 x 56, corners 24. Around the chosen color."""
    slab(0.64, 0.56, 0.2, 0.16, brass(), z=0, bevel=0.03, hole=0.065)


def ring():
    """176 x 176. Around the map and the portrait."""
    slab(1.7, 1.7, 0.85, 0.2, wood("#9c6632", "#5c3617"), z=0, bevel=0.06, hole=0.14)
    slab(1.5, 1.5, 0.75, 0.12, brass(), z=0.1, bevel=0.025, hole=0.045)


def vine():
    """160 x 128. Leaves and flowers for a corner."""
    random.seed(4)
    greens = [plain(c, 0.5, coat=0.15, spots=0.15) for c in ("#4f8f2a", "#6aad35", "#3b7a2b")]
    for i in range(15):
        a = random.uniform(0, math.tau)
        leaf(random.uniform(-0.35, 0.3) * 0.9, random.uniform(-0.22, 0.22), 0.05 + i * 0.012, random.uniform(0.28, 0.42), a, greens[i % 3])
    for x, y, s, c in ((-0.22, 0.08, 0.17, "#f7f1ea"), (0.2, 0.14, 0.14, "#f0a3c0"), (0.08, -0.16, 0.12, "#f7f1ea")):
        flower(x, y, 0.42, s, c, x)


PIECES = {"panel": (3.84, 3.84, panel), "sign": (4.8, 1.04, sign), "tray": (2.4, 1.04, tray), "plate": (2.0, 0.48, plate), "slot": (0.88, 0.88, slot), "slot_on": (0.88, 0.88, lambda: slot(True)),
          "swatch": (0.64, 0.56, swatch), "frame": (0.64, 0.56, frame), "ring": (1.76, 1.76, ring), "vine": (1.6, 1.28, vine), "disc": (1.12, 1.12, disc)}
for one in PAPERS:
    PIECES["card" + one] = (1.44, 1.44, lambda k=one: card(k))
for one in PAINTS:
    PIECES["button_" + one] = (1.6, 0.72, lambda p=one: button(p))
    PIECES["pushed_" + one] = (1.6, 0.72, lambda p=one: pushed(p))
    PIECES["disc_" + one] = (1.12, 1.12, lambda p=one: disc(p))


def studio(w, h):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _wood.clear()
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.samples = 18
    s.cycles.use_denoising = True
    s.render.film_transparent = True
    s.render.resolution_x, s.render.resolution_y = round(w * 100 * SCALE), round(h * 100 * SCALE)
    s.render.image_settings.file_format = "PNG"
    s.render.image_settings.color_mode = "RGBA"
    s.view_settings.view_transform = "Standard"
    lens = bpy.data.cameras.new("c")
    lens.type = "ORTHO"
    lens.ortho_scale = max(w, h)
    c = bpy.data.objects.new("c", lens)
    c.location = (0, 0, 10)
    s.collection.objects.link(c)
    s.camera = c
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value, bg.inputs[1].default_value = (1.0, 0.95, 0.88, 1), 0.62
    s.world = world
    for where, power, size in (((-2.6, 4.2, 5.0), 300, 2.2), ((3.5, -2.0, 4.0), 60, 3.0)):
        l = bpy.data.lights.new("l", "AREA")
        l.energy, l.size, l.color = power, size, (1.0, 0.95, 0.86)
        o = bpy.data.objects.new("l", l)
        o.location = where
        o.rotation_euler = (-__import__("mathutils").Vector(where)).to_track_quat("-Z", "Y").to_euler()
        s.collection.objects.link(o)


args = sys.argv[1:]
out = args[0]
for name in (args[1].split(",") if len(args) > 1 else PIECES):
    w, h, make = PIECES[name]
    studio(w, h)
    make()
    bpy.context.scene.render.filepath = os.path.join(out, name + ".png")
    bpy.ops.render.render(write_still=True)
    print("made", name)
