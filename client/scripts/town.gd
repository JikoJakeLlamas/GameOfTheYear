class_name Town
extends Place
## The town: which building is where, and the townsfolk who stroll around. They are not real players.

const FOLK := {
	"Nena": "Hello! Lovely day for a walk.",
	"Berto": "Who is the best farmer this week? Ask at the Town Hall.",
	"Luz": "Do you have a friend? Send a gift at the Post Office!",
	"Isko": "Did you vote at the Animal Show today? The stage is by the gate.",
	"Mila": "Is an animal ill? Dr. Ana at the Vet Clinic can help.",
	"Dado": "A new sofa? Home Improvement has everything for your house.",
}
const LOOKS := {
	"Nena": {"body": "woman", "skin": "#d9a37a", "hair": "#8d8d96", "style": "bun", "outfit": "dress", "print": "flowers", "shirt": "#7a5bb0", "shoes": "flats", "shoe_color": "#2e2a2a", "extra": "glasses", "accent": "#f3ead8"},
	"Berto": {"skin": "#b57a50", "hair": "#2b1d17", "shirt": "#3f8fd2", "print": "stripes", "hat": "straw", "extra": "mustache", "pants": "#7a5a3c"},
	"Luz": {"body": "woman", "skin": "#f3cfae", "hair": "#6b3f22", "style": "halfup", "outfit": "skirt", "shirt": "#f3ead8", "pants": "#e58a3c", "shoes": "flats", "shoe_color": "#c4402c", "hat": "flower", "lips": "#c8324a", "lashes": "long", "accent": "#d9577f"},
	"Isko": {"skin": "#7c4d32", "hair": "#2b1d17", "style": "locks", "outfit": "jeans", "print": "checks", "shirt": "#4aa564", "extra": "beard"},
	"Mila": {"body": "woman", "skin": "#b57a50", "hair": "#2b1d17", "style": "braids", "shirt": "#d9577f", "print": "dots", "shoes": "sneakers", "shoe_color": "#e88ab0", "accent": "#f0c14b"},
	"Dado": {"skin": "#d9a37a", "hair": "#6b3f22", "style": "swept", "outfit": "hoodie", "shirt": "#f0b63a", "shoes": "sneakers", "shoe_color": "#2e2a2a", "hat": "cap", "accent": "#2f62ad", "freckles": "yes"},
}
const MODEL_LOOKS: Array[Dictionary] = [
	{"body": "woman", "skin": "#d9a37a", "hair": "#2b1d17", "style": "bob", "shirt": "#e88ab0", "pants": "#3c5488", "shoe_color": "#c4402c", "lips": "#c8324a", "lashes": "long", "accent": "#7a4aa8"},
	{"skin": "#7c4d32", "hair": "#2b1d17", "shirt": "#3f8fd2", "pants": "#7a5a3c", "shoe_color": "#f3ead8", "accent": "#f0c14b"},
]
## Said instead when there is something to say about the sky.
const SKY_TALK := {
	"rain": "Good rain! The crops grow faster now.",
	"windy": "Hold on to your hat! It is windy today.",
	"storm": "What a storm! Your farm is safe, do not worry.",
	"night": "Good evening! The lamps are so pretty.",
}
const VET_LOOK := {"body": "woman", "skin": "#b57a50", "hair": "#2b1d17", "style": "ponytail", "outfit": "hoodie", "shirt": "#f3ead8", "pants": "#3c5488", "shoes": "sneakers", "shoe_color": "#f3ead8", "extra": "glasses", "accent": "#2f8f5b", "lips": "#e0795a"}
const POSTMAN_LOOK := {"body": "man", "skin": "#d9a37a", "hair": "#2b1d17", "style": "crew", "outfit": "jeans", "shirt": "#3f8fd2", "pants": "#3c5488", "shoes": "boots", "hat": "cap", "accent": "#c4402c", "extra": "mustache"}
const MAYOR_LOOK := {"body": "woman", "skin": "#b57a50", "hair": "#8d8d96", "style": "wavy", "outfit": "dress", "shirt": "#3d4450", "shoes": "flats", "shoe_color": "#c4402c", "lips": "#c8324a", "extra": "scarf", "accent": "#c4402c"}
const TELLER_LOOK := {"body": "man", "skin": "#7c4d32", "hair": "#2b1d17", "style": "parted", "outfit": "jeans", "shirt": "#f3ead8", "pants": "#3d4450", "shoes": "boots", "extra": "glasses", "accent": "#2f8f5b"}
const DOCTOR_LOOK := {"body": "man", "skin": "#d9a37a", "hair": "#8d8d96", "style": "short", "outfit": "hoodie", "shirt": "#f7f4ec", "pants": "#2f9e93", "shoes": "sneakers", "shoe_color": "#f3ead8", "extra": "glasses", "accent": "#2f9e93"}
const MECHANIC_LOOK := {"body": "woman", "skin": "#d9a37a", "hair": "#6b3f22", "style": "ponytail", "outfit": "overalls", "shirt": "#d63f31", "pants": "#3c5488", "shoes": "boots", "hat": "bandana", "accent": "#f0b63a"}
const KEEPER_LOOK := {"body": "woman", "skin": "#b57a50", "hair": "#2b1d17", "style": "bun", "outfit": "skirt", "shirt": "#3c9a52", "pants": "#7a5a3c", "shoes": "sandals", "shoe_color": "#8a5630", "print": "checks", "accent": "#f0c14b", "extra": "earrings"}
const CRAFTSMAN_LOOK := {"body": "man", "skin": "#b57a50", "hair": "#8d8d96", "style": "short", "outfit": "overalls", "shirt": "#e58a3c", "pants": "#7a5a3c", "shoes": "boots", "hat": "bandana", "accent": "#c4402c", "extra": "beard"}
const BUILDER_LOOK := {"body": "woman", "skin": "#7c4d32", "hair": "#2b1d17", "style": "bun", "outfit": "overalls", "shirt": "#f0b63a", "pants": "#3c5488", "shoes": "boots", "hat": "cap", "accent": "#f0c14b"}
const BAZAAR_LOOK := {"body": "man", "skin": "#b57a50", "hair": "#2b1d17", "style": "curly", "outfit": "jeans", "shirt": "#3c9a52", "print": "checks", "pants": "#7a5a3c", "shoes": "boots", "hat": "straw", "accent": "#f0b63a"}
const PET_KEEPER_LOOK := {"body": "woman", "skin": "#d9a37a", "hair": "#6b3f22", "style": "twinbuns", "outfit": "overalls", "shirt": "#e88ab0", "pants": "#3c5488", "shoes": "sneakers", "shoe_color": "#f3ead8", "lips": "#e0795a", "accent": "#f0c14b"}
const HOST_LOOK := {"body": "man", "skin": "#b57a50", "hair": "#2b1d17", "style": "swept", "outfit": "jeans", "shirt": "#8a63c8", "pants": "#2c3440", "shoes": "boots", "hat": "cap", "accent": "#f0c14b", "extra": "scarf"}
const GREET_SECONDS := 4.0

