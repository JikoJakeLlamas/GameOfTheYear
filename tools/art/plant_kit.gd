extends RefCounted
## Makes the crops, stones and earth of the field: smooth leaves that bend, fruit that shines, stones that are worn.
## make_crops.gd saves them for the game. A color's alpha is how much it shines.

var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
var dice := RandomNumberGenerator.new()
var fine := true  # false makes the light ones, for phones and browsers
var young := false  # leaves without fruit

func _init(luck := 1) -> void: dice.seed = luck

func tone(a: Color, light: float) -> Color: return Color(a.r * light, a.g * light, a.b * light, a.a)
func shade(at: Vector3, col: Color, low := 0.1, high := 0.42) -> Color: return tone(col, lerpf(0.62, 1.05, smoothstep(low, high, at.y)))

func grid(first: int, rows: int, cols: int) -> void:
	for j in rows - 1:
		for i in cols - 1:
			var a := first + j * cols + i
			ix.append_array([a, a + cols, a + 1, a + 1, a + cols, a + cols + 1])

## A bent leaf. kind: 0 blade, 1 oval, 2 heart, 3 teardrop. yaw where it points, lift how steep, droop how far it bends down.
func leaf(at: Vector3, yaw: float, lift: float, long: float, wide: float, droop: float, col: Color, kind := 1, segs := 5, fold := 0.25, ruffle := 0.0) -> void:
	var first := v.size()
	var out := Vector3(cos(yaw), 0, sin(yaw)); var across := Vector3(-sin(yaw), 0, cos(yaw))
	var p := at; var steep := lift
	segs = mini(segs, 4) if fine else maxi(2, ceili(segs * 0.45))
	var cuts: Array = [-1.0, 0.0, 1.0] if wide < 0.14 or not fine else [-1.0, -0.5, 0.0, 0.5, 1.0]
	for j in segs + 1:
		var s := float(j) / segs
		var w: float
		match kind:
			0: w = minf(1.0, 0.45 + s * 2.2) * pow(1.0 - s, 0.62) * 1.1
			1: w = pow(sin(PI * clampf(0.04 + s * 0.96, 0.0, 1.0)), 0.75)
			2: w = pow(sin(PI * pow(clampf(0.07 + s * 0.93, 0.0, 1.0), 0.62)), 0.8)
			_: w = pow(sin(PI * pow(clampf(0.03 + s * 0.97, 0.0, 1.0), 1.4)), 0.8)
		var dir := out * cos(steep) + Vector3.UP * sin(steep)
		var up := -out * sin(steep) + Vector3.UP * cos(steep)
		for x: float in cuts:
			var off := across * x * w * wide * 0.5
			var rise := (absf(x) * fold + ruffle * sin(s * 19.0 + x * 3.0) * absf(x)) * w * wide * 0.5
			v.append(p + off + up * rise)
			n.append((up - across * x * fold * 1.3 + dir * ruffle * cos(s * 19.0 + x * 3.0) * absf(x)).normalized())
			var light := (1.22 if x == 0.0 else 1.0 if absf(x) < 0.9 else 0.84) * (0.86 + 0.26 * s) * (1.0 + (0.07 if j % 2 else -0.05))
			c.append(shade(v[-1], tone(col, light)))
		p += dir * long / segs
		steep -= droop / segs
	grid(first, segs + 1, cuts.size())

## dark: how much darker every second ring is.
func tube(points: Array, radii: Array, col: Color, sides := 5, dark := 0.0) -> void:
	sides = sides if fine else maxi(3, sides / 2)
	var first := v.size()
	for j in points.size():
		var a: Vector3 = points[maxi(0, j - 1)]; var b: Vector3 = points[mini(points.size() - 1, j + 1)]
		var d := (b - a).normalized(); var x := d.cross(Vector3(0.3, 0.1, 1)).normalized(); var y := d.cross(x)
		for i in sides + 1:
			var t := TAU * i / sides
			var o := x * cos(t) + y * sin(t)
			v.append(points[j] + o * radii[j]); n.append(o); c.append(shade(v[-1], tone(col, 1.0 + (dark if (i + j) % 2 else -dark))))
	grid(first, points.size(), sides + 1)

