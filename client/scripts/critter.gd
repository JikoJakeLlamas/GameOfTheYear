class_name Critter
extends Node3D
## One animal on screen. Wanders, does small things of its own, and greets the player in its own way.

const NEAR := 5.5
const FAR := 7.5
## idle: now and then. greet: when the player comes close. near: while the player stays.
const HABITS := {
	"llama": {"idle": ["look", "graze", "shake"], "greet": "pronk", "near": ["nuzzle", "look", "shake", "graze", "pronk"], "hurry": 1.0},
	"cow": {"idle": ["graze", "graze", "look", "swish"], "greet": "nod", "near": ["nod", "swish", "look"], "hurry": 1.1},
	"carabao": {"idle": ["graze", "graze", "look", "swish", "swish"], "greet": "nod", "near": ["nod", "swish", "look"], "hurry": 0.8},
	"calf": {"idle": ["look", "graze", "frolic"], "greet": "frolic", "near": ["frolic", "nod", "swish"], "hurry": 2.0},
	"chicken": {"idle": ["peck", "peck", "look"], "greet": "flutter", "near": ["flutter", "peck", "look"], "hurry": 2.2},
	"chick": {"idle": ["peck", "spin", "hops"], "greet": "hops", "near": ["hops", "spin", "peck"], "hurry": 2.4},
	"duck": {"idle": ["dabble", "wiggle", "look"], "greet": "flap", "near": ["wiggle", "flap", "look"], "hurry": 1.6},
	"duckling": {"idle": ["wiggle", "hops", "peck"], "greet": "wiggle", "near": ["hops", "wiggle", "spin"], "hurry": 2.2},
	"goat": {"idle": ["graze", "look", "shake", "rear"], "greet": "rear", "near": ["nuzzle", "nod", "look", "rear"], "hurry": 1.8},
	"kid": {"idle": ["frolic", "look", "graze"], "greet": "frolic", "near": ["frolic", "spin", "nuzzle"], "hurry": 2.6},
	"deer": {"idle": ["graze", "graze", "look", "swish"], "greet": "look", "near": ["look", "nod", "swish"], "hurry": 3.4},
	"rabbit": {"idle": ["sniff", "sniff", "graze", "look", "hops"], "greet": "sniff", "near": ["sniff", "look"], "hurry": 4.2},
	"sheep": {"idle": ["graze", "graze", "look", "shake"], "greet": "hops", "near": ["nod", "nuzzle", "look", "shake"], "hurry": 1.4},
	"lamb": {"idle": ["frolic", "look", "graze", "hops"], "greet": "frolic", "near": ["frolic", "hops", "nuzzle"], "hurry": 2.4},
	"bunny": {"idle": ["sniff", "sniff", "graze", "look", "hops"], "greet": "binky", "near": ["sniff", "binky", "look", "hops"], "hurry": 2.6},
	"baby_bunny": {"idle": ["sniff", "hops", "binky", "look"], "greet": "binky", "near": ["binky", "hops", "spin", "sniff"], "hurry": 3.0},
	"horse": {"idle": ["graze", "graze", "look", "swish", "paw"], "greet": "rear", "near": ["nod", "nuzzle", "paw", "swish", "trot"], "hurry": 2.6},
	"foal": {"idle": ["frolic", "look", "graze", "trot"], "greet": "frolic", "near": ["frolic", "trot", "nuzzle", "swish"], "hurry": 3.2},
	"dog": {"idle": ["look", "sit", "wag", "bow"], "greet": "wag", "near": ["wag", "bow", "sit", "chase", "nuzzle"], "hurry": 2.6},
	"cat": {"idle": ["sit", "groom", "look", "stretch"], "greet": "rub", "near": ["rub", "groom", "sit", "stretch", "pounce"], "hurry": 1.8},
	"pig": {"idle": ["root", "root", "look", "roll"], "greet": "trot", "near": ["root", "look", "roll", "trot"], "hurry": 1.5},
	"piglet": {"idle": ["root", "trot", "look"], "greet": "trot", "near": ["trot", "spin", "root"], "hurry": 2.4},
}
const LENGTHS := {
	"look": 2.4, "graze": 3.6, "shake": 0.8, "pronk": 1.9, "nuzzle": 1.8, "swish": 2.0, "nod": 1.7,
	"frolic": 1.5, "peck": 1.6, "flutter": 1.3, "hops": 1.4, "spin": 0.9,
	"dabble": 2.4, "wiggle": 1.2, "flap": 1.5, "rear": 1.8, "root": 3.0, "roll": 3.2, "trot": 1.6,
	"sniff": 2.2, "sit": 3.4, "wag": 1.8, "bow": 1.8, "chase": 1.7, "groom": 3.0, "stretch": 2.4, "rub": 2.0, "pounce": 1.4,
	"binky": 1.5, "paw": 2.2,
}