var to_forest: Rect2i  # the end of the road that leads there
var to_barangay: Rect2i
var festival := ""  # which one is held now, or empty
var _festival_look: FestivalScenery
var _festival_talk := ""
var sky_talk := ""  # a key of SKY_TALK, or empty
var _winners := []  # of the last Animal Show
var _champions: Node3D
var _models: Array[Avatar] = []
var _deals := {}
var _folk: Array[Avatar] = []
var _pause := {}  # person -> seconds until the next walk
var _spots: Array[Vector2i] = [
	Vector2i(24, 21), Vector2i(29, 26), Vector2i(21, 24), Vector2i(32, 24), Vector2i(27, 29), Vector2i(50, 26), Vector2i(27, 36),
]


func build(catalog: Dictionary) -> void:
	title = "Town"
	exit = Rect2i(25, 44, 4, 1)
	arrival = Vector2i(27, 41)
	to_forest = Rect2i(0, 8, 1, 3)
	to_barangay = Rect2i(53, 8, 1, 3)
	waters = [Vector3(27, 0, 24), Vector3(50, 0, 23), Vector3(50, 0, 28)]
	_lay_out(TownScenery.REGION, TownScenery.solid(), TownScenery.TREES + TownScenery.BLOSSOMS)
	var scenery := TownScenery.new()
	scenery.build()
	add_child(scenery)
	for id: String in TownScenery.BUILDINGS:
		_spots.append(door(id))
	for tile in TownScenery.MODELS:
		var model := Avatar.new()
		model.position = center(tile) + Vector3(0, 0.14, 0)
		model.rotation.y = 0.25 if _models.is_empty() else -0.25
		model.set_process(false)  # they stand still
		add_child(model)
		_models.append(model)
	for keeper: Array in [["DrAna", TownScenery.VET, 0.35, VET_LOOK], ["Pedring", TownScenery.POSTMAN, 0.2, POSTMAN_LOOK], ["MayorRosa", TownScenery.MAYOR, 0.2, MAYOR_LOOK], ["Ramon", TownScenery.TELLER, 0.2, TELLER_LOOK], ["DocBen", TownScenery.DOCTOR, 0.2, DOCTOR_LOOK], ["Joy", TownScenery.MECHANIC, 0.2, MECHANIC_LOOK], ["Nita", TownScenery.KEEPER, 0.2, KEEPER_LOOK], ["Tonyo", TownScenery.CRAFTSMAN, 0.2, CRAFTSMAN_LOOK], ["Mila", TownScenery.BUILDER, -0.2, BUILDER_LOOK], ["Lea", TownScenery.PET_KEEPER, 0.2, PET_KEEPER_LOOK], ["Kardo", TownScenery.BAZAAR_KEEPER, -0.2, BAZAAR_LOOK], ["Gab", TownScenery.HOST, 0.0, HOST_LOOK]]:
		var worker := Avatar.new()
		worker.name = keeper[0]
		worker.position = center(keeper[1])
		worker.rotation.y = keeper[2]
		add_child(worker)
		worker.dress(keeper[3])
	for who: String in FOLK:
		var person := Avatar.new()
		var i := _folk.size()
		person.name = who
		person.speed = randf_range(1.4, 2.0)
		person.dress(LOOKS[who])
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


