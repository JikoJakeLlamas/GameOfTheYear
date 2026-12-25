class_name Critter
extends Node3D
## One animal on screen. Wanders, does small things of its own, and greets the player in its own way.

const Flight := preload("flight.gd")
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
	"bird": {"idle": ["look", "look", "preen", "peck", "flap", "bob"], "greet": "bob", "near": ["look", "bob", "preen", "cuddle"], "hurry": 1.0},
	"pig": {"idle": ["root", "root", "look", "roll"], "greet": "trot", "near": ["root", "look", "roll", "trot"], "hurry": 1.5},
	"piglet": {"idle": ["root", "trot", "look"], "greet": "trot", "near": ["trot", "spin", "root"], "hurry": 2.4},
}
const LENGTHS := {
	"look": 2.4, "graze": 3.6, "shake": 0.8, "pronk": 1.9, "nuzzle": 1.8, "swish": 2.0, "nod": 1.7,
	"frolic": 1.5, "peck": 1.6, "flutter": 1.3, "hops": 1.4, "spin": 0.9,
	"dabble": 2.4, "wiggle": 1.2, "flap": 1.5, "rear": 1.8, "root": 3.0, "roll": 3.2, "trot": 1.6,
	"sniff": 2.2, "sit": 3.4, "wag": 1.8, "bow": 1.8, "chase": 1.7, "groom": 3.0, "stretch": 2.4, "rub": 2.0, "pounce": 1.4,
	"binky": 1.5, "paw": 2.2,
	"preen": 3.2, "bob": 1.8, "puff": 3.4, "twirl": 1.3, "loop": 1.9, "cuddle": 2.4, "kush": 4.2, "dust": 4.0,
}

## What some pets do instead of what the others do, when the player asks for a trick or cuddles them.
const OWN_WAY := {
	"bird": {"wag": "cuddle", "sit": "puff", "spin": "twirl", "roll": "loop"},
	"llama": {"wag": "nuzzle", "sit": "kush", "roll": "dust"},
}

## What an animal is called until it is half grown.
const YOUNG := {"cow": "calf", "chicken": "chick", "duck": "duckling", "goat": "kid", "pig": "piglet", "sheep": "lamb", "bunny": "baby_bunny", "horse": "foal"}
## The young that look like small adults. The others have a shape of their own.
const LIKE := {"calf": "cow", "kid": "goat", "piglet": "pig", "lamb": "sheep", "baby_bunny": "bunny", "foal": "horse"}
## How far above the ground hearts appear.
const HEIGHTS := {"chicken": 0.95, "chick": 0.6, "duck": 1.1, "duckling": 0.6, "cow": 2.0, "carabao": 2.0, "goat": 1.75, "pig": 1.2, "dog": 1.15, "cat": 0.95, "sheep": 1.6, "bunny": 1.15, "horse": 2.5, "bird": 1.1,
	"dog_golden": 1.3, "dog_husky": 1.35, "dog_corgi": 1.2, "dog_dalmatian": 1.35, "cat_siamese": 1.2, "cat_mainecoon": 1.3, "cat_bengal": 1.05, "llama_brown": 2.4, "llama_white": 2.4}
const ROLL := {"pig": 0.75, "dog": 0.56, "cat": 0.45, "dog_golden": 0.7, "dog_husky": 0.67, "dog_corgi": 0.5, "dog_dalmatian": 0.7, "dog_shihtzu": 0.53,
	"cat_persian": 0.5, "cat_siamese": 0.48, "cat_mainecoon": 0.6, "cat_bengal": 0.48}  # how high it lies on its back
