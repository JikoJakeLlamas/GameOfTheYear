class_name Coach
extends Control
## A golden arrow that shows new players what to tap next, for as long as the First steps quests last.
## It only points. Everything still works when the player does something else.

const LOOK_SECONDS := 0.15
const EDGES := Rect2(250, 120, 740, 440)  # clear of the buttons

static var settings_file := "user://guide.cfg"

var game: Game
var target := Vector2.INF  # what to tap, on the screen, or INF when there is nothing to do but wait
var _half := 0.0  # from the middle of what is pointed at to the side where the arrow is
var _from_right := false  # for buttons above each other, or the arrow would hide the one above
var _shown_to := ""  # the button a list was last scrolled to
var _look_left := 0.0
var _time := 0.0


static func is_on() -> bool:
	var file := ConfigFile.new()
	file.load(settings_file)
	return file.get_value("guide", "arrow", true)


func turn(on: bool) -> void:
	var file := ConfigFile.new()
	file.set_value("guide", "arrow", on)
	file.save(settings_file)
	visible = on
	game.hud.guide_note = ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 9  # below the messages
	visible = is_on()


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_look_left -= delta
	if _look_left <= 0.0:
		_look_left = LOOK_SECONDS
		look()
	queue_redraw()


## Finds what to point at now.
func look() -> void:
	target = Vector2.INF
	_from_right = false
	var hud := game.hud
	hud.guide_note = ""
	if not game.is_playing() or game._travelling or (hud._cover and hud._cover.visible) or hud.photographing or hud.arranging or game.angler.active or not hud.carrying.is_empty():
		return
	var guide: Variant = game.state["quests"]["guide"]
	if guide == null:
		return
	var step: String = guide["id"]
	if hud.planning:
		if hud.is_modal_open():
			return
		if step == "coop" or not game.farm.settled:
			_at(hud._plan_layer.find_child("PlanNext", true, false))
		return
	if hud.is_modal_open():
		_in_panel(step)
	elif not game.avatar.is_walking() and game.steering == Vector2.ZERO:
		_in_world(step, int(guide["amount"]))


# --- In a panel ---

func _in_panel(step: String) -> void:
	var wanted: Array = {
		"sell": ["sell_all_", "Tab_crops"], "greet": ["Say_"], "coop": ["PlaceIt", "BuyBuilding", "Pick_chicken", "Group_chicken", "Place_chicken"], "chicken": ["buy_chicken", "sell_all_", "Tab_animals"], "feed": ["Feed"],
		"egg": ["Collect"], "craft": ["Make_1_"], "snack": ["eat_out_"], "tree": ["buy_1_calamansi_sapling", "sell_all_", "Tab_trees"], "build": ["Decorate"],
	}.get(step, [])
	if step == "coop":
		if game.hud._modal.find_child("Group_chicken", true, false) == null:
			wanted = ["Place_chicken"] if _waits() else ["sell_all_", "Tab_crops"]
		elif game.hud._picked_building != "chicken":
			wanted = ["Pick_chicken", "Group_chicken"]
		else:
			wanted = ["PlaceIt", "BuyBuilding"]
	if step in ["plant", "harvest"] and _seeds().is_empty():
		wanted = ["buy_5_tomato_seed", "buy_1_tomato_seed"]
	if step == "feed" and game.hud.owned("feed") == 0:
		wanted = ["buy_1_feed", "Tab_animals"]
	var price: int = {"chicken": int(game.catalog["animals"]["chicken"]["buyPrice"]), "tree": int(game.catalog["items"]["calamansi_sapling"]["buyPrice"])}.get(step, 0)
	if price > int(game.state["coins"]):  # sell first, and when nothing is left go and grow more
		wanted = ["sell_all_", "Tab_crops"] if _has_goods() else ["buy_5_tomato_seed", "buy_1_tomato_seed", "Tab_crops"] if _seeds().is_empty() and game.farm.plantings.is_empty() else []
	if step == "fish" and game.hud.owned("bait") == 0:
		wanted = ["buy_5_bait", "buy_1_bait"]
	if step == "name":
		var edit: LineEdit = _find("PetName")
		wanted = ["PetName"] if edit and edit.text.strip_edges().is_empty() else ["Rename", "SayHello"]
	if step == "tree" and game.hud.owned("calamansi_sapling") > 0:
		wanted = []
	for prefix: String in wanted:
		var button := _button(prefix)
		if button:
			_at(button)
			return
	# Done here. Panels that the player opened for something else are left alone.
	for sign: String in ["Group_chicken", "Orders", "Tab_crops", "PetName", "Feed", "TakeCrafts", "Decorate", "eat_out_", "buy_1_bait", "FriendCode", "Say_"]:
		if _button(sign, false):
			_at(_button("Close"))
			return


