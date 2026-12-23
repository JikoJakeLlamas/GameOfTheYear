class_name Critter
extends Node3D
## One animal on screen. Wanders, does small things of its own, and greets the player in its own way.

const CREAM := Color("#f3e3c4")
const FLUFF := Color("#fff4dd")
const INK := Color("#2a2220")
const NEAR := 5.5
const FAR := 7.5
## idle: now and then. greet: when the player comes close. near: while the player stays.
const HABITS := {
	"llama": {"idle": ["look", "graze", "shake"], "greet": "pronk", "near": ["nuzzle", "look", "shake", "graze", "pronk"], "hurry": 1.0},
	"cow": {"idle": ["graze", "graze", "look", "swish"], "greet": "nod", "near": ["nod", "swish", "look"], "hurry": 1.1},
	"calf": {"idle": ["look", "graze", "frolic"], "greet": "frolic", "near": ["frolic", "nod", "swish"], "hurry": 2.0},
	"chicken": {"idle": ["peck", "peck", "look"], "greet": "flutter", "near": ["flutter", "peck", "look"], "hurry": 2.2},
	"chick": {"idle": ["peck", "spin", "hops"], "greet": "hops", "near": ["hops", "spin", "peck"], "hurry": 2.4},
}
const LENGTHS := {
	"look": 2.4, "graze": 3.6, "shake": 0.8, "pronk": 1.9, "nuzzle": 1.8, "swish": 2.0, "nod": 1.7,
	"frolic": 1.5, "peck": 1.6, "flutter": 1.3, "hops": 1.4, "spin": 0.9,
}

var kind := ""
var info: Dictionary
var pen: Rect2
var player: Node3D
var follow: Node3D
var can_stand := Callable()
var action := ""  # what it is doing right now, or empty
var greetings := 0
var quiet := false  # never shows what it needs
var _body: Node3D
var _head: Node3D
var _tail: Node3D
var _wings: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _bubble: Sprite3D
var _heart: MeshInstance3D
var _goal: Vector3
var _pause := randf_range(0.5, 4.0)
var _phase := randf() * TAU
var _clock := randf() * 100.0
var _action_time := 0.0
var _next_action := randf_range(1.0, 5.0)
var _near := false
var _spot := Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1.6, 1.6))  # keeps greeters from piling up
var _look := ""
var _seen_at := 0.0  # server time of the last refresh
var _habits: Dictionary


func _ready() -> void:
	_bubble = Sprite3D.new()
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.no_depth_test = true
	_bubble.pixel_size = 0.0055
	_bubble.render_priority = 5
	add_child(_bubble)
	_heart = MeshKit.new() \
		.ball(Vector3(-0.08, 0.06, 0), Vector3(0.2, 0.2, 0.1), Color("#f0466a"), 8) \
		.ball(Vector3(0.08, 0.06, 0), Vector3(0.2, 0.2, 0.1), Color("#f0466a"), 8) \
		.prism(Vector3(0, -0.08, 0), Vector3(0.32, 0.22, 0.09), Color("#f0466a"), Vector3(0, 0, PI)).node()
	_heart.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_heart.visible = false
	add_child(_heart)
	_goal = position


## 0 for a newborn, 1 for an adult.
func growth(now_ms: float) -> float:
	return clampf((now_ms - info["bornAt"]) / (info["grownAt"] - info["bornAt"]), 0.0, 1.0)


func refresh(now_ms: float, produce: String) -> void:
	_seen_at = now_ms
	var grown := growth(now_ms)
	var look := "chick" if kind == "chicken" and grown < 0.5 else kind
	_habits = HABITS["calf" if kind == "cow" and grown < 0.5 else look]
	if look != _look:
		_look = look
		_build()
	_body.scale = Vector3.ONE * (lerpf(0.8, 1.0, grown) if look == "chick" else lerpf(0.5, 1.0, grown))
	var icon := ""
	if grown >= 1.0 and not quiet:
		if info["readyAt"] == null:
			icon = "feed"
		elif now_ms >= info["readyAt"]:
			icon = produce
	_bubble.visible = not icon.is_empty()
	if _bubble.visible:
		_bubble.texture = load("res://art/%s.png" % icon)
		_bubble.position.y = {"chicken": 1.75, "cow": 2.7}.get(kind, 3.1)