## Any round thing: a profile of [radius, height], turned around and tilted. paint(turn, height 0-1) gives the color.
func turned(at: Vector3, profile: Array, basis: Basis, paint: Callable, sides := 10, ribs := 0, deep := 0.0) -> void:
	if young:
		return
	if not fine:
		sides = ribs * 2 if ribs else maxi(5, ceili(sides * 0.62)) if sides < 16 else sides
	var first := v.size()
	for j in profile.size():
		var a: Vector2 = profile[maxi(0, j - 1)]; var b: Vector2 = profile[mini(profile.size() - 1, j + 1)]
		var slope := (b - a).normalized()
		for i in sides + 1:
			var t := TAU * i / sides
			var rib := 1.0 - deep * (0.5 + 0.5 * cos(t * ribs)) if ribs else 1.0
			var o := Vector3(cos(t), 0, sin(t))
			var side := o + (Vector3(-sin(t), 0, cos(t)) * -deep * ribs * 0.5 * sin(t * ribs) if ribs else Vector3.ZERO)
			v.append(at + basis * (o * profile[j].x * rib + Vector3.UP * profile[j].y))
			n.append((basis * (side * slope.y - Vector3.UP * slope.x)).normalized())
			c.append(paint.call(t, float(j) / (profile.size() - 1)))
	grid(first, profile.size(), sides + 1)

static func egg(wide: float, tall: float, steps := 7, top := 1.0) -> Array:
	var all := []
	for j in steps + 1:
		var t := PI * j / steps
		all.append(Vector2(sin(t) * wide * 0.5 * lerpf(1.0, top, float(j) / steps), -cos(t) * tall * 0.5))
	return all

func fruit(at: Vector3, wide: float, tall: float, col: Color, tilt := Basis(), sides := 9, steps := 6, top := 1.0, shine := 0.9) -> void:
	if not fine:
		steps = maxi(3, ceili(steps * 0.6))
	turned(at, egg(wide, tall, steps, top), tilt, func(_t: float, h: float) -> Color: return Color(tone(col, lerpf(0.72, 1.12, h)), shine), sides)

func star(at: Vector3, count: int, long: float, wide: float, col: Color, lift := 0.1, droop := 0.6) -> void:
	if young:
		return
	if not fine:
		count = mini(count, 4)
	## Small enough for two triangles each.
	for i in count:
		var y := TAU * i / count + at.x * 9.0
		var first := v.size()
		var out := Vector3(cos(y), 0, sin(y))
		var across := Vector3(-sin(y), 0, cos(y)) * wide * 0.5
		var middle := at + (out * cos(lift) + Vector3.UP * sin(lift)) * long * 0.5
		for each: Array in [[at, 0.8], [middle + across, 1.0], [middle - across, 1.0], [middle + (out * cos(lift - droop) + Vector3.UP * sin(lift - droop)) * long * 0.5, 1.12]]:
			v.append(each[0]); n.append((Vector3.UP + out * 0.4).normalized()); c.append(shade(each[0], tone(col, each[1])))
		ix.append_array([first, first + 1, first + 2, first + 2, first + 1, first + 3])

func bloom(at: Vector3, size: float, col: Color, heart: Color) -> void:
	star(at, 5, size, size * 0.8, col, 0.5, 0.5)
	fruit(at + Vector3(0, size * 0.25, 0), size * 0.6, size * 0.4, heart, Basis(), 6, 3, 1.0, 0.1)

func lean(yaw: float, by: float) -> Basis: return Basis(Vector3(sin(yaw), 0, -cos(yaw)), -by)

func mesh() -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES); return m

## ---- the crops, ripe, on one tile. y 0.1 is the earth.
const G := Color("#5fa52e", 0.0)
const GD := Color("#3f8a2c", 0.0)
const GL := Color("#8cc63f", 0.0)
func r(a: float, b: float) -> float: return dice.randf_range(a, b)

## stage: 0 seed, 1 sprout, 2 growing, 3 ripe.
func crop(kind: String, stage := 3) -> void:
	young = stage == 2
	var four: Array[Vector2] = [Vector2(-0.235, -0.24), Vector2(0.235, -0.24), Vector2(-0.235, 0.24), Vector2(0.235, 0.24)]
	if kind in ["watermelon", "kalabasa"]:
		four = [Vector2.ZERO]
	elif kind in ["wheat", "rice"] and stage > 1:
		four = []
		for i in 9:
			four.append(Vector2((i % 3 - 1) * 0.29 + r(-0.03, 0.03), (i / 3 - 1) * 0.29 + r(-0.03, 0.03)))
	elif kind == "sunflower":
		four = [Vector2(-0.24, -0.2), Vector2(0.24, -0.2), Vector2(0.0, 0.22)]
	for spot in four:
		var at := Vector3(spot.x, 0.1, spot.y)
		var first := v.size()
		if stage == 0:
			_seeds(at)
		elif stage == 1:
			_sprout(at, kind)
		else:
			_plant(at, kind)
		if young:  # smaller, from where it stands
			for i in range(first, v.size()):
				v[i] = at + (v[i] - at) * 0.68