func _find(id: String) -> Control:
	return game.hud._modal.find_child(id, true, false)


## The first button that can be pressed and whose name begins like this.
func _button(prefix: String, usable := true) -> Control:
	for part: Control in game.hud._modal.find_children(prefix + ("*" if prefix.ends_with("_") else ""), "Control", true, false):
		if not usable or not (part is BaseButton and (part as BaseButton).disabled):
			return part
	return null


# --- On the farm and in town ---

func _in_world(step: String, done: int) -> void:
	var hud := game.hud
	if game.place == game.room or game.place == game.visited:
		_on("Outside" if game.place == game.room else "Town")
		return
	if step == "snack" and hud.energy() >= int(game.catalog["energy"]["max"]):
		if game.place == game.farm:
			_harvest(99)
		else:
			_on("Farm" if game.place == game.town else "Town")
		hud.guide_note = "You are full of energy. Do some farm work first."
		return
	if step in ["greet", "snack", "fish"]:
		if game.place != game.town:
			_on("Town")
		elif step == "snack":
			var cafe: Rect2i = TownScenery.BUILDINGS["cafe"]["rect"]
			_on_way(Vector3(cafe.get_center().x + 0.5, 1.2, cafe.end.y), game.town.door("cafe"))
		else:
			_on(step.capitalize())
		return
	if step == "friend":
		_on("Social")
		return
	if step == "coop" and not _waits() and game.place == game.town and int(game.state["coins"]) >= _coop_price():
		var shop: Rect2i = TownScenery.BUILDINGS["builder"]["rect"]
		_on_way(Vector3(shop.get_center().x + 0.5, 1.2, shop.end.y), game.town.door("builder"))
		return
	if game.place != game.farm:
		_on("Farm" if game.place == game.town else "Town")
		return
	if hud.is_building() and step != "build" and not (hud.build_tool == "soil" and (step == "plow" or game.farm.soil.size() < 6)):
		_on("Build_done")
		return
	match step:
		"plow":
			_plow()
		"plant":
			_plant()
		"harvest":
			_harvest(6 - done)
		"sell":
			_earn(0)
		"name":
			for critter: Critter in game.herd.get_children():
				if critter.kind == "llama":
					_on_ground(critter.position + Vector3(0, 0.6, 0))
					return
			_harvest(99)
			hud.guide_note = "Level %d of %d. Harvest crops, and a llama will move in." % [int(game.state["level"]["level"]), int(game.catalog["animals"]["llama"]["level"])]
		"town":
			_on("Town")
		"coop":
			if _waits():
				_on("Build")
			elif int(game.state["coins"]) >= _coop_price():
				_on("Town")
			else:
				_earn(0)
		"chicken":
			_earn(int(game.catalog["animals"]["chicken"]["buyPrice"]))
		"feed", "egg":
			var hens := hud._count("chicken")
			if hens["hungry"] > 0 and hud.owned("feed") == 0:
				_on("Shop")
			elif hens["hungry"] > 0 or hens["ready"] > 0:
				var pen: Rect2i = game.farm.places["chicken"]
				_on_way(Vector3(pen.position.x + pen.size.x / 2.0, 0.3, pen.position.y + pen.size.y / 2.0), game.farm.front("chicken"))
			else:
				_wait("Ready in %s", minf(hens["next_grown"], minf(hens["next_ready"], hens["next_well"])))
		"craft":
			if game.state["workshop"]["recipes"].any(_can_make) or game.catalog["craft"]["recipes"].keys().any(_can_make):
				_on("Craft")
			else:
				_harvest(99)
		"tree":
			if hud.owned("calamansi_sapling") == 0:
				_earn(int(game.catalog["items"]["calamansi_sapling"]["buyPrice"]))
			elif hud.sapling.is_empty():
				_on("Sapling_calamansi")
			else:
				_on_tile(_free_tile("tree"))
		"build":
			if not hud.is_building():
				_on("Build")
			else:
				var price := int(game.catalog["decor"].get(hud.build_tool, {}).get("price", 0))
				if hud.build_tool == "remove" or (hud.owned(hud.build_tool) == 0 and price > int(game.state["coins"])):
					_on("Build_path")
				else:
					_on_tile(_free_tile(hud.build_tool))


