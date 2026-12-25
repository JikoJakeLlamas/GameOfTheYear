extends RefCounted
## How a tamed bird gets about: it sits, hops a little, flies loops over its own farm, and comes down again
## on the ground, on the fence or on the shoulder of whom it follows. Critter shows what this works out.

enum {SITS, FLIES, LANDS}
const LOW := 2.2  # how high it flies
const HIGH := 3.9
const OVER_ROOFS := 4.7  # far below the closest camera
const AROUND := 8.0  # it stays about this close to whom it follows, so that it can be seen
const SHOULDER := Vector3(0.215, 1.245, -0.02)

var state := SITS
var up := 0.0  # 0 sits upright, 1 lies in the air
var beat := 0.0  # how hard the wings beat
var bank := 0.0
var climb := 0.0  # nose up or down
var on_shoulder := false
var _bird: Critter
var _rest := randf_range(2.0, 7.0)  # seconds until it flies again
var _air := 0.0  # seconds it still wants to fly
var _aim := Vector3.ZERO  # the next point of its loop, or where it lands
var _aim_for := 0.0
var _speed := 0.0
var _glide := 0.0
var _hop := 1.0  # 0 at the start of a hop, 1 at its end
var _hop_from := Vector3.ZERO
var _next_hop := 2.0


func _init(bird: Critter) -> void:
	_bird = bird


func is_flying() -> bool:
	return state != SITS


## By day an owl mostly sleeps.
func is_sleepy() -> bool:
	return _bird.coat == "owl" and not _bird.night


func sit_down() -> void:
	state = SITS
	on_shoulder = false
	up = 0.0
	_hop = 1.0
	_rest = randf_range(2.0, 6.0)


func take_off() -> void:
	if _bird.sky.size == Vector2.ZERO:
		return
	state = FLIES
	on_shoulder = false
	_hop = 1.0
	_speed = 1.4
	_air = randf_range(9.0, 18.0)
	_choose_point()


## Comes down close to somebody, because it was called.
func come_down(to: Vector3) -> void:
	if state != SITS:
		state = LANDS
		_aim_for = 0.0
		on_shoulder = false
		_aim = _ground_near(to, 1.0, 1.8)


func move(delta: float) -> void:
	match state:
		SITS:
			_sit(delta)
		FLIES:
			_fly(delta)
		LANDS:
			_land(delta)


func _sit(delta: float) -> void:
	up = move_toward(up, 0.0, delta * 4.0)
	beat = move_toward(beat, 0.0, delta * 5.0)
	bank = move_toward(bank, 0.0, delta * 4.0)
	climb = move_toward(climb, 0.0, delta * 4.0)
	if on_shoulder:
		if not _can_carry():
			take_off()
			return
		_bird.position = _shoulder()
		_bird.rotation.y = lerp_angle(_bird.rotation.y, _bird.follow.rotation.y, minf(1.0, 10.0 * delta))
	if not _bird.action.is_empty():
		return
	if _hop < 1.0:
		_hop = minf(1.0, _hop + delta / 0.32)
		_bird.position = _hop_from.lerp(_aim, _hop) + Vector3(0, sin(_hop * PI) * 0.13, 0)
		return
	_rest -= delta
	if _bird.follow and not on_shoulder and _bird.position.distance_to(_bird.follow.position) > 7.0:
		_rest = minf(_rest, 0.4)
	if _rest <= 0.0:
		take_off()
		return
	_next_hop -= delta
	if _next_hop <= 0.0 and not on_shoulder and _bird.position.y < 0.05 and not is_sleepy():
		_next_hop = randf_range(0.7, 4.5)
		var turn := _bird.rotation.y + randf_range(-1.3, 1.3)
		var to := _bird.position + Vector3(sin(turn), 0, cos(turn)) * randf_range(0.18, 0.42)
		if _may_stand(to) and (_bird.sky.size != Vector2.ZERO or _bird.pen.has_point(Vector2(to.x, to.z))):
			_hop_from = _bird.position
			_aim = to
			_hop = 0.0
		_bird.rotation.y = turn


func _fly(delta: float) -> void:
	_air -= delta
	_aim_for += delta
	var to := _aim - _bird.position
	var flat := Vector2(to.x, to.z)
	if flat.length() < 1.4 or _aim_for > 4.5:
		if _air <= 0.0:
			_choose_landing()
			return
		_choose_point()
	_steer(flat, 1.9, 2.8 if _bird.coat == "owl" else 3.4, delta)
	# Over whatever stands in the way, not through it.
	var ahead := _bird.position + Vector3(sin(_bird.rotation.y), 0, cos(_bird.rotation.y)) * 1.6
	var height := _aim.y if _may_stand(_bird.position) and _may_stand(ahead) else OVER_ROOFS
	_rise(clampf((height - _bird.position.y) * 1.3, -1.1, 2.4), delta)
	# Beats its wings to climb, and glides now and then.
	_glide -= delta
	if _glide < -2.2:
		_glide = randf_range(0.9, 2.0)
	beat = move_toward(beat, 1.0 if climb > 0.15 or _glide < 0.0 else 0.0, delta * 3.5)
	up = move_toward(up, 1.0, delta * 3.0)


