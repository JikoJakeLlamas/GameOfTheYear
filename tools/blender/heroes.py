"""The adventurers: takes the rigged people of the customization pack apart without losing any of their detail.
PACK=<folder of LlamaTown_Customization_Pack> LIMIT=600 tools/blender/run.sh heroes.py [Male|Female]

 1. man and woman are the pack's own models and pictures, untouched: every triangle and every point of the picture.
 2. For the other hairstyles there are man_cut_head and man_body. The hair is one piece with the head; it is cut off by the
    color of the picture, a scalp closes the head under it, and the skin that lay in its shadow is painted anew (man_cut.png).
 3. The hairstyles lose their leftovers of ears and skin, are fitted to the head, and take the color of the first hair.
 4. For other clothes than the pack's (outfit.py) there are also the head with the first hair, man_head, and the hands,
    man_hands. They use the picture of the whole person.
 5. The pack's 28 face and body shapes and its walking and running go to the skeleton of the game (Avatar).
A mask beside each picture marks the skin (red) and the hair (green), for other colors.
The models are in build/heroes. tools/art/take_heroes.gd brings them into the game: the whole ones into client/art/heroes/full,
for choosing a look, and light ones into client/art/heroes, for the world.
"""
import json, math, os, sys
import bmesh, bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PACK = os.environ.get("PACK", os.path.expanduser("~/Downloads/LlamaTown_Customization_Pack")).replace("\\", "/") + "/"
OUT = os.path.join(ROOT, "build", "heroes") + "/"
ART = os.path.join(ROOT, "client", "art", "heroes") + "/"
SIZE = 1.774  # from the pack's height to the game's
HAIRS = {"Male": ["M02_Swept_Side", "M03_Textured_Crop", "M04_Medium_Layered", "M05_Messy_Waves"], "Female": ["F02_Bob", "F03_High_Bun", "F04_Twin_Braids", "F05_Long_Layers"]}
NAMES = {"Male": "man", "Female": "woman"}
# The shapes of the pack are slight. A little more is easier to see, but too much of it spoils a face.
STRONGER = {"Nose": 1.7, "Eyes": 1.5, "Brows": 1.4, "Chin": 1.3, "Face": 1.5, "Ears": 1.7, "Build": 1.3, "Nose_05": 1.2, "Ears_04": 1.3, "Brows_03": 1.2, "Brows_05": 1.1, "Build_Soft": 1.1, "Eyes_WideSet": 1.2, "Eyes_CloseSet": 1.2}
PLACED = {"F05_Long_Layers": (.4, 0, -.012, .741)}  # has nothing in common with the first hair: size and place by eye
# Some fringes hang over the eyes: how much of their length is left.
FRINGE = {"F02_Bob": .5, "F04_Twin_Braids": .62}
HAIRLINE = {"Male": .874, "Female": .893}
CLEAN = {"Male": (.989, .756, .556), "Female": (.941, .648, .51)}  # skin in the pictures
CENTER = {"Male": Vector((0, 0.004, 0.846)), "Female": Vector((0, -0.042, 0.852))}  # of the skull
# Bones of the game: Avatar.HIPS ... SHIN_R, and the feet.
HIPS, SPINE, HEAD, ARM_L, FOREARM_L, ARM_R, FOREARM_R, THIGH_L, SHIN_L, THIGH_R, SHIN_R, FOOT_L, FOOT_R = range(13)
PARENT = [-1, HIPS, SPINE, SPINE, ARM_L, SPINE, ARM_R, HIPS, THIGH_L, HIPS, THIGH_R, SHIN_L, SHIN_R]
GOES = {"Hips": HIPS, "Spine": SPINE, "Spine1": SPINE, "Spine2": SPINE, "Head": HEAD, "HeadTop_End": HEAD, "headfront": HEAD, "LeftShoulder": SPINE, "RightShoulder": SPINE,
        "LeftArm": ARM_L, "LeftForeArm": FOREARM_L, "LeftHand": FOREARM_L, "LeftHandMiddle4": FOREARM_L, "RightArm": ARM_R, "RightForeArm": FOREARM_R, "RightHand": FOREARM_R, "RightHandMiddle4": FOREARM_R,
        "LeftUpLeg": THIGH_L, "LeftLeg": SHIN_L, "LeftFoot": FOOT_L, "LeftToeBase": FOOT_L, "LeftToe_End": FOOT_L, "RightUpLeg": THIGH_R, "RightLeg": SHIN_R, "RightFoot": FOOT_R, "RightToeBase": FOOT_R, "RightToe_End": FOOT_R}
# Which bone of the pack moves each bone of the game.
LEADS = ["Hips", "Spine1", "Head", "LeftArm", "LeftForeArm", "RightArm", "RightForeArm", "LeftUpLeg", "LeftLeg", "RightUpLeg", "RightLeg", "LeftFoot", "RightFoot"]


# ---- small helpers

def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def light(c):
    return c @ np.array([.3, .59, .11], np.float32)


def pixels(image):
    w, h = image.size
    a = np.empty(w * h * 4, np.float32)
    image.pixels.foreach_get(a)
    return a.reshape(h, w, 4)


def write_picture(a, path):
    h, w = a.shape[:2]
    image = bpy.data.images.new("out", w, h, alpha=True)
    image.alpha_mode = "CHANNEL_PACKED"
    image.pixels.foreach_set(np.clip(a, 0, 1).astype(np.float32).ravel())
    image.filepath_raw = path
    image.file_format = "PNG"
    image.save()
    bpy.data.images.remove(image)


def halve(a):
    return (a[::2, ::2] + a[1::2, ::2] + a[::2, 1::2] + a[1::2, 1::2]) / 4


def write_pictures(color, mask, on, name, small):
    """The whole picture for choosing a look, a smaller one for the world. What no triangle uses (`on`) costs nothing."""
    used = grow(on, 14)
    full = np.dstack([np.where(used[..., None], color[..., :3], color[on][:, :3].mean(0)), np.ones(color.shape[:2])]).astype(np.float32)
    mask = np.dstack([mask[..., :3], np.ones(mask.shape[:2])]).astype(np.float32)
    if len(mask) > 1024:
        mask = halve(mask)
    write_picture(full, ART + "full/" + name + ".png")
    write_picture(mask, ART + "full/" + name + "_mask.png")
    while len(full) > small:
        full = halve(full)
    write_picture(full, ART + name + ".png")
    write_picture(halve(mask), ART + name + "_mask.png")


def sample(im, uv, bands=3):
    """The color at uv, between the four nearest points."""
    h, w = im.shape[:2]
    x, y = uv[..., 0] % 1 * w - .5, uv[..., 1] % 1 * h - .5
    x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = (x - x0)[..., None], (y - y0)[..., None]
    g = lambda i, j: im[np.clip(j, 0, h - 1), np.clip(i, 0, w - 1), :bands]
    return (g(x0, y0) * (1 - fx) + g(x0 + 1, y0) * fx) * (1 - fy) + (g(x0, y0 + 1) * (1 - fx) + g(x0 + 1, y0 + 1) * fx) * fy


def bary(n):
    b = np.array([(i + .5, j + .5) for i in range(n) for j in range(n - i)]) / (n + .5)
    return np.concatenate([1 - b.sum(1, keepdims=True), b], 1)