## The coop is bought and has no place yet.
func _waits() -> bool:
	return "chicken" in game.farm.waiting


func _coop_price() -> int:
	return int(game.catalog["buildings"]["chicken"]["price"])


func _can_make(item: String) -> bool:
	if not game.hud._knows(item) or game.state["crafts"].size() >= int(game.state["workshop"]["spots"]):
		return false
	var needs: Dictionary = game.catalog["craft"]["recipes"][item]["needs"]
	return needs.keys().all(func(need: String) -> bool: return game.hud.owned(need) >= int(needs[need]))


## Kinds of crops the player has seeds of. Tomatoes come first, because they are the quickest.
func _seeds() -> Array:
	return game.catalog["crops"].keys().filter(func(crop: String) -> bool: return game.hud.owned(game.catalog["crops"][crop]["seed"]) > 0)


func _plow() -> void:
	if game.hud.build_tool == "soil":
		_on_tile(_grass())
	else:
		_on("PlowNow")


func _plant() -> void:
	var seeds := _seeds()
	if seeds.is_empty():
		_on("Shop")
	elif game.farm.soil.size() < 6 and (game.hud.build_tool == "soil" or _free_tile() == Place.NONE):
		_plow()
	elif not game.hud.seed_crop in seeds:
		_on("Seed_" + seeds[0])
		_on("SeedsOpen")  # when they are folded away
	else:
		_on_tile(_free_tile())


## Picks what is ripe, and plants until enough is growing.
func _harvest(more: int) -> void:
	var now := game.now_ms()
	if game.farm.nearest_ripe(game.avatar.position, now) != Place.NONE:
		_on("Harvest")
	elif game.farm.plantings.size() < more and (_free_tile() != Place.NONE or game.farm.soil.size() < 6) and not (_seeds().is_empty() and not game.farm.plantings.is_empty()):
		_plant()
	else:
		var next := INF
		for planting: Dictionary in game.farm.plantings:
			next = minf(next, planting["readyAt"] - now)
		_wait("The first crops are ready in %s", next)


func _has_goods() -> bool:
	return game.catalog["crops"].values().any(func(crop: Dictionary) -> bool: return game.hud.owned(crop["produce"]) > 0)


## To the market when there is enough money or something to sell.
func _earn(price: int) -> void:
	var enough := price > 0 and int(game.state["coins"]) >= price
	if not enough and game.farm.nearest_ripe(game.avatar.position, game.now_ms()) != Place.NONE:
		_on("Harvest")  # all of it first, so that one way to the market is enough
	elif enough or _has_goods():
		_on("Shop")
	else:
		_harvest(10)


func _wait(text: String, left: float) -> void:
	if left < INF and left > 0.0:
		game.hud.guide_note = text % game.hud.duration(left)


# --- Pointing ---

## A button of the screen, such as Shop.
func _on(id: String) -> void:
	_at(game.hud._play.find_child(id, true, false))


func _at(button: Control) -> void:
	if button == null or not button.is_visible_in_tree():
		return
	var list := button.get_parent()
	while list and not list is ScrollContainer:
		list = list.get_parent()
	if list and _shown_to != button.name:
		(list as ScrollContainer).ensure_control_visible(button)  # once, so the finger can still move it
	_shown_to = button.name
	var area := button.get_global_rect()
	if list:
		area = area.intersection((list as Control).get_global_rect())
		if not area.has_area():
			return
	target = area.get_center()
	_from_right = button.get_parent() is VBoxContainer and area.size.x < 120.0
	_half = (area.size.x if _from_right else area.size.y) / 2.0


## The nearest empty tile that a finger can reach: no animal stands in front of it, and no button.
func _free_tile(build := "") -> Vector2i:
	var here := game.farm.tile_at(game.avatar.position)
	var tiles: Array[Vector2i] = []
	for x in range(here.x - 6, here.x + 7):
		for y in range(here.y - 4, here.y + 5):
			var tile := Vector2i(x, y)
			if (game.farm.is_field(tile) if build.is_empty() else game.farm.is_land(tile)) and game.farm.planting_at(tile).is_empty():
				tiles.append(tile)
	tiles.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.distance_squared_to(here) < b.distance_squared_to(here))
	for tile in tiles:
		if _is_clear(game.farm.center(tile)) and (build.is_empty() or game.farm.why_not_build(build, tile, here).is_empty()):
			return tile
	return game.farm.nearest_empty(game.avatar.position)