## What an animal is called until it is half grown.
const YOUNG := {"cow": "calf", "chicken": "chick", "duck": "duckling", "goat": "kid", "pig": "piglet", "sheep": "lamb", "bunny": "baby_bunny", "horse": "foal"}
## The young that look like small adults. The others have a shape of their own.
const LIKE := {"calf": "cow", "kid": "goat", "piglet": "pig", "lamb": "sheep", "baby_bunny": "bunny", "foal": "horse"}
## How far above the ground hearts appear.
const HEIGHTS := {"chicken": 0.95, "chick": 0.6, "duck": 1.1, "duckling": 0.6, "cow": 2.0, "carabao": 2.0, "goat": 1.75, "pig": 1.2, "dog": 1.15, "cat": 0.95, "sheep": 1.6, "bunny": 1.15, "horse": 2.5}
const ROLL := {"pig": 0.75, "dog": 0.56, "cat": 0.45}  # how high it lies on its back
const WATERLINE := 0.2  # how deep a swimming duck lies

## Where the parts of each animal turn.
const JOINTS := {
	"llama": {"head": Vector3(0, 1.0, 0.36), "legs": [Vector3(-0.19, 0.6, 0.34), Vector3(0.19, 0.6, 0.34), Vector3(-0.19, 0.6, -0.38), Vector3(0.19, 0.6, -0.38)]},
	"cow": {"head": Vector3(0, 1.12, 0.5), "tail": Vector3(0, 1.15, -0.82), "legs": [Vector3(-0.24, 0.66, 0.42), Vector3(0.24, 0.66, 0.42), Vector3(-0.25, 0.66, -0.56), Vector3(0.25, 0.66, -0.56)]},
	"carabao": {"head": Vector3(0, 1.1, 0.55), "tail": Vector3(0, 1.12, -0.86), "legs": [Vector3(-0.27, 0.62, 0.42), Vector3(0.27, 0.62, 0.42), Vector3(-0.28, 0.62, -0.58), Vector3(0.28, 0.62, -0.58)]},
	"chicken": {"head": Vector3(0, 0.52, 0.14), "wing": Vector3(0.2, 0.53, 0.04), "legs": [Vector3(-0.09, 0.24, 0.0), Vector3(0.09, 0.24, 0.0)]},
	"chick": {},
	"duck": {"head": Vector3(0, 0.46, 0.2), "wing": Vector3(0.19, 0.46, 0.05), "legs": [Vector3(-0.1, 0.2, 0.0), Vector3(0.1, 0.2, 0.0)]},
	"duckling": {},
	"goat": {"head": Vector3(0, 0.86, 0.32), "tail": Vector3(0, 0.86, -0.52), "legs": [Vector3(-0.16, 0.5, 0.28), Vector3(0.16, 0.5, 0.28), Vector3(-0.17, 0.5, -0.34), Vector3(0.17, 0.5, -0.34)]},
	"deer": {"head": Vector3(0, 1.02, 0.36), "tail": Vector3(0, 1.04, -0.5), "legs": [Vector3(-0.13, 0.72, 0.28), Vector3(0.13, 0.72, 0.28), Vector3(-0.14, 0.72, -0.34), Vector3(0.14, 0.72, -0.34)]},
	"rabbit": {"head": Vector3(0, 0.27, 0.13)},
	"sheep": {"head": Vector3(0, 0.86, 0.36), "tail": Vector3(0, 0.88, -0.58), "legs": [Vector3(-0.17, 0.46, 0.28), Vector3(0.17, 0.46, 0.28), Vector3(-0.18, 0.46, -0.36), Vector3(0.18, 0.46, -0.36)]},
	"bunny": {"head": Vector3(0, 0.38, 0.2)},
	"horse": {"head": Vector3(0, 1.32, 0.5), "tail": Vector3(0, 1.42, -0.78), "legs": [Vector3(-0.17, 0.96, 0.4), Vector3(0.17, 0.96, 0.4), Vector3(-0.19, 0.96, -0.54), Vector3(0.19, 0.96, -0.54)]},
	"dog": {"head": Vector3(0, 0.68, 0.29), "tail": Vector3(0, 0.6, -0.4), "legs": [Vector3(-0.11, 0.38, 0.2), Vector3(0.11, 0.38, 0.2), Vector3(-0.12, 0.38, -0.28), Vector3(0.12, 0.38, -0.28)]},
	"cat": {"head": Vector3(0, 0.5, 0.23), "tail": Vector3(0, 0.44, -0.32), "legs": [Vector3(-0.08, 0.28, 0.14), Vector3(0.08, 0.28, 0.14), Vector3(-0.09, 0.28, -0.22), Vector3(0.09, 0.28, -0.22)]},
	"pig": {"head": Vector3(0, 0.64, 0.4), "tail": Vector3(0, 0.7, -0.6), "legs": [Vector3(-0.21, 0.36, 0.3), Vector3(0.21, 0.36, 0.3), Vector3(-0.22, 0.36, -0.4), Vector3(0.22, 0.36, -0.4)]},
}

