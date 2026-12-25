class_name Herd
extends Node3D
## Keeps one Critter per animal the server says the player owns.

const HEEL := Vector3(0.95, 0, -0.35)
const LLAMA_HEEL := Vector3(1.35, 0, -1.1)
const APART := 2.0  # tiles between the pets that stay at home

var _found: Array[Rect2] = []  # the homes, as long as the farm stays the same
var _found_for := []  # what they were found for

var _critters := {}  # animal id -> Critter
var _pets := {}  # pet id -> Critter: dogs, cats, fine llamas and birds
var _away := false  # off the own farm, where only dogs may go, with a license
var _licensed := false
var _llama_follows := true
var ridden := -1:  # the horse under the player is not in its pen
	set(id):
		ridden = id
		for critter: Critter in _critters.values():
			_show(critter)
var _catalog: Dictionary
var _farm: Farm
var _avatar: Avatar
var _place: Place
var _visiting := false
var _next_call := 3.0


## While visiting, the owner's pets stay by their house and nobody asks for food.
func setup(catalog: Dictionary, farm: Farm, avatar: Avatar, visiting := false) -> void:
	_visiting = visiting
	_catalog = catalog
	_farm = farm
	_place = farm
	_avatar = avatar


## Now and then, one of the animals in earshot says something.
func _process(delta: float) -> void:
	_next_call -= delta
	if _next_call > 0.0:
		return
	_next_call = randf_range(4.0, 9.0)  # Sounds lets one through about once a minute
	var near := (_critters.values() + _pets.values()).filter(func(c: Critter) -> bool: return c.visible and c.position.distance_to(_avatar.position) < Sounds.HEARING)
	if not near.is_empty():
		(near.pick_random() as Critter).call_out()


func set_animals(animals: Array) -> void:
	var here := {}
	for info: Dictionary in animals:
		var id := int(info["id"])
		if not _critters.has(id):
			var critter := Critter.new()
			critter.kind = info["kind"]
			critter.player = _avatar
			critter.quiet = _visiting
			if _visiting or Scenery.PENS.has(critter.kind):
				critter.pen = _farm.roam(critter.kind)
				if critter.kind == "duck" and _farm.places.has("duck"):
					critter.pool = _farm.pool()
				critter.position = Vector3(randf_range(critter.pen.position.x, critter.pen.end.x), 0, randf_range(critter.pen.position.y, critter.pen.end.y))
			else:
				critter.pen = _farm.yard()  # when it does not follow
				critter.follow = _avatar
				critter.can_stand = _place.can_stand
				critter.position = _avatar.position + Vector3(-1.5, 0, 0.3)
			critter.info = info
			add_child(critter)
			_critters[id] = critter
			_show(critter)
		_critters[id].info = info
		here[id] = true
	for id: int in _critters.keys():
		if not here.has(id):  # it lives with another family now
			_critters[id].queue_free()
			_critters.erase(id)


## Pets. One may walk with the player, the others stay around the house, and birds fly over the farm.
func set_pets(pets: Array) -> void:
	var homes := _homes(pets.size())
	var perches := _perches() if pets.any(func(p: Dictionary) -> bool: return p["kind"] == "bird") else ([] as Array[Vector3])
	for i in pets.size():
		var info: Dictionary = pets[i]
		var id := int(info.get("id", i))
		var fresh := not _pets.has(id)
		if fresh:
			var pet := Critter.new()
			pet.kind = info["kind"]
			pet.coat = info["coat"]
			pet.player = _avatar
			pet.quiet = _visiting
			pet.heel = LLAMA_HEEL if pet.kind == "llama" else HEEL
			add_child(pet)
			_pets[id] = pet
		var one: Critter = _pets[id]
		one.info = info
		one.perches = perches
		_give_home(one, homes[i])
		var with: Node3D = _avatar if info.get("along", false) else null
		if fresh or one.follow != with:
			one.follow = with
			_settle(one)
			_show(one)


## Puts a pet where it belongs: beside the player, or by the house.
func _settle(pet: Critter) -> void:
	if pet.follow:
		pet.can_stand = _place.can_stand
		var spot := _avatar.position + _avatar.basis * pet.heel
		pet.position = spot if _place.can_stand(spot) else _avatar.position
	else:
		pet.can_stand = _farm.can_stand if pet.kind == "bird" else Callable()
		pet.position = Vector3(randf_range(pet.pen.position.x, pet.pen.end.x), 0, randf_range(pet.pen.position.y, pet.pen.end.y))
	pet._goal = pet.position
	if pet.flight:
		pet.flight.sit_down()


## The ground of its own where a pet spends the day. It moves there when the house or a building moved.
func _give_home(pet: Critter, home: Rect2) -> void:
	if pet.kind == "bird":
		pet.sky = Rect2(_farm.ground).grow(0.6)
	if pet.pen == home:
		return
	var was := pet.pen
	pet.pen = home
	if was.size != Vector2.ZERO and pet.follow == null and pet.kind != "bird":
		_settle(pet)