## Grass to plow, a few steps in front of the farmer, so that the way to the door stays green.
func _grass() -> Vector2i:
	var middle := game.farm.tile_at(game.avatar.position) + Vector2i(0, 3)
	var tiles: Array[Vector2i] = []
	for tile in game.farm.layable(Farm.tiles_in(Rect2i(middle - Vector2i(6, 9), Vector2i(13, 14))), "soil"):
		if game.farm.is_open(tile) and _is_clear(game.farm.center(tile)):
			tiles.append(tile)
	return game.farm._nearest(game.farm.center(middle), tiles)


## Whether a finger can tap the ground here: not behind a button, an animal, a person or a building.
func _is_clear(ground: Vector3) -> bool:
	var at := game.camera.unproject_position(ground)
	if not _is_seen(at):
		return false
	var from := game.camera.project_ray_origin(at)
	var direction := game.camera.project_ray_normal(at)
	if game.herd.pet_at(from, direction) != null:
		return false
	if game.place != game.town:
		return true
	return game.town.person_at(from, direction) == null and game.town.building_at(from, direction).is_empty() \
			and not game.town.at_show(from, direction) and not game.town.at_pet_pen(from, direction) and not game.town.at_festival(from, direction)


func _is_seen(at: Vector2) -> bool:
	return Rect2(EDGES.position, EDGES.size + get_viewport_rect().size - Vector2(1280, 720)).has_point(at) and not game.hud._tracker.get_global_rect().has_point(at)


func _on_tile(tile: Vector2i) -> void:
	if tile != Place.NONE:
		_on_way(game.farm.center(tile), tile)


func _on_ground(at: Vector3) -> void:
	_half = 8.0
	target = game.camera.unproject_position(at)


## A place to walk to. While it is out of sight, the arrow shows the way there bit by bit.
func _on_way(at: Vector3, door: Vector2i) -> void:
	if _is_seen(game.camera.unproject_position(at)):
		_on_ground(at)
		return
	var last := game.avatar.position
	var best := Vector3.INF
	for point in game.place.path(last, door):
		for i in range(1, ceili(last.distance_to(point)) + 1):
			var spot := last.move_toward(point, i)
			if spot.distance_to(game.avatar.position) > 1.5 and _is_clear(spot):
				best = spot
		last = point
	if best != Vector3.INF:
		_on_ground(best)


func _draw() -> void:
	if target == Vector2.INF:
		return
	var bounce := absf(sin(_time * 3.6))
	var below := target.y - _half < 110.0  # no room above it
	var way := Vector2.LEFT if _from_right else Vector2.UP if below else Vector2.DOWN
	if _half <= 8.0:
		var ring := fmod(_time, 1.2) / 1.2
		draw_arc(target, 10.0 + 24.0 * ring, 0, TAU, 32, Color(1, 0.88, 0.4, 0.9 * (1.0 - ring)), 4.0, true)
	draw_set_transform(target - way * (minf(_half, 40.0) * 0.8 + 6.0 + 16.0 * bounce), way.angle() - PI / 2.0)
	# The tip is at the origin, and the arrow comes from above.
	var shape := PackedVector2Array([Vector2(0, 0), Vector2(-30, -33), Vector2(-13, -33), Vector2(-13, -68), Vector2(13, -68), Vector2(13, -33), Vector2(30, -33)])
	var ends := shape.duplicate()
	ends.append(shape[0])
	draw_polyline(Transform2D(0, Vector2(2, 4)) * ends, Color(0, 0, 0, 0.3), 14.0, true)
	for size: float in [13.0, 0.0]:  # the dark edge, with round corners
		if size > 0.0:
			draw_polyline(ends, Color("#6b3d10"), size, true)
			for corner in shape:
				draw_circle(corner, size / 2.0, Color("#6b3d10"), true, -1.0, true)
	var colors := PackedColorArray()
	for corner in shape:
		colors.append(Color("#ff9d1f").lerp(Color("#ffe57a"), clampf(-corner.y / 68.0, 0.0, 1.0)))
	draw_polygon(shape, colors)
	draw_polyline(PackedVector2Array([Vector2(-8, -63), Vector2(-8, -30), Vector2(-17, -29)]), Color(1, 1, 1, 0.7), 3.5, true)
	draw_set_transform(Vector2.ZERO)