func _seeds(at: Vector3) -> void:
	var earth := Color("#7a4d2e", 0.0)
	turned(at + Vector3(0, -0.01, 0), [Vector2(0.1, 0.0), Vector2(0.075, 0.035), Vector2(0.035, 0.05), Vector2(0.0, 0.052)], Basis(), func(_t: float, h: float) -> Color: return tone(earth, 0.8 + 0.35 * h), 9 if fine else 6)
	for i in 3:
		fruit(at + Vector3(cos(i * 2.1) * 0.035, 0.045, sin(i * 2.1) * 0.035), 0.036, 0.05, Color("#f3e0ae"), lean(i * 2.1, 1.1), 6, 4, 0.8, 0.3)


func _sprout(at: Vector3, kind: String) -> void:
	var turn := r(0, TAU)
	var thin := kind in ["wheat", "rice", "corn", "onion", "carrot"]
	for i in 4:
		leaf(at, turn + i * TAU / 4.0, 1.25 if thin else 0.75 if i % 2 else 0.4, 0.2 if thin else 0.12, 0.03 if thin else 0.075, 1.0, GL.lerp(G, 0.35 * (i % 2)), 0 if thin else 1, 4, 0.3)


func _plant(at: Vector3, kind: String) -> void:
	var turn := r(0, TAU)
	match kind:
		"wheat", "rice":
			var rice := kind == "rice"
			var gold := Color("#f0d95c", 0.05) if rice else Color("#ffd467", 0.05)
			var straw := G if young else Color("#a9bf42", 0.0) if rice else Color("#efc55c", 0.0)
			for i in 4 if fine else 3:
				leaf(at, turn + i * 1.6, r(1.0, 1.35), r(0.34, 0.5), 0.045 if fine else 0.055, r(0.9, 1.7), straw, 0, 4, 0.35)
			for k in 0 if young else 3 if fine else 2:
				var y := turn + k * 2.1
				var tall := r(0.5, 0.64)
				var out := Vector3(cos(y), 0, sin(y))
				var top := at + out * (0.13 if rice else 0.05) + Vector3.UP * tall
				tube([at, at + out * 0.03 + Vector3.UP * tall * 0.55, top], [0.011, 0.009, 0.008], straw, 4)
				var ear := []
				var thick := []
				var dir := (Vector3.UP + out * (1.1 if rice else 0.25)).normalized()
				var many := 9 if fine else 6
				for g in many:
					var s := g / (many - 1.0)
					ear.append(top + dir * s * 0.2 + Vector3.DOWN * (0.13 * s * s if rice else 0.0))
					thick.append((0.034 if g % 2 else 0.024) * sin(PI * (0.18 + 0.78 * s)) + 0.003)
				tube(ear, thick, tone(gold, r(0.92, 1.12)), 6, 0.13)
				if not rice:
					for s in 4 if fine else 2:
						leaf(ear[-2], y + s * 1.57, 1.3, 0.11, 0.009, 0.1, Color("#f7dc8c", 0.0), 0, 2, 0.0)
		"corn":
			var tall := r(0.86, 0.98); var tip := at + Vector3(r(-0.02, 0.02), tall, r(-0.02, 0.02))
			tube([at, at.lerp(tip, 0.5), tip], [0.03, 0.024, 0.012], Color("#6fae35", 0.1), 7)
			for i in 8 if fine else 6: leaf(at.lerp(tip, 0.1 + 0.1 * i), turn + i * 2.6 + r(-0.3, 0.3), r(0.85, 1.15), lerpf(0.42, 0.26, i / 8.0), 0.085, r(1.7, 2.3), G.lerp(GL, i / 9.0), 0, 6, 0.3, 0.1)
			for k in 0 if young else 2:
				var y := 1.1 + k * 1.3 + r(-0.3, 0.3); var q := at.lerp(tip, 0.38 + 0.16 * k) + Vector3(cos(y), 0, sin(y)) * 0.075
				var tilt := lean(y, 0.35)
				turned(q + tilt * Vector3(0, 0.12, 0), egg(0.135, 0.31, 9 if fine else 5, 0.75), tilt, func(t: float, h: float) -> Color: return tone(Color("#ffd02e", 0.55), 0.8 + 0.26 * float((int(t * 10.0 / TAU + 0.01) + int(h * 9.0 + 0.01)) % 2) + 0.15 * h), 10)
				for s in 4 if fine else 3: leaf(q - Vector3(0, 0.04, 0), y + s * 1.57, 1.35 if s else 1.0, 0.2, 0.085, 0.7 if s else 1.6, Color("#a5cf55", 0.0), 1, 4, 0.55)
				for s in 3: leaf(q + tilt * Vector3(0, 0.21, 0), y + s * 2.0, 1.0, 0.07, 0.009, 2.4, Color("#a85a24", 0.0), 0, 2, 0.0)
			for s in 0 if young else 7 if fine else 4: leaf(tip, turn + s * 0.9, r(0.7, 1.35), 0.17, 0.018, r(0.2, 0.9), Color("#e8c46a", 0.0), 1, 3, 0.1)
		"cabbage":
			var q := at + Vector3(0, 0.075, 0)
			for i in 7 if fine else 6: leaf(at + Vector3(0, 0.015, 0), turn + i * TAU / (7.0 if fine else 6.0), 0.5, 0.235, 0.235, 0.6, Color("#5fb356", 0.12), 3, 5, 0.45, 0.22)
			for i in 6 if fine else 5: leaf(at + Vector3(0, 0.03, 0), turn + 0.4 + i * TAU / (6.0 if fine else 5.0), 0.95, 0.205, 0.2, 0.1, Color("#93d468", 0.12), 3, 5, 0.6, 0.2)
			fruit(q + Vector3(0, 0.015, 0), 0.22, 0.2, Color("#d3f0a0", 0.1), Basis(), 12, 7, 1.0, 0.12)
			for i in 5: leaf(at + Vector3(cos(turn + i * 1.26), 0, sin(turn + i * 1.26)) * 0.07 + Vector3(0, 0.055, 0), turn + i * 1.26, 1.65, 0.16, 0.15, -1.1, Color("#bfe88a", 0.12), 1, 5, -0.35, 0.08)
		"tomato", "eggplant", "chili", "potato":
			var tall: float = {"tomato": 0.5, "eggplant": 0.36, "chili": 0.36, "potato": 0.26}[kind]
			var size: Vector2 = {"tomato": Vector2(0.15, 0.085), "eggplant": Vector2(0.2, 0.13), "chili": Vector2(0.125, 0.06), "potato": Vector2(0.13, 0.085)}[kind]
			var green: Color = {"tomato": Color("#4f9a30", 0.0), "eggplant": Color("#5b9a4a", 0.0), "chili": Color("#469a2f", 0.05), "potato": Color("#5aa63a", 0.0)}[kind]
			tube([at, at + Vector3(0.01, tall * 0.5, 0), at + Vector3(0, tall, 0)], [0.017, 0.014, 0.007], Color("#6f9a3c", 0.0), 5)
			if kind == "tomato": tube([at + Vector3(0.04, 0, -0.04), at + Vector3(0.04, 0.62, -0.04)], [0.014, 0.012], Color("#a9743f", 0.0), 5)
			var many := (17 if kind in ["tomato", "chili"] else 13) if fine else 10
			for i in many:
				var h := (i + 0.7) / many
				var y := turn + i * 2.4
				var grow := 1.0 if fine else 1.3  # fewer leaves, but bigger ones
				var arm: float = 0.09 * (1.0 - 0.75 * h) * (1.25 if kind != "chili" else 1.0)
				var q := at + Vector3(cos(y) * arm, 0.045 + tall * h, sin(y) * arm)
				leaf(q, y, lerpf(0.25, 1.0, h), grow * size.x * r(0.85, 1.12) * lerpf(1.05, 0.72, h), grow * size.y * lerpf(1.05, 0.75, h), 1.0, green.lerp(GL, h * 0.55), 1 if kind != "eggplant" else 2, 4, 0.3, 0.12)
			match kind:
				"tomato":
					for i in 6 if fine else 5:
						var y := turn + i * 1.05; var q := at + Vector3(cos(y) * 0.13, 0.1 + 0.066 * i, sin(y) * 0.13 + 0.03)
						fruit(q, 0.13, 0.115, Color("#f23a22") if i < 5 else Color("#ffa630"), Basis(), 8, 5)
						star(q + Vector3(0, 0.055, 0), 5, 0.05, 0.016, GD, 0.2, 0.9)
				"eggplant":
					for i in 4:
						var y := -0.15 + i * 1.15; var q := at + Vector3(cos(y) * 0.19, 0.15 + 0.05 * (i % 2), sin(y) * 0.19)
						fruit(q, 0.115, 0.21, Color("#7336b5"), lean(y, 0.18), 8, 6, 0.62, 1.0)
						star(q + Vector3(0, 0.095, 0), 5, 0.06, 0.032, G, 0.0, 1.0)
					bloom(at + Vector3(0.03, tall + 0.03, 0.05), 0.04, Color("#b58ae6", 0.0), Color("#ffd23c"))
				"chili":
					for i in 9 if fine else 7:
						var y := turn + i * 2.4; var q := at + Vector3(cos(y) * 0.145, 0.15 + 0.03 * i, sin(y) * 0.145 + 0.03)
						turned(q, [Vector2(0.001, -0.125), Vector2(0.018, -0.065), Vector2(0.028, 0.0), Vector2(0.026, 0.05), Vector2(0.001, 0.06)], lean(y, -0.35), func(_t: float, h: float) -> Color: return Color(tone(Color("#f22d1f") if i % 4 else Color("#f5a021"), 0.85 + 0.3 * h), 0.95), 6)
						star(q + Vector3(0, 0.045, 0), 3, 0.022, 0.012, GD)
				"potato":
					bloom(at + Vector3(0.02, tall + 0.08, 0.02), 0.038, Color("#ffffff", 0.0), Color("#ffd23c"))
					bloom(at + Vector3(-0.06, tall + 0.03, 0.05), 0.034, Color("#f3e6ff", 0.0), Color("#ffd23c"))
					for i in 2: fruit(at + Vector3(-0.05 + 0.12 * i, 0.045, 0.19 - 0.03 * i), 0.15, 0.105, Color("#e8bd7c"), Basis(Vector3.UP, i * 1.3 + turn) * Basis.from_scale(Vector3(1.25, 1, 0.9)), 9, 6, 1.0, 0.12)
		"carrot":
			turned(at, [Vector2(0.05, -0.03), Vector2(0.074, 0.02), Vector2(0.08, 0.07), Vector2(0.064, 0.105), Vector2(0.02, 0.118), Vector2(0.0, 0.112)], Basis(), func(_t: float, h: float) -> Color: return Color(tone(Color("#ff8a22"), 0.82 + 0.4 * h), 0.35), 11, 0)
			for i in 6 if fine else 4:
				var y := turn + i * 2.4; var lift := r(1.15, 1.5); var long := r(0.26, 0.36); var p := at + Vector3(0, 0.1, 0)
				var o := Vector3(cos(y), 0, sin(y)); var before := p
				var parts := 6 if fine else 4
				for s in parts:
					lift -= 1.1 / parts
					var next := before + (o * cos(lift) + Vector3.UP * sin(lift)) * long / parts
					if s > 0:
						for side in [-1, 1]: leaf(before, y + side * 0.95, lift * 0.75, (0.1 if fine else 0.13) * (1.0 - absf(s - parts * 0.45) * 0.9 / parts), 0.032 if fine else 0.048, 0.5, Color("#58a835", 0.0).lerp(GL, s / 8.0), 1, 2, 0.15)
					before = next
				leaf(before, y, lift, 0.06, 0.024, 0.3, GL, 1, 2, 0.1)
		"onion":
			turned(at, [Vector2(0.05, -0.03), Vector2(0.09, 0.015), Vector2(0.1, 0.06), Vector2(0.076, 0.11), Vector2(0.032, 0.148), Vector2(0.02, 0.18)], Basis(), func(t: float, h: float) -> Color: return Color(tone(Color("#c23a80").lerp(Color("#f0dcc0"), smoothstep(0.7, 1.0, h)), 0.85 + 0.25 * h + 0.08 * sin(t * 9.0)), 0.55), 12)
			for i in 7 if fine else 5: leaf(at + Vector3(0, 0.15, 0), turn + i * 0.95, r(1.1, 1.5), r(0.24, 0.36), 0.036, r(0.5, 1.4), Color("#4e9a4a", 0.15).lerp(GL, r(0, 0.5)), 0, 6, 0.8)
		"strawberry":
			for i in 6 if fine else 5:
				var y := turn + i * 2.4; var out := 0.07 + 0.04 * (i % 2); var q := at + Vector3(cos(y) * out, 0.11 + 0.03 * (i % 3), sin(y) * out)
				tube([at, q], [0.008, 0.006], GL, 3)
				for s in 3: leaf(q, y + (s - 1) * 1.15, 0.35, 0.115, 0.095, 0.7, Color("#4a9a33", 0.0).lerp(GL, r(0, 0.35)), 1, 4, 0.3, 0.2)
			for i in 5 if fine else 4:
				var y := turn + 0.5 + i * 1.256; var q := at + Vector3(cos(y) * 0.175, 0.075, sin(y) * 0.175)
				turned(q, [Vector2(0.001, -0.075), Vector2(0.03, -0.052), Vector2(0.054, 0.0), Vector2(0.058, 0.032), Vector2(0.038, 0.056), Vector2(0.0, 0.062)], lean(y, 0.35), func(t: float, h: float) -> Color: return Color(Color("#ffd978") if (int(t * 10.0 / TAU + 0.01) + int(h * 5.0 + 0.01) * 2) % 5 == 0 and h > 0.1 and h < 0.9 else tone(Color("#f5283a"), 0.9 + 0.25 * h), 0.8), 9)
				star(q + lean(y, 0.35) * Vector3(0, 0.06, 0), 6, 0.048, 0.022, GL, 0.1, 0.7)
			bloom(at + Vector3(0.05, 0.19, 0.04), 0.04, Color("#ffffff", 0.0), Color("#ffd23c"))
		"watermelon", "kalabasa":
			var melon := kind == "watermelon"
			for i in 13 if fine else 10:
				var y := i * 2.4; var out := 0.12 + 0.2 * sqrt(i / 13.0); var q := at + Vector3(cos(y) * out, 0.07 + 0.05 * (i % 3), sin(y) * out)
				tube([at + Vector3(q.x, 0, q.z) * 0.6 + Vector3(0, 0.0, 0), q], [0.009, 0.007], GL, 3)
				leaf(q - Vector3(cos(y), 0, sin(y)) * 0.05, y + r(-0.6, 0.6), 0.4, 0.19, 0.18, 0.8, (Color("#5aa84c", 0.0) if melon else Color("#5da037", 0.0)).lerp(GL, r(0, 0.3)), 2, 5, 0.25, 0.25)
			for each: Array in ([[Vector3(-0.13, 0.17, 0.08), 0.37], [Vector3(0.21, 0.13, 0.19), 0.27], [Vector3(0.14, 0.14, -0.19), 0.3]] if melon else [[Vector3(-0.13, 0.15, 0.08), 0.4], [Vector3(0.22, 0.11, 0.19), 0.27], [Vector3(0.14, 0.13, -0.2), 0.32]]):
				var q: Vector3 = at + each[0]; var big: float = each[1]
				if melon:
					turned(q, egg(big, big * 1.2, 9 if fine else 6), Basis(Vector3.UP, big * 9.0) * Basis(Vector3(0, 0, 1), 1.45), func(t: float, h: float) -> Color:
						var wave := 0.5 + 0.5 * sin(t * 9.0 + 0.9 * sin(h * 17.0))
						return Color(tone(Color("#2f8a3a").lerp(Color("#b9ea78"), smoothstep(0.45, 0.75, wave)), 0.95 + 0.12 * absf(h - 0.5)), 0.85), 27 if fine else 18)
				else:
					turned(q, [Vector2(0.1, -0.33), Vector2(0.36, -0.27), Vector2(0.48, -0.1), Vector2(0.49, 0.08), Vector2(0.38, 0.27), Vector2(0.2, 0.3), Vector2(0.01, 0.23)].map(func(p: Vector2) -> Vector2: return Vector2(p.x, p.y) * big), Basis(Vector3.UP, big * 20.0), func(t: float, h: float) -> Color: return Color(tone(Color("#ff9a2b"), (0.78 + 0.36 * h) * (0.86 + 0.2 * (0.5 - 0.5 * cos(t * 9.0)))), 0.5), 36, 9, 0.13)
					tube([q + Vector3(0, big * 0.2, 0), q + Vector3(0.01, big * 0.36, 0), q + Vector3(0.05, big * 0.46, 0.02)], [0.024, 0.016, 0.018], Color("#7d9a3c", 0.0), 6)
		"sunflower":
			var tall := r(0.78, 0.95); var tip := at + Vector3(0.0, tall, 0.03)
			tube([at, at + Vector3(0.012, tall * 0.5, 0), tip], [0.026, 0.022, 0.018], Color("#6fa83a", 0.05), 7)
			for i in 7 if fine else 5: leaf(at.lerp(tip, 0.14 + 0.1 * i), turn + i * 2.4, 0.55, lerpf(0.24, 0.15, i / 7.0), lerpf(0.19, 0.11, i / 7.0), 1.2, G.lerp(GL, i / 9.0), 2, 5, 0.25, 0.12)
			if young:
				return
			var face := Basis(Vector3.RIGHT, 0.85); var q := tip + Vector3(0, 0.03, 0.03)
			var from := v.size()
			var petals := 16.0 if fine else 11.0
			for ring in 2:
				for i in petals: leaf(Vector3(cos(TAU * (i + ring * 0.5) / petals), 0, sin(TAU * (i + ring * 0.5) / petals)) * 0.085 + Vector3(0, 0.3 + 0.012 * ring, 0), TAU * (i + ring * 0.5) / petals, 0.22 + 0.22 * ring, 0.13 - 0.02 * ring, 0.8 / petals, 0.35, Color("#ffc21f", 0.05) if ring else Color("#f5a50f", 0.05), 1, 3, 0.25)
			turned(Vector3(0, 0.3, 0), [Vector2(0.105, 0.0), Vector2(0.1, 0.028), Vector2(0.07, 0.04), Vector2(0.035, 0.036), Vector2(0.0, 0.03)], Basis(), func(t: float, h: float) -> Color: return tone(Color("#6b3d18", 0.05).lerp(Color("#3a2110", 0.05), h) , 0.85 + 0.45 * float((int(t * 20.0 / TAU + 0.01) + int(h * 4.0 + 0.01)) % 2)), 20)
			for k in range(from, v.size()):
				v[k] = q + face * (v[k] - Vector3(0, 0.3, 0)); n[k] = face * n[k]