const SQUAT := 0.055  # birds sit lower than they were sculpted, on short legs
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
	# The premium breeds of tools/art/make_premium_pets.gd have shapes of their own.
	"dog_shihtzu": {"head": Vector3(0, 0.56, 0.28), "tail": Vector3(0, 0.5, -0.32), "legs": [Vector3(-0.1, 0.24, 0.2), Vector3(0.1, 0.24, 0.2), Vector3(-0.1, 0.24, -0.26), Vector3(0.1, 0.24, -0.26)]},
	"dog_golden": {"head": Vector3(0, 0.8, 0.34), "tail": Vector3(0, 0.68, -0.46), "legs": [Vector3(-0.13, 0.46, 0.22), Vector3(0.13, 0.46, 0.22), Vector3(-0.14, 0.46, -0.34), Vector3(0.14, 0.46, -0.34)]},
	"dog_husky": {"head": Vector3(0, 0.74, 0.29), "tail": Vector3(0, 0.64, -0.42), "legs": [Vector3(-0.13, 0.42, 0.21), Vector3(0.13, 0.42, 0.21), Vector3(-0.14, 0.42, -0.31), Vector3(0.14, 0.42, -0.31)]},
	"dog_corgi": {"head": Vector3(0, 0.54, 0.39), "tail": Vector3(0, 0.45, -0.5), "legs": [Vector3(-0.12, 0.2, 0.28), Vector3(0.12, 0.2, 0.28), Vector3(-0.12, 0.2, -0.38), Vector3(0.12, 0.2, -0.38)]},
	"dog_dalmatian": {"head": Vector3(0, 0.88, 0.33), "tail": Vector3(0, 0.76, -0.42), "legs": [Vector3(-0.1, 0.52, 0.22), Vector3(0.1, 0.52, 0.22), Vector3(-0.105, 0.52, -0.32), Vector3(0.105, 0.52, -0.32)]},
	"cat_persian": {"head": Vector3(0, 0.5, 0.22), "tail": Vector3(0, 0.42, -0.3), "legs": [Vector3(-0.1, 0.22, 0.14), Vector3(0.1, 0.22, 0.14), Vector3(-0.11, 0.22, -0.22), Vector3(0.11, 0.22, -0.22)]},
	"cat_siamese": {"head": Vector3(0, 0.68, 0.25), "tail": Vector3(0, 0.52, -0.35), "legs": [Vector3(-0.065, 0.36, 0.14), Vector3(0.065, 0.36, 0.14), Vector3(-0.072, 0.36, -0.25), Vector3(0.072, 0.36, -0.25)]},
	"cat_mainecoon": {"head": Vector3(0, 0.66, 0.28), "tail": Vector3(0, 0.55, -0.42), "legs": [Vector3(-0.115, 0.36, 0.19), Vector3(0.115, 0.36, 0.19), Vector3(-0.125, 0.36, -0.32), Vector3(0.125, 0.36, -0.32)]},
	"cat_bengal": {"head": Vector3(0, 0.6, 0.27), "tail": Vector3(0, 0.51, -0.39), "legs": [Vector3(-0.082, 0.34, 0.16), Vector3(0.082, 0.34, 0.16), Vector3(-0.09, 0.34, -0.28), Vector3(0.09, 0.34, -0.28)]},
	"bird_parrot": {"head": Vector3(0, 0.52, 0.06), "tail": Vector3(0, 0.24, -0.1), "wing": Vector3(0.1, 0.45, 0.0), "legs": [Vector3(-0.06, 0.17, 0), Vector3(0.06, 0.17, 0)]},
	"bird_owl": {"head": Vector3(0, 0.52, 0.0), "tail": Vector3(0, 0.22, -0.11), "wing": Vector3(0.13, 0.43, -0.02), "legs": [Vector3(-0.075, 0.15, 0), Vector3(0.075, 0.15, 0)]},
	"bird_cockatoo": {"head": Vector3(0, 0.52, 0.05), "tail": Vector3(0, 0.24, -0.1), "wing": Vector3(0.11, 0.45, -0.01), "crest": Vector3(0, 0.72, 0.1), "legs": [Vector3(-0.065, 0.17, 0), Vector3(0.065, 0.17, 0)]},
	"pig": {"head": Vector3(0, 0.64, 0.4), "tail": Vector3(0, 0.7, -0.6), "legs": [Vector3(-0.21, 0.36, 0.3), Vector3(0.21, 0.36, 0.3), Vector3(-0.22, 0.36, -0.4), Vector3(0.22, 0.36, -0.4)]},
}