func _process(delta: float) -> void:
	if _body == null:
		return
	_clock += delta
	_notice_player()
	_choose_action(delta)
	var speed := _choose_goal(delta)
	var moved := false
	if action.is_empty() or (follow and position.distance_to(follow.position) > 3.0):
		moved = _step(speed, delta)
	if moved:
		action = ""
		_phase += delta * (5.0 + speed * 2.0)
	_pose(delta, moved)


func _notice_player() -> void:
	var gap := position.distance_to(player.position)
	if _near and gap > FAR:
		_near = false
	elif not _near and gap < NEAR:
		_near = true
		greetings += 1
		_start(_habits["greet"])
		call_out()
		_show_heart()


## Makes its own kind of sound.
func call_out() -> void:
	Sounds.animal(_look, growth(_seen_at), position.distance_to(player.position))


func _choose_action(delta: float) -> void:
	if not action.is_empty():
		_action_time += delta
		if _action_time >= LENGTHS[action]:
			action = ""
		return
	_next_action -= delta
	if _next_action <= 0.0:
		_start((_habits["near"] if _near else _habits["idle"]).pick_random())


func _start(what: String) -> void:
	action = what
	_action_time = 0.0
	_next_action = randf_range(1.5, 4.5) if _near else randf_range(3.0, 9.0)


## Sets where to go and returns how fast.
func _choose_goal(delta: float) -> float:
	if follow:
		var gap := position.distance_to(follow.position)
		if gap > 14.0:
			position = follow.position
		_goal = follow.position if gap > 1.7 else position
		return 4.4 if gap > 3.0 else 2.4
	if _near:
		# Come to the fence closest to the player.
		var wish := player.position + _spot
		_goal = Vector3(clampf(wish.x, pen.position.x, pen.end.x), 0, clampf(wish.z, pen.position.y, pen.end.y))
		return _habits["hurry"]
	if position.distance_to(_goal) < 0.1:
		_pause -= delta
		if _pause <= 0.0:
			_pause = randf_range(1.0, 6.0)
			var reach := randf_range(0.8, 4.0)
			var angle := randf() * TAU
			_goal = Vector3(clampf(position.x + cos(angle) * reach, pen.position.x, pen.end.x), 0, clampf(position.z + sin(angle) * reach, pen.position.y, pen.end.y))
	return 0.7


func _step(speed: float, delta: float) -> bool:
	var to := _goal - position
	if to.length() < 0.1:
		if _near:
			_turn(player.position - position, 5.0 * delta)
		return false
	var moved := false
	var step := to.normalized() * minf(speed * delta, to.length())
	for part: Vector3 in [Vector3(step.x, 0, 0), Vector3(0, 0, step.z)]:
		if part != Vector3.ZERO and (not can_stand.is_valid() or can_stand.call(position + part)):
			position += part
			moved = true
	_turn(to, 8.0 * delta)
	return moved


func _turn(to: Vector3, amount: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(1.0, amount))