class Shape:
    """Points, triangles, and what belongs to them."""
    def __init__(self, V, F, U=None, W=None, D=None):
        self.V, self.F, self.U, self.W, self.D = V, F, U, W, D

    def mid(self):
        return self.V[self.F].mean(1)

    def colors(self, im, n=6):
        return sample(im, np.einsum("kc,tcd->tkd", bary(n), self.U))

    def normals(self):
        a, b, c = (self.V[self.F[:, i]] for i in range(3))
        f = np.cross(b - a, c - a)
        n = np.zeros_like(self.V)
        for i in range(3):
            np.add.at(n, self.F[:, i], f)
        return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)

    def pick(self, faces):
        """Only these triangles, without the points nobody needs any more."""
        F = self.F[faces]
        used, new = np.unique(F, return_inverse=True)
        return Shape(self.V[used], new.reshape(-1, 3), None if self.U is None else self.U[faces], None if self.W is None else self.W[used], None if self.D is None else self.D[:, used])

    def patches(self, mask):
        """Like pieces, but only what shares an edge belongs together."""
        near, left, out = self.beside(), set(np.nonzero(mask)[0].tolist()), []
        while left:
            todo = [left.pop()]
            piece = list(todo)
            while todo:
                for q in near[todo.pop()]:
                    if q in left:
                        left.remove(q)
                        todo.append(q)
                        piece.append(q)
            out.append(np.array(piece))
        return sorted(out, key=lambda g: -len(g))

    def pieces(self, mask):
        parent = {}
        def find(a):
            while parent.setdefault(a, a) != a:
                parent[a] = parent[parent[a]]
                a = parent[a]
            return a
        ids = np.nonzero(mask)[0]
        for t in ids:
            a, b, c = self.F[t]
            parent[find(b)] = find(a)
            parent[find(c)] = find(a)
        groups = {}
        for t in ids:
            groups.setdefault(find(self.F[t][0]), []).append(t)
        return sorted((np.array(g) for g in groups.values()), key=lambda g: -len(g))

    def beside(self):
        edges = {}
        for t, (a, b, c) in enumerate(self.F):
            for x, y in ((a, b), (b, c), (c, a)):
                edges.setdefault((min(x, y), max(x, y)), []).append(t)
        near = [[] for _ in self.F]
        for ts in edges.values():
            for t in ts:
                near[t] += [q for q in ts if q != t]
        return near

    def settle(self, mask, zone=None, times=4):
        """Triangles go along with most of their neighbors."""
        near = self.beside()
        for _ in range(times):
            c = np.array([sum(mask[q] for q in near[t]) / max(1, len(near[t])) for t in range(len(self.F))])
            mask = np.where(c > .6, True, np.where(c < .34, False, mask))
            if zone is not None:
                mask &= zone
        return mask

    def tree(self):
        return BVHTree.FromPolygons([tuple(map(float, v)) for v in self.V], [tuple(map(int, f)) for f in self.F])

    def mesh(self, name):
        me = bpy.data.meshes.new(name)
        me.from_pydata([tuple(map(float, v)) for v in self.V], [], [tuple(map(int, f)) for f in self.F])
        me.shade_smooth()
        if self.U is not None:
            me.uv_layers.new(name="UVMap").data.foreach_set("uv", self.U.astype(np.float32).ravel())
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        return ob


def take(ob):
    me = ob.data
    me.calc_loop_triangles()
    V = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("co", V)
    F = np.empty(len(me.loop_triangles) * 3, np.int32); me.loop_triangles.foreach_get("vertices", F)
    U = None
    if me.uv_layers:
        L = np.empty(len(F), np.int32); me.loop_triangles.foreach_get("loops", L)
        u = np.empty(len(me.loops) * 2, np.float32); me.uv_layers[0].data.foreach_get("uv", u)
        U = u.reshape(-1, 2)[L].reshape(-1, 3, 2)
    return Shape(V.reshape(-1, 3).astype(np.float64), F.reshape(-1, 3), U)


def load(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=PACK + path)
    new = [o for o in bpy.data.objects if o not in before]
    mesh = next((o for o in new if o.type == "MESH" and o.data.materials), None)
    if mesh:
        bm = bmesh.new()
        bm.from_mesh(mesh.data)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        bm.to_mesh(mesh.data)
        bm.free()
    return mesh, next((o for o in new if o.type == "ARMATURE"), None), new


def drop(objects):
    for o in objects:
        bpy.data.objects.remove(o)


def picture_of(ob):
    return pixels(next(n.image for n in ob.data.materials[0].node_tree.nodes if n.type == "TEX_IMAGE"))


# ---- the person of the pack

def person(who):
    ob, rig, new = load(f"characters/{who}_Player.glb")
    hi = take(ob)
    me = ob.data
    W = np.zeros((len(hi.V), 13))
    names = {g.index: g.name.split(":")[-1] for g in ob.vertex_groups}
    for v in me.vertices:
        for g in v.groups:
            name = names[g.group]
            if name == "Neck":  # halfway
                W[v.index, SPINE] += g.weight * .5
                W[v.index, HEAD] += g.weight * .5
            else:
                W[v.index, GOES[name]] += g.weight
    hi.W = W / np.maximum(W.sum(1, keepdims=True), 1e-9)
    shapes, D = [], []
    for k in me.shape_keys.key_blocks[1:]:
        a = np.empty(len(hi.V) * 3, np.float32)
        k.data.foreach_get("co", a)
        shapes.append(k.name)
        kind, number, *word = k.name.split("_")
        more = next((STRONGER[q] for q in (k.name, f"{kind}_{number}", "_".join([kind, *word])) if q in STRONGER), STRONGER[kind])
        D.append((a.reshape(-1, 3) - hi.V) * more)
    hi.D = np.array(D)
    im = picture_of(ob)
    # Where the pack changes the color of the skin in its darkest picture. Right around the eyes, wrong on the shirts.
    dark = bpy.data.images.load(PACK + "skin/" + who + "/05_Deep.png")
    ratio = 1 - pixels(dark)[..., :3] / np.maximum(im[..., :3], .02)
    im[..., 3] = np.clip((ratio / np.array([.484, .61, .682])).mean(-1), 0, 1) * (im[..., :3].min(-1) > .04)
    joints = {b.name.split(":")[-1]: rig.matrix_world @ b.head_local for b in rig.data.bones}
    print(who, "has", len(hi.V), "points,", len(hi.F), "triangles")
    drop(new)
    return hi, im, shapes, joints


def hangs(tree, center, points):
    """Whether there is something behind these points, on the way to the middle of the head."""
    far = []
    for p in points:
        way = (center - Vector(p)).normalized()
        hit = tree.ray_cast(Vector(p) + way * .0006, way, .03)
        far.append(hit[3] if hit[0] else 1)
    return .002 < np.median(far) < .03


def find_hair(who, hi, im):
    C, mid = hi.colors(im), hi.mid()
    x, y, z = mid.T
    g, b, L = C[..., 1] / np.maximum(C[..., 0], .01), C[..., 2] / np.maximum(C[..., 0], .01), light(C)
    if who == "Male":
        dark = (L < .36) & (C[..., 0] - C[..., 2] < .3)
        zone = (z > .735) & ~((y < -.02) & (z < .765))
        mask = hi.settle((dark.mean(1) > .5) & zone, zone)
        hair = np.zeros(len(mask), bool)
        for piece in hi.pieces(mask):
            if len(piece) > 1000:
                hair[piece] = True
        return hair
    dark = ((g < .6) & (L < .5)) | (L < .3) | ((g < .62) & (b < .42) & (L < .56))
    eye = (abs(x) < .053) & (z > .785) & (z < .838) & (y < -.03)
    zone = ((z > .745) | ((y > .045) & (z > .6) & (x < .19) & (x > -.05))) & ~eye
    zone &= ~((z < .775) & (y > -.045) & (y < .03) & (abs(x) < .055))  # the neck and the collar
    zone |= (x > .062) & (y > .0) & (z > .66) & (z < .745)  # it lies on her shoulder
    zone &= ~((y < .07) & (z < .72) & (x < .062))
    mask = hi.settle(((dark.mean(1) > .5) | ((z > .915) & (y > -.03))) & zone, zone | ((z > .915) & (y > -.03)))
    hair = np.zeros(len(mask), bool)
    for piece in hi.pieces(mask):
        cx, cy, cz = mid[piece].mean(0)
        if len(piece) > 800 or abs(cx) > .045 or cy > .03 or cz > .9:
            hair[piece] = True
    # locks in front of the cheeks, next to the eyes
    left = (dark.mean(1) > .5) & ~hair & (z > .77) & (z < .9) & (y < -.04) & (abs(x) > .044)
    tree, center = hi.tree(), CENTER[who]
    for piece in hi.pieces(left):
        cx, cz = abs(mid[piece][:, 0]).mean(), mid[piece][:, 2].mean()
        if cx > .048 and not (.8 < cz < .85 and cx < .062 and not hangs(tree, center, mid[piece])):
            hair[piece] = True
    # what is left hanging in the air, such as the tip of the ponytail
    for piece in hi.pieces(~hair):
        cx, cy, cz = mid[piece].mean(0)
        if len(piece) < 60 and cz > .6 and (cy > .05 or cz > .77 and abs(cx) > .04):
            hair[piece] = True
    return hair


