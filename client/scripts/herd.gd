class_name Herd
extends Node3D
## Keeps one Critter per animal the server says the player owns.

const HEEL := Vector3(0.95, 0, -0.35)

var _critters := {}  # animal id -> Critter
var _pets := {}  # pet id -> Critter: dogs and cats
var _away := false  # off the own farm, where pets need a license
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


## Dogs and cats. One may walk with the player, the others stay around the house.
func set_pets(pets: Array) -> void:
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
			pet.heel = HEEL
			pet.pen = _farm.yard()
			add_child(pet)
			_pets[id] = pet
		var one: Critter = _pets[id]
		one.info = info
		var with: Node3D = _avatar if info.get("along", false) else null
		if fresh or one.follow != with:
			one.follow = with
			_settle(one)
			_show(one)


## Puts a pet where it belongs: beside the player, or by the house.
func _settle(pet: Critter) -> void:
	if pet.follow:
		pet.can_stand = _place.can_stand
		var spot := _avatar.position + _avatar.basis * HEEL
		pet.position = spot if _place.can_stand(spot) else _avatar.position
	else:
		pet.can_stand = Callable()
		pet.position = Vector3(randf_range(pet.pen.position.x, pet.pen.end.x), 0, randf_range(pet.pen.position.y, pet.pen.end.y))
	pet._goal = pet.position


## Everybody goes along when the house or a home of animals moves.
func find_homes() -> void:
	for one: Critter in _critters.values() + _pets.values():
		var home := _farm.roam(one.kind) if Scenery.PENS.has(one.kind) else _farm.yard()
		if one.pen != home:
			one.pen = home
			if one.kind == "duck" and _farm.places.has("duck"):
				one.pool = _farm.pool()
			if one.follow == null:
				_settle(one)


func pet(id: int) -> Critter:
	return _pets.get(id)


## Whether the llama walks with the player, and whether pets may leave the farm.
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


## Someone who would come along, but has to wait at home.
func is_waiting() -> bool:
	return _away and not _licensed and (_critters.values() + _pets.values()).any(func(c: Critter) -> bool: return c.follow != null)


## Pets come along with the player. Penned animals stay home. away: this is not the player's own farm or house.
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
	here = here and (_licensed or not _away)
	here = here and int(critter.info.get("id", -2)) != ridden
	critter.visible = here
	critter.process_mode = PROCESS_MODE_INHERIT if here else PROCESS_MODE_DISABLED


func refresh(now_ms: float) -> void:
	for critter: Critter in _critters.values():
		critter.refresh(now_ms, _catalog["animals"][critter.kind]["produce"])
	for one: Critter in _pets.values():
		one.refresh(now_ms, "")


## The llama, dog or cat under a tap, also one that stays at home, or null. Animals with a home of their own are tapped there.
func pet_at(from: Vector3, direction: Vector3) -> Critter:
	for one: Critter in _pets.values():
		var chest := one.position + Vector3(0, 0.45, 0)
		if one.visible and Geometry3D.get_closest_point_to_segment(chest, from, from + direction * 80.0).distance_to(chest) < 0.5:
			return one
	for critter: Critter in _critters.values():
		if critter.visible and not Scenery.PENS.has(critter.kind):
			var middle := critter.position + Vector3(0, 0.7, 0)
			if Geometry3D.get_closest_point_to_segment(middle, from, from + direction * 80.0).distance_to(middle) < 0.75:
				return critter
	return null