var kind := ""
var coat := ""  # dogs and cats come in several, each with models of its own
var info: Dictionary
var pen: Rect2
var player: Node3D
var follow: Node3D
var heel := Vector3.ZERO  # its own place beside whom it follows
var _trailing := false
var pool := Vector3.ZERO  # water in its pen: middle in x and z, radius in y
var can_stand := Callable()
var action := ""  # what it is doing right now, or empty
var greetings := 0
var quiet := false  # never shows what it needs
var shy := false  # keeps away from the player
var sick := false  # lies down and waits for medicine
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
var _dress := ""  # a horse: its coat and the color of its cloth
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
	var look: String = YOUNG.get(kind, kind) if grown < 0.5 else kind
	_habits = HABITS[look]
	var dress: String = "%s %d" % [info.get("coat", "chestnut"), int(info.get("cloth", 1))] if kind == "horse" else info.get("fur", "")
	if look != _look or dress != _dress:
		_look = look
		_dress = dress
		_build()
	_body.scale = Vector3.ONE * (lerpf(0.8, 1.0, grown) if look in ["chick", "duckling"] else lerpf(0.5 if coat.is_empty() else 0.62, 1.0, grown))
	if not coat.is_empty():
		_head.scale = Vector3.ONE * lerpf(1.28, 1.0, grown)  # puppies and kittens are all head
	var icon := ""
	if not coat.is_empty():
		icon = "" if quiet or now_ms < info["cuddleAt"] else "heart"
	elif grown >= 1.0 and not quiet:
		if info["readyAt"] == null:
			icon = "feed"
		elif now_ms >= info["readyAt"]:
			icon = produce
	var was_sick := sick
	sick = info.get("sickUntil") != null and now_ms < info["sickUntil"]
	if sick:
		action = ""
		icon = "" if quiet else "sick"
	elif was_sick:  # so happy to feel well again
		_start(_habits["greet"])
		call_out(true)
		_show_heart()
	_bubble.visible = not icon.is_empty()
	if _bubble.visible:
		_bubble.texture = load("res://art/%s.png" % icon)
		_bubble.position.y = HEIGHTS.get(kind, 2.3) + (0.8 if coat.is_empty() else 0.3)
		_bubble.pixel_size = 0.0055 if coat.is_empty() else 0.0032


