"""The adventurers: takes the rigged people of the customization pack apart and makes them light enough for a phone.
PACK=<folder of LlamaTown_Customization_Pack> LIMIT=600 tools/blender/run.sh heroes.py [Male|Female]

 1. The hair is one piece with the head. It is cut off by the color of the picture, and a scalp closes the head under it.
 2. The other hairstyles lose their leftovers of ears and skin, and are fitted to the same head.
 3. Everything gets fewer triangles and a picture of its own, with the skin marked in its alpha channel.
 4. The pack's 28 face and body shapes and its walking and running go to the skeleton of the game (Avatar).
The results are in build/heroes. tools/art/take_heroes.gd brings them into the game.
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
# The shapes of the pack are so slight that nobody would see the difference on a phone.
STRONGER = {"Nose": 2.6, "Eyes": 2.3, "Brows": 2.0, "Chin": 1.5, "Face": 1.9, "Ears": 2.4, "Build": 1.5,
            "Nose_02_Narrow": 3.0, "Nose_03_Wide": 3.0, "Nose_04": 2.0, "Nose_05": 1.4, "Eyes_WideSet": 1.5, "Eyes_CloseSet": 1.5, "Eyes_Small": 2.0, "Brows_03": 1.5, "Ears_04": 1.6, "Build_Soft": 1.15, "Build_Stocky": 1.4}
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


def sample(im, uv):
    """The color at uv, between the four nearest points."""
    h, w = im.shape[:2]
    x, y = uv[..., 0] % 1 * w - .5, uv[..., 1] % 1 * h - .5
    x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = (x - x0)[..., None], (y - y0)[..., None]
    g = lambda i, j: im[np.clip(j, 0, h - 1), np.clip(i, 0, w - 1), :3]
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
        parts = shape.pieces(island)
        a, b, _ = shape.F[parts[0][0]]
        threads = np.array([(a, b, shape.F[p[0]][0]) for p in parts[1:]], np.int32).reshape(-1, 3)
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
    order = np.argsort(-shape.mid()[:, 1])  # what is in front comes last
    for t, u in zip(order, shape.U[order] * size - .5):
        lo, hi = np.maximum(np.floor(u.min(0)).astype(int), 0), np.minimum(np.ceil(u.max(0)).astype(int) + 1, size)
        det = (u[1, 0] - u[0, 0]) * (u[2, 1] - u[0, 1]) - (u[2, 0] - u[0, 0]) * (u[1, 1] - u[0, 1])
        if (hi <= lo).any() or abs(det) < 1e-9:
            continue
        x, y = np.meshgrid(np.arange(lo[0], hi[0]), np.arange(lo[1], hi[1]))
        b = ((x - u[0, 0]) * (u[2, 1] - u[0, 1]) - (u[2, 0] - u[0, 0]) * (y - u[0, 1])) / det
        c = ((u[1, 0] - u[0, 0]) * (y - u[0, 1]) - (x - u[0, 0]) * (u[1, 1] - u[0, 1])) / det
        a = 1 - b - c
        inside = (a > -.02) & (b > -.02) & (c > -.02)
        tri[y[inside], x[inside]] = t
        place[y[inside], x[inside]] = np.stack([a, b, c], -1)[inside]
    return tri, place


def weights_in(P, p):
    a, b = P[1] - P[0], P[2] - P[0]
    q = p - P[0]
    d00, d01, d11, d20, d21 = a @ a, a @ b, b @ b, q @ a, q @ b
    n = d00 * d11 - d01 * d01
    if abs(n) < 1e-18:
        return np.array([1., 0, 0])
    v, w = (d11 * d20 - d01 * d21) / n, (d00 * d21 - d01 * d20) / n
    out = np.clip([1 - v - w, v, w], 0, 1)
    return out / out.sum()


def nearest(hi, tree, points, normals):
    """The triangle of the full model at each point, and the place in it."""
    which, where = np.zeros(len(points), np.int32), np.zeros((len(points), 3))
    a, b, c = (hi.V[hi.F[:, i]] for i in range(3))
    face_n = np.cross(b - a, c - a)
    P = hi.V[hi.F]
    for i, (p, n) in enumerate(zip(points, normals)):
        at, _, t, far = tree.find_nearest(p)
        if face_n[t] @ n < 0:  # the other side of something thin
            best = None
            for s in (1, -1):
                hit = tree.ray_cast(Vector(p) + Vector(n) * .0004 * s, Vector(n) * s, .02)
                if hit[0] and face_n[hit[2]] @ n > 0 and (best is None or hit[3] < best[3]):
                    best = hit
            if best:
                at, _, t, far = best
        which[i], where[i] = t, weights_in(P[t], np.array(at))
    return which, where


def bake(low, hi, im, size, more=None):
    """The picture of the full model on the light one. `more` holds numbers of the full model's triangles to bring along."""
    tri, place = raster(low, size)
    on = tri >= 0
    t, b = tri[on], place[on]
    points = np.einsum("nc,ncd->nd", b, low.V[low.F[t]])
    N = low.normals()
    normals = np.einsum("nc,ncd->nd", b, N[low.F[t]])
    which, where = nearest(hi, hi.tree(), points, normals)
    color = sample(im, np.einsum("nc,ncd->nd", where, hi.U[which]))
    return on, points, color, None if more is None else more[which]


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