## One small open place around the house for each pet, away from the door, the field and the paths.
func _homes(count: int) -> Array[Rect2]:
	var now := [count, _farm, _farm.land, _farm.places, _farm.turns, _farm.soil.size(), _farm.paths.size(), _farm.decor.size(), _farm.trees.size()].map(func(part: Variant) -> int: return hash(part))
	if now == _found_for:
		return _found
	_found_for = now
	var found: Array[Rect2] = []
	_found = found
	if count == 0:
		return found
	var picked: Array[Vector2i] = []
	var step := _farm.doorstep()
	var out := _farm.out("house")
	var around := Rect2i(_farm.house).grow(7)
	var tiles: Array[Vector2i] = []
	for y in range(around.position.y, around.end.y):
		for x in range(around.position.x, around.end.x):
			tiles.append(Vector2i(x, y))
	# The nearest to the front of the house first, where they are seen best.
	var middle := Vector2(step + out * 2)
	tiles.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var near_a := Vector2(a).distance_squared_to(middle)
		var near_b := Vector2(b).distance_squared_to(middle)
		return near_a < near_b if near_a != near_b else a < b)
	for tile in tiles:
		if found.size() >= count:
			break
		var from_door := tile - step
		var ahead := from_door.x * out.x + from_door.y * out.y
		if absi(from_door.x * out.y - from_door.y * out.x) <= 1 and ahead >= -1:
			continue  # the way to the door
		if picked.any(func(other: Vector2i) -> bool: return Vector2(other).distance_to(tile) < APART):
			continue
		var free := true
		for y in range(-1, 2):
			for x in range(-1, 2):
				var at := tile + Vector2i(x, y)
				free = free and _farm.ground.has_point(at) and _farm.is_open(at) and not _farm.is_field(at) and not _farm.paths.has(at)
		if free:
			picked.append(tile)
			found.append(Rect2(Vector2(tile) + Vector2(0.1, 0.1), Vector2(0.8, 0.8)))
	while found.size() < count:
		found.append(_farm.yard())
	return found


## The tops of the fence around the farm, for birds.
func _perches() -> Array[Vector3]:
	var found: Array[Vector3] = []
	var land := Rect2(_farm.ground).grow(0.98)
	var step := _farm.fence_step
	var a := land.position
	var b := land.end
	for run: Array in [[a, Vector2(b.x, a.y)], [a, Vector2(a.x, b.y)], [Vector2(b.x, a.y), b]]:
		var way: Vector2 = run[1] - run[0]
		var count := maxi(1, roundi(way.length() / [1.6, 2.0, 2.4][step - 1]))
		for i in range(1, count - 1, 2):
			var at: Vector2 = run[0] + way * (i + (0.5 if step == 3 else 0.0)) / count
			found.append(Vector3(at.x, [0.95, 1.03, 0.75][step - 1], at.y))
	return found


## Everybody goes along when the house or a home of animals moves.
func find_homes() -> void:
	var homes := _homes(_pets.size())
	for i in _pets.size():
		_give_home(_pets.values()[i], homes[i])
	for one: Critter in _critters.values():
		var home := _farm.roam(one.kind) if Scenery.PENS.has(one.kind) else _farm.yard()
		if one.pen != home:
			one.pen = home
			if one.kind == "duck" and _farm.places.has("duck"):
				one.pool = _farm.pool()
			if one.follow == null:
				_settle(one)


func pet(id: int) -> Critter:
	return _pets.get(id)


## Whether the llama walks with the player, and whether dogs may leave the farm.
func set_rules(rules: Dictionary) -> void:
	_licensed = rules["licensed"]
	_llama_follows = rules["llamaFollows"]
	for critter: Critter in _critters.values():
		var with: Node3D = _avatar if _llama_follows else null
		if not Scenery.PENS.has(critter.kind) and critter.follow != with:
			critter.follow = with
			_settle(critter)
	for one: Critter in _critters.values() + _pets.values():
		_show(one)


## A dog would come along, but has to wait at home because it has no license.
func is_waiting() -> bool:
	return _away and not _licensed and _pets.values().any(func(c: Critter) -> bool: return c.kind == "dog" and c.follow != null)


## A dog comes along with the player. Everybody else stays home, but may come into the house. away: this is not the player's own farm or house.
func move_to(place: Place, away := false) -> void:
	_place = place
	_away = away
	for critter: Critter in _critters.values():
		if critter.follow:
			critter.can_stand = place.can_stand
			critter.position = _avatar.position + Vector3(-1.5, 0, 0.3)
		_show(critter)
	for one: Critter in _pets.values():
		if one.follow:
			_settle(one)
		_show(one)


func _show(critter: Critter) -> void:
	var here := (critter.follow != null and (not _place is HouseRoom or not critter.coat.is_empty())) or _place == _farm  # hooves stay off the floor
	if _away:
		here = critter.kind == "dog" and critter.follow != null and _licensed
	elif critter.kind == "bird":
		here = _place == _farm
	here = here and int(critter.info.get("id", -2)) != ridden
	critter.visible = here
	critter.process_mode = PROCESS_MODE_INHERIT if here else PROCESS_MODE_DISABLED


func refresh(now_ms: float) -> void:
	for critter: Critter in _critters.values():
		critter.refresh(now_ms, _catalog["animals"][critter.kind]["produce"])
	var night := Daylight.is_night(Daylight.hour_at(now_ms, _catalog))
	for one: Critter in _pets.values():
		one.night = night
		one.refresh(now_ms, "")


## The llama or pet under a tap, also one that stays at home, or null. Animals with a home of their own are tapped there.
func pet_at(from: Vector3, direction: Vector3) -> Critter:
	for one: Critter in _pets.values():
		var chest := one.position + Vector3(0, 1.0 if one.kind == "llama" else 0.45, 0)
		var wide := 0.8 if one.kind == "llama" or (one.flight and one.flight.is_flying()) else 0.5
		if one.visible and Geometry3D.get_closest_point_to_segment(chest, from, from + direction * 80.0).distance_to(chest) < wide:
			return one
	for critter: Critter in _critters.values():
		if critter.visible and not Scenery.PENS.has(critter.kind):
			var middle := critter.position + Vector3(0, 0.7, 0)
			if Geometry3D.get_closest_point_to_segment(middle, from, from + direction * 80.0).distance_to(middle) < 0.75:
				return critter
	return null