func _process(delta: float) -> void:
	if _body == null:
		return
	_clock += delta
	if sick:
		_goal = position
		_pose(delta, false)
		return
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
		if not shy:
			call_out()
			_show_heart()


## Does something at once, because the player asked.
func perform(what: String) -> void:
	_start(what)
	call_out(true)
	_show_heart()


## Makes its own kind of sound. asked: because of something the player did.
func call_out(asked := false) -> void:
	Sounds.animal(_look, growth(_seen_at), position.distance_to(player.position), asked)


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
	if follow and heel != Vector3.ZERO:
		var spot := follow.position + follow.basis * heel
		if can_stand.is_valid() and not can_stand.call(spot):
			spot = follow.position
		if position.distance_to(spot) > 14.0:
			position = spot
		var away := position.distance_to(spot)
		_trailing = away > (0.3 if _trailing else 1.3)
		_goal = spot if _trailing else position
		return maxf(4.6, follow.speed if follow is Avatar else 0.0) if away > 1.8 else 2.6
	if follow:
		var gap := position.distance_to(follow.position)
		if gap > 14.0:
			# Catches up behind the player, not inside the vehicle.
			var behind := follow.position - follow.basis.z * 2.4
			position = behind if not can_stand.is_valid() or can_stand.call(behind) else follow.position
			gap = position.distance_to(follow.position)
		_goal = follow.position if gap > (2.5 if follow is Avatar and follow.is_riding() else 1.7) else position
		return maxf(4.4, follow.speed if follow is Avatar else 0.0) if gap > 3.0 else 2.4
	if _near and shy:
		var away := position - player.position
		if away.length() > (4.2 if kind == "deer" else 3.2):
			_goal = position
			return 1.0
		_goal = _way_out(away)
		action = ""
		return _habits["hurry"]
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


