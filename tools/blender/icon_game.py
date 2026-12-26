"""Decorations, furniture, stairs and vehicles: what the game itself has, made again from the same shapes but round and smooth.
build/icon_shapes.json lists the shapes; icon_shapes.sh writes it."""
import json
from icon_kit import *
from icon_first import facing, shuffle

ICONS = {}
FILE = os.path.join(ROOT, "build", "icon_shapes.json")
SHAPES = json.load(open(FILE)) if os.path.exists(FILE) else {}
FINISH = {0.75: "leaf", 0.82: "leaf", 0.5: "stone", 0.92: "clay", 0.2: "clay", 0.15: "wood", 0.62: "wool", 0.44: "earth", 0.48: "cloth", 0.54: "cloth", 0.3: "wood", 0.35: "wood", 0.25: "wood", 0.0: "lit"}


BRASSY = hexa("#e8b83c")
FLAMES = [hexa("#" + c) for c in ("ff8a2c", "ff9f3c", "ffb13c", "ffe06a", "fff0a0", "ff9a3c")]


def finish_of(color, a, kind):
    if a < 0.99:
        return FINISH.get(round(a, 2), "satin")
    c = hexa(color)
    high, low = c.max(), c.min()
    dull = (high - low) / max(high, 0.01)
    if dull < 0.14 and 0.6 < high < 0.97 and c[2] >= c[0]:
        return "metal"
    if np.abs(c - BRASSY).max() < 0.07 and kind != "leaf":
        return "gold"
    if kind == "leaf":
        return "leaf" if c[1] == high else "petal"
    hue = 60 * (c[1] - c[2]) / max(high - low, 1e-6) if c[0] == high and low == c[2] else 999  # from red to yellow
    if kind in ("box", "tube", "pipe", "prism", "wall") and 18 < hue < 42 and high < 0.8 and dull > 0.28:
        return "wood"
    return "satin"


def replay(t, ops, paint="satin", leaves=1.0, fire=False):
    move = np.zeros(3)
    for kind, color, a, v in ops:
        if kind == "move":
            move = np.array(v[0])
            continue
        f = finish_of(color, a, kind)
        f = paint if f == "satin" else f
        if fire and any(np.abs(hexa(color) - c).max() < 0.02 for c in FLAMES):
            f = "lit"
        put = lambda q: np.asarray(q, float) + move
        if kind == "box":
            size = np.array(v[1])
            t.box(put(v[0]), np.maximum(size, 0.004), color, v[2], min(0.10, size.min() * 0.45) if f == "cloth" else min(0.045, size.min() * 0.30), f)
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


def add(name, yaw=0.35, tilt=0.12, paint="satin", before=None, after=None, fire=False):
    def make(t):
        if before:
            before(t)
        replay(t, SHAPES[name], paint, fire=fire)
        if after:
            return after(t)
    ICONS[name] = (make, dict(yaw=yaw, tilt=tilt))


def fence_rails(t):
    for turned in (0, PI):
        with t.at((0, 0, 0), (0, turned, 0)):
            replay(t, SHAPES["rail"])


for name in ("path", "flowers", "bush", "bench", "lamp", "scarecrow", "birdbath", "sprinkler", "birdhouse", "campfire", "flower_arch", "parol", "snowman", "christmas_tree", "balloons", "heart_bush", "love_bench", "bunting", "clay_pots", "kubo", "pumpkin", "ghost", "cauldron"):
    add(name, fire=name in ("campfire", "cauldron"))
add("fence", 0.35, 0.1, after=fence_rails)
for name in ("bed", "table", "round_table", "chair", "armchair", "sofa", "rug", "round_rug", "bookshelf", "wardrobe", "house_plant", "floor_lamp", "stove", "sink", "fridge", "trophy_case", "aquarium", "television", "fireplace", "piano"):
    add(name, 0.55, 0.14 if name not in ("rug", "round_rug") else 0.45, {"stove": "ceramic", "sink": "ceramic", "fridge": "ceramic", "piano": "ceramic", "fireplace": "clay"}.get(name, "satin"), fire=name in ("fireplace", "stove"))
for name in ("wood", "carpet", "stone", "modern", "spiral"):
    add("stairs_" + name, 0.75, 0.1)
for name in ("scooter", "bicycle", "tricycle", "jeepney"):
    for i in range(5):
        add(f"{name}_{i}", 0.95, 0.06, "ceramic")
