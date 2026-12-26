class_name FieldFx
extends Node3D
## What is seen for a moment when somebody plants or harvests: seeds that fall, earth that jumps up,
## and crops that hop out of the ground, sparkle and fly to the farmer.

const EARTH: Array[Color] = [Color("#8a5733"), Color("#6d4428"), Color("#a06b42")]
const SEEDS: Array[Color] = [Color("#f6dc8a"), Color("#fff0bd"), Color("#e0b85a")]
const LEAVES: Array[Color] = [Color("#79c043"), Color("#4c9a35"), Color("#a6d85c")]
const GOLD: Array[Color] = [Color("#ffe27a"), Color("#fff7d0"), Color("#ffc23c")]
const MOST_AT_ONCE := 6  # tiles of one big harvest that get the full show

static var running := 0  # for tests
static var _grain: ArrayMesh
static var _look: StandardMaterial3D

var _bits: Array[Dictionary] = []  # what flies by its own weight
var _cloud := MultiMesh.new()
var _time := 0.0
var _lasts := 0.0


## Seeds fall from the hand at `from`, and earth jumps up where they land.
static func plant(parent: Node3D, at: Vector3, from: Vector3) -> void:
	var fx := FieldFx.new()
	fx.position = at
	var hand := (from - at).limit_length(0.6) + Vector3(0, 0.95, 0)
	for i in 10:
		var goal := Vector3(randf_range(-0.3, 0.3), 0.14, randf_range(-0.3, 0.3))
		var flight := randf_range(0.34, 0.44)
		fx._throw(hand, (goal - hand) / flight + Vector3(0, 4.9 * flight, 0), SEEDS.pick_random(), 0.075, i * 0.03, flight)
	fx._burst(16, EARTH, 0.42, 1.5, 2.6, 0.12)
	fx._burst(9, LEAVES, 0.62, 0.9, 2.4, 0.08)
	fx._burst(8, GOLD, 0.66, 0.7, 2.0, 0.06)
	parent.add_child(fx)


## The ripe plant hops out of the ground, and `count` of what it gave fly to the farmer. text rises above it.
static func harvest(parent: Node3D, at: Vector3, plant_mesh: Mesh, item: String, count: int, farmer: Node3D, text := "", wait := 0.0) -> void:
	var fx := FieldFx.new()
	fx.position = at
	fx._burst(14, EARTH, wait + 0.12, 1.6, 3.0, 0.12)
	fx._burst(12, LEAVES, wait + 0.16, 1.4, 3.2, 0.09)
	fx._burst(12, GOLD, wait + 0.3, 1.1, 3.4, 0.07)
	parent.add_child(fx)
	if plant_mesh:
		fx._pull(plant_mesh, wait)
	for i in mini(count, 4):
		fx._fly(item, i, farmer, wait)
	if not text.is_empty():
		fx._tell(text, wait)


func _ready() -> void:
	running += 1
	if _grain == null:
		_grain = MeshKit.new().ball(Vector3.ZERO, Vector3.ONE, Color.WHITE, 7).build()
		_look = StandardMaterial3D.new()
		_look.vertex_color_use_as_albedo = true
		_look.roughness = 0.8
		_look.emission_enabled = true  # stays bright at night
		_look.emission = Color(0.12, 0.1, 0.07)
	_cloud.transform_format = MultiMesh.TRANSFORM_3D
	_cloud.use_colors = true
	_cloud.mesh = _grain
	_cloud.instance_count = _bits.size()
	for i in _bits.size():
		_cloud.set_instance_color(i, _bits[i]["color"])
	var holder := MultiMeshInstance3D.new()
	holder.multimesh = _cloud
	holder.material_override = _look
	holder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.custom_aabb = AABB(Vector3(-2, -0.5, -2), Vector3(4, 4, 4))
	add_child(holder)
	_process(0.0)


func _exit_tree() -> void:
	running -= 1


func _process(delta: float) -> void:
	_time += delta
	for i in _bits.size():
		var bit := _bits[i]
		var t: float = _time - bit["starts"]
		var size: float = bit["size"]
		if t < 0.0 or t > bit["lasts"]:
			size = 0.0
		else:
			size *= minf(1.0, (bit["lasts"] - t) / 0.18)
		var at: Vector3 = bit["from"] + bit["speed"] * t - Vector3(0, 4.9 * t * t, 0)
		at.y = maxf(at.y, 0.1)
		_cloud.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(size, 0.0001)), at))
	if _time > _lasts + 0.1:
		queue_free()