def skull(who, kept, hair, line=True):
    """How far the head reaches in each direction, also where only hair is known."""
    center, outer = CENTER[who], hair.tree()
    m = kept.mid() - np.array(center)
    ears = (abs(m[:, 0]) > (.069 if who == "Male" else .06)) & (abs(m[:, 1]) < .04)
    skin = kept.pick(np.nonzero(~ears)[0]).tree()
    ups, rounds = 25, 44
    r, known, hair_r = np.zeros((ups, rounds)), np.zeros((ups, rounds), bool), np.zeros((ups, rounds))
    way = np.zeros((ups, rounds, 3))
    for i in range(ups):
        up = math.radians(88 - i * 6.2)
        for j in range(rounds):
            a = math.tau * j / rounds
            d = Vector((math.sin(a) * math.cos(up), -math.cos(a) * math.cos(up), math.sin(up)))
            way[i, j] = d
            hit = skin.ray_cast(center, d, .14)
            other = outer.ray_cast(center, d, .2)
            hair_r[i, j] = other[3] if other[0] else 0
            if hit[0] and hit[0].z > .74 and (not other[0] or hit[3] < other[3] + .004) and hit[3] < .1:
                r[i, j], known[i, j] = hit[3], True
    goal = np.where(hair_r > 0, np.minimum(hair_r * .93, .1), 0)
    goal = np.where(goal > 0, goal, np.median(goal[goal > 0]))
    for _ in range(8):  # locks make it uneven
        goal = (np.roll(goal, 1, 1) + np.roll(goal, -1, 1) + goal * 2 + np.vstack([goal[:1], goal[:-1]]) + np.vstack([goal[1:], goal[-1:]])) / 6
    now = np.where(known, r, goal)
    for _ in range(400):
        near = (np.roll(now, 1, 1) + np.roll(now, -1, 1) + np.vstack([now[:1], now[:-1]]) + np.vstack([now[1:], now[-1:]])) / 4
        now = np.where(known, r, near * .93 + goal * .07)
    # Hair begins here, also where there is skin.
    at = way * now[..., None]
    high = CENTER[who][2] + at[..., 2] > HAIRLINE[who] - .036 * smooth(.022, .055, abs(at[..., 0]))
    high &= (at[..., 1] < 0) & known & line
    return way, np.where(high, now + .005, now), known & ~high


def cap(who, way, r, known):
    """The scalp: where the head has no skin, and a little further under it."""
    ups, rounds = r.shape
    need = ~known
    under = need.copy()
    for _ in range(2):
        under = under | np.roll(under, 1, 1) | np.roll(under, -1, 1) | np.vstack([under[:1], under[:-1]]) | np.vstack([under[1:], under[-1:]])
    V = [np.array(CENTER[who]) + way[i, j] * (r[i, j] - (.0025 if known[i, j] else .004)) for i in range(ups) for j in range(rounds)]
    F = []
    low = 22  # the neck is below
    for i in range(ups - 1):
        for j in range(rounds):
            k = (j + 1) % rounds
            if i < low and under[i, j] and under[i, k] and under[i + 1, j] and under[i + 1, k]:
                a, b, c, d = i * rounds + j, i * rounds + k, (i + 1) * rounds + k, (i + 1) * rounds + j
                F += [(a, d, c), (a, c, b)]
    V.append(np.array(CENTER[who]) + np.array([0, 0, r[0].mean()]))
    F += [(len(V) - 1, j, (j + 1) % rounds) for j in range(rounds)]
    shape = Shape(np.array(V), np.array(F)).pick(np.arange(len(F)))
    out = shape.normals()
    if ((shape.V - np.array(CENTER[who])) * out).sum() < 0:
        shape.F = shape.F[:, ::-1]
    return shape