var kind := ""
var coat := ""  # pets come in several, each with models of its own. Farm animals have none
var info: Dictionary
var pen: Rect2
var player: Node3D
var follow: Node3D
var heel := Vector3.ZERO  # its own place beside whom it follows
var _trailing := false
var sky := Rect2()  # a bird flies over this ground, or not at all
var perches: Array[Vector3] = []  # where a bird likes to sit
var night := false
var flight: Flight  # only birds have it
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
var _fold: Node3D  # both wings of a bird, closed
var _crest: Node3D
var _lids: Node3D
var _small := 1.0  # draws itself in to fit on a shoulder
var _open := 0.0  # how far a bird's wings are open
var _shade: MeshInstance3D  # the shadow under a bird in the air
var _wanted := ""  # what a bird does as soon as it has landed
static var _shade_look: StandardMaterial3D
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
var _sit_lift := -0.045  # how far the body moves up or down when it sits
var _sit_lean := 0.62  # and how far it leans back, less with short legs
var _size := 1.0  # as grown as it is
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
	if kind == "bird":
		_body.scale = Vector3.ONE * lerpf(0.85, 1.2, grown)  # a little larger than life, to be seen in the sky
	_size = _body.scale.x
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
		_bubble.position.y = tall() + (0.8 if coat.is_empty() else 0.3)
		_bubble.pixel_size = 0.0055 if coat.is_empty() else 0.0032


## How high it is when grown.
func tall() -> float:
	return HEIGHTS.get(kind + "_" + coat, HEIGHTS.get(kind, 2.3))


func _process(delta: float) -> void:
	if _body == null:
		return
	_clock += delta
	if flight:
		if not flight.is_flying():
			_notice_player()
		_choose_action(delta)
		flight.move(delta)
		_pose_bird(delta)
		return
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
	what = OWN_WAY.get(kind, {}).get(what, what)
	if flight and flight.is_flying() and what != "loop":
		_wanted = what  # comes down first
		flight.come_down(player.position)
	else:
		_start(what)
	call_out(true)
	_show_heart()


## Makes its own kind of sound. asked: because of something the player did.
func call_out(asked := false) -> void:
	var voice: String = {"parrot": "chick", "cockatoo": "duckling", "owl": "llama"}[coat] if kind == "bird" else _look
	Sounds.animal(voice, growth(_seen_at), position.distance_to(player.position), asked)


func _choose_action(delta: float) -> void:
	if not action.is_empty():
		_action_time += delta
		if _action_time >= LENGTHS[action]:
			action = ""
		return
	_next_action -= delta
	if _next_action <= 0.0:
		if flight and (flight.is_flying() or flight.is_sleepy()):
			_next_action = 2.0
			return
		_start((_habits["near"] if _near else _habits["idle"]).pick_random())


## A bird has just landed.
func settled() -> void:
	if not _wanted.is_empty():
		_start(_wanted)
		_wanted = ""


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
			"kush":  # llamas rest with their legs folded under them
				lift = -0.4 * ease_in_out * _body.scale.y
				front = -1.5 * ease_in_out
				back = 1.5 * ease_in_out
				head.x -= 0.1 * ease_in_out
			"dust":  # and roll from side to side in the dust, with their heads up
				lift = -0.4 * ease_in_out * _body.scale.y + absf(sin(t * 3.0)) * 0.1 * ease_in_out
				tilt.z = sin(t * 3.0) * 0.55 * ease_in_out
				head.z -= tilt.z * 0.9
				front = (-1.4 + sin(t * 9.0) * 0.4) * ease_in_out
				back = (1.4 + sin(t * 9.0 + 1.0) * 0.4) * ease_in_out
			"sit", "groom":
				tilt.x = -_sit_lean * ease_in_out
				lift = _sit_lift * ease_in_out * _body.scale.y
				front = _sit_lean * ease_in_out
				back = -(_sit_lean + 0.33) * ease_in_out
				head.x += _sit_lean * 0.84 * ease_in_out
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
				lift = ROLL.get(kind + "_" + coat, ROLL.get(kind, 0.75)) * ease_in_out * _body.scale.y
				stride = sin(t * 10.0) * 0.5 * ease_in_out
				if not coat.is_empty():
					head.x += 0.9 * ease_in_out  # keeps its head off the ground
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