## The open spot farthest from the player, a little outside its own ground if need be.
func _way_out(away: Vector3) -> Vector3:
	var ground := pen.grow(3.0)
	var best := position
	var most := -INF
	for i in 12:
		var way := away.normalized().rotated(Vector3.UP, i * TAU / 12.0)
		var reach := 0.0
		while reach < 2.4:
			var next := position + way * (reach + 0.4)
			if not ground.has_point(Vector2(next.x, next.z)) or (can_stand.is_valid() and not can_stand.call(next)):
				break
			reach += 0.4
		var spot := position + way * reach
		var gap := spot.distance_to(player.position)
		if reach > 0.0 and gap > most + 0.05:
			most = gap
			best = spot
	return best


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
	var front := 0.0  # more bend for the front legs, and for the back legs
	var back := 0.0
	var paw := 0.0
	if kind == "dog":
		tail += sin(_clock * 13.0) * (0.4 if _near or moved else 0.12)
	var swims := pool.y > 0.0 and Vector2(position.x - pool.x, position.z - pool.z).length() < pool.y
	if moved and swims:
		stride = sin(_phase) * 0.8
		head.x += sin(_phase) * 0.08
	elif moved:
		lift = absf(sin(_phase)) * 0.05
		tilt.z = sin(_phase) * (0.13 if kind == "duck" else 0.04)  # ducks waddle
		stride = sin(_phase) * 0.5
		if kind in ["rabbit", "bunny"]:
			lift = absf(sin(_phase * 0.8)) * 0.16
			tilt = Vector3(-cos(_phase * 0.8 * 2.0) * 0.16, 0, 0)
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
			"sniff":  # up on its hind legs, with a busy nose
				tilt.x = -0.45 * ease_in_out
				lift = 0.03 * ease_in_out
				head.x += (0.25 + sin(t * 26.0) * 0.05) * ease_in_out
				head.y += sin(t * 2.5) * 0.4 * ease_in_out
			"binky":  # happy rabbits leap and twist in the air
				lift = absf(sin(p * PI * 2.0)) * 0.55
				tilt = Vector3(-cos(p * TAU * 2.0) * 0.25, sin(p * TAU) * 0.9, sin(p * TAU * 2.0) * 0.35)
			"paw":  # scrapes the ground with one hoof
				paw = (-0.55 + sin(t * 9.0) * 0.45) * ease_in_out
				head.x += 0.25 * ease_in_out
				tail += sin(t * 6.0) * 0.5 * ease_in_out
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
				if not coat.is_empty():
					lift = absf(sin(p * PI * 2.0)) * 0.14
			"sit", "groom":
				tilt.x = -0.62 * ease_in_out
				lift = -0.045 * ease_in_out * _body.scale.y
				front = 0.62 * ease_in_out
				back = -0.95 * ease_in_out
				head.x += 0.52 * ease_in_out
				if action == "groom":  # washes a paw
					paw = -1.25 * ease_in_out
					head += Vector3(0.3 + sin(t * 9.0) * 0.14, -0.35, 0) * ease_in_out
			"wag":
				tail += sin(t * 24.0) * 0.9 * ease_in_out
				tilt.y = sin(t * 12.0) * 0.12 * ease_in_out
				lift = absf(sin(t * 9.0)) * 0.05 * ease_in_out
			"bow", "stretch":  # front down, tail up
				tilt.x = 0.36 * ease_in_out
				lift = -0.06 * ease_in_out * _body.scale.y
				front = -1.05 * ease_in_out
				back = -0.36 * ease_in_out
				head.x -= 0.4 * ease_in_out
				if action == "bow":
					tail += sin(t * 24.0) * 0.8 * ease_in_out
			"chase":  # its own tail
				tilt.y = smoothstep(0.0, 1.0, p) * TAU * 2.0
				head.y += 0.7 * ease_in_out
				stride = sin(t * 20.0) * 0.5
			"rub":  # leans on whoever is there
				tilt.y = sin(p * TAU) * 0.5
				tilt.z = sin(p * TAU) * 0.2
				head.z += sin(p * TAU) * 0.35
				tail += sin(t * 5.0) * 0.4
			"pounce":
				var leap := clampf((p - 0.45) / 0.4, 0.0, 1.0)
				lift = sin(leap * PI) * 0.3 - 0.05 * (1.0 - smoothstep(0.4, 0.5, p)) * _body.scale.y
				tilt.x = 0.12 - sin(leap * PI) * 0.25
				tail += sin(t * 16.0) * 0.5
			"dabble":  # tail up, head under
				tilt.x = ease_in_out * (0.75 if swims else 0.35)
				head.x += ease_in_out * (0.9 + sin(t * 11.0) * 0.15)
			"wiggle":
				tilt.y = sin(t * 22.0) * 0.22 * ease_in_out
			"flap":  # stands tall and beats its wings
				tilt.x = -0.4 * ease_in_out
				head.x += 0.25 * ease_in_out
				wings = (1.0 + sin(t * 26.0) * 0.7) * ease_in_out
			"rear":  # goats like to stand on two legs
				tilt.x = -0.7 * ease_in_out
				lift = 0.16 * ease_in_out
				head.x += (0.5 + sin(t * 7.0) * 0.12) * ease_in_out
			"root":  # digs with its snout
				tilt.x = 0.1 * ease_in_out
				head += Vector3(0.5 + absf(sin(t * 6.0)) * 0.22, sin(t * 3.0) * 0.3, 0) * ease_in_out
				tail += sin(t * 12.0) * 0.5 * ease_in_out
			"roll":  # on its back in the mud
				tilt.z = ease_in_out * 2.5 + sin(t * 6.0) * 0.2 * ease_in_out
				lift = ROLL.get(kind, 0.75) * ease_in_out * _body.scale.y
				stride = sin(t * 10.0) * 0.5 * ease_in_out
			"trot":
				lift = absf(sin(p * PI * 5.0)) * 0.16
				tilt.y = sin(p * TAU) * 0.6
				stride = sin(t * 16.0) * 0.6 * ease_in_out
				tail += sin(t * 18.0) * 0.8
	if sick:
		head = Vector3(0.5 + sin(_clock * 1.1) * 0.05, 0.25, 0.12)  # breathes slowly, with its head down
		tail = 0.0
		var joints: Array = JOINTS[LIKE.get(_look, _look)].get("legs", [])
		if not joints.is_empty() and not swims:
			lift = -(joints[0] as Vector3).y * 0.68 * _body.scale.y
			stride = -1.35
	if swims:
		lift += sin(_clock * 2.2) * 0.02 - WATERLINE * _body.scale.y * (0.45 if _look == "duckling" else 1.0)
	_body.position.y = lerpf(_body.position.y, lift, minf(1.0, 12.0 * delta)) if kind == "duck" or sick else lift  # into the water and out
	_body.rotation = tilt
	if _head:
		_head.rotation = _head.rotation.lerp(head, minf(1.0, 16.0 * delta))
	if _tail:
		_tail.rotation.z = tail
	for i in _wings.size():
		_wings[i].rotation.z = wings * (1.0 if i == 0 else -1.0) * -1.0
	for i in _legs.size():
		_legs[i].rotation.x = lerpf(_legs[i].rotation.x, stride * (1.0 if sick or i in [0, 3] else -1.0) + (front if i < 2 else back) + (paw if i == 0 else 0.0), minf(1.0, 14.0 * delta))


