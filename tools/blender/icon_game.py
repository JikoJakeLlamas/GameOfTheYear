"""Decorations, furniture, stairs and vehicles: what the game itself has, made again from the same shapes but round and smooth.
build/icon_shapes.json lists the shapes; icon_shapes.sh writes it."""
import json
from icon_kit import *
from icon_kit import _sphere
from icon_first import facing, shuffle

ICONS = {}
FILE = os.path.join(ROOT, "build", "icon_shapes.json")
SHAPES = json.load(open(FILE)) if os.path.exists(FILE) else {}
FINISH = {0.75: "leaf", 0.82: "leaf", 0.5: "stone", 0.92: "clay", 0.2: "clay", 0.15: "wood", 0.62: "wool", 0.44: "earth", 0.48: "cloth", 0.54: "cloth", 0.3: "wood", 0.35: "wood", 0.25: "wood", 0.0: "lit"}


BRASSY = hexa("#e8b83c")
FLAMES = [hexa("#" + c) for c in ("ff8a2c", "ff9f3c", "ffb13c", "ffe06a", "fff0a0", "ff9a3c")]


def finish_of(color, a, kind):
    if round(a, 2) == 0.3 and hexa(color).min() > 0.74:  # painted white
        return "satin"
    if a < 0.99:
        return FINISH.get(round(a, 2), "satin")
    c = hexa(color)
    high, low = c.max(), c.min()
    dull = (high - low) / max(high, 0.01)
    if dull < 0.14 and 0.6 < high < 0.97 and c[2] >= c[0] and color != "d5e4e6":
        return "metal"
    if np.abs(c - BRASSY).max() < 0.07 and kind != "leaf":
        return "gold"
    if kind == "leaf":
        return "leaf" if c[1] == high else "petal"
    hue = 60 * (c[1] - c[2]) / max(high - low, 1e-6) if c[0] == high and low == c[2] else 999  # from red to yellow
    if kind in ("box", "tube", "pipe", "prism", "wall") and 18 < hue < 42 and high < 0.8 and dull > 0.28:
        return "wood"
    return "satin"


def cushion(t, at, size, color, rot, finish):
    """Stuffed: a box with full, soft sides."""
    p, faces = _sphere(64, 36)
    size = np.asarray(size, float)
    t._put(np.sign(p) * np.abs(p) ** 0.52 * size / 2, np.sign(p) * np.abs(p) ** 1.48 / size, faces, at, rot, color, finish)


