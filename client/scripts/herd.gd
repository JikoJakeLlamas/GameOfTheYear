class_name Herd
extends Node3D
## Keeps one Critter per animal the server says the player owns.

var _critters := {}  # animal id -> Critter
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
	_next_call = randf_range(3.5, 9.0)
	var near := _critters.values().filter(func(c: Critter) -> bool: return c.visible and c.position.distance_to(_avatar.position) < Sounds.HEARING)
	if not near.is_empty():
		(near.pick_random() as Critter).call_out()


func set_animals(animals: Array) -> void:
	for info: Dictionary in animals:
		var id := int(info["id"])
		if not _critters.has(id):
			var critter := Critter.new()
			critter.kind = info["kind"]
			critter.player = _avatar
			critter.quiet = _visiting
			if _visiting or Scenery.PENS.has(critter.kind):
				critter.pen = Scenery.roam(critter.kind) if Scenery.PENS.has(critter.kind) else Rect2(3, 5.4, 14, 1.0)
				if critter.kind == "duck":
					critter.pool = Scenery.POOL
				critter.position = Vector3(randf_range(critter.pen.position.x, critter.pen.end.x), 0, randf_range(critter.pen.position.y, critter.pen.end.y))
			else:
				critter.follow = _avatar
				critter.can_stand = _place.can_stand
				critter.position = _avatar.position + Vector3(-1.5, 0, 0.3)
			add_child(critter)
			_critters[id] = critter
			_show(critter)
		_critters[id].info = info


## Pets come along with the player. Penned animals stay home.
func move_to(place: Place) -> void:
	_place = place
	for critter: Critter in _critters.values():
		if critter.follow:
			critter.can_stand = place.can_stand
			critter.position = _avatar.position + Vector3(-1.5, 0, 0.3)
		_show(critter)


func _show(critter: Critter) -> void:
	var here := (critter.follow != null and not _place is HouseRoom) or _place == _farm  # hooves stay off the floor
	critter.visible = here
	critter.process_mode = PROCESS_MODE_INHERIT if here else PROCESS_MODE_DISABLED


func refresh(now_ms: float) -> void:
	for critter: Critter in _critters.values():
		critter.refresh(now_ms, _catalog["animals"][critter.kind]["produce"])


## The free-roaming animal under a tap, or null.
func pet_at(from: Vector3, direction: Vector3) -> Critter:
	for critter: Critter in _critters.values():
		if critter.follow:
			var middle := critter.position + Vector3(0, 0.7, 0)
			if Geometry3D.get_closest_point_to_segment(middle, from, from + direction * 80.0).distance_to(middle) < 0.75:
				return critter
	return null