def nape(who, kept, im):
    """The back of the neck, which was under the hair."""
    m = kept.mid()
    low, high = (.69, .79) if who == "Male" else (.715, .8)
    ring = kept.V[(abs(kept.V[:, 2] - (.735 if who == "Male" else .76)) < .012) & (np.hypot(kept.V[:, 0], kept.V[:, 1] - CENTER[who][1]) < .06)]
    wide = np.percentile(abs(ring[:, 0]), 85)
    front = np.percentile(ring[:, 1], 5)
    middle = front + wide
    print("  neck", len(ring), "points, half as wide as", wide.round(4), "from y", ring.min(0).round(3), "to", ring.max(0).round(3))
    rows, cols = 6, 15
    V, F = [], []
    for i in range(rows):
        up = i / (rows - 1)
        for j in range(cols):
            a = math.pi * (j / (cols - 1) * .84 + .08)
            out = wide * .92 + .016 * up ** 2 * math.sin(a) ** 2
            V.append((math.cos(a) * out, middle + math.sin(a) * out * 1.05, low + (high - low) * up))
    for i in range(rows - 1):
        for j in range(cols - 1):
            a, b, c, d = i * cols + j, i * cols + j + 1, (i + 1) * cols + j + 1, (i + 1) * cols + j
            F += [(a, b, c), (a, c, d)]
    C = np.median(kept.colors(im), 1)
    here = np.nonzero((abs(m[:, 2] - (.735 if who == "Male" else .76)) < .02) & (abs(m[:, 0]) < .05) & plain_skin(C))[0]
    here = here if len(here) else np.nonzero(plain_skin(C))[0]
    spot = kept.U[here[np.argsort(light(C[here]))[len(here) // 2]]].mean(0)
    return Shape(np.array(V), np.array(F), np.tile(spot, (len(F), 3, 1)))


def join(kept, more):
    """More pieces of head for a person."""
    near = KDTree(len(kept.V))
    for i, v in enumerate(kept.V):
        near.insert(v, i)
    near.balance()
    for q in more:
        W, D = np.zeros((len(q.V), 13)), np.zeros((len(kept.D), len(q.V), 3))
        W[:, HEAD] = smooth(.70, .75, q.V[:, 2]) * .5 + .5
        W[:, SPINE] = 1 - W[:, HEAD]
        for i, v in enumerate(q.V):
            D[:, i] = kept.D[:, near.find(v)[1]]
        kept = Shape(np.concatenate([kept.V, q.V]), np.concatenate([kept.F, q.F + len(kept.V)]), np.concatenate([kept.U, q.U]), np.concatenate([kept.W, W]), np.concatenate([kept.D, D], 1))
    return kept


NECK = {"Male": (.012, .0315, .755), "Female": (-.0425, .033, .778)}  # its middle, how wide it is at the collar, and where it is inside the head
SLIM = {"Male": ((.70, .73, .76), (.033, .032, .031)), "Female": ((.70, .715, .73, .745, .76, .785), (.026, .029, .0305, .027, .0242, .0232))}  # how wide at which height
DEEP = {"Male": .17, "Female": 0}  # how much further it reaches at the back
CUFF = {"Male": .292, "Female": .278}  # from here on the hands of the pack wear gloves


def neck_reach(who, a, z):
    """How far the neck reaches in this direction."""
    return np.interp(z, *SLIM[who]) * (1 + .04 * np.sin(a) ** 2 + DEEP[who] * np.maximum(np.sin(a), 0) ** 2)


def alone(shape, faces):
    out = shape.pick(faces)
    out.N = shape.N[np.unique(shape.F[faces])]
    return out


def only_head(who, head, im):
    """A head for any clothes: with a neck that goes on down into them."""
    middle, _, top = NECK[who]
    C, m = np.median(head.colors(im), 1), head.mid()
    here = np.nonzero((m[:, 2] < top + .01) & (np.hypot(m[:, 0], m[:, 1] - middle) < .05) & plain_skin(C))[0]
    best = here[np.argsort(light(C[here]))[len(here) // 2]]
    if who == "Female":  # her neck is painted in many shades, so it takes one of the cheeks, a little darker
        much = head.colors(im)
        front = (abs(m[:, 0]) < .03) & (m[:, 2] > top + .02) & (m[:, 2] < top + .055) & (m[:, 1] < CENTER[who][1] - .04) & plain_skin(C)
        best = np.argmin(np.abs(C - np.median(C[front], 0) * .93).sum(1) + much.std(1).sum(1) * 2)
    spot = head.U[best].mean(0)
    rows, cols = 7, 24
    V, F = [], []
    for i in range(rows):
        z = top + .004 - (.085 * i / (rows - 1))
        for j in range(cols):
            a = 2 * math.pi * j / cols
            out = neck_reach(who, a, z)
            V.append((math.cos(a) * out, middle + math.sin(a) * out, z))
    for i in range(rows - 1):
        for j in range(cols):
            a, b, c, d = i * cols + j, i * cols + (j + 1) % cols, (i + 1) * cols + (j + 1) % cols, (i + 1) * cols + j
            F += [(a, c, b), (a, d, c)]
    tube = Shape(np.array(V), np.array(F), np.tile(spot, (len(F), 3, 1)))
    N = np.concatenate([head.N, tube.normals()])
    D = head.D
    head = join(head, [tube])
    head.N = N
    head.D[:, len(N) - len(tube.V):] *= smooth(top - .03, top, tube.V[:, 2])[None, :, None]  # a chin moves, a neck does not
    return head


def holes(kept):
    """The eyes of the pack's woman have gaps, through which one looks into the head. This closes them, in the colors next to them."""
    tree, step = kept.tree(), .0015
    V, F, n = [], [], 0
    for side in (-1, 1):
        xs, zs = side * np.arange(.016, .0575, step), np.arange(.768, .845, step)
        y, bad = np.zeros((len(zs), len(xs))), np.zeros((len(zs), len(xs)), bool)
        for i, z in enumerate(zs):
            for j, x in enumerate(xs):
                hit = tree.ray_cast(Vector((x, -.2, z)), Vector((0, 1, 0)), .25)
                bad[i, j] = not hit[0] or hit[1].y > 0
                y[i, j] = hit[0].y if hit[0] else 0
        for i in range(len(zs)):
            for j in range(len(xs)):
                around = y[max(0, i - 4):i + 5, max(0, j - 4):j + 5]
                bad[i, j] |= y[i, j] > np.median(around) + .008
        known, now = ~bad, y.copy()
        for i, j in zip(*np.nonzero(bad)):  # a gap has face on all sides, the air beside the face has not
            bad[i, j] = known[i, max(0, j - 9):j].any() and known[i, j + 1:j + 10].any() and known[max(0, i - 9):i, j].any() and known[i + 1:i + 10, j].any()
        now[~known] = np.median(y[known])
        for _ in range(200):
            p = np.pad(now, 1, mode="edge")
            now = np.where(known, y, (p[:-2, 1:-1] + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:]) / 4)
        near = np.pad(bad, 3)
        near = grow(near, 2)[3:-3, 3:-3] & (known | bad)
        at = np.stack([np.tile(xs, (len(zs), 1)), now + .0012, np.tile(zs[:, None], (1, len(xs)))], -1)
        w = len(xs)
        for i in range(len(zs) - 1):
            for j in range(w - 1):
                if near[i:i + 2, j:j + 2].all():
                    a, b, c, d = n + i * w + j, n + i * w + j + 1, n + (i + 1) * w + j + 1, n + (i + 1) * w + j
                    F += [(a, b, c), (a, c, d)] if side > 0 else [(a, c, b), (a, d, c)]
        V.append(at.reshape(-1, 3))
        n += len(zs) * w
    if not F:
        return []
    out = fewer(Shape(np.concatenate(V), np.array(F)).pick(np.arange(len(F))), 130)
    out.U = np.array([np.tile(kept.U[tree.find_nearest(p)[2]].mean(0), (3, 1)) for p in out.mid()])
    print("  gaps around the eyes closed with", len(out.F), "triangles")
    return [out]


# ---- hairstyles

def other_hair(who, name):
    """One of the separate hairstyles, without ears and skin. Also tells where its ears were."""
    ob, _, new = load(f"hair/{who}/{name}.glb")
    hi, im = take(ob), picture_of(ob)
    drop(new)
    C = hi.colors(im)
    g, L = C[..., 1] / np.maximum(C[..., 0], .01), light(C)
    if who == "Male":
        skin = (L > .42) & (C[..., 0] > .55)
    else:
        skin = (C[..., 0] > .68) & (g > .56) & (C[..., 2] / np.maximum(C[..., 0], .01) > .42)
    skin = skin.mean(1) > .4
    mid = hi.mid()
    tie = np.zeros(len(skin), bool)
    if name == "F03_High_Bun":  # the band of the bun has the color of skin too
        tie = skin & (mid[:, 2] > .15)
        skin &= ~tie
    ears = None
    if who == "Female":  # shine on the hair is as light as skin, but only ears are at the sides
        for p in hi.pieces(skin):
            if abs(mid[p][:, 0]).mean() < .68 * abs(mid[:, 0]).max():
                skin[p] = False
    big = [p for p in hi.pieces(skin) if len(p) > 25]
    if name in ("M03_Textured_Crop", "M04_Medium_Layered", "M05_Messy_Waves", "F03_High_Bun", "F04_Twin_Braids"):
        side = mid[skin & (abs(mid[:, 0]) > np.percentile(abs(mid[skin][:, 0]), 60))]
        ears = np.array([abs(side[:, 0]).mean(), side[:, 1].mean(), side[:, 2].mean()])
    near = hi.beside()
    for _ in range(2):  # also the triangles half on it
        skin = skin | np.array([sum(skin[q] for q in near[t]) >= 2 for t in range(len(skin))])
    keep = ~skin
    for piece in hi.pieces(keep):
        if len(piece) < 40:
            keep[piece] = False
    print(" ", name, len(hi.F), "triangles,", int(skin.sum()), "of skin in", len(big), "pieces, ears at", None if ears is None else ears.round(3))
    out = hi.pick(np.nonzero(keep)[0])
    out.tie = tie[keep]
    return out, im, ears


def radii(center, V):
    d = V - center
    r = np.linalg.norm(d, axis=1)
    return d / np.maximum(r[:, None], 1e-9), r


def fit(who, name, hair, ears, first, ear_spot):
    """Size and place, so that the crown lies where the crown of the pack's own hair is, and the ears over the ears."""
    if name in PLACED:
        size, *at = PLACED[name]
        return hair.V * size + np.array(at)
    center = np.array(CENTER[who])
    tree = first.tree()
    n = hair.normals()
    mid = hair.V.mean(0)
    top = hair.V[:, 2] > np.percentile(hair.V[:, 2], 45)
    outside = ((hair.V - np.array([0, 0, hair.V[:, 2].max() * .3])) * n).sum(1) > 0
    P = hair.V[top & outside]
    if who == "Female":
        P = P[(P[:, 2] < hair.V[:, 2].max() * (.55 if name == "F03_High_Bun" else 1.1))]
    P = P[:: max(1, len(P) // 260)]
    best = None
    wide = np.ptp(hair.V[:, 0])
    span = (.17, .215) if who == "Male" else (.13, .27)
    def cost(s, y, z):
        Q = P * s + np.array([0, y, z])
        e = []
        for q in Q:
            d = Vector(q - center)
            l = d.length
            d /= l
            if d.z < .1 or who == "Female" and d.y > .45:  # not where her ponytail is
                continue
            hit = tree.ray_cast(center, d, .3)
            if hit[0]:
                e.append(min(abs(l - hit[3]), .02))
        c = np.mean(e) if len(e) > 20 else 1
        if ears is not None:
            c += .35 * np.linalg.norm((ears * s + np.array([0, y, z]) - ear_spot)[1:])
        return c
    for s in np.linspace(span[0], span[1], 7) / wide:
        for y in np.linspace(-.03, .04, 6):
            for z in np.linspace(.72, .9, 9):
                c = cost(s, y, z)
                if best is None or c < best[0]:
                    best = (c, s, y, z)
    step = [.006 / wide, .007, .01]
    for _ in range(14):
        better = False
        for i in range(3):
            for sign in (-1, 1):
                t = list(best[1:])
                t[i] += sign * step[i]
                c = cost(*t)
                if c < best[0]:
                    best, better = (c, *t), True
        if not better:
            step = [q / 2 for q in step]
    print("   ", name, "size", round(best[1], 4), "at", round(best[2], 4), round(best[3], 4), "off by", round(best[0], 5))
    return hair.V * best[1] + np.array([0, best[2], best[3]])


def clear_of(center, V, way, r, gap, low):
    """Pushes points out of the skull."""
    d, l = radii(center, V)
    tree = KDTree(way.shape[0] * way.shape[1])
    flat, rr = way.reshape(-1, 3), r.ravel()
    for i, w in enumerate(flat):
        tree.insert(w, i)
    tree.balance()
    out = np.zeros(len(V))
    for i in range(len(V)):
        near = tree.find_n(d[i], 4)
        w = np.array([1 / (q[2] + .01) for q in near])
        out[i] = (rr[[q[1] for q in near]] * w).sum() / w.sum()
    return d, l, out


# ---- fewer triangles, new pictures

def fewer(shape, goal, keep=None):
    """keep: how much each point matters, 0 to 1."""
    ob = shape.mesh("low")
    mod = ob.modifiers.new("less", "DECIMATE")
    mod.ratio = min(1, goal / len(shape.F))
    if keep is not None:
        group = ob.vertex_groups.new(name="keep")
        for i, k in enumerate(keep):
            group.add([i], float(1 - k), "REPLACE")
        mod.vertex_group = "keep"
        mod.vertex_group_factor = 1.0
    graph = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(graph))
    bpy.data.objects.remove(ob)
    low = bpy.data.objects.new("less", me)
    bpy.context.scene.collection.objects.link(low)
    out = take(low)
    out.U = None
    bpy.data.objects.remove(low)
    return out


def unwrap(shape, island=None, bigger=1.0, margin=.004):
    """New places in a picture. The triangles of `island` stay together, seen from the front, and get more of it."""
    count = len(shape.F)
    if island is not None:  # the eyes are pieces of their own: threads tie them to the face, or they would be packed somewhere else
        parts = shape.patches(island)
        a, b, _ = shape.F[parts[0][0]]
        threads = np.array([t for p in parts[1:] for t in ((a, b, shape.F[p[0]][0]), (b, *shape.F[p[0]][:2]))], np.int32).reshape(-1, 3)
        shape = Shape(shape.V, np.concatenate([shape.F, threads]))
        island = np.concatenate([island, np.ones(len(threads), bool)])
    ob = shape.mesh("unwrap")
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    ob.data.uv_layers.new(name="UVMap")
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="DESELECT")
    bpy.ops.object.mode_set(mode="OBJECT")
    chosen = np.ones(len(shape.F), bool) if island is None else ~island
    ob.data.polygons.foreach_set("select", chosen)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=margin, area_weight=.4, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    U = np.empty(len(shape.F) * 6, np.float32)
    layer = ob.data.uv_layers[0].data
    layer.foreach_get("uv", U)
    U = U.reshape(-1, 3, 2).astype(np.float64)
    if island is not None:
        P = shape.V[shape.F]
        def area(q):
            a, b = q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]
            return abs(a[:, 0] * b[:, 1] - a[:, 1] * b[:, 0]).sum() / 2
        real = np.linalg.norm(np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]), axis=1) / 2
        scale = math.sqrt(area(U[~island]) / real[~island].sum()) * bigger
        U[island] = P[island][:, :, [0, 2]] * scale + 3
    layer.foreach_set("uv", U.astype(np.float32).ravel())
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, scale=True, margin=margin, shape_method="CONCAVE")
    bpy.ops.object.mode_set(mode="OBJECT")
    ob.data.uv_layers[0].data.foreach_get("uv", got := np.empty(len(shape.F) * 6, np.float32))
    shape.U = got.reshape(-1, 3, 2).astype(np.float64)[:count]
    bpy.data.objects.remove(ob)
    print("    picture used:", round(float(sum(abs((u[1, 0] - u[0, 0]) * (u[2, 1] - u[0, 1]) - (u[2, 0] - u[0, 0]) * (u[1, 1] - u[0, 1])) for u in shape.U) / 2), 2))
    return shape.U