def replay(t, ops, paint="satin", leaves=1.0, fire=False, thatch=False, metal=True, clumps=False):
    move = np.zeros(3)
    done = set()
    for i, (kind, color, a, v) in enumerate(ops):
        if i in done:
            continue
        if kind == "move":
            move = np.array(v[0])
            continue
        f = finish_of(color, a, kind)
        f = "satin" if f == "metal" and not metal else f
        f = paint if f == "satin" else f
        if fire and any(np.abs(hexa(color) - c).max() < 0.02 for c in FLAMES):
            f = "lit"
        put = lambda q: np.asarray(q, float) + move
        if kind == "box":
            size = np.array(v[1])
            after = ops[i + 1] if i + 1 < len(ops) else None
            if f == "cloth" and size.min() > 0.09 and color == "e2574c":
                cushion(t, put(v[0]), size * (1.08, 1.08, 1.5), color, v[2], f)
                continue
            if f == "cloth" and after and after[0] == "ball" and after[1] == color and np.allclose(after[3][0], v[0], atol=0.03):
                cushion(t, put(v[0]), np.maximum(size, np.array(after[3][1]) * 0.98), color, v[2], f)
                done.add(i + 1)
                continue
            t.box(put(v[0]), np.maximum(size, 0.004), color, v[2], min(0.10, size.min() * 0.45) if f == "cloth" else min(0.045, size.min() * 0.30), f)
        elif kind == "ball" and f == "leaf" and clumps and max(v[1]) > 0.2:  # a clump of leaves
            t.ball(put(v[0]), np.array(v[1]) * 0.88, dark(color, 0.35), v[2], f)
            foliage(t, put(v[0]), np.array(v[1]) * 0.98, int(420 * max(v[1])), 0.145, color, -0.75)
        elif kind == "ball":
            t.ball(put(v[0]), v[1], color, v[2], f, 1.0 if max(v[1]) > 0.12 else 0.5)
        elif kind == "tube":
            t.tube(put(v[0]), v[1], v[2], v[3], color, v[4], min(0.03, max(v[1], v[2]) * 0.3, v[3] * 0.3), f)
        elif kind == "capsule":
            t.capsule(put(v[0]), v[1], v[2], color, v[3], f)
        elif kind == "pipe":
            if np.linalg.norm(np.subtract(v[1], v[0])) > 1e-4:
                t.path([put(v[0]), put(v[1])], v[2], color, f, soft=False)
        elif kind == "ring":
            t.ring(put(v[0]), v[1], v[2], color, v[3], f)
        elif kind == "leaf":
            reach = np.array(v[1])
            c = hexa(color)
            if thatch and c[0] > c[1] > c[2] and 0.35 < c[2] / c[0] < 0.65:
                side = np.cross(reach, (0, 1, 0.01))
                side /= np.linalg.norm(side)
                for k in range(9):
                    o = put(v[0]) + side * v[2] * (k / 8 - 0.5) * 1.15 + np.array((0, 0.022 * shuffle(i * 9 + k), 0))
                    t.path([o, o + reach * (0.95 + 0.3 * shuffle(i * 9 + k, 2)) + side * 0.03 * (shuffle(i * 9 + k, 3) - 0.5)], [v[2] * 0.085, v[2] * 0.06], mix(color, "#8f6a30" if k % 3 else "#f0d898", 0.45 * shuffle(i * 9 + k, 4)), "straw", soft=False)
                continue
            t.leaf(put(v[0]), reach, v[2] * 1.05, color, up=(0, 1, 0.35) if abs(reach[1]) < 0.85 * np.linalg.norm(reach) else (0, 0.2, 1), veins=4 if v[2] > 0.12 else 0, detail=0.45 if v[2] > 0.12 else 0.25, blunt=0.65, bend=0.15, finish=f if f in ("leaf", "petal", "satin") else "leaf")
        elif kind == "leaves":
            foliage(t, put(v[0]), np.array(v[1]), int(v[2] * leaves), v[3], color, v[4], f)
        elif kind == "prism":
            w, h, d = v[1]
            t.plate([(-w / 2, -h / 2), (w / 2, -h / 2), (0, h / 2)], d, color, at=put(v[0]), rot=v[2], soft=min(d * 0.3, 0.02), finish=f)
        elif kind == "wall":
            t.plate(v[1], 0.025, color, at=put(v[0]), rot=(0, v[2], 0), soft=0.004, finish=f)
        elif kind == "tile":
            t.box(put(v[0]), (v[1][0] * 2, 0.012, v[1][1] * 2), color, finish=f)
        elif kind == "roof":
            from icon_ui import tiles
            wide, tall, deep = v[1:4]
            with t.at(put(v[0]), (0, v[5], 0)):
                t.plate([(-wide / 2, 0), (wide / 2, 0), (0, tall)], max(deep - 0.3, deep * 0.6), v[4], soft=0.01, finish="wood")
                for s in (-1, 1):
                    n = np.array((s * tall, wide / 2, 0.0))
                    run = np.array((s * wide / 2, -tall, 0.0)) * 1.18
                    k = min(wide, deep)
                    tiles(t, (0, tall + 0.05 * k, -deep / 2), (0, tall + 0.05 * k, deep / 2), run, n, 4, max(4, round(deep / k * 5)), color, thick=0.05 * k)
                t.capsule((0, tall + 0.09 * k, 0), 0.06 * k, deep, dark(color, 0.1), (PI / 2, 0, 0), "clay")


def foliage(t, at, size, count, long, color, lowest=-0.4, finish="leaf"):
    for i in range(count):
        y = 0.97 + (lowest - 0.97) * (i + 0.5) / count
        a = i * 2.39996
        o = np.array((math.cos(a) * math.sqrt(1 - y * y), y, math.sin(a) * math.sqrt(1 - y * y)))
        shade = 0.5 + 0.35 * y + 0.3 * (shuffle(i, 3) - 0.5)
        t.leaf(at + o * size * 0.46, (o + (0, 0.1, 0) + 0.5 * (np.array([shuffle(i, 1), shuffle(i, 2), shuffle(i, 4)]) - 0.5)) * long * 1.15, long * 0.72, mix(dark(color, 0.18), light(color, 0.18), shade), up=o + (0, 0.4, 0), veins=0, bend=0.25, detail=0.22, finish="leaf", blunt=0.65)


def shorter(name, low, high, by):
    """Takes a piece out of a pole, between low and high, so that the thing on it is large in its icon."""
    down = lambda y: y - by * float(np.clip((y - low) / (high - low), 0, 1))
    for kind, _, _, v in SHAPES[name]:
        if kind == "tube" and v[0][1] - v[3] / 2 < low + 0.05 and v[0][1] + v[3] / 2 > high - 0.05:
            a, b = v[0][1] - v[3] / 2, down(v[0][1] + v[3] / 2)
            v[0][1], v[3] = (a + b) / 2, b - a
        else:
            v[0][1] = down(v[0][1])


def add(name, yaw=0.35, tilt=0.12, paint="satin", before=None, after=None, **how):
    def make(t):
        if before:
            before(t)
        replay(t, SHAPES[name], paint, **how)
        if after:
            return after(t)
    ICONS[name] = (make, dict(yaw=yaw, tilt=tilt))


def fence_rails(t):
    for turned in (0, PI):
        with t.at((0, 0, 0), (0, turned, 0)):
            replay(t, SHAPES["rail"])