def transfer(low, hi):
    """Bones and shapes of the full model for the points of the light one."""
    which, where = nearest(hi, hi.tree(), low.V, low.normals())
    corners = hi.F[which]
    low.W = np.einsum("nc,ncb->nb", where, hi.W[corners])
    low.D = np.einsum("nc,kncd->knd", where, hi.D[:, corners])
    low.N = np.einsum("nc,ncd->nd", where, hi.normals()[corners])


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
    ob.data.materials.append(show(name))
    return ob


def show(name):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    tree = m.node_tree
    im = tree.nodes.new("ShaderNodeTexImage")
    im.image = bpy.data.images.load(ART + name + ".png")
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

def body_picture(who, low, hi, im, size=1024):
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
    region = np.where(head, 1, np.where(arms | legs, 2, 0))
    if who == "Female":
        region[(z > .437) & (z < .456) & (np.hypot(x / .107, (y + .032) / .075) > .72)] = 3
        region[(z > .455) & (z < .57) & (region != 1) & (abs(x) < .12)] = 3  # the skirt
    ruined = region == 3
    region = np.where(hi.settle(region == 2, None, 3) & (region != 1), 2, np.where(region == 2, 0, region))
    region[ruined] = 3
    on, P, color, zone = bake(low, hi, im, size, region)
    X, Y, Z = P.T
    bright = light(color)
    r, g, b = color.T
    dull = (color.max(1) - color.min(1)) / np.maximum(color.max(1), .01)
    clean = np.median(color[(zone == 1) & (abs(X) < .03) & (abs(Z - (.772 if who == "Male" else .785)) < .012) & (Y < -.03)], 0)
    print("  skin", clean.round(3))
    # The forehead was painted dark, as the first hair throws a shadow on it. Other hair shows more of it.
    a, b_ = (.838, .85) if who == "Male" else (.866, .88)
    lift = smooth(a, b_, Z) * (zone == 1)
    pale = clean * (1 - .1 * smooth(a, a + .05, Z))[:, None]
    color = color * (1 - lift[:, None]) + pale * lift[:, None]
    # also between the brows
    w = (smooth(*((.824, .83) if who == "Male" else (.849, .855)), Z) * smooth(.3, .45, light(color)) * (zone == 1) * (dull < .75))[:, None]
    color = color * (1 - w) + clean * w
    # roots of locks that were cut off
    root = (zone == 1) & (abs(X) > (.053 if who == "Male" else .06)) & (Z > .765) & (light(color) < .5) & (Y < (-.01 if who == "Male" else -.056))
    if who == "Female":
        root |= (zone == 1) & (abs(X) > .042) & (Z > .76) & (Z < .813) & (light(color) < .52)
    fleck = np.zeros((size, size), bool)
    fleck[on] = root
    color[grow(fleck, 2)[on] & (zone == 1)] = clean * .97
    if who == "Male":  # the temples were painted lighter than the cheeks
        beside = (zone == 1) & (abs(X) > .05) & (abs(X) < .068) & (Z > .765) & (Z < .87) & (Y < -.004)
        w = (beside * smooth(.05, .057, abs(X)) * smooth(-.004, -.012, Y) * .85)[:, None]
        color = color * (1 - w) + np.median(color[beside], 0) * w
    # eyes: everything in this box that is not plain skin
    box = (zone == 1) & (abs(X) < (.05 if who == "Male" else .062)) & (Z > (.795 if who == "Male" else .797)) & (Z < (.837 if who == "Male" else .862)) & (Y < -.02)
    r, g, b = color.T
    plain = (b / np.maximum(r, .01) > .38) & (dull > .24) & (dull < .66) & (light(color) > .4) & (g / np.maximum(r, .01) < .84)
    eye = np.zeros((size, size), bool)
    eye[on] = box & ~plain
    eye = ~grow(~grow(eye, 3), 3) & on  # closes the gaps
    skin = np.zeros((size, size), np.float32)
    s = np.isin(zone, (1, 2)).astype(np.float32)
    s[zone == 2] *= smooth(.2, .3, dull[zone == 2])
    skin[on] = s
    skin[eye] = 0
    if who == "Female":  # holes in the skirt show skin
        bad = np.zeros((size, size), bool)
        bad[on] = (zone == 3) & (Y > -.01) & (r > b * 1.15) & (light(color) > .36) & (dull < .7) & (Z > .46)
        bad[on] |= (zone == 3) & (Y > -.01) & (r > b * .8) & (Z > .478) & (Z < .54)
        bad = grow(bad, 4)[on] & (zone == 3) & (Z > .46) & (Z < .555)
        cloth = color[(zone == 3) & (Y > -.02) & (b > r * 1.4) & ~bad]
        blue_cloth = np.median(cloth[light(cloth) > np.percentile(light(cloth), 55)], 0)
        print("  skirt repaired:", int(bad.sum()), "points with", blue_cloth.round(3))
        color[bad] = blue_cloth
        burnt = (zone == 3) & (Y > -.02) & (Z > .478) & (Z < .54) & (light(color) < .45 * light(blue_cloth))
        color[burnt] = blue_cloth * .85
        torn = (zone == 3) & (Z < .479) & (light(color) > .33)
        color[torn] = (.2, .11, .07)
    picture = np.zeros((size, size, 4), np.float32)
    picture[on, :3] = color
    picture[..., 3] = skin
    soft = (skin * 4 + sum(np.where(np.roll(on, s_, a_), np.roll(skin, s_, a_), skin) for s_, a_ in ((1, 0), (-1, 0), (1, 1), (-1, 1)))) / 8
    picture[..., 3] = np.where(on, soft, 0)
    write_picture(spill(picture, on), ART + NAMES[who] + ".png")
    eyes = P[box & ~plain]
    print("  eyes", eyes.min(0).round(3), eyes.max(0).round(3))