def raster(shape, size):
    """For every point of the picture, its triangle and the place in it."""
    tri = np.full((size, size), -1, np.int32)
    place = np.zeros((size, size, 3), np.float32)
    deep = np.full((size, size), 9., np.float32)  # pieces of the face can lie behind each other
    for t, u in enumerate(shape.U * size - .5):
        lo, hi = np.maximum(np.floor(u.min(0)).astype(int), 0), np.minimum(np.ceil(u.max(0)).astype(int) + 1, size)
        det = (u[1, 0] - u[0, 0]) * (u[2, 1] - u[0, 1]) - (u[2, 0] - u[0, 0]) * (u[1, 1] - u[0, 1])
        if (hi <= lo).any() or abs(det) < 1e-9:
            continue
        x, y = np.meshgrid(np.arange(lo[0], hi[0]), np.arange(lo[1], hi[1]))
        b = ((x - u[0, 0]) * (u[2, 1] - u[0, 1]) - (u[2, 0] - u[0, 0]) * (y - u[0, 1])) / det
        c = ((u[1, 0] - u[0, 0]) * (y - u[0, 1]) - (x - u[0, 0]) * (u[1, 1] - u[0, 1])) / det
        a = 1 - b - c
        far = np.stack([a, b, c], -1) @ shape.V[shape.F[t], 1]
        inside = (a > -.02) & (b > -.02) & (c > -.02) & (far < deep[y, x])
        deep[y[inside], x[inside]] = far[inside]
        tri[y[inside], x[inside]] = t
        place[y[inside], x[inside]] = np.stack([a, b, c], -1)[inside]
    return tri, place


def spill(picture, on, times=10):
    """Colors go on a little outside of what is used, for the smaller copies of the picture."""
    on = on.copy()
    for _ in range(times):
        total, count = np.zeros_like(picture), np.zeros(on.shape, np.float32)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)):
            o = np.roll(on, (dy, dx), (0, 1))
            total += np.roll(picture, (dy, dx), (0, 1)) * o[..., None]
            count += o
        new = ~on & (count > 0)
        picture[new] = total[new] / count[new][:, None]
        on |= new
    if (~on).any():
        picture[~on] = picture[on].mean(0)
    return picture


def grow(mask, n):
    for _ in range(n):
        mask = mask | np.roll(mask, 1, 0) | np.roll(mask, -1, 0) | np.roll(mask, 1, 1) | np.roll(mask, -1, 1)
    return mask


# ---- files for Godot

def game(v):
    """From the pack's room (z up, looks at -y) to the game's (y up, looks at +z)."""
    v = np.asarray(v)
    return np.stack([v[..., 0], v[..., 2], -v[..., 1]], -1)


def save(name, low, shapes, extra=None):
    """Points with two places in the picture become two."""
    flat = low.U.reshape(-1, 2)
    keys = np.concatenate([low.F.reshape(-1, 1), np.round(flat * 8192)], 1).astype(np.int64)
    _, first, index = np.unique(keys, axis=0, return_index=True, return_inverse=True)
    index = index.reshape(-1)
    of = low.F.reshape(-1)[first]
    n = low.N / np.maximum(np.linalg.norm(low.N, axis=1, keepdims=True), 1e-9)
    order = np.argsort(-low.W, 1)[:, :4]
    w = np.take_along_axis(low.W, order, 1)
    w[w < .02] = 0
    w /= w.sum(1, keepdims=True)
    uv = flat[first].copy()
    uv[:, 1] = 1 - uv[:, 1]
    parts = {"points": game(low.V[of] * SIZE).astype("<f4"), "normals": game(n[of]).astype("<f4"), "uv": uv.astype("<f4"), "bones": order[of].astype("<i4"), "weights": w[of].astype("<f4"),
             "index": index.reshape(-1, 3)[:, [0, 2, 1]].astype("<i4")}  # Godot counts the other way round
    for name_, d in zip(shapes, low.D):
        d = game(d[of] * SIZE)
        some = np.nonzero(np.linalg.norm(d, axis=1) > 2e-4)[0]
        parts["at:" + name_], parts["by:" + name_] = some.astype("<i4"), d[some].astype("<f4")
    head, data = {}, b""
    for key, a in parts.items():
        head[key] = [len(data), a.nbytes]
        data += a.tobytes()
    head["extra"] = extra or {}
    open(OUT + name + ".bin", "wb").write(data)
    json.dump(head, open(OUT + name + ".json", "w"))
    print("  saved", name, len(of), "points,", len(low.F), "triangles")
    ob = low.mesh(name)
    ob.data.materials.append(show((extra or {}).get("picture", name)))
    return ob


def show(name):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    tree = m.node_tree
    im = tree.nodes.new("ShaderNodeTexImage")
    im.image = bpy.data.images.load(ART + "full/" + name + ".png")
    im.image.alpha_mode = "CHANNEL_PACKED"
    shader = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")
    tree.links.new(im.outputs[0], shader.inputs[0])
    return m


# ---- skeleton and steps

def skeleton(who, joints):
    """Where the bones of the game are in this body, once in the pose of the pack (arms out) and once with the arms down, as Avatar expects."""
    j = {k: np.array(v) * SIZE for k, v in joints.items()}
    pose = [np.array([0, -.0, .84]), np.array([0, j["Spine"][1], .95]), j["Head"] * [0, 1, 1]] + [j[LEADS[b]] for b in range(ARM_L, 13)]
    for l, r in ((ARM_L, ARM_R), (FOREARM_L, FOREARM_R), (THIGH_L, THIGH_R), (SHIN_L, SHIN_R), (FOOT_L, FOOT_R)):
        both = (pose[l] + pose[r] * [-1, 1, 1]) / 2
        pose[l], pose[r] = both, both * [-1, 1, 1]
    pose = [game(p) for p in pose]
    hands = (game(j["LeftHand"]) + game(j["RightHand"]) * [-1, 1, 1]) / 2
    rest, turn = [p.copy() for p in pose], [Quaternion() for _ in pose]
    down = Vector((math.sin(.35), -math.cos(.35), 0))
    for side, arm, fore in ((1, ARM_L, FOREARM_L), (-1, ARM_R, FOREARM_R)):
        m = np.array([side, 1, 1])
        way = Vector(pose[fore] - pose[arm])
        turn[arm] = way.rotation_difference(Vector((down.x * side, down.y, down.z)))
        rest[fore] = pose[arm] + np.array((down.x * side, down.y, down.z)) * way.length
        way2 = Vector(hands * m - pose[fore])
        turn[fore] = way2.rotation_difference(Vector((down.x * side, down.y, down.z)))
    return pose, rest, turn