func _throw(from: Vector3, speed: Vector3, color: Color, size: float, starts: float, lasts: float) -> void:
	_bits.append({"from": from, "speed": speed, "color": color, "size": size, "starts": starts, "lasts": lasts})
	_lasts = maxf(_lasts, starts + lasts)


func _burst(count: int, colors: Array[Color], starts: float, wide: float, high: float, size: float) -> void:
	for i in count:
		var turn := TAU * (i + randf()) / count
		var out := Vector3(cos(turn), 0, sin(turn))
		_throw(out * 0.2 + Vector3(0, 0.12, 0), out * wide * randf_range(0.5, 1.0) + Vector3(0, high * randf_range(0.6, 1.0), 0),
				colors[i % colors.size()], size * randf_range(0.7, 1.2), starts + randf() * 0.06, randf_range(0.45, 0.7))


func _pull(mesh: Mesh, wait: float) -> void:
	var one := MeshInstance3D.new()
	one.mesh = mesh
	if not mesh.has_meta("own_wind"):
		one.material_override = MeshKit.windy(0.0, 0.17)
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(one)
	var tween := one.create_tween()
	if wait > 0.0:
		tween.tween_interval(wait)
	tween.tween_property(one, "scale", Vector3(1.15, 0.72, 1.15), 0.12).set_trans(Tween.TRANS_SINE)
	tween.tween_property(one, "scale", Vector3(0.86, 1.28, 0.86), 0.12).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(one, "position:y", 0.55, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(one, "scale", Vector3.ONE * 0.02, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	tween.parallel().tween_property(one, "rotation:y", 2.4, 0.2)
	tween.tween_callback(one.queue_free)


## One of the goods hops up, waits a blink, and swings over to the farmer's hands.
func _fly(item: String, i: int, farmer: Node3D, wait: float) -> void:
	var one := MeshInstance3D.new()
	one.mesh = ProduceModels.mesh(item)
	one.material_override = MeshKit.material()
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	one.scale = Vector3.ONE * 0.01
	one.rotation = Vector3(0.35, randf() * TAU, 0.2 * (i - 1))
	add_child(one)
	var top := Vector3((i - 1) * 0.36, 1.2 + 0.2 * (i % 2), 0.15)
	var starts := wait + 0.26 + i * 0.07
	var tween := one.create_tween()
	tween.tween_interval(starts)
	tween.tween_property(one, "position", top, 0.26).from(Vector3(0, 0.4, 0)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.parallel().tween_property(one, "scale", Vector3.ONE, 0.26).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.parallel().tween_property(one, "rotation:y", one.rotation.y + 2.6, 0.7)
	tween.tween_interval(0.02)
	tween.tween_method(func(t: float) -> void:
		var hands := to_local(farmer.global_position) + Vector3(0, 1.0, 0) if is_instance_valid(farmer) and farmer.is_inside_tree() else top
		one.position = top.lerp(hands, t) + Vector3(0, sin(t * PI) * 0.7, 0)
		one.scale = Vector3.ONE * lerpf(1.0, 0.35, t * t), 0.0, 1.0, 0.34).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(one.queue_free)
	_lasts = maxf(_lasts, starts + 0.8)


func _tell(text: String, wait: float) -> void:
	tell(self, Vector3.ZERO, text, wait)
	_lasts = maxf(_lasts, wait + 1.5)


## Words that rise from a place and fade away.
static func tell(parent: Node3D, at: Vector3, text: String, wait := -0.5) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 80
	label.outline_size = 26
	label.pixel_size = 0.0062
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 6
	label.outline_render_priority = 5
	label.modulate = Color("#fff2b0")
	label.outline_modulate = Color("#6b3d10")
	label.position = at + Vector3(0, 1.5, 0)
	label.visible = false
	parent.add_child(label)
	var tween := label.create_tween()
	tween.tween_interval(wait + 0.5)
	tween.tween_callback(label.show)
	tween.tween_property(label, "position:y", at.y + 2.5, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.3).set_delay(0.6)
	tween.parallel().tween_property(label, "outline_modulate:a", 0.0, 0.3).set_delay(0.6)
	tween.tween_callback(label.queue_free)