func _pose(delta: float, moved: bool) -> void:
	var lift := 0.0
	var tilt := Vector3.ZERO
	var head := Vector3(sin(_clock * 1.3) * 0.04, sin(_clock * 0.7) * 0.08, 0)
	var tail := sin(_clock * 1.9) * 0.15
	var wings := 0.0
	var stride := 0.0
	if moved:
		lift = absf(sin(_phase)) * 0.05
		tilt.z = sin(_phase) * 0.04
		stride = sin(_phase) * 0.5
		head.x += sin(_phase * 2.0) * (0.12 if kind == "chicken" else 0.04)
	elif not action.is_empty():
		var t := _action_time
		var p: float = t / LENGTHS[action]
		var ease_in_out := smoothstep(0.0, 0.2, p) * (1.0 - smoothstep(0.8, 1.0, p))
		match action:
			"look":
				head.y += sin(p * TAU) * 0.75
			"graze":
				head.x += ease_in_out * (1.45 if kind == "llama" else 0.95) + sin(t * 9.0) * 0.05 * ease_in_out
			"shake":
				head.z += sin(t * 24.0) * 0.3 * ease_in_out
			"nuzzle":
				head += Vector3(0.45, 0, sin(t * 5.0) * 0.3) * ease_in_out
			"pronk":  # llamas really do bounce on stiff legs when happy
				lift = absf(sin(p * PI * 4.0)) * 0.55
				tilt.y = smoothstep(0.1, 0.9, p) * TAU
				head.x -= 0.2 * ease_in_out
			"nod":
				head.x += (-0.2 + sin(t * 8.0) * 0.32) * ease_in_out
				tail += sin(t * 7.0) * 0.5 * ease_in_out
			"swish":
				tail += sin(t * 7.0) * 1.0 * ease_in_out
			"frolic":
				lift = absf(sin(p * PI * 3.0)) * 0.4
				tilt.x = sin(p * PI * 6.0) * 0.28
				tail += sin(t * 14.0) * 0.8
			"peck":
				var dip := absf(sin(t * 8.0)) * ease_in_out
				if _head:
					head.x += dip * 1.5
				tilt.x = dip * (0.3 if _head else 0.7)
			"flutter":
				lift = absf(sin(p * PI * 3.0)) * 0.42
				wings = (0.9 + sin(t * 38.0) * 0.6) * ease_in_out
			"hops":
				lift = absf(sin(p * PI * 6.0)) * 0.24
				tilt.z = sin(p * PI * 6.0) * 0.16
			"spin":
				tilt.y = smoothstep(0.0, 1.0, p) * TAU
	_body.position.y = lift
	_body.rotation = tilt
	if _head:
		_head.rotation = _head.rotation.lerp(head, minf(1.0, 16.0 * delta))
	if _tail:
		_tail.rotation.z = tail
	for i in _wings.size():
		_wings[i].rotation.z = wings * (1.0 if i == 0 else -1.0) * -1.0
	for i in _legs.size():
		_legs[i].rotation.x = lerpf(_legs[i].rotation.x, stride * (1.0 if i in [0, 3] else -1.0), minf(1.0, 14.0 * delta))


func _show_heart() -> void:
	var height: float = {"chicken": 0.95, "chick": 0.6, "cow": 2.0}.get(_look, 2.3) * maxf(_body.scale.y, 0.6)
	_heart.visible = true
	_heart.position = Vector3(0, height, 0)
	_heart.scale = Vector3.ONE * 0.1
	var tween := create_tween()
	tween.tween_property(_heart, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_heart, "position:y", height + 0.7, 1.4)
	tween.tween_property(_heart, "scale", Vector3.ONE * 0.01, 0.2)
	tween.tween_callback(_heart.hide)


func _build() -> void:
	if _body:
		remove_child(_body)
		_body.queue_free()
	_legs.clear()
	_wings.clear()
	_head = null
	_tail = null
	var body := MeshKit.new()
	var head := MeshKit.new()
	match _look:
		"chick":
			_chick(body)
			_body = body.node()
		"chicken":
			_chicken(body, head)
			_body = body.node()
			_head = head.part(Vector3(0, 0.52, 0.16))
			for side: float in [-1.0, 1.0]:
				var feathers := MeshKit.new().ball(Vector3(side * 0.23, 0.42, 0.0), Vector3(0.1, 0.24, 0.32), Color("#fbf6ea").darkened(0.05), 8)
				for i in 4:
					feathers.leaf(Vector3(side * 0.27, 0.5 - i * 0.05, -0.02), Vector3(side * 0.02, -0.1 - i * 0.015, -0.26 + i * 0.03), 0.11, Color("#fbf6ea").darkened(0.05 + 0.05 * (i % 2)))
				var wing := feathers.part(Vector3(side * 0.2, 0.5, -0.04))
				_body.add_child(wing)
				_wings.append(wing)
		"cow":
			_cow(body, head)
			_body = body.node()
			_head = head.part(Vector3(0, 1.12, 0.55))
			_tail = MeshKit.new() \
				.box(Vector3(0, 0.85, -0.88), Vector3(0.05, 0.65, 0.05), Color("#faf5ec")) \
				.ball(Vector3(0, 0.52, -0.9), Vector3(0.13, 0.2, 0.13), Color("#33302f"), 6).part(Vector3(0, 1.15, -0.86))
		_:
			_llama(body, head)
			_body = body.node()
			_head = head.part(Vector3(0, 1.0, 0.4))
			for z: float in [0.36, -0.36]:
				for x: float in [-0.2, 0.2]:
					var leg := MeshKit.new() \
						.tube(Vector3(0, -0.11, 0), 0.08, 0.14, 0.72, CREAM) \
						.box(Vector3(0, -0.5, 0.02), Vector3(0.16, 0.1, 0.2), Color("#6d5140")).node()
					leg.position = Vector3(x, 0.55, z)
					_body.add_child(leg)
					_legs.append(leg)
	add_child(_body)
	for piece in [_head, _tail]:
		if piece:
			_body.add_child(piece)