## A bird sits upright and lies flat in the air, so its own numbers say how.
func _pose_bird(delta: float) -> void:
	var up := flight.up
	var turn := Vector3.ZERO  # around the way it looks, and so on
	var lift := 0.0
	var lean := sin(_clock * 1.6) * 0.02
	var head := Vector3(sin(_clock * 1.3) * 0.05, sin(_clock * 0.7) * 0.25, 0)
	var spread := 1.0 if flight.is_flying() else 0.0
	var beat := flight.beat
	var crest := 0.15 if _near else 0.0
	var plump := 1.0
	var tail := 0.0
	var asleep := not flight.is_flying() and flight.is_sleepy() and action.is_empty() and not _near
	if asleep:
		head = Vector3(0.28 + sin(_clock * 1.1) * 0.03, 0, 0)
		plump = 1.05 + sin(_clock * 1.1) * 0.012
	if not action.is_empty():
		var t := _action_time
		var p: float = t / LENGTHS[action]
		var ease_in_out := smoothstep(0.0, 0.18, p) * (1.0 - smoothstep(0.82, 1.0, p))
		match action:
			"look":
				head.y += sin(p * TAU) * (1.7 if coat == "owl" else 0.8)
				head.z += sin(p * TAU * 2.0) * 0.25
			"preen":  # combs the feathers of one wing
				head += Vector3(0.5 + sin(t * 13.0) * 0.12, 1.5, 0.35) * ease_in_out
				spread = 0.22 * ease_in_out
				turn.z = -0.1 * ease_in_out
			"peck":
				lean += absf(sin(t * 7.0)) * 0.7 * ease_in_out
				head.x += absf(sin(t * 7.0)) * 0.6 * ease_in_out
				tail = -0.3 * ease_in_out
			"flap":
				spread = ease_in_out
				beat = ease_in_out
				crest = ease_in_out
			"bob":  # dances with its crest up
				lift = absf(sin(t * 9.0)) * 0.05 * ease_in_out
				head += Vector3(sin(t * 9.0) * 0.4, sin(t * 4.5) * 0.4, sin(t * 4.5) * 0.3) * ease_in_out
				turn.z = sin(t * 4.5) * 0.16 * ease_in_out
				crest = ease_in_out
			"cuddle":  # leans over and closes its eyes
				head += Vector3(0.25, 0, 0.6) * ease_in_out
				turn.z = -0.14 * ease_in_out
				plump = 1.0 + 0.1 * ease_in_out
				crest = 0.6 * ease_in_out
			"puff":  # a ball of feathers
				plump = 1.0 + (0.2 + sin(t * 20.0) * 0.012) * ease_in_out
				lift = -0.05 * ease_in_out
				head.x += 0.1 * ease_in_out
				crest = ease_in_out
			"twirl":
				turn.y = smoothstep(0.0, 1.0, p) * TAU
				lift = absf(sin(p * PI * 2.0)) * 0.14
				spread = 0.9 * ease_in_out
				beat = 0.4 * ease_in_out
				crest = ease_in_out
			"loop":  # up, once around itself, and back
				up = maxf(up, ease_in_out)
				if not flight.is_flying():
					lift = sin(smoothstep(0.0, 1.0, p) * PI) * 1.1
				turn.z = smoothstep(0.25, 0.75, p) * TAU
				spread = 1.0
				beat = 1.0
				crest = 1.0
	_open = move_toward(_open, spread, delta * 7.0)
	var pitch := lean + up * (1.2 - flight.climb * 0.16)
	var basis_now := Basis(Vector3.UP, turn.y) * Basis(Vector3.BACK, flight.bank + turn.z) * Basis(Vector3.RIGHT, pitch)
	var wave := sin(_clock * (12.0 if coat == "owl" else 18.0))
	# On its feet it turns around them, in the air around its middle.
	var middle := Vector3(0, 0.36 * _size * minf(1.0, up * 2.0), 0)
	_small = move_toward(_small, 0.58 if flight.on_shoulder and position.distance_to(follow.position) < 2.6 else 1.0, delta * 0.7)
	_body.basis = basis_now * Basis.from_scale(Vector3.ONE * _size * _small * plump)
	_body.position = middle - basis_now * middle + Vector3(0, lift - SQUAT * _size * _small - wave * beat * up * 0.03, 0)
	_head.rotation = _head.rotation.lerp(head * (1.0 - up * 0.6) + Vector3(-pitch * 0.82, 0, 0), minf(1.0, 12.0 * delta))
	_tail.rotation.x = lerpf(_tail.rotation.x, tail - up * 0.12 + flight.climb * 0.08, minf(1.0, 8.0 * delta))
	if _crest:
		_crest.rotation.x = lerpf(_crest.rotation.x, lerpf(-0.95, 0.1, crest), minf(1.0, 10.0 * delta))
	if _lids:
		_lids.visible = asleep or action in ["cuddle", "puff"] or fposmod(_clock, 4.3) < 0.12
	_fold.visible = _open < 0.55
	for i in _wings.size():
		_wings[i].visible = _open >= 0.12
		_wings[i].scale = Vector3(lerpf(0.3, 1.0, _open), lerpf(0.75, 1.0, _open), 1.0)
		_wings[i].rotation.y = (wave * 0.75 * beat + 0.12 + 0.1 * (1.0 - beat)) * (-1.0 if i == 0 else 1.0)
	for i in _legs.size():
		_legs[i].rotation.x = lerpf(-pitch, 1.05, smoothstep(0.45, 0.9, up))
	_shade.visible = position.y > 0.12
	if _shade.visible:
		_shade.global_position = Vector3(global_position.x, 0.07, global_position.z)
		_shade.scale = Vector3.ONE * (1.0 - position.y * 0.07)