def hair_picture(name, low, hi, im, tie, under, like, size=512):
    on, P, color, zone = bake(low, hi, im, size, tie.astype(np.int32))
    # every hairstyle of a person has the same color
    if like is not None:
        was = np.median(color[zone == 0], 0)
        new = (light(color) / light(was))[:, None] * like * .8 + color * light(like) / light(was) * .2
        color = np.where((zone == 1)[:, None], color, new)
    r, g, b = color.T
    band = (g < .28 * r) & (r > .3) | (zone == 1)
    if name == "woman_hair_3":  # the rest of the band around the bun
        pale = (g > .55 * r) & (b > .38 * r) & (light(color) > .42)
        zone = np.where(pale, 1, zone)
        band |= pale
    if band.any():
        color[zone == 1] = np.array([.62, .06, .05]) * (light(color[zone == 1]) / .62)[:, None].clip(.5, 1.25)
    picture = np.zeros((size, size, 4), np.float32)
    picture[on, :3] = color
    picture[..., 3] = 1
    picture[on, 3] = 1 - band
    picture = spill(picture, on)
    picture[:10, :10] = [*under, 1]  # the scalp takes its color here
    write_picture(picture, ART + name + ".png")
    return np.median(color[~band], 0), light(color[~band]).mean()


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
    # crumbs that hang in the air
    mids = kept.mid()
    tone = kept.colors(im)
    crumbs = np.zeros(len(kept.F), bool) if who == "Male" else (light(tone) < .3).mean(1) > .5
    crumbs &= (mids[:, 2] > .738) & (mids[:, 2] < .8) & (abs(mids[:, 0]) > .018) & (abs(mids[:, 0]) < .055) & (mids[:, 1] > -.05)
    for piece in kept.pieces(np.ones(len(kept.F), bool)):
        if len(piece) < 30 and mids[piece][:, 2].mean() > .7:
            crumbs[piece] = True
    kept = kept.pick(np.nonzero(~crumbs)[0])
    print("  hair", len(first.F), "head and body", len(kept.F), "crumbs", int(crumbs.sum()))
    way, r, known = skull(who, kept, first)
    scalp = cap(who, way, r, known)
    # Before the ears it is a cheek, not hair.
    m = scalp.mid()
    cheek = (m[:, 1] < (.002 if who == "Male" else -.052)) & (m[:, 2] < (.85 if who == "Male" else .872))
    plain = np.abs(kept.colors(im) - CLEAN[who]).max((1, 2))
    spot = kept.U[plain.argmin()].mean(0)
    if cheek.any():
        add = scalp.pick(np.nonzero(cheek)[0])
        n = len(kept.V)
        W, D = np.zeros((len(add.V), 13)), np.zeros((len(kept.D), len(add.V), 3))
        W[:, HEAD] = 1
        add.V += radii(np.array(CENTER[who]), add.V)[0] * .0017  # level with the skin around it
        near = KDTree(n)
        for i, v in enumerate(kept.V):
            near.insert(v, i)
        near.balance()
        for i, v in enumerate(add.V):
            D[:, i] = kept.D[:, near.find(v)[1]]
        kept = Shape(np.concatenate([kept.V, add.V]), np.concatenate([kept.F, add.F + n]), np.concatenate([kept.U, np.tile(spot, (len(add.F), 3, 1))]), np.concatenate([kept.W, W]), np.concatenate([kept.D, D], 1))
        print("  cheeks closed with", len(add.F), "triangles")
    scalp = fewer(scalp.pick(np.nonzero(~cheek)[0]), 300)
    bare = None
    if who == "Female":  # without fringe the hair itself ends at the forehead
        bare = cap(who, *skull(who, kept, first, False))
        bare = fewer(bare.pick(np.nonzero(bare.mid()[:, 1] > -.085)[0]), 300)
    pose, rest, turn = skeleton(who, joints)
    side = kept.mid()
    ear = side[(abs(side[:, 0]) > (.066 if who == "Male" else .062)) & (side[:, 2] > .77) & (side[:, 2] < .87)]
    ear_spot = np.array([abs(ear[:, 0]).mean(), ear[:, 1].mean(), ear[:, 2].mean()])
    print("  ears at", ear_spot.round(3), "scalp", len(scalp.F), "triangles")

    # the body
    z = kept.V[:, 2]
    face = (z > .74) & (kept.V[:, 1] < .0)
    matters = np.where(face, 1, np.where(z > .72, .75, np.where((abs(kept.V[:, 0]) > .32) & (z > .6), .35, .42)))
    low = fewer(kept, 5600, matters)
    n = low.normals()
    m = low.mid()
    front = (m[:, 2] > .745) & (m[:, 1] < .012) & (n[low.F].mean(1)[:, 1] < -.18) & (abs(m[:, 0]) < .066)
    front = low.settle(front, None, 2)
    big = low.pieces(front)
    front[:] = False
    for piece in big:
        if len(piece) > 4 and (piece is big[0] or abs(m[piece][:, 0]).mean() < .055 and .78 < m[piece][:, 2].mean() < .88):
            front[piece] = True
    print("  the face is", len(big[0]), "triangles and", int(front.sum()) - len(big[0]), "of eyes and brows")
    low.U = unwrap(low, front, 1.9)
    # From a place on the face to its place in the picture, so that the eyes can blink.
    spots = low.V[low.F[front]].reshape(-1, 3)
    known_at = np.stack([spots[:, 0] * SIZE, spots[:, 2] * SIZE, np.ones(len(spots))], 1)
    places = low.U[front].reshape(-1, 2) * [1, -1] + [0, 1]
    face_map = np.linalg.lstsq(known_at, places, rcond=None)[0]
    print("  places on the face are off by", abs(known_at @ face_map - places).max().round(4))
    transfer(low, kept)
    # A face is lit like something rounder than it is, which keeps hard shadows off it.
    d, _ = radii(np.array(CENTER[who]) + np.array([0, .01, -.02]), low.V)
    soft = (smooth(.74, .765, low.V[:, 2]) * smooth(.01, -.03, low.V[:, 1]))[:, None] * .75
    low.N = low.N * (1 - soft) + d * soft
    body_picture(who, low, kept, im)
    # Ears under long hair lie close to the head.
    tuck = np.zeros_like(low.V)
    e = (abs(low.V[:, 0]) > .05) & (low.V[:, 2] > .765) & (low.V[:, 2] < .88) & (low.V[:, 1] > -.045)
    goal = np.minimum(abs(low.V[:, 0]), .05 + (abs(low.V[:, 0]) - .05) * .3)
    tuck[e, 0] = (goal - abs(low.V[:, 0]))[e] * np.sign(low.V[e, 0])
    low.D = np.concatenate([low.D, tuck[None]])
    info = {"rest": [p.tolist() for p in rest], "pose": [p.tolist() for p in pose], "turn": [[q.w, q.x, q.y, q.z] for q in turn],
            "steps": {k: steps(who, k, turn, rest) for k in ("walking", "running")}, "face": face_map.T.tolist(), "skull": (game(np.array(CENTER[who])) * SIZE).tolist()}
    obs = [save(name, low, shapes + ["Tuck"], info)]

    # hair
    kd = KDTree(len(hi.V))
    for i, v in enumerate(hi.V):
        kd.insert(v, i)
    kd.balance()
    center = np.array(CENTER[who])
    under = np.median(first.colors(im).reshape(-1, 3), 0) * .8
    styles = [("01", first, im)] + [(s, None, None) for s in HAIRS[who]]
    like = None
    for number, (style, shape, picture) in enumerate(styles, 1):
        if only and number != 1 and number not in only:
            continue
        if shape is None:
            shape, picture, ears = other_hair(who, style)
            shape.V = fit(who, style, shape, ears, first, ear_spot)
            tie = shape.tie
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
        else:
            tie = np.zeros(len(shape.F), bool)
            if who == "Female":  # a knot in the ribbon that was painted like skin
                C = np.median(shape.colors(im), 1)
                tie = (C[:, 1] > .5 * C[:, 0]) & (C[:, 0] > .55) & (shape.mid()[:, 2] > .9) & (shape.mid()[:, 1] > -.03)
        small = fewer(shape, 2100 if who == "Male" else 2300)
        unwrap(small, margin=.006)
        small.U = small.U * .975 + .025
        small.N = small.normals()
        own, bright = hair_picture(f"{name}_hair_{number}", small, shape, picture, tie, under, like)
        like = own if like is None else like
        # with the scalp
        n1, over = len(small.V), scalp
        if style == "F05_Long_Layers":
            over = bare
        all_ = Shape(np.concatenate([small.V, over.V]), np.concatenate([small.F, over.F + n1]), np.concatenate([small.U, np.full((len(over.F), 3, 2), .008)]))
        all_.N = np.concatenate([small.N, over.normals()])
        all_.W = np.zeros((len(all_.V), 13))
        hang = smooth(.745, .62, all_.V[:, 2]) * .8
        all_.W[:, SPINE], all_.W[:, HEAD] = hang, 1 - hang
        all_.D = hair_shapes(all_, kd, hi.D, shapes)
        # under a hat: nothing further out than the hat is
        d, l, s = clear_of(center, all_.V, way, r, 0, 0)
        up = smooth(.832, .862, all_.V[:, 2])
        most = s + .004
        flat = np.where(l > most, most - l, 0)[:, None] * d * up[:, None]
        all_.D = np.concatenate([all_.D, flat[None]])
        obs.append(save(f"{name}_hair_{number}", all_, shapes + ["Hat"], {"color": [float(c) for c in own], "bright": float(bright)}))
    return obs


bpy.ops.wm.read_factory_settings(use_empty=True)
os.makedirs(OUT, exist_ok=True)
os.makedirs(ART, exist_ok=True)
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