func _land(delta: float) -> void:
	_aim_for += delta
	if on_shoulder:
		if not _can_carry():
			on_shoulder = false
			_aim = _ground_near(_bird.position, 0.5, 2.5)
		else:
			_aim = _shoulder()
	var to := _aim - _bird.position
	var flat := Vector2(to.x, to.z)
	var gap := flat.length()
	if gap > 1.6 and _aim_for < 12.0:
		var blocked := not _may_stand(_bird.position)
		_steer(flat, 3.2, clampf(gap * 1.1, 1.7, 3.2), delta)
		var height := maxf(_aim.y + 0.35 + (gap - 1.6) * 0.5, 0.0)
		_rise(clampf(((OVER_ROOFS if blocked else minf(height, HIGH)) - _bird.position.y) * 1.8, -1.9, 2.4), delta)
		beat = move_toward(beat, 0.3 if climb < 0.0 else 1.0, delta * 3.0)
		up = move_toward(up, 1.0, delta * 3.0)
		return
	# The last bit: upright, with quick beats, straight to the spot.
	up = move_toward(up, 0.25, delta * 2.6)
	beat = move_toward(beat, 1.15, delta * 6.0)
	bank = move_toward(bank, 0.0, delta * 3.0)
	climb = move_toward(climb, 0.0, delta * 3.0)
	if gap > 0.05:
		_bird.rotation.y = lerp_angle(_bird.rotation.y, atan2(to.x, to.z), minf(1.0, 6.0 * delta))
	var pace: float = clampf(to.length() * 2.2, 0.6, 2.0) + (_bird.follow.speed if on_shoulder and _bird.follow is Avatar and _bird.follow.is_walking() else 0.0)
	_bird.position = _bird.position.move_toward(_aim, pace * delta)
	if _bird.position.distance_to(_aim) < 0.03:
		_bird.position = _aim
		state = SITS
		_next_hop = 1.5
		_rest = randf_range(35.0, 70.0) if is_sleepy() else randf_range(6.0, 15.0)
		_bird.settled()


func _steer(to: Vector2, nimble: float, pace: float, delta: float) -> void:
	var off := wrapf(atan2(to.x, to.y) - _bird.rotation.y, -PI, PI)
	var turn := clampf(off * 2.2, -nimble, nimble)
	_bird.rotation.y += turn * delta
	bank = lerpf(bank, -turn * 0.38, minf(1.0, 4.0 * delta))
	_speed = move_toward(_speed, pace, delta * 3.0)
	var at := _bird.position + Vector3(sin(_bird.rotation.y), 0, cos(_bird.rotation.y)) * _speed * delta
	var end := _bird.sky.end
	_bird.position = Vector3(clampf(at.x, _bird.sky.position.x, end.x), at.y, clampf(at.z, _bird.sky.position.y, end.y))


func _rise(by: float, delta: float) -> void:
	climb = lerpf(climb, by, minf(1.0, 3.0 * delta))
	_bird.position.y = clampf(_bird.position.y + climb * delta, 0.0, OVER_ROOFS)


## The next corner of a loop, mostly around whom it follows.
func _choose_point() -> void:
	_aim_for = 0.0
	var home := _bird.pen.get_center()
	var middle := _bird.follow.position if _bird.follow else Vector3(home.x, 0, home.y)
	if _bird.follow == null and _bird.player and _bird.player.position.distance_to(_bird.position) < 16.0 and randf() < 0.5:
		middle = _bird.player.position  # shows itself to whoever is there
	var turn := _bird.rotation.y + randf_range(-1.6, 1.6)
	var point := middle + Vector3(sin(turn), 0, cos(turn)) * randf_range(3.0, AROUND)
	var room := _bird.sky.grow(-2.2)
	_aim = Vector3(clampf(point.x, room.position.x, room.end.x), randf_range(LOW, HIGH), clampf(point.z, room.position.y, room.end.y))


func _choose_landing() -> void:
	state = LANDS
	_aim_for = 0.0
	on_shoulder = _bird.follow != null and _can_carry() and randf() < 0.45
	if on_shoulder:
		return
	var close := _bird.perches.filter(func(at: Vector3) -> bool: return at.distance_to(_bird.position) < 11.0)
	if not close.is_empty() and randf() < (0.35 if _bird.follow else 0.6):
		_aim = close.pick_random()
	elif _bird.follow:
		_aim = _ground_near(_bird.follow.position, 0.9, 2.4)
	else:
		_aim = _ground_near(_bird.position, 0.0, 4.0)


## An open spot, or straight below when there is none.
func _ground_near(middle: Vector3, least: float, most: float) -> Vector3:
	var room := _bird.sky.grow(-0.6)
	for i in 24:
		var turn := randf() * TAU
		var reach := randf_range(least, most) + i * 0.15
		var at := Vector3(middle.x + sin(turn) * reach, 0, middle.z + cos(turn) * reach)
		if room.has_point(Vector2(at.x, at.z)) and _may_stand(at):
			return at
	var home := _bird.pen.get_center()
	return Vector3(home.x, 0, home.y)


func _may_stand(at: Vector3) -> bool:
	return not _bird.can_stand.is_valid() or _bird.can_stand.call(Vector3(at.x, 0, at.z))


func _can_carry() -> bool:
	return _bird.follow is Avatar and _bird.follow.is_visible_in_tree() and not (_bird.follow as Avatar).is_riding()


func _shoulder() -> Vector3:
	return _bird.follow.position + _bird.follow.basis * SHOULDER