## A stone with soft edges, worn and never the same twice.
func stone(at: Vector3, size: Vector3, yaw: float, col: Color, noise: FastNoiseLite, round := 0.36) -> void:
	var first := v.size(); var turn_ := Basis(Vector3.UP, yaw); var luck := at * 31.0
	var pos := func(p: float, t: float) -> Vector3:
		var o := Vector3(cos(t) * sin(p), cos(p), sin(t) * sin(p))
		var q := Vector3(signf(o.x) * pow(absf(o.x), round), signf(o.y) * pow(absf(o.y), round), signf(o.z) * pow(absf(o.z), round))
		q *= 1.0 + 0.1 * noise.get_noise_3dv(o * 4.0 + luck)
		return at + turn_ * (q * size * 0.5)
	var rings := 7 if fine else 5
	var sides := 16 if fine else 12
	for j in rings:
		var p := lerpf(0.0, PI * 0.66, pow(j / (rings - 1.0), 0.85))
		for i in sides + 1:
			var t := TAU * i / sides + PI / sides
			var here: Vector3 = pos.call(p, t)
			var a: Vector3 = pos.call(p, t + 0.1) - pos.call(p, t - 0.1); var b: Vector3 = pos.call(p + 0.1, t) - pos.call(maxf(p - 0.1, 0.0), t)
			var up := a.cross(b); up = up.normalized() if up.length() > 0.00001 else Vector3.UP
			if up.dot(here - at) < 0.0: up = -up
			v.append(here); n.append(up)
			var light := lerpf(0.5, 1.12, smoothstep(0.0, 1.0, (here.y - at.y) / size.y + 0.5)) * (1.0 + 0.22 * noise.get_noise_3dv(here * 55.0))
			var moss := smoothstep(0.22, 0.42, noise.get_noise_3dv(here * 14.0 + Vector3(50, 0, 0)))
			c.append(tone(col, light).lerp(Color("#7d9a3e", 0.0), moss * 0.55))
	grid(first, rings, sides + 1)