func _eyes(kit: MeshKit, at: Vector3, apart: float, size: float) -> void:
	for side: float in [-1.0, 1.0]:
		kit.ball(at + Vector3(side * apart, 0, 0), Vector3.ONE * size, INK, 7)
		kit.ball(at + Vector3(side * apart + size * 0.15, size * 0.25, size * 0.4), Vector3.ONE * size * 0.35, Color.WHITE, 5)


func _chick(kit: MeshKit) -> void:
	var yellow := Color("#ffd84a")
	kit.ball(Vector3(0, 0.2, 0), Vector3(0.28, 0.26, 0.3), yellow, 8)
	kit.ball(Vector3(0, 0.38, 0.08), Vector3.ONE * 0.21, yellow, 8)
	kit.ball(Vector3(0, 0.37, 0.19), Vector3(0.06, 0.05, 0.1), Color("#f08a24"), 5)
	_eyes(kit, Vector3(0, 0.41, 0.16), 0.07, 0.04)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(side * 0.06, 0.04, 0.02), Vector3(0.03, 0.09, 0.07), Color("#f08a24"))
		kit.leaf(Vector3(side * 0.12, 0.24, 0.05), Vector3(side * 0.07, 0.0, -0.17), 0.13, yellow.darkened(0.08))
		kit.ball(Vector3(side * 0.09, 0.355, 0.155), Vector3(0.05, 0.035, 0.03), Color("#ff9d6b"), 5)
	for i in 3:
		kit.leaf(Vector3(0, 0.47, 0.07), Vector3((i - 1) * 0.05, 0.09, -0.03), 0.04, yellow.lightened(0.2))
	kit.leaf(Vector3(0, 0.22, -0.13), Vector3(0, 0.08, -0.09), 0.1, yellow.darkened(0.06))


func _chicken(kit: MeshKit, head: MeshKit) -> void:
	var white := Color("#fbf6ea")
	kit.ball(Vector3(0, 0.38, 0), Vector3(0.46, 0.44, 0.58), white, 9)
	kit.ball(Vector3(0, 0.52, -0.24), Vector3(0.2, 0.32, 0.22), white.darkened(0.04), 7)
	for i in 7:
		var fan := (i - 3) * 0.24
		kit.leaf(Vector3(0, 0.5, -0.26), Vector3(sin(fan) * 0.26, 0.3 - absf(fan) * 0.1, -0.16), 0.13, white.darkened(0.05 if i % 2 else 0.14))
	for i in 9:
		var turn := i * 0.7 - 0.4
		kit.leaf(Vector3(cos(turn) * 0.17, 0.42, sin(turn) * 0.22), Vector3(cos(turn) * 0.07, -0.12, sin(turn) * 0.07), 0.11, white.darkened(0.04))
	head.ball(Vector3(0, 0.66, 0.2), Vector3(0.24, 0.34, 0.24), white, 8)
	for i in 3:
		head.ball(Vector3(0, 0.85 - absf(i - 1) * 0.03, 0.12 + i * 0.08), Vector3(0.06, 0.13, 0.1), Color("#dd2f28"), 5)
	head.ball(Vector3(0, 0.67, 0.36), Vector3(0.08, 0.07, 0.15), Color("#f2a02e"), 5)
	head.ball(Vector3(0, 0.56, 0.32), Vector3(0.08, 0.13, 0.07), Color("#dd2f28"), 5)
	_eyes(head, Vector3(0, 0.73, 0.29), 0.08, 0.05)
	for side: float in [-0.1, 0.1]:
		kit.box(Vector3(side, 0.1, 0), Vector3(0.04, 0.2, 0.04), Color("#f2a02e"))
		for toe: float in [-0.5, 0.0, 0.5]:
			kit.box(Vector3(side + sin(toe) * 0.06, 0.02, 0.06), Vector3(0.03, 0.03, 0.14), Color("#f2a02e"), Vector3(0, toe, 0))