def steps(who, kind, turn, rest):
    """The pack's walking or running, as turns of the bones of the game."""
    before = set(bpy.data.actions)
    _, rig, new = load(f"animations/{who}_{kind}.glb")
    action = next(a for a in bpy.data.actions if a not in before)
    if not rig.animation_data:
        rig.animation_data_create()
    rig.animation_data.action = action
    first, last = action.frame_range
    fps = bpy.context.scene.render.fps / bpy.context.scene.render.fps_base
    pb = {b.name.split(":")[-1]: b for b in rig.pose.bones}
    base = rig.matrix_world.to_quaternion()
    swap = Quaternion((1, 0, 0), -math.pi / 2)  # z up to y up
    n = 24
    out, hips, spots = [], [], []
    for i in range(n):
        f = first + (last - first) * i / n
        bpy.context.scene.frame_set(int(f), subframe=f - int(f))
        world = []
        for b in range(13):
            p = pb[LEADS[b]]
            now = (rig.matrix_world @ p.matrix).to_quaternion()
            was = (rig.matrix_world @ p.bone.matrix_local).to_quaternion()
            d = now @ was.inverted()
            d = swap @ d @ swap.inverted()
            world.append(d @ turn[b].inverted())
        row = []
        for b in range(13):
            q = world[b] if PARENT[b] < 0 else world[PARENT[b]].inverted() @ world[b]
            q.normalize()
            if out and Quaternion(out[-1][b]).dot(q) < 0:
                q.negate()
            row.append([q.w, q.x, q.y, q.z])
        out.append(row)
        h = pb["Hips"]
        hips.append(game(np.array(rig.matrix_world @ h.matrix.translation - rig.matrix_world @ h.bone.matrix_local.translation) * SIZE))
        spots.append(game(np.array(rig.matrix_world @ pb["LeftFoot"].matrix.translation) * SIZE))
    hips, spots = np.array(hips), np.array(spots)
    drift = np.linspace(0, 1, n, endpoint=False)[:, None] * (hips[-1] - hips[0]) * n / (n - 1)
    print("  ", kind, "for", round((last - first) / fps, 3), "s, hips", hips.min(0).round(3), hips.max(0).round(3), "foot", spots.min(0).round(3), spots.max(0).round(3))
    hips = hips - drift * [1, 0, 1]
    hips -= hips.mean(0) * [1, 0, 1]
    drop(new)
    return {"seconds": (last - first) / fps, "turns": [[[round(x, 5) for x in q] for q in row] for row in out], "hips": hips.round(5).tolist(), "reach": float(np.ptp(spots[:, 2]))}


# ---- all of it

def first_points(shape, faces):
    """The points that belong to these triangles only."""
    return np.setdiff1d(np.unique(shape.F[faces]), np.unique(shape.F[~faces]))


def under_hat(center, V, way, r):
    """Under a hat nothing may be further out than the hat is."""
    d, l, s = clear_of(center, V, way, r, 0, 0)
    most = s + .004
    return np.where(l > most, most - l, 0)[:, None] * d * smooth(.832, .862, V[:, 2])[:, None]


def regions(who, hi, im):
    """For each triangle: 1 on the head, 2 on arms and legs, 3 on the skirt, else 0."""
    C = np.median(hi.colors(im), 1)
    x, y, z = hi.mid().T
    red, green, blue = C.T
    dull = (C.max(1) - C.min(1)) / np.maximum(C.max(1), .01)
    skinny = (green / np.maximum(red, .01) > .45) & (blue / np.maximum(red, .01) > .25) & (dull > .28) & (light(C) > .33)
    if who == "Male":
        head = (z > .722) & ~((green < .3 * red))
        head &= (z > .735) | (abs(x) < .034)
        arms = (abs(x) > .195) & (abs(x) < .31) & skinny
        legs = np.zeros(len(x), bool)
    else:
        head = ((z > .76) | (z > .715) & skinny & (abs(x) < .04)) & ~(green < .3 * red)
        arms = (abs(x) > .15) & (z > .6) & skinny
        legs = (z < .46) & (z > .15) & skinny
    if who == "Male":
        head |= skinny & (z > .7) & (abs(x) < .06)
    region = np.where(head, 1, np.where(arms | legs, 2, 0))
    skirt = np.zeros(len(x), bool)
    if who == "Female":
        skirt = (z > .437) & (z < .456) & (np.hypot(x / .107, (y + .032) / .075) > .72)
        skirt |= (z > .455) & (z < .57) & (region != 1) & (abs(x) < .12)
    region = np.where(hi.settle(region == 2, None, 3) & (region != 1), 2, np.where(region == 2, 0, region))
    region[skirt] = 3
    return region


def plain_skin(color):
    r, g, b = color.T
    dull = (color.max(1) - color.min(1)) / np.maximum(color.max(1), .01)
    return (b / np.maximum(r, .01) > .38) & (dull > .24) & (dull < .66) & (light(color) > .4) & (g / np.maximum(r, .01) < .84)


def body_picture(who, name, shape, of, im, region, hair, cut, size=2048):
    """`of`: where the triangles of shape are in the picture im. `hair`: which of them are hair. `cut`: the skin is painted anew where the hair was."""
    tri, place = raster(shape, size)
    on = tri >= 0
    t, b = tri[on], place[on]
    P = np.einsum("nc,ncd->nd", b, shape.V[shape.F[t]])
    color = sample(im, np.einsum("nc,ncd->nd", b, of[t]), 4)
    color, tinted = color[:, :3], color[:, 3]
    zone, X, Y, Z = np.where(hair[t], 0, region[t]), *P.T
    male = who == "Male"
    def spread(mask, times):
        a = np.zeros((size, size), bool)
        a[on] = mask
        return grow(a, times)[on]
    def shut(mask, times):  # closes gaps
        a = np.zeros((size, size), bool)
        a[on] = mask
        return ~grow(~grow(a, times), times)[on]
    dull = (color.max(1) - color.min(1)) / np.maximum(color.max(1), .01)
    clean = np.median(color[(zone == 1) & (abs(X) < .016) & (Z > (.79 if male else .8)) & (Z < (.826 if male else .855)) & (Y < -.03) & plain_skin(color)], 0)
    if cut:
        # The forehead was painted dark, as the first hair throws a shadow on it. Other hair shows more of it.
        a, b_ = (.838, .85) if male else (.866, .88)
        lift = smooth(a, b_, Z) * (zone == 1)
        pale = clean * (1 - .1 * smooth(a, a + .05, Z))[:, None]
        color = color * (1 - lift[:, None]) + pale * lift[:, None]
        # also between the brows
        w = smooth(*((.824, .83) if male else (.832, .862)), Z) * smooth(.3, .45, light(color)) * (zone == 1) * (dull < .75) * smooth(.15, .25, dull)
        if male:
            w = np.maximum(w, smooth(.812, .82, Z) * smooth(.014, .009, abs(X)) * smooth(.3, .45, light(color)) * (zone == 1))
        w = w[:, None]
        color = color * (1 - w) + clean * w
        # roots of locks that were cut off
        root = (zone == 1) & (abs(X) > (.053 if male else .06)) & (Z > .765) & (light(color) < .5) & (Y < (-.01 if male else -.056))
        if not male:
            root |= (zone == 1) & (abs(X) > .042) & (Z > .76) & (Z < .813) & (light(color) < .52)
        color[spread(root, 4) & (zone == 1)] = clean * .97
        if male:  # the temples were painted lighter than the cheeks
            beside = (zone == 1) & (abs(X) > .046) & (abs(X) < .069) & (Z > .765) & (Z < .87) & (Y < .014)
            w = (beside * smooth(.046, .055, abs(X)) * smooth(.014, .008, Y) * .95)[:, None]
            color = color * (1 - w) + np.median(color[beside & plain_skin(color)], 0) * w
    # eyes: everything in this box that is not plain skin
    box = (zone == 1) & (abs(X) < (.05 if male else .062)) & (Z > (.795 if male else .797)) & (Z < (.837 if male else .862)) & (Y < -.02)
    eye = shut(box & ~plain_skin(color), 5) & box
    skin = np.isin(zone, (1, 2)).astype(np.float32)
    dull = (color.max(1) - color.min(1)) / np.maximum(color.max(1), .01)
    skin[zone == 2] *= smooth(.2, .3, dull[zone == 2])
    brow = (zone == 1) & (Z > .82) & (Y < -.03) & (light(color) < .36)
    around = eye | brow
    skin[around] = smooth(.45, .85, tinted[around])
    neck = (zone == 1) & (Z < (.735 if male else .765))
    skin[neck] *= smooth(.26, .34, dull[neck])
    r, g, b = color.T
    lock = hair[t] & ~((g < .35 * r) & (r > .3)) & ~((g > .55 * r) & (b > .4 * r) & (light(color) > .45))
    mask = np.zeros((size, size, 3), np.float32)
    mask[on, 0], mask[on, 1] = skin, lock
    mask = spill(mask, on, 6)
    picture = im
    if cut:
        picture = np.zeros((size, size, 3), np.float32)
        picture[on] = color
        picture = spill(picture, on, 12)
    write_pictures(picture, mask, on, name, 2048)
    print("  ", name, "skin", clean.round(3), "picture", picture.shape[:2])
    return clean, np.median(color[lock], 0) if lock.any() else None, float(light(color[lock]).mean()) if lock.any() else 0