## The young pets that wait for a home notice whoever comes by. The birds sit on their perch and on the kennel.
func fill_pet_pen(visitor: Node3D) -> void:
	var looks: Array = [["dog", "husky"], ["cat", "persian"], ["dog", "corgi"], ["cat", "orange"]]
	var birds := ["parrot", "cockatoo", "owl"]
	for look: Array in looks + birds.map(func(coat: String) -> Array: return ["bird", coat]):
		var one := Critter.new()
		one.kind = look[0]
		one.coat = look[1]
		one.player = visitor
		one.quiet = true
		one.info = {"bornAt": 0.0, "grownAt": 4.0}
		one.pen = Rect2(TownScenery.PET_PEN).grow_individual(-0.5, -1.35, -0.5, -0.5)
		one.position = Vector3(randf_range(one.pen.position.x, one.pen.end.x), 0, randf_range(one.pen.position.y, one.pen.end.y))
		if one.kind == "bird":
			one.info = {"bornAt": 0.0, "grownAt": 1.0}
			one.position = TownScenery.PET_PERCHES[birds.find(one.coat)]
			one.rotation.y = randf_range(-0.4, 0.4)
		add_child(one)
		one.refresh(1.0, "")


## True for a tap on the pen or on who looks after it.
func at_pet_pen(from: Vector3, direction: Vector3) -> bool:
	var pen := Rect2(TownScenery.PET_PEN)
	return AABB(Vector3(pen.position.x, 0, pen.position.y), Vector3(pen.size.x, 0.7, pen.size.y)).intersects_ray(from, direction) != null \
			or AABB(Vector3(TownScenery.PET_KEEPER.x + 0.15, 0, TownScenery.PET_KEEPER.y + 0.15), Vector3(0.7, 1.7, 0.7)).intersects_ray(from, direction) != null