func _cow(kit: MeshKit, head: MeshKit) -> void:
	var white := Color("#faf5ec")
	var black := Color("#33302f")
	kit.ball(Vector3(0, 0.92, -0.08), Vector3(0.86, 0.84, 1.55), white, 12)
	for patch: Array in [[Vector3(0.3, 1.08, 0.2), Vector3(0.3, 0.42, 0.5)], [Vector3(-0.32, 1.0, -0.3), Vector3(0.26, 0.5, 0.55)], [Vector3(0.12, 1.26, -0.36), Vector3(0.5, 0.18, 0.5)], [Vector3(-0.2, 1.24, 0.3), Vector3(0.36, 0.18, 0.36)]]:
		kit.ball(patch[0], patch[1], black, 8)
	kit.ball(Vector3(0, 0.55, -0.4), Vector3(0.38, 0.26, 0.38), Color("#f2a9a2"), 9)
	for x: float in [-0.08, 0.08]:
		for z: float in [-0.48, -0.32]:
			kit.capsule(Vector3(x, 0.42, z), 0.028, 0.11, Color("#e88f88"), Vector3.ZERO, 6)
	for x: float in [-0.27, 0.27]:
		for z: float in [0.42, -0.55]:
			kit.tube(Vector3(x, 0.46, z), 0.1, 0.15, 0.84, white)
			kit.tube(Vector3(x, 0.05, z), 0.11, 0.11, 0.12, black)
	head.ball(Vector3(0, 1.28, 0.78), Vector3(0.5, 0.54, 0.52), white, 10)
	for side: float in [-1.0, 1.0]:
		head.ball(Vector3(side * 0.17, 1.34, 0.86), Vector3(0.22, 0.32, 0.34), black, 7)
		head.ball(Vector3(side * 0.17, 1.37, 1.01), Vector3.ONE * 0.1, Color.WHITE, 6)
		head.ball(Vector3(side * 0.17, 1.37, 1.05), Vector3.ONE * 0.06, INK, 6)
		head.ball(Vector3(side * 0.36, 1.36, 0.7), Vector3(0.3, 0.15, 0.1), black, 6)
		head.tube(Vector3(side * 0.16, 1.6, 0.7), 0.05, 0.015, 0.2, Color("#d9c39a"))
	head.ball(Vector3(0, 1.13, 1.03), Vector3(0.38, 0.27, 0.24), Color("#f4aaa4"), 8)
	_eyes(head, Vector3(0, 1.15, 1.14), 0.08, 0.045)
	# A bell on a red collar, nostrils, a tuft of hair and a yellow ear tag.
	head.ring(Vector3(0, 1.06, 0.66), 0.23, 0.035, Color("#c4402c"), Vector3(0.7, 0, 0))
	head.tube(Vector3(0, 0.9, 0.86), 0.1, 0.05, 0.15, Color("#eab93c"))
	head.ball(Vector3(0, 0.82, 0.86), Vector3.ONE * 0.06, Color("#a87a1e"), 6)
	for i in 5:
		head.leaf(Vector3(-0.06 + i * 0.03, 1.55, 0.78), Vector3((i - 2) * 0.05, -0.04 + 0.03 * (i % 2), 0.2), 0.09, white.darkened(0.06))
	head.box(Vector3(0.47, 1.31, 0.74), Vector3(0.09, 0.1, 0.02), Color("#ffd23c"))
	head.box(Vector3(0, 1.05, 1.13), Vector3(0.14, 0.018, 0.02), Color("#b5605c"))


static func stripes_of(i: int) -> Color:
	return [Color("#cf3b32"), Color("#2f8f9b"), Color("#ffc84a")][i % 3]