def hair_picture(name, shape, im, like):
    """The picture of a hairstyle, in the color of the first hair."""
    im = im[..., :3]
    size = len(im)
    tri, _ = raster(shape, size)
    on = tri >= 0
    tie = np.zeros((size, size), bool)
    tie[on] = shape.tie[tri[on]]
    r, g, b = im[..., 0], im[..., 1], im[..., 2]
    if tie.any():  # the rest of the band around the bun
        middle = shape.mid()
        spot = np.median(middle[shape.tie], 0)
        by = np.zeros((size, size), bool)
        by[on] = (np.linalg.norm(middle - spot, axis=1) < .05)[tri[on]]
        tie |= by & (g > .55 * r) & (b > .38 * r) & (light(im) > .42)
    band = grow(tie, 2) | (g < .28 * r) & (r > .3)
    was = np.median(im[on & ~band], 0)
    color = (light(im) / light(was))[..., None] * like * .8 + im * light(like) / light(was) * .2
    color = np.where(band[..., None], im, color)
    tie = grow(tie, 2)
    color[tie] = np.array([.62, .06, .05]) * (light(im)[tie] / .62)[:, None].clip(.5, 1.25)
    write_pictures(color, np.dstack([np.zeros((size, size)), ~band, np.zeros((size, size))]), on, name, 1024)
    print("    picture", size)
    return np.median(color[on & ~band], 0), float(light(color[on & ~band]).mean())


def hair_shapes(low, kd, D, shapes, own=None):
    """Hair goes along with wider or narrower faces."""
    out = np.zeros((len(shapes), len(low.V), 3))
    faces = [i for i, s in enumerate(shapes) if s.startswith("Face")]
    for i, v in enumerate(low.V):
        near = kd.find_n(v, 10)
        w = np.array([1 / (q[2] + .003) ** 2 for q in near])
        out[faces, i] = (D[faces][:, [q[1] for q in near]] * w[None, :, None]).sum(1) / w.sum()
        out[faces, i] *= smooth(.03, .012, near[0][2]) if near[0][2] > .012 else 1
    return out


