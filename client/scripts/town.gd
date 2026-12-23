class_name Town
extends Place
## The town: which building is where, and the townsfolk who stroll around. They are not real players.

const FOLK := {
	"Nena": "Hello! Lovely day for a walk.",
	"Berto": "The Market buys everything you grow.",
	"Luz": "The fountain is my favorite spot.",
	"Isko": "Tap your llama to see how it is doing.",
	"Mila": "Hens and cows eat first, then give eggs and milk.",
	"Dado": "More shops will open soon. Come back again!",
}
## Said instead when there is something to say about the sky.
const SKY_TALK := {
	"rain": "Good rain! The crops grow faster now.",
	"storm": "What a storm! Your farm is safe, do not worry.",
	"night": "Good evening! The lamps are so pretty.",
}
const GREET_SECONDS := 4.0

var sky_talk := ""  # a key of SKY_TALK, or empty
var _folk: Array[Avatar] = []
var _pause := {}  # person -> seconds until the next walk
var _spots: Array[Vector2i] = [
	Vector2i(24, 21), Vector2i(29, 26), Vector2i(21, 24), Vector2i(32, 24), Vector2i(27, 29), Vector2i(50, 26), Vector2i(27, 36),
]


func build(catalog: Dictionary) -> void:
	title = "Town"
	exit = Rect2i(25, 44, 4, 1)
	arrival = Vector2i(27, 41)
	waters = [Vector3(27, 0, 24), Vector3(50, 0, 23), Vector3(50, 0, 28)]
	_lay_out(TownScenery.REGION, TownScenery.solid(), TownScenery.TREES + TownScenery.BLOSSOMS)
	var scenery := TownScenery.new()
	scenery.build()
	add_child(scenery)
	for id: String in TownScenery.BUILDINGS:
		_spots.append(door(id))
	var looks: Dictionary = catalog["avatar"]
	for who: String in FOLK:
		var person := Avatar.new()
		var i := _folk.size()
		person.name = who
		person.speed = randf_range(1.4, 2.0)
		person.dress({
			"skin": looks["skin"][i % looks["skin"].size()], "hair": looks["hair"][(i + 1) % looks["hair"].size()],
			"shirt": ["#7a5bb0", "#3f8fd2", "#e58a3c", "#4aa564", "#d9577f", "#f0b63a"][i], "hat": false,
		})
		person.position = center(_spots[i])
		add_child(person)
		_folk.append(person)
		_pause[person] = randf_range(0.0, 3.0)


func _process(delta: float) -> void:
	for person in _folk:
		if person.is_walking():
			continue
		_pause[person] -= delta
		if _pause[person] <= 0.0:
			_pause[person] = randf_range(2.0, 7.0)
			person.walk(path(person.position, _spots.pick_random()))


## The tile in front of a building's door.
func door(id: String) -> Vector2i:
	var rect: Rect2i = TownScenery.BUILDINGS[id]["rect"]
	return Vector2i(rect.position.x + rect.size.x / 2, rect.end.y)


## The nearest building under a tap, or empty.
func building_at(from: Vector3, direction: Vector3) -> String:
	var best := ""
	var best_distance := INF
	for id: String in TownScenery.BUILDINGS:
		var rect: Rect2i = TownScenery.BUILDINGS[id]["rect"]
		var bounds := AABB(Vector3(rect.position.x, 0, rect.position.y), Vector3(rect.size.x, 3.4, rect.size.y))
		var hit: Variant = bounds.intersects_ray(from, direction)
		if hit != null and from.distance_to(hit) < best_distance:
			best = id
			best_distance = from.distance_to(hit)
	return best


func person_at(from: Vector3, direction: Vector3) -> Avatar:
	for person in _folk:
		var middle := person.position + Vector3(0, 0.9, 0)
		if Geometry3D.get_closest_point_to_segment(middle, from, from + direction * 80.0).distance_to(middle) < 0.6:
			return person
	return null


## The person stops, turns to the player and says something.
func greet(person: Avatar, visitor: Vector3) -> String:
	person.walk(PackedVector3Array())
	var to := visitor - person.position
	person.rotation.y = atan2(to.x, to.z)
	_pause[person] = GREET_SECONDS
	var about_sky: bool = SKY_TALK.has(sky_talk) and _folk.find(person) % 2 == 0
	return "%s: %s" % [person.name, SKY_TALK[sky_talk] if about_sky else FOLK[str(person.name)]]


func map_patches() -> Array:
	var patches := []
	for rect in TownScenery.PAVED:
		patches.append([Rect2(rect), Color("#cfc3b0")])
	for rect in TownScenery.ROADS:
		patches.append([Rect2(rect), Color("#6b6e76")])
	patches.append([Rect2(26, 35, 2, 20), Color("#d3ab70")])
	patches.append([Rect2(TownScenery.LAKE).grow_side(SIDE_RIGHT, 16.0), Color("#48acc6")])
	patches.append([Rect2(TownScenery.DOCK), Scenery.WOOD])
	patches.append([Rect2(TownScenery.FOUNTAIN), Color("#5cc3dd")])
	for id: String in TownScenery.BUILDINGS:
		patches.append([Rect2(TownScenery.BUILDINGS[id]["rect"]), Color("#f1b13c") if id == "market" else Scenery.ROOF])
	return patches