func _llama(kit: MeshKit, head: MeshKit) -> void:
	kit.ball(Vector3(0, 0.82, -0.05), Vector3(0.74, 0.7, 1.12), CREAM, 11)
	for i in 10:
		var angle := TAU * i / 10.0
		kit.ball(Vector3(cos(angle) * 0.27, 0.95 + 0.06 * (i % 2), sin(angle) * 0.42 - 0.05), Vector3.ONE * 0.36, FLUFF if i % 2 else CREAM, 7)
	kit.ball(Vector3(0, 0.98, -0.62), Vector3(0.24, 0.24, 0.26), FLUFF, 8)
	for i in 6:
		kit.leaf(Vector3(0, 1.0, -0.66), Vector3(cos(i * 1.05) * 0.1, sin(i * 1.05) * 0.1, -0.14), 0.1, FLUFF.darkened(0.04 * (i % 2)))
	for i in 34:
		var turn := i * 2.39996
		var y := lerpf(0.75, -0.55, i / 33.0)
		var flat := sqrt(1.0 - y * y)
		kit.leaf(Vector3(cos(turn) * flat * 0.4, 0.86 + y * 0.36, sin(turn) * flat * 0.58 - 0.05), Vector3(cos(turn) * 0.05, -0.13, sin(turn) * 0.05), 0.14, (FLUFF if i % 3 else CREAM).darkened(0.05 * (i % 2)))
	# A woven blanket with stripes and tassels, following the round of the back.
	var stripes: Array[Color] = [Color("#cf3b32"), Color("#ffc84a"), Color("#2f8f9b"), Color("#ffc84a"), Color("#cf3b32")]
	for i in 5:
		for k in 7:
			var over := (k - 3) * 0.34
			kit.box(Vector3(sin(over) * 0.475, 0.86 + cos(over) * 0.41, -0.27 + i * 0.1), Vector3(0.165, 0.05, 0.1), stripes[i] if k != 3 or i != 2 else Color("#fff4dd"), Vector3(0, 0, -over))
		for side: float in [-1.0, 1.0]:
			kit.ball(Vector3(side * 0.44, 0.63, -0.27 + i * 0.1), Vector3(0.055, 0.12, 0.055), stripes[(i + 1) % 5], 5)
	for i in 4:
		head.ball(Vector3(0, 1.1 + i * 0.19, 0.44 + i * 0.035), Vector3(0.4 - i * 0.02, 0.36, 0.4 - i * 0.02), CREAM if i % 2 else FLUFF, 8)
	head.tube(Vector3(0, 1.2, 0.46), 0.24, 0.21, 0.11, Color("#cf3b32"))
	for i in 7:
		var turn := lerpf(-1.3, 1.3, i / 6.0)
		head.ball(Vector3(sin(turn) * 0.25, 1.12 - cos(turn) * 0.03, 0.46 + cos(turn) * 0.24), Vector3.ONE * 0.085, stripes_of(i), 6)
	head.ball(Vector3(0, 1.03, 0.72), Vector3.ONE * 0.11, Color("#f0c14b"), 8)
	for i in 18:
		var turn := i * 2.39996
		head.leaf(Vector3(cos(turn) * 0.18, 1.72 - i * 0.03, 0.55 - i * 0.004 + sin(turn) * 0.18), Vector3(cos(turn) * 0.05, -0.12, sin(turn) * 0.05), 0.12, FLUFF.darkened(0.05 * (i % 2)))
	for side: float in [-1.0, 1.0]:
		head.box(Vector3(side * 0.03, 1.7, 0.975), Vector3(0.06, 0.016, 0.02), Color("#8a5f49"), Vector3(0, 0, side * 0.4))
	head.ball(Vector3(0, 1.82, 0.6), Vector3(0.42, 0.42, 0.46), CREAM, 10)
	head.ball(Vector3(0, 1.74, 0.84), Vector3(0.25, 0.21, 0.28), FLUFF, 8)
	head.ball(Vector3(0, 1.8, 0.97), Vector3(0.11, 0.07, 0.06), Color("#8a5f49"), 6)
	for i in 5:
		head.ball(Vector3(-0.12 + i * 0.06, 2.03, 0.6 + 0.05 * (i % 2)), Vector3.ONE * 0.18, FLUFF, 7)
		head.leaf(Vector3(-0.12 + i * 0.06, 2.1, 0.62), Vector3((i - 2) * 0.05, 0.0 + 0.03 * (i % 2), 0.17), 0.1, FLUFF)
	for side: float in [-1.0, 1.0]:
		head.ball(Vector3(side * 0.16, 2.14, 0.5), Vector3(0.11, 0.36, 0.09), CREAM, 7)
		head.ball(Vector3(side * 0.16, 2.14, 0.535), Vector3(0.06, 0.25, 0.05), Color("#eba79b"), 6)
		head.ball(Vector3(side * 0.14, 1.87, 0.79), Vector3(0.09, 0.11, 0.06), INK, 7)
		head.ball(Vector3(side * 0.13, 1.9, 0.82), Vector3.ONE * 0.03, Color.WHITE, 5)
		head.ball(Vector3(side * 0.18, 1.76, 0.77), Vector3(0.08, 0.05, 0.04), Color("#f4b3a6"), 6)