func _show_heart() -> void:
	var height: float = HEIGHTS.get(_look, HEIGHTS.get(kind, 2.3)) * maxf(_body.scale.y, 0.6)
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
	var shape: String = LIKE.get(_look, _look)
	var joints: Dictionary = JOINTS[shape]
	if not coat.is_empty():
		shape += "_" + coat
	elif kind == "horse":
		shape += "_" + _dress.get_slice(" ", 0)
	_body = _part(shape, Vector3.ZERO)
	add_child(_body)
	if _look == "horse":
		_body.add_child(MeshKit.sculpted("horse_cloth_" + _dress.get_slice(" ", 1)))
	if joints.has("head"):
		_head = _part("kid_head" if _look == "kid" else shape + "_head", joints["head"], _body)
	if joints.has("tail"):
		_tail = _part(shape + "_tail", joints["tail"], _body)
	if joints.has("wing"):
		for side: float in [-1.0, 1.0]:
			var wing := _part(shape + "_wing", joints["wing"], _body)
			if side < 0.0:
				wing.position.x *= -1.0
				(wing.get_child(0) as Node3D).position.x *= -1.0
				(wing.get_child(0) as Node3D).scale.x = -1.0
			_wings.append(wing)
	for at: Vector3 in joints.get("legs", []):
		var leg := _part(shape + "_leg", Vector3(0, at.y, 0), _body)
		leg.position = at
		_legs.append(leg)


## A sculpted part that turns around `joint`.
func _part(called: String, joint: Vector3, parent: Node3D = null) -> Node3D:
	var model := MeshKit.sculpted(called)
	if kind != "horse" and not _dress.is_empty():
		model.mesh = Fur.dyed(model.mesh, called, _dress)
	model.position = -joint
	var turning := Node3D.new()
	turning.position = joint
	turning.add_child(model)
	if parent:
		parent.add_child(turning)
	return turning