def make(who):
    name = NAMES[who]
    hi, im, shapes, joints = person(who)
    only = [int(i) for i in os.environ.get("HAIR", "").split(",") if i]  # to try something out
    mask = find_hair(who, hi, im)
    kept, first = hi.pick(np.nonzero(~mask)[0]), hi.pick(np.nonzero(mask)[0])
    region = regions(who, hi, im)
    # crumbs that hang in the air
    mids = kept.mid()
    tone = kept.colors(im)
    crumbs = np.zeros(len(kept.F), bool) if who == "Male" else (light(tone) < .3).mean(1) > .5
    crumbs &= (mids[:, 2] > .738) & (mids[:, 2] < .8) & (abs(mids[:, 0]) > .018) & (abs(mids[:, 0]) < .055) & (mids[:, 1] > -.05)
    for piece in kept.pieces(np.ones(len(kept.F), bool)):
        if len(piece) < 30 and mids[piece][:, 2].mean() > .7:
            crumbs[piece] = True
    if who == "Female":
        P = kept.V[kept.F]
        out = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0])
        out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-12)
        d, _ = radii(np.array(CENTER[who]), mids)
        shade = light(np.median(tone, 1))
        # shreds of the inner side of locks at her temples
        x = abs(mids[:, 0])
        crumbs |= ((out * d).sum(1) < -.15) & (mids[:, 2] > .77) & (mids[:, 2] < .93) & (mids[:, 1] < -.045) & ((x > .012) & (mids[:, 2] > .845) | (x > .046) | (x > .035) & (shade > .3) & (shade < .72))
        far = np.linalg.norm(mids - np.array(CENTER[who]), axis=1)
        crumbs |= (x > .0465) & (mids[:, 2] > .775) & (mids[:, 2] < .8135) & (mids[:, 1] < -.06) & (far > .0725)
        # a straight hairline
        crumbs |= (d[:, 2] > math.sin(math.radians(44.6))) & (mids[:, 1] < -.05)
    kept = kept.pick(np.nonzero(~crumbs)[0])
    if who == "Female":
        m = kept.mid()
        far = np.linalg.norm(m - np.array(CENTER[who]), axis=1)
        loose = np.zeros(len(kept.F), bool)
        for piece in kept.patches(m[:, 2] > .74):
            if len(piece) < 60 and abs(m[piece][:, 0]).mean() > .038 and .79 < m[piece][:, 2].mean() < .83 and far[piece].mean() > .0725:
                loose[piece] = True
        print("  loose", int(loose.sum()))
        kept = kept.pick(np.nonzero(~loose)[0])
    print("  hair", len(first.F), "head and body", len(kept.F), "crumbs", int(crumbs.sum()))
    way, r, known = skull(who, kept, first)
    scalp = cap(who, way, r, known)
    # Before the ears it is a cheek, not hair.
    m = scalp.mid()
    cheek = (m[:, 1] < (.002 if who == "Male" else -.052)) & (m[:, 2] < (.85 if who == "Male" else .872))
    if who == "Male":  # behind and under the ears
        cheek |= (m[:, 1] < .03) & (m[:, 2] < .83)
    plain = np.abs(kept.colors(im) - CLEAN[who]).max((1, 2))
    spot = kept.U[plain.argmin()].mean(0)
    gaps = []
    if cheek.any():
        add = scalp.pick(np.nonzero(cheek)[0])
        add.U = np.tile(spot, (len(add.F), 3, 1))
        add.V += radii(np.array(CENTER[who]), add.V)[0] * .0017  # level with the skin around it
        more = []
        if who == "Female":  # the forehead goes on under the hair, for the hair with a parting
            way1, r1, known1 = skull(who, kept, first, False)
            known1[:8] = False
            whole = cap(who, way1, r1, known1)
            way2, _ = radii(np.array(CENTER[who]), whole.mid())
            bald = (way2[:, 2] > .2) & (way2[:, 2] < math.sin(math.radians(51))) & (abs(np.arctan2(way2[:, 0], -way2[:, 1])) < .95)
            brow = whole.pick(np.nonzero(bald)[0])
            brow.V -= radii(np.array(CENTER[who]), brow.V)[0] * .0008
            brow.U = np.tile(spot, (len(brow.F), 3, 1))
            gaps = holes(kept)
            more = gaps + [brow]
        kept = join(kept, [add, nape(who, kept, im)] + more)
        print("  cheeks closed with", len(add.F), "triangles")
    scalp = fewer(scalp.pick(np.nonzero(~cheek)[0]), 300)
    bare = None
    if who == "Female":  # without fringe the hair itself ends at the forehead
        bare = whole.pick(np.nonzero(~(bald & (way2[:, 2] < math.sin(math.radians(44.6)))))[0])
        edge, _ = radii(np.array(CENTER[who]), bare.V)
        bare = fewer(bare, 340, np.where((edge[:, 2] < .78) & (edge[:, 1] < -.2), 1, .3))
    pose, rest, turn = skeleton(who, joints)
    side = kept.mid()
    ear = side[(abs(side[:, 0]) > (.066 if who == "Male" else .062)) & (side[:, 2] > .77) & (side[:, 2] < .87)]
    ear_spot = np.array([abs(ear[:, 0]).mean(), ear[:, 1].mean(), ear[:, 2].mean()])
    print("  ears at", ear_spot.round(3), "scalp", len(scalp.F), "triangles")

    # the model as it is, and the one without hair
    def rounder(shape, much):
        """A face is lit like something rounder than it is, which keeps hard shadows off it."""
        d, _ = radii(np.array(CENTER[who]) + np.array([0, .01, -.02]), shape.V)
        soft = (smooth(.74, .765, shape.V[:, 2]) * smooth(.01, -.03, shape.V[:, 1]))[:, None] * much
        return shape.normals() * (1 - soft) + d * soft
    center = np.array(CENTER[who])
    info = {"rest": [p.tolist() for p in rest], "pose": [p.tolist() for p in pose], "turn": [[q.w, q.x, q.y, q.z] for q in turn],
            "steps": {k: steps(who, k, turn, rest) for k in ("walking", "running")}, "skull": (game(center) * SIZE).tolist()}
    skin, own, bright = body_picture(who, name, hi, hi.U, im, region, mask, False)
    count = len(hi.F)
    hi = join(hi, gaps)
    mask = np.concatenate([mask, np.zeros(len(hi.F) - count, bool)])
    hairy = np.zeros(len(hi.V), bool)
    hairy[first_points(hi, mask)] = True
    N = hi.normals()
    hi.N = np.where(hairy[:, None], N, rounder(hi, .5))
    hi.D = np.concatenate([hi.D, (under_hat(center, hi.V, way, r) * hairy[:, None])[None]])
    obs = [save(name, hi, shapes + ["Hat"], info | {"skin": [float(c) for c in skin], "color": [float(c) for c in own], "bright": bright})]
    m = hi.mid()
    high = .745 if who == "Male" else .775  # all of this is head
    up = (np.concatenate([region == 1, np.ones(len(hi.F) - count, bool)]) & (m[:, 2] > NECK[who][2] - .035)) | (m[:, 2] > high) | mask
    own_head = only_head(who, alone(hi, np.nonzero(up)[0]), im)
    obs.append(save(name + "_body", alone(hi, np.nonzero(~up)[0]), shapes + ["Hat"], {"picture": name}))
    obs.append(save(name + "_head", own_head, shapes + ["Hat"], {"skin": [float(c) for c in skin], "picture": name}))
    hands = alone(hi, np.nonzero((abs(m[:, 0]) > CUFF[who]) & (m[:, 2] > .55) & ~mask)[0])
    obs.append(save(name + "_hands", hands, shapes + ["Hat"], {"picture": name}))
    hi.D = hi.D[:-1]

    of = kept.U
    low = Shape(kept.V, kept.F, None, kept.W, kept.D)
    n = low.normals()
    m = low.mid()
    front = (m[:, 2] > .745) & (m[:, 1] < .012) & (n[low.F].mean(1)[:, 1] < -.18) & (abs(m[:, 0]) < .066)
    front = low.settle(front, None, 2)
    big = low.patches(front)
    front[:] = False
    for piece in big:
        if len(piece) > 4 and (piece is big[0] or abs(m[piece][:, 0]).mean() < .055 and .78 < m[piece][:, 2].mean() < .88):
            front[piece] = True
    low.N = rounder(low, .5)
    if who == "Male":  # the temples are patched, and light would show it
        across = abs(low.V[:, 0])
        d, _ = radii(center + np.array([0, .01, -.02]), low.V)
        soft = (smooth(.042, .052, across) * (across < .068) * smooth(.762, .772, low.V[:, 2]) * smooth(.018, .01, low.V[:, 1]))[:, None] * .92
        low.N = low.N * (1 - soft) + d * soft
    bald_region = regions(who, kept, im)
    bald_region[m[:, 2] > high] = 1
    up = np.nonzero((bald_region == 1) & (m[:, 2] > NECK[who][2] - .035))[0]
    low = alone(low, up)
    low.U = unwrap(low, front[up], 1.4, .002)
    skin, _, _ = body_picture(who, name + "_cut", low, of[up], im, bald_region[up], np.zeros(len(low.F), bool), True, 1024)
    # Ears under long hair lie close to the head.
    tuck = np.zeros_like(low.V)
    e = (abs(low.V[:, 0]) > .05) & (low.V[:, 2] > .765) & (low.V[:, 2] < .88) & (low.V[:, 1] > -.045)
    goal = np.minimum(abs(low.V[:, 0]), .05 + (abs(low.V[:, 0]) - .05) * .3)
    tuck[e, 0] = (goal - abs(low.V[:, 0]))[e] * np.sign(low.V[e, 0])
    low.D = np.concatenate([low.D, tuck[None]])
    painted = pixels(bpy.data.images.load(ART + f"full/{name}_cut.png"))
    obs.append(save(name + "_cut_head", only_head(who, low, painted), shapes + ["Tuck"], {"skin": [float(c) for c in skin], "picture": name + "_cut"}))

    # hair
    kd = KDTree(len(hi.V))
    for i, v in enumerate(hi.V):
        kd.insert(v, i)
    kd.balance()
    like = own
    for number, style in enumerate(HAIRS[who], 2):
        if only and number not in only:
            continue
        shape, picture, ears = other_hair(who, style)
        shape.V = fit(who, style, shape, ears, first, ear_spot)
        tie = shape.tie & (shape.mid()[:, 1] > 0)  # in front it is only a shine
        if style in FRINGE:
            x, y, z = shape.V.T
            w = smooth(.07, .045, abs(x)) * smooth(-.055, -.075, y) * ((z > .79) & (z < .885))
            shape.V[:, 2] += (.885 - z) * (1 - FRINGE[style]) * w
        # The lining of the wig is not needed where it lies on the head.
        d, l, s = clear_of(center, shape.V, way, r, 0, 0)
        nn = shape.normals()
        inward = (nn * d).sum(1) < -.25
        lining = (inward & (shape.V[:, 2] > .77) & (l < s + .03))[shape.F].all(1)
        keep = np.nonzero(~lining)[0]
        shape = shape.pick(keep)
        tie = tie[keep]
        d, l, s = clear_of(center, shape.V, way, r, 0, 0)
        inside = (shape.V[:, 2] > .8) & (l < s + .002)
        shape.V[inside] = center + d[inside] * (s[inside] + .002)[:, None]
        print("    lining", int(lining.sum()), "pushed out", int(inside.sum()))
        small = shape
        small.tie = tie
        small.N = small.normals()
        own, bright = hair_picture(f"{name}_hair_{number}", small, picture, like)
        C = small.colors(picture)
        shade = light(np.median(C, 1))
        under = small.U[np.argmin(abs(shade - np.percentile(shade, 30)) + C.std(1).sum(1) + small.tie)].mean(0)  # the color of the scalp
        # with the scalp
        n1, over = len(small.V), scalp
        if style == "F05_Long_Layers":
            over = bare
        all_ = Shape(np.concatenate([small.V, over.V]), np.concatenate([small.F, over.F + n1]), np.concatenate([small.U, np.tile(under, (len(over.F), 3, 1))]))
        all_.N = np.concatenate([small.N, over.normals()])
        all_.W = np.zeros((len(all_.V), 13))
        hang = smooth(.745, .62, all_.V[:, 2]) * .8
        all_.W[:, SPINE], all_.W[:, HEAD] = hang, 1 - hang
        all_.D = hair_shapes(all_, kd, hi.D, shapes)
        all_.D = np.concatenate([all_.D, under_hat(center, all_.V, way, r)[None]])
        obs.append(save(f"{name}_hair_{number}", all_, shapes + ["Hat"], {"color": [float(c) for c in own], "bright": float(bright)}))
    return obs


bpy.ops.wm.read_factory_settings(use_empty=True)
os.makedirs(OUT, exist_ok=True)
os.makedirs(ART + "full", exist_ok=True)
if __name__ == "__main__":
    for who in sys.argv[1:] or ["Male", "Female"]:
        obs = make(who)
        for i, o in enumerate(obs[2:]):
            o.location.x = .35 * (i + 1)
        for o in obs:
            o.location.y = 0 if who == "Male" else 1
    if len(sys.argv) < 2:
        bpy.ops.file.pack_all()
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art_src", "heroes.blend"), compress=True)