## A soft round shadow. It shows where a bird is above the ground, also on phones that draw no shadows.
func _make_shade() -> MeshInstance3D:
	if _shade_look == null:
		var fade := GradientTexture2D.new()
		fade.gradient = Gradient.new()
		fade.gradient.colors = PackedColorArray([Color(0.08, 0.1, 0.05, 0.36), Color(0.08, 0.1, 0.05, 0.0)])
		fade.fill = GradientTexture2D.FILL_RADIAL
		fade.fill_from = Vector2(0.5, 0.5)
		fade.fill_to = Vector2(1.0, 0.5)
		fade.width = 32
		fade.height = 32
		_shade_look = StandardMaterial3D.new()
		_shade_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shade_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shade_look.albedo_texture = fade
	var sheet := MeshInstance3D.new()
	sheet.mesh = PlaneMesh.new()
	(sheet.mesh as PlaneMesh).size = Vector2(1.1, 0.8)
	sheet.material_override = _shade_look
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.visible = false
	add_child(sheet)
	return sheet


func _show_heart() -> void:
	var height: float = HEIGHTS.get(kind + "_" + coat, HEIGHTS.get(_look, HEIGHTS.get(kind, 2.3))) * maxf(_body.scale.y, 0.6)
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
	var joints: Dictionary = JOINTS.get(shape + "_" + coat, JOINTS.get(shape, {}))
	if not coat.is_empty():
		shape += "_" + coat
		if JOINTS.has(shape) and joints["legs"].size() == 4:  # so that it sits on the ground, however long its legs are
			var hip: Vector3 = joints["legs"][2]
			_sit_lean = asin(clampf(0.73 * hip.y / ((joints["legs"][0] as Vector3).z - hip.z), 0.2, 0.6))
			_sit_lift = hip.y * 0.27 - (hip.y * cos(_sit_lean) + hip.z * sin(_sit_lean))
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
	if kind == "bird":
		_fold = _part(shape + "_fold", Vector3.ZERO, _body)
		if joints.has("crest"):
			_crest = _part(shape + "_crest", joints["crest"] - joints["head"], _head)
			(_crest.get_child(0) as Node3D).position = -joints["crest"]
		if coat == "owl":
			_lids = _part(shape + "_lids", Vector3.ZERO, _head)
			(_lids.get_child(0) as Node3D).position = -joints["head"]
			_lids.visible = false
		if flight == null:
			flight = Flight.new(self)
			_shade = _make_shade()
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
		leg.position = at + (Vector3(0, SQUAT, 0) if kind == "bird" else Vector3.ZERO)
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