## Last week's best animals stand on the stage with the names of their owners.
func show_champions(list: Array, visitor: Node3D) -> void:
	if list == _winners:
		return
	_winners = list
	if _champions:
		_champions.queue_free()
	_champions = Node3D.new()
	add_child(_champions)
	for winner: Dictionary in list:
		var step: Vector3 = TownScenery.STEPS[int(winner["place"]) - 1]
		# They walk on flat ground, so the ground is lifted instead of the animal.
		var stand := Node3D.new()
		stand.position.y = step.y
		_champions.add_child(stand)
		var one := Critter.new()
		one.kind = winner["kind"]
		one.player = visitor
		one.quiet = true
		one.info = winner.merged({"bornAt": 0.0, "grownAt": 1.0, "readyAt": null})
		one.pen = Rect2(step.x, step.z, 0, 0)
		one.position = Vector3(step.x, 0, step.z)
		one.rotation.y = 0.5
		one.scale = Vector3.ONE * minf(1.0, 1.5 / Critter.HEIGHTS.get(one.kind, 2.0))
		stand.add_child(one)
		one.refresh(1.0, "")
		var tag := Label3D.new()
		tag.name = "Winner_%d" % int(winner["place"])
		tag.text = winner["name"]
		tag.font_size = 48
		tag.outline_size = 14
		tag.pixel_size = 0.0062
		tag.outline_modulate = Color("#33241a")
		tag.modulate = Color("#fff4dc")
		tag.rotation.x = -CameraRig.PITCH
		tag.position = Vector3(step.x, -step.y + 0.12, TownScenery.STAGE.end.y + 0.22)
		stand.add_child(tag)


## True for a tap on the stage or its host.
func at_show(from: Vector3, direction: Vector3) -> bool:
	var stage := Rect2(TownScenery.STAGE)
	return AABB(Vector3(stage.position.x, 0, stage.position.y), Vector3(stage.size.x, 1.7, stage.size.y)).intersects_ray(from, direction) != null \
			or AABB(Vector3(TownScenery.HOST.x + 0.15, 0, TownScenery.HOST.y + 0.15), Vector3(0.7, 1.7, 0.7)).intersects_ray(from, direction) != null


## The models at the Clothing Shop wear what is cheaper today.
func show_deals(deals: Dictionary) -> void:
	if deals == _deals:
		return
	_deals = deals
	for i in _models.size():
		var look: Dictionary = MODEL_LOOKS[i].duplicate()
		for deal: String in deals:
			look[deal.get_slice(":", 0)] = deal.get_slice(":", 1)
		_models[i].dress(look)


## Decorates the plaza, or clears it when id is empty.
func show_festival(id: String, hello: String) -> void:
	if id == festival:
		return
	festival = id
	_festival_talk = hello
	if _festival_look:
		_festival_look.queue_free()
		_festival_look = null
	_grid.fill_solid_region(FestivalScenery.CENTER, not id.is_empty())
	if not id.is_empty():
		_festival_look = FestivalScenery.new()
		_festival_look.build(id)
		add_child(_festival_look)


func at_festival(from: Vector3, direction: Vector3) -> bool:
	var middle := Vector3(FestivalScenery.CENTER.get_center().x, 0, FestivalScenery.CENTER.get_center().y)
	return not festival.is_empty() and AABB(middle - Vector3(1.1, 0, 1.1), Vector3(2.2, 3.6, 2.2)).intersects_ray(from, direction) != null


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
		var bounds := AABB(Vector3(rect.position.x, 0, rect.position.y), Vector3(rect.size.x + (1 if id == "bazaar" else 0), 3.4, rect.size.y + (1 if id in ["vet", "post", "hall", "bank", "hospital", "vehicle", "store", "craft", "bazaar"] else 0)))  # with who works at the door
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
	if not festival.is_empty() and _folk.find(person) % 2 == 1:
		return "%s: %s" % [person.name, _festival_talk]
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
	patches.append([Rect2(TownScenery.DOCK), Color(Scenery.WOOD, 1.0)])
	patches.append([Rect2(TownScenery.FOUNTAIN), Color("#5cc3dd")])
	for id: String in TownScenery.BUILDINGS:
		patches.append([Rect2(TownScenery.BUILDINGS[id]["rect"]), Color("#f1b13c") if id in ["market", "bazaar"] else Scenery.ROOF])
	return patches
