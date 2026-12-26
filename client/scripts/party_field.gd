class_name PartyField
extends Node3D
## What everyone on a farm looks for during a game with friends: chicks that ran away, or painted eggs in the grass.
## Only for the eye and to know what is close. The server decides who caught what.

const REACH := 1.25  # a farmer this close picks it up by walking past
const ASK_AGAIN := 0.5  # seconds before the same one is asked for again
const PAINT := [["#f28ab2", "#fff2c2"], ["#7cc4f0", "#ffffff"], ["#ffd34d", "#f0713c"], ["#9ad86a", "#fff2c2"], ["#c79af0", "#ffe27a"]]

var kind := ""
var player: Avatar
var _things := {}  # number -> Node3D
var _spots := {}  # number -> Node3D that a chick runs to
var _asked := {}  # number -> when, in seconds
var _time := 0.0
static var _eggs: Array[Mesh] = []


func begin(what: String, list: Array, avatar: Avatar) -> void:
	kind = what
	player = avatar
	for each: Array in list:
		var at := Vector3(each[1], 0, each[2])
		var n := int(each[0])
		_things[n] = _chick(n, at) if kind == "chicks" else _egg(n, at)
		add_child(_things[n])
		_things[n].position = at


func left() -> int:
	return _things.size()


func _chick(n: int, at: Vector3) -> Critter:
	var spot := Node3D.new()
	spot.position = at
	add_child(spot)
	_spots[n] = spot
	var chick := Critter.new()
	chick.kind = "chicken"
	chick.info = {"bornAt": 0.0, "grownAt": 1.0e18, "readyAt": null}  # always small
	chick.quiet = true
	chick.shy = true
	chick.player = player
	chick.follow = spot
	chick.heel = Vector3(0, 0, 0.02)
	(func() -> void:
		chick.refresh(1.0, "")
		chick._size = 2.4  # to be seen well on a phone
	).call_deferred()
	return chick


## A painted egg that peeps out of the grass.
func _egg(n: int, _at: Vector3) -> Node3D:
	if _eggs.is_empty():
		for paint: Array in PAINT:
			var kit := MeshKit.new()
			kit.ball(Vector3(0, 0.26, 0), Vector3(0.4, 0.52, 0.4), Color(paint[0]), 16)
			kit.ball(Vector3(0, 0.27, 0), Vector3(0.412, 0.13, 0.412), Color(paint[1]), 16)
			for i in 6:
				var way := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0))
				kit.ball(Vector3(0, 0.4, 0) + way * 0.135, Vector3(0.07, 0.07, 0.07), Color(paint[1]), 8)
				kit.ball(Vector3(0, 0.13, 0) + way * 0.165, Vector3(0.07, 0.07, 0.07), Color(paint[1]), 8)
			_eggs.append(kit.build())
	var egg := MeshInstance3D.new()
	egg.mesh = _eggs[n % _eggs.size()]
	egg.rotation.y = n * 1.7
	return egg


func _process(delta: float) -> void:
	_time += delta
	if kind == "eggs":
		for n: int in _things:
			_things[n].rotation.z = sin(_time * 5.0 + n) * 0.12 * maxf(0.0, sin(_time * 1.3 + n * 2.0))  # one wobbles now and then


## Those close to the farmer that were not asked for a moment ago.
func close_by() -> Array[int]:
	var near: Array[int] = []
	for n: int in _things:
		var gap: Vector3 = _things[n].position - player.position
		if Vector2(gap.x, gap.z).length() < REACH and _time - _asked.get(n, -INF) > ASK_AGAIN:
			_asked[n] = _time
			near.append(n)
	return near


func hop(list: Array) -> void:
	for each: Array in list:
		if _spots.has(int(each[0])):
			_spots[int(each[0])].position = Vector3(each[1], 0, each[2])


## Somebody has it: it jumps up and is gone. Returns where it was, or INF.
func take(n: int) -> Vector3:
	if not _things.has(n):
		return Vector3.INF
	var thing: Node3D = _things[n]
	_things.erase(n)
	var at := thing.position
	thing.set_process(false)
	var tween := thing.create_tween()
	tween.tween_property(thing, "position:y", 1.5, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(thing, "scale", Vector3.ONE * 0.05, 0.3).set_delay(0.12)
	tween.tween_callback(thing.queue_free)
	return at