if SHAPES:
    for i in range(5):
        for shape in SHAPES[f"bicycle_{i}"]:
            if shape[0] == "ball" and shape[1] == "d2352a":  # the light sits on the mudguard
                shape[3][0] = [0, 0.555, -0.752]
    shorter("lamp", 0.35, 1.80, 1.05)
    shorter("parol", 0.15, 0.85, 0.5)
    shorter("birdhouse", 0.10, 0.88, 0.45)
    for shape in SHAPES["sprinkler"]:  # its drops fly nearer and are larger
        if shape[1] in ("a8e2f7", "eafaff") and shape[0] == "ball":
            q = np.array(shape[3][0]) - (0, 0.62, 0)
            shape[3][0] = list(q * (0.50, 0.55, 0.50) + (0, 0.66, 0))
            shape[3][1] = [1.45 * w for w in shape[3][1]]
    for shape in SHAPES["bench"]:
        if shape[1] == "e2574c":
            shape[2] = 0.54


def path(t):
    """Flat stones in the grass."""
    stones = [v for kind, _, _, v in SHAPES["path"] if kind == "ball"]
    for i, v in enumerate(stones):
        a = np.linspace(0, TAU, 11, endpoint=False)
        k = np.array([0.88 + 0.20 * shuffle(i * 20 + j, 5) for j in range(11)])
        w, _, d = v[1]
        t.plate(smooth(np.stack([np.cos(a) * w / 2 * k, np.sin(a) * d / 2 * k], 1), 6, True), 0.13, mix("#7f7a72", "#aaa294", shuffle(i, 7)), at=(v[0][0], 0.05, v[0][2]), rot=(PI / 2, 0, 0), soft=0.04, finish="stone", cell=0.006)
    for i in range(150):  # tufts between and around them
        b, r = shuffle(i // 5, 1) * TAU, 0.50 * shuffle(i // 5, 2) ** 0.5
        x, z = math.cos(b) * r, math.sin(b) * r
        if any(((x - v[0][0]) / v[1][0]) ** 2 + ((z - v[0][2]) / v[1][2]) ** 2 < 0.24 for v in stones):
            continue
        lean = [shuffle(i, q) - 0.5 for q in (4, 5)]
        t.leaf((x + lean[0] * 0.04, 0, z + lean[1] * 0.04), (lean[0] * 0.10, 0.10 + 0.07 * shuffle(i, 6), lean[1] * 0.10), 0.028, mix("#5c9f32", "#9bcf52", shuffle(i, 3)), up=(0, 0, 1), veins=0, detail=0.3)


ICONS["path"] = (path, dict(yaw=0.35, tilt=0.22))
for name in ("flowers", "bush", "bench", "lamp", "scarecrow", "birdbath", "sprinkler", "birdhouse", "campfire", "flower_arch", "parol", "snowman", "christmas_tree", "balloons", "heart_bush", "love_bench", "bunting", "clay_pots", "kubo", "pumpkin", "ghost", "cauldron"):
    add(name, fire=name in ("campfire", "cauldron"), thatch=name == "kubo", metal=name not in ("snowman", "ghost"), clumps=name == "bush")
add("fence", 0.35, 0.1, after=fence_rails)
def prizes(t):
    """Cups on the shelves."""
    from icon_ui import made
    for row, y in enumerate((1.355, 0.845, 0.355)):
        for i, x in enumerate((-0.52, 0.0, 0.52)):
            t.more(made("trophy_" + ("farming", "pretty", "show")[(row + i) % 3] + "_" + str((row * 2 + i) % 3 + 1)), (x, y + 0.205, 0.04), (0, 0.3, 0), 0.205)


for name in ("bed", "table", "round_table", "chair", "armchair", "sofa", "rug", "round_rug", "bookshelf", "wardrobe", "house_plant", "floor_lamp", "stove", "sink", "fridge", "trophy_case", "aquarium", "television", "fireplace", "piano"):
    add(name, 0.55, 0.14 if name not in ("rug", "round_rug") else 0.45, {"stove": "ceramic", "sink": "ceramic", "fridge": "ceramic", "piano": "ceramic", "fireplace": "clay"}.get(name, "satin"), after=prizes if name == "trophy_case" else None, fire=name in ("fireplace", "stove"))
def open_door(t):
    with t.at((0.1, 0, 0), (0, 0.6, 0)):
        replay(t, SHAPES["door"])


for name in ("toilet", "shower", "bathtub", "washbasin", "bath_tiles", "room_wall", "room_door"):
    if name in SHAPES:
        add(name, 0.5, {"bath_tiles": 0.45, "bathtub": 0.22}.get(name, 0.12), "satin" if name.startswith("room") else "ceramic", after=open_door if name == "room_door" else None, metal=name != "bath_tiles")
for name in ("wood", "carpet", "stone", "modern", "spiral"):
    add("stairs_" + name, 0.75, 0.1)
for name in ("scooter", "bicycle", "tricycle", "jeepney"):
    for i in range(5):
        add(f"{name}_{i}", 0.95, 0.06, "ceramic")
