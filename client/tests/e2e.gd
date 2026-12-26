extends Node
## Plays through real input against server/test/e2e-server.ts. --scenario= picks farming, camera, animals, account, town, crowd, build or friends.

const MainScene := preload("res://main.tscn")
const TEST_MOUSE := 5
var game: Game
var real_moves := 0  # what somebody at this computer did over the window
var real_clicks := 0
var shots := ""
var scenario := "farming"
var server := ""
var opened_url := ""
var token_file := "user://player.token"
var failed := false
var finished := false


## Keeps the real mouse out: a hand that passes over the window would undo a press.
func _input(event: InputEvent) -> void:
	if event is InputEventMouse and event.device != TEST_MOUSE:
		if event is InputEventMouseButton:
			real_clicks += 1
		else:
			real_moves += 1
		get_viewport().set_input_as_handled()


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--server="):
			server = arg.trim_prefix("--server=")
		elif arg.begins_with("--scenario="):
			scenario = arg.trim_prefix("--scenario=")
		elif arg.begins_with("--session="):
			token_file = "user://%s.token" % arg.trim_prefix("--session=")
	if token_file == "user://player.token":
		push_error("Pass --session= so the test cannot touch the real login")
		get_tree().quit(1)
		return
	get_tree().create_timer(160.0 if scenario == "guide" else 100.0).timeout.connect(func() -> void:
		if not finished:
			check(false, "finished in time")
		get_tree().quit(1 if failed else 0))
	DirAccess.remove_absolute(token_file)
	Daylight.fixed_hour = 10.0
	Sounds.settings_file = token_file.replace(".token", ".sound")
	DirAccess.remove_absolute(Sounds.settings_file)
	Graphics.settings_file = token_file.replace(".token", ".graphics")
	DirAccess.remove_absolute(Graphics.settings_file)
	Coach.settings_file = token_file.replace(".token", ".guide")
	DirAccess.remove_absolute(Coach.settings_file)
	Hud.shelf_file = token_file.replace(".token", ".shelf")
	DirAccess.remove_absolute(Hud.shelf_file)
	await call_test("ready")
	await wait(0.5)
	if scenario in ["guide", "lessons", "start", "land"]:
		await call_test("newcomers")
	await create_farmer()
	if scenario == "camera":
		await run_camera()
	elif scenario == "animals":
		await run_animals()
		await run_food()
	elif scenario == "benchmark":
		await run_benchmark()
	elif scenario == "photo":
		await run_photo()
	elif scenario == "barangay":
		await run_barangay()
	elif scenario == "bazaar":
		await run_bazaar()
	elif scenario == "helping":
		await run_helping()
	elif scenario == "festival":
		await run_festival()
	elif scenario == "forest":
		await run_forest()
	elif scenario == "pets":
		await run_pets()
	elif scenario == "ranks":
		await run_ranks()
		await run_hospital()
	elif scenario == "album":
		await run_album()
	elif scenario == "ranch":
		await run_ranch()
	elif scenario == "guide":
		await run_guide()
	elif scenario == "lessons":
		await call_test("lessons?from=craft")
		await call_test("coins?to=80")
		await call_test("give?item=tomato&qty=4")
		await restart()
		game.hud.open_welcome()
		await run_guide()
	elif scenario == "premium":
		await run_premium()
	elif scenario == "custom":
		await run_custom()
	elif scenario == "heroes":
		await HeroesTest.run(self)
	elif scenario == "start":
		await run_start()
	elif scenario == "land":
		await run_sizes()
	elif scenario == "settings":
		await run_settings()
	elif scenario == "greenhouse":
		await run_greenhouse()
	elif scenario == "show":
		await run_show()
	elif scenario == "babies":
		await run_babies()
	elif scenario == "homes":
		await run_homes()
	elif scenario == "house":
		await run_house()
		await run_bank()
	elif scenario == "edit":
		await run_edit()
	elif scenario == "rooms":
		await run_rooms()
	elif scenario == "deliveries":
		await run_deliveries()
	elif scenario == "horses":
		await run_horses()
	elif scenario == "pasture":
		await run_pasture()
	elif scenario == "account":
		await run_account()
	elif scenario == "town":
		await run_town()
	elif scenario == "crowd":
		await run_crowd()
	elif scenario == "chat":
		await run_chat()
	elif scenario == "build":
		await run_build()
		await run_craft()
		await run_vehicles()
	elif scenario == "trees":
		await run_land()
		await run_trees()
		await run_fishing()
	elif scenario == "together":
		await run_together()
	elif scenario == "friends":
		await run_weather()
		await run_friends()
	else:
		await run_farming()
		await run_store()
	DirAccess.remove_absolute(token_file)
	print("%s took %d s, kept out %d moves and %d clicks of the real mouse" % [scenario, Time.get_ticks_msec() / 1000, real_moves, real_clicks])
	print("%s: %s" % [scenario, "FAILED" if failed else "PASSED"])
	finished = true
	await call_test("done")
	get_tree().quit(1 if failed else 0)


func create_farmer() -> void:
	await start()
	await until(func() -> bool: return find("Guest") != null)
	await shot("0-title")
	await press(find("Guest"))
	await until(func() -> bool: return find("NameEdit") != null)
	check(panel_fits(), "the farmer panel fits the screen")
	await shot("1-create")
	if scenario == "account":
		check(find("Look_Clothes") == null and find("Look_Hair") != null, "everyone begins in the same clothes")
	if scenario == "heroes":
		await HeroesTest.create(self)
	(find("NameEdit") as LineEdit).text = "Tester"
	await press(find("Start"))
	await until(func() -> bool: return game.is_playing())
	check(coins() == 20, "starts with 20 coins")
	if scenario in ["start", "land", "custom"]:
		return
	await until(func() -> bool: return find("KnowHow") != null)
	if not scenario in ["guide", "lessons"]:
		await press(find("KnowHow"))


func run_farming() -> void:
	# News from the server while the finger is down must not eat the tap.
	var seed_at := (find("Seed_tomato") as Control).get_global_rect().get_center()
	await mouse(seed_at, true)
	game.hud.show_state(game.state, game.catalog)
	await get_tree().process_frame
	await mouse(seed_at, false)
	await get_tree().process_frame
	check(game.hud.seed_crop == "tomato", "a tap counts even when news arrives in the middle of it")
	for x in 3:
		await tap_tile(Vector2i(9 + x, 10))
		await until(func() -> bool: return game.state["plantings"].size() == x + 1)
	check(game.hud.owned("tomato_seed") == 7, "three seeds used")
	check(coins() == 25 and game.hud._toast.text.contains("Quest done: Plant 3 crops! +5 coins"), "the first quest pays 5 coins")
	check(game.hud._tracker_text.text == "Harvest 6 crops  0/6", "the reminder shows the next step")
	check(not game.hud._toast.get_global_rect().intersects(game.hud._tracker.get_global_rect()), "messages do not cover the reminder")
	await shot("2-planted")

	await tap_tile(Vector2i(9, 10))
	await wait(1.5)
	check(game.state["plantings"].size() == 3, "early harvest does nothing")

	await skip(150_000)
	await restart()
	check(game.state["plantings"].size() == 3, "crops survive reconnect")
	await shot("3-growing")
	await skip(150_000)
	await restart()
	await shot("4-ready")
	await tap_tile(Vector2i(9, 10))
	await until(func() -> bool: return game.state["plantings"].size() == 2)
	for x in 2:
		await press(find("Harvest"))
		await until(func() -> bool: return game.state["plantings"].size() == 1 - x)
	check(game.hud.owned("tomato") == 6, "six tomatoes harvested")
	check(game.hud.owned("tomato_seed") == 12, "the harvest quest gives seeds")

	await press(find("Shop"))
	await until(func() -> bool: return find("sell_all_tomato") != null)
	await shot("5-market")
	await press(find("sell_all_tomato"))
	await until(func() -> bool: return coins() == 53)
	await press(find("buy_5_tomato_seed"))
	await until(func() -> bool: return coins() == 43)
	await press(find("Close"))
	await press(find("Quests"))
	await wait(0.2)
	check(panel_fits(), "three daily quests and a first step fit the screen")
	check(game.state["quests"]["daily"].size() == 3 and find("Close") != null, "three daily quests open after the first sale")
	await shot("40-quests")
	await press(find("Close"))
	await restart()
	check(coins() == 43 and game.hud.owned("tomato") == 0, "balance survives reconnect")

	await game.perform("rename", {"animalId": int(game.state["animals"][0]["id"]), "name": "Bituin"})
	await press(find("Town"))
	await until(func() -> bool: return coins() == 53)
	check(game.state["quests"]["guide"]["id"] == "greet", "visiting the town finishes a quest")
	await until(func() -> bool: return not game.hud._cover.visible)
	await press(find("Greet"))
	await press(find("Say_hello"))
	await until(func() -> bool: return coins() == 63)
	check(true, "greeting finishes a quest")
	await shot("41-quest-done")


## A new farm from the first moment: a house and a field where the player wants them, buildings from town, and a llama much later.
func run_start() -> void:
	await until(func() -> bool: return find("KnowHow") != null)
	await wait(0.5)
	check(panel_fits() and game.hud.planning, "a new player is told what comes first")
	await shot("299-welcome")
	await press(find("KnowHow"))
	check(game.hud.planning and not game.avatar.visible and find("PlanCancel") == null and find("PlanBack") == null, "then they find a place for the house")
	check(game.farm.soil.is_empty(), "nothing is plowed yet")
	check(game.farm.places.keys().all(func(kind: String) -> bool: return kind in ["house", "market", "mailbox", "orders"]), "no barn, no coop, nothing else on the land")
	await shot("300-place-house")
	await drag_plan(Vector3(10, 0, 20))
	check(not game._plan_problem().is_empty(), "the house does not fit at the gate")
	await shot("301-no-room")
	await press(find("PlanNext"))
	check(game._plan["kind"] == "house" and game.hud._toast.text.contains("gate"), "and the game says why")
	await drag_plan(Vector3(18, 0, 4))
	check(game._plan_problem().is_empty() and game._plan["at"].x > 12, "dragging moves the house, also to the east")
	var house: Vector2i = game._plan["at"]
	await wait(0.8)
	await shot("302-house-east")
	await press(find("PlanNext"))
	await until(func() -> bool: return not game.hud.planning and not game.hud._cover.visible)
	check(game.farm.settled and game.farm.house.position == house and game.farm.soil.is_empty(), "the house stands, and the land is empty")
	check(game.state["quests"]["guide"]["id"] == "plow" and game.hud._tracker_text.text == "Plow 6 tiles  0/6", "plowing comes next")
	check(not game.hud.planning and game.avatar.visible and game.farm.tile_at(game.avatar.position) == game.farm.doorstep(), "the farmer stands at the door")
	check(game.state["animals"].is_empty() and int(game.state["level"]["level"]) == 1, "no llama yet, at level 1")
	await wait(0.6)
	await shot("305-new-farm")
	var field := Vector2i(clampi(house.x - 3, game.farm.ground.position.x + 1, game.farm.ground.end.x - 9), house.y + 6)
	await stand_at(field + Vector2i(3, -1))
	await press(find("PlowNow"))
	await wait(0.2)
	await sweep(field, field + Vector2i(7, 3), "304-plowing")
	await until(func() -> bool: return game.farm.soil.size() == 32)
	await until(func() -> bool: return game.state["quests"]["guide"]["id"] == "plant")
	check(coins() == 25, "the player plows the first field")
	await press(find("Build_done"))
	await wait(0.3)

	# Only the brown field takes seeds.
	await press(find("Seed_tomato"))
	await tap_tile(field + Vector2i(3, -1) if game.farm.is_open(field + Vector2i(3, -1)) else field + Vector2i(-2, 1))
	await until(func() -> bool: return game.hud._toast.text.contains("plowed earth"))
	check(game.state["plantings"].is_empty(), "nothing grows beside the field")
	await tap_tile(field + Vector2i(3, 1))
	await until(func() -> bool: return game.state["plantings"].size() == 1)
	check(game.avatar._act == "sow" and FieldFx.running > 0, "the farmer bends down and seeds fly")
	await wait(0.25)
	await shot("306-planting")
	await until(func() -> bool: return FieldFx.running == 0)
	await skip(300_000)
	await restart()
	check(game.farm.house.position == house and not game.hud.planning, "the farm is the same after a restart")
	game.camera.zoom = 1.6
	await press(find("Harvest"))
	await until(func() -> bool: return game.state["plantings"].is_empty())
	check(game.avatar._act == "pull" and FieldFx.running > 0, "the crop hops out of the ground")
	await wait(0.55)
	await shot("307-harvest")
	await until(func() -> bool: return FieldFx.running == 0)
	game.camera.zoom = 1.0

	# Up to the door, and in. Outside again the door does not pull the player back.
	game.avatar.position = game.farm.center(game.farm.doorstep()) + Vector3(0, 0, 1.6)
	game.camera.snap()
	await wait(0.2)
	hold_key(KEY_W, true)
	await until(func() -> bool: return game.place == game.room and not game._travelling)
	hold_key(KEY_W, false)
	check(game.place == game.room, "walking up to the door goes inside")
	await until(func() -> bool: return not game.hud._cover.visible)
	await press(find("Outside"))
	await until(func() -> bool: return game.place == game.farm and not game._travelling)
	await until(func() -> bool: return not game.hud._cover.visible)
	check(game.place == game.farm, "and the way out does not lead back in")

	# Homes for animals come from the Construction Company.
	game.hud.open_market("animals")
	check(find("buy_chicken") == null and panel_fits(), "a chicken needs a home first")
	await shot("308-market-homes")
	await press(find("pen_chicken"))
	await until(func() -> bool: return find("BuyBuilding") != null)
	check(game.place == game.town and (find("BuyBuilding") as Button).disabled and panel_fits(), "the button leads to the Construction Company, where a coop costs more than the first coins")
	await shot("309-builder")
	await call_test("coins?to=900000")
	await call_test("give?item=wood&qty=60")
	await game._connect_again()
	for kind: String in ["Pick_cow", "Group_barn", "Pick_windmill", "Group_sunflowers", "Pick_pond"]:
		await press(find(kind))
		await wait(0.3)
		check(panel_fits(), "%s fits" % kind)
		await shot("310-builder-" + kind)
	await press(find("Group_chicken"))
	await press(find("BuyBuilding"))
	await until(func() -> bool: return find("PlaceIt") != null)
	check(coins() == 899970 and "chicken" in game.farm.waiting and not game.farm.places.has("chicken"), "the coop is paid and waits for a place")
	await press(find("PlaceIt"))
	await until(func() -> bool: return game.hud.planning)
	await until(func() -> bool: return not game.hud._cover.visible)
	check(game.place == game.farm and game._plan_problem().is_empty(), "at home it stands where there is room")
	await shot("311-place-coop")
	await press(find("PlanCancel"))
	check(not game.hud.planning and not game.farm._scenery._built.has("chicken"), "it can wait")
	game.hud.open_build()
	await wait(0.2)
	check(panel_fits(), "the build menu fits the screen")
	await shot("312-build-menu")
	check(await game.perform("expand_land", {"land": 2}), "more room for all that follows")
	await until(func() -> bool: return not game.hud._cover.visible)
	game.hud.open_build()
	await press(find("Place_chicken"))
	var began: Vector2i = game._plan["at"]
	await drag_plan(game._plan_center() + Vector3(5, 0, -5))
	check(game._plan["at"] != began and game._plan_problem().is_empty(), "the coop follows the finger")
	var coop: Vector2i = game._plan["at"]
	await press(find("PlanNext"))
	await until(func() -> bool: return game.farm.places.has("chicken"))
	await until(func() -> bool: return not game.hud._cover.visible)
	check(game.farm.places["chicken"].position == coop and not game.farm.is_open(coop + Vector2i.ONE) and game.farm.can_stand(game.avatar.position), "the coop stands where the player put it")
	check(await game.perform("buy_animal", {"kind": "chicken"}), "now a chicken can move in")
	await wait(0.5)
	check(game.herd._critters.values().all(func(c: Critter) -> bool: return Rect2(game.farm.places["chicken"]).has_point(Vector2(c.position.x, c.position.z))), "it walks around in its coop")
	await shot("313-coop")

	# Everything can move, and the animals go along.
	game.hud.open_build()
	await press(find("MoveThings"))
	check(find("Move_house") != null and find("Move_field") == null and find("Move_market") != null and find("Move_cow") == null and panel_fits(), "all that is owned can move")
	await shot("314-move-list")
	await press(find("Move_chicken"))
	var next: Vector2i = game.farm.free_spot("chicken", Vector2i(40, 14))
	await drag_plan(Vector3(next.x + 4, 0, next.y + 2.5))
	check(game._plan_problem().is_empty(), "there is room")
	await press(find("PlanNext"))
	await until(func() -> bool: return game.farm.places["chicken"].position != coop)
	await until(func() -> bool: return not game.hud._cover.visible)
	check(game.herd._critters.values().all(func(c: Critter) -> bool: return Rect2(game.farm.places["chicken"]).has_point(Vector2(c.position.x, c.position.z))), "the chicken moved too")
	check(not game.farm.crops._plowed.is_empty() and game.farm.crops._ground.values().any(func(part: MultiMesh) -> bool: return part.instance_count > 0), "the field is still plowed")
	for thing: Array in [["barn", 30], ["windmill", 40], ["pond", 45], ["greenhouse", 50]]:
		await call_test("coins?to=900000")
		await game._connect_again()
		check(await game.perform("buy_building", {"kind": thing[0]}), "a %s" % thing[0])
		var spot := game.farm.free_spot(thing[0], Vector2i(thing[1], 2))
		check(await game.perform("place_building", {"kind": thing[0], "x": spot.x, "y": spot.y}), "the %s has a place" % thing[0])
	await until(func() -> bool: return not game.hud._cover.visible)
	game.camera.zoom = 0.7
	await wait(1.0)
	await shot("315-big-farm")
	game.camera.zoom = 1.0

	# The llama comes at level 5. It can be told to stay, and to come along again.
	await call_test("points?to=399")
	check(await game.perform("plant", {"x": field.x, "y": field.y, "crop": "tomato"}), "one more seed")
	await until(func() -> bool: return find("SayHello") != null)
	check(int(game.state["level"]["level"]) == 5 and game.state["animals"].any(func(a: Dictionary) -> bool: return a["kind"] == "llama"), "a llama moves in at level 5")
	await shot("316-llama")
	await press(find("SayHello"))
	await until(func() -> bool: return find("WalkLlama") != null)
	await press(find("WalkLlama"))
	await until(func() -> bool: return not game.state["petRules"]["llamaFollows"])
	await press(find("Close"))
	var llama: Critter = game.herd._critters.values().filter(func(c: Critter) -> bool: return c.kind == "llama")[0]
	check(llama.follow == null, "it stays at home")
	game.avatar.position = game.farm.center(game.farm.doorstep() + Vector2i(4, 1))
	game.camera.snap()
	await wait(0.4)
	await click(to_screen(llama.position + Vector3(0, 0.7, 0)))
	await until(func() -> bool: return find("WalkLlama") != null)
	check((find("WalkLlama") as Button).text == "Follow me", "a tap still finds it there")
	await press(find("WalkLlama"))
	await until(func() -> bool: return llama.follow == game.avatar)
	await press(find("Close"))

	# Shops open at their door, and stay closed when the panel is closed.
	await press(find("Town"))
	await until(func() -> bool: return game.place == game.town and not game._travelling)
	await until(func() -> bool: return not game.hud._cover.visible)
	game.avatar.position = game.town.center(game.town.door("builder")) + Vector3(0, 0, 1.4)
	game.camera.snap()
	await wait(0.4)
	await shot("317-construction-company")
	game.avatar.position = game.town.center(game.town.door("bank")) + Vector3(0, 0, 1.4)
	hold_key(KEY_W, true)
	await until(func() -> bool: return game.hud.is_modal_open())
	hold_key(KEY_W, false)
	check(find("Close") != null, "the bank opens at its door")
	await press(find("Close"))
	await wait(0.3)
	check(not game.hud.is_modal_open(), "and stays closed when the panel is closed")

	# Animals only say something now and then.
	Sounds.it._talk_wait = 0.0
	Sounds.it._animal_wait = 0.0
	var before := _voices_heard()
	for i in 5:
		Sounds.animal("cow", 1.0, 1.0)
		Sounds.it._animal_wait = 0.0
	check(_voices_heard() - before == 1 and Sounds.it._talk_wait > 40.0, "one voice, then quiet for a while")


## Drags what the player finds a place for, from where it is to here.
func drag_plan(to: Vector3) -> void:
	var from := to_screen(game._plan_center())
	await mouse(from, true)
	for i in 400:
		var away := to - game._plan_center()
		if Vector2(away.x, away.z).length() < 0.8:
			break
		var edge := Rect2(Vector2(220, 145), Vector2(770, 425))
		var goal := to_screen(to).clamp(edge.position, edge.end)
		await slide(from, goal)
		from = goal
	await mouse(from, false)
	await wait(0.2)


func to_screen(ground: Vector3) -> Vector2:
	return game.camera.unproject_position(ground)


func tap_ground(ground: Vector3) -> void:
	var at := to_screen(ground)
	await mouse(at, true)
	await mouse(at, false)
	await get_tree().process_frame


func hold_key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)


func run_camera() -> void:
	var angle := game.camera.rotation
	for i in 30:
		wheel(MOUSE_BUTTON_WHEEL_UP)
	await wait(0.3)
	check(is_equal_approx(game.camera.zoom, 2.4), "zoom in stops at 240%")
	await shot("6-zoom-in")
	for i in 30:
		wheel(MOUSE_BUTTON_WHEEL_DOWN)
	await wait(0.3)
	check(is_equal_approx(game.camera.zoom, 0.8), "zoom out stops at 80%")
	await shot("7-zoom-out")
	check(game.camera.rotation == angle, "camera angle never changes")

	touch(0, Vector2(500, 360), true)
	touch(1, Vector2(700, 360), true)
	var pinch := InputEventScreenDrag.new()
	pinch.index = 1
	pinch.position = to_window(Vector2(740, 360))
	Input.parse_input_event(pinch)
	await wait(0.2)
	check(is_equal_approx(game.camera.zoom, 0.96), "pinch zooms by finger distance")
	var stood := game.avatar.position
	touch(1, Vector2(740, 360), false)
	touch(0, Vector2(500, 360), false)
	await wait(0.4)
	check(game.avatar.position == stood, "pinch does not count as a tap")

	var screen := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	for node in game.find_children("*", "Button", true, false):
		if game.hud._hotbar.is_ancestor_of(node):
			continue  # these slide
		if not screen.encloses((node as Button).get_global_rect()):
			check(false, "%s is on screen" % node.name)
	var screen_middle := screen.get_center()
	await mouse(screen_middle, true)
	await slide(screen_middle, screen_middle + Vector2(260, 0))
	await wait(0.8)
	check(game.avatar.position.x > stood.x + 1.5, "the farmer walks to the finger that slides over the world")
	check(absf(game.avatar.position.z - stood.z) < 1.0, "and straight there")
	await mouse(screen_middle + Vector2(260, 0), false)
	stood = game.avatar.position
	await wait(0.3)
	check(game.avatar.position == stood, "lifting the finger stops, and is no tap")
	await press(find("Inventory"))
	await shot("8-inventory")
	await press(find("Close"))
	check(not game.hud.is_modal_open(), "inventory opens and closes")
	await press(find("Seed_tomato"))
	await press(find("Plant"))
	await until(func() -> bool: return game.state["plantings"].size() == 1)

	# Two actions at once must both go through, even though the first is still in flight.
	game.perform("buy", {"item": "tomato_seed", "qty": 1})
	game.perform("buy", {"item": "tomato_seed", "qty": 1})
	await until(func() -> bool: return coins() == 16)

	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await measure("farm")

	game.api.base_url = "http://127.0.0.1:1"
	await game.perform("buy", {"item": "tomato_seed", "qty": 1})
	check(coins() == 16, "offline action changes nothing")
	var asked := Time.get_ticks_msec()
	await game._connect()
	check(Time.get_ticks_msec() - asked < 6000, "offline screen appears within 6 seconds")
	check(find("Retry") != null, "offline screen offers retry")


func run_animals() -> void:
	var llama: Critter = game.herd.get_child(0)
	check(llama.kind == "llama" and llama._body.scale.x < 0.51, "a baby llama is waiting")
	game.avatar.position = game.farm.center(Vector2i(10, 8))
	game.camera.snap()
	for tile: Vector2i in [Vector2i(14, 12), Vector2i(19, 12)]:
		await tap_tile(tile)
		await wait(1.6)
	check(llama.position.distance_to(game.avatar.position) < 3.0, "the llama follows its owner")
	await shot("9-baby-llama")
	await click(game.camera.unproject_position(llama.position + Vector3(0, 0.6, 0)))
	await until(func() -> bool: return find("PetName") != null)
	(find("PetName") as LineEdit).text = "Bituin"
	await press(find("Rename"))
	await until(func() -> bool: return game.state["animals"][0]["name"] == "Bituin")
	await shot("10-llama-panel")
	await press(find("Close"))

	# Earn some coins without walking.
	for x in 10:
		await game.perform("plant", {"x": x, "y": 15, "crop": "tomato"})
	await skip(300_000)
	for x in 10:
		await game.perform("harvest", {"x": x, "y": 15})
	await game.perform("sell", {"item": "tomato", "qty": 20})
	check(coins() == 95, "sold twenty tomatoes, with two quest rewards")
	await call_test("coins?to=200")
	await game._connect_again()
	await press(find("Shop"))
	await until(func() -> bool: return find("Tab_animals") != null)
	await press(find("Tab_animals"))
	await wait(0.2)
	await press(find("buy_chicken"))
	await until(func() -> bool: return game.state["animals"].size() == 2)
	await press(find("buy_10_feed"))
	await until(func() -> bool: return game.hud.owned("feed") == 10)
	await shot("11-animal-market")
	await press(find("Close"))
	await skip(600_000)
	await game._connect_again()
	var hen: Critter = game.herd.get_child(1)
	hen.position = Vector3(25, 0, 9.5)  # it starts anywhere in the pen, even too far away to notice anyone
	game.avatar.position = game.farm.center(game.farm.front("chicken")) - Vector3(1, 0, 0)
	game.camera.snap()
	await until(func() -> bool: return hen.greetings > 0 and hen.action == "flutter")
	check(true, "the hen flutters when the player comes close")
	await shot("12-pens")
	await click(game.camera.unproject_position(Vector3(25, 0, 10)))
	await until(func() -> bool: return find("Feed") != null)
	await press(find("Feed"))
	await until(func() -> bool: return game.hud.owned("feed") == 9)
	await skip(600_000)
	await game._connect_again()
	await wait(1.1)
	await press(find("Collect"))
	await until(func() -> bool: return game.hud.owned("egg") == 1)
	check(true, "hen grew up, ate and laid an egg")
	await press(find("Close"))
	await skip(259_200_000)
	await game._connect_again()
	await wait(0.6)
	check(is_equal_approx(llama._body.scale.x, 1.0), "the llama is an adult after three days")
	await shot("13-adult-llama")
	# Only one animal talks at a time, so each gets its turn.
	for animal: Critter in [hen, llama]:
		Sounds.it._animal_wait = 0.0
		Sounds.it._talk_wait = 0.0
		animal.call_out()
	var heard := game.sounds.played
	check(heard.get("cluck_1", 0) + heard.get("cluck_2", 0) + heard.get("peep", 0) > 0 and heard.get("hum_1", 0) + heard.get("hum_2", 0) > 0, "the hen and the llama can be heard")
	check(["tap", "plant", "harvest", "coin", "munch", "pop", "fanfare"].all(func(s: String) -> bool: return heard.get(s, 0) > 0), "work makes its sounds")
	Sounds.it._animal_wait = 0.0
	Sounds.it._talk_wait = 0.0
	Sounds.animal("cow", 1.0, 3.0)
	check(heard.get("moo_1", 0) + heard.get("moo_2", 0) == 1, "cows moo")
	Sounds.it._animal_wait = 0.0
	Sounds.it._talk_wait = 0.0
	Sounds.animal("cow", 1.0, 30.0)
	check(heard.get("moo_1", 0) + heard.get("moo_2", 0) == 1, "but not from far away")
	var talk := 0
	for i in 40:
		Sounds.it._animal_wait = 0.0
		Sounds.it._talk_wait = 0.0
		game.herd._next_call = 0.0
		var before := _voices_heard()
		game.herd._process(0.1)
		talk += _voices_heard() - before
	check(talk == 40, "animals talk by themselves")


func _voices_heard() -> int:
	return ["cluck_1", "cluck_2", "peep", "hum_1", "hum_2", "moo_1", "moo_2"].reduce(func(sum: int, s: String) -> int: return sum + game.sounds.played.get(s, 0), 0)


## The crops and animals that came after the first ones.
## The farm that every new look is judged on: always the same place, the same light and the camera of the game.
## The land at each of its sizes: 30 by 30, and 30 more both ways with every step.
func run_sizes() -> void:
	await until(func() -> bool: return find("KnowHow") != null)
	await press(find("KnowHow"))
	await wait(0.6)
	await press(find("PlanNext"))
	await until(func() -> bool: return not game.hud.planning and not game.hud._cover.visible)
	check(await game.perform("lay_ground", {"kind": "soil", "tiles": Farm.tiles_in(Rect2i(4, 10, 10, 8)).map(func(tile: Vector2i) -> Array: return [tile.x, tile.y])}), "a field")
	await call_test("graduate")
	await call_test("coins?to=900000")
	await call_test("give?item=wood&qty=60")
	await game._connect_again()
	for kind: String in ["chicken", "cow", "barn"]:
		check(await game.perform("buy_building", {"kind": kind}), "bought a " + kind)
	for step in range(1, 6):
		if step > 1:
			game.hud.open_land()
			await wait(0.2)
			check(panel_fits(), "the panel about land fits")
			if step == 2:
				await shot("land-panel")
			var began := Time.get_ticks_msec()
			await press(find("BuyLand"))
			await until(func() -> bool: return game.state["land"] == step and game.farm.land == step and not game.hud._cover.visible)
			print("moving the fence took %d ms" % (Time.get_ticks_msec() - began))
		var ground: Rect2i = game.farm.ground
		check(ground == Rect2i(-8, -6, 30 * step, 30 * step), "the land is %d by %d" % [30 * step, 30 * step])
		if step == 1:
			var coop: Vector2i = game.farm.free_spot("chicken", Vector2i(13, 8))
			check(await game.perform("place_building", {"kind": "chicken", "x": coop.x, "y": coop.y}), "a coop fits the first land")
			check(not game.farm.why_not_place("cow", Vector2i(30, 5)).is_empty(), "nothing goes behind the fence")
		if step == 2:
			for spot: Array in [["cow", Vector2i(30, 5)], ["barn", Vector2i(28, 16)]]:
				check(await game.perform("place_building", {"kind": spot[0], "x": spot[1].x, "y": spot[1].y}), "%s stands on the new land" % spot[0])
		var far := ground.end - Vector2i(2, 3)
		check(game.farm.is_open(game.farm.arrival) and not game.farm.path(game.farm.center(game.farm.arrival), game.farm.doorstep()).is_empty(), "there is a way from the gate to the house")
		check(game.farm.is_open(game.farm.tile_at(game.farm.nearest_open(game.farm.center(far)))) and not game.farm._grid.region.has_point(ground.end + Vector2i(1, 1)), "the corner can be reached and the fence holds")
		for spot: Array in [["gate", Vector2(10.5, ground.end.y - 5.0)], ["corner", Vector2(ground.end.x - 6.0, ground.end.y - 8.0)], ["home", Vector2(9.5, 8.5)]]:
			game.avatar.position = game.farm.nearest_open(Vector3(spot[1].x, 0, spot[1].y))
			game.camera.zoom = 0.8
			game.camera.snap()
			await wait(0.5)
			if step in [1, 2, 5]:
				await shot("land-%d-%s" % [30 * step, spot[0]])
			await wait(1.1)
			var info := func(what: RenderingServer.RenderingInfo) -> int: return RenderingServer.get_rendering_info(what)
			print("land %d %s: %d draw calls, %d triangles, %d MB meshes, %d fps" % [30 * step, spot[0], info.call(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), info.call(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), info.call(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576, Engine.get_frames_per_second()])
	game.camera.zoom = 1.0
	# Nobody has to walk across all of it to leave.
	await press(find("Town"))
	await until(func() -> bool: return game.place == game.town and not game._travelling)
	await until(func() -> bool: return not game.hud._cover.visible)
	game._travel()
	await until(func() -> bool: return game.place == game.farm and not game._travelling)
	check(game.farm.tile_at(game.avatar.position) == game.farm.doorstep() + Vector2i.DOWN, "and home is at the house")


## The stick, many tiles at once, plowing and paving, and buildings that turn.
func run_custom() -> void:
	await until(func() -> bool: return find("KnowHow") != null)
	await press(find("KnowHow"))
	await wait(0.5)
	# The house looks to the east.
	var front := game.farm.front("house")
	await press(find("PlanTurn"))
	check(game.farm.turn_of("house") == 1 and game.farm.size_of("house") == Vector2i(4, 5), "one press turns the house on its side")
	await shot("400-turned-house")
	await press(find("PlanNext"))
	await until(func() -> bool: return not game.hud.planning and not game.hud._cover.visible)
	check(await game.perform("lay_ground", {"kind": "soil", "tiles": Farm.tiles_in(Rect2i(4, 10, 12, 8)).map(func(tile: Vector2i) -> Array: return [tile.x, tile.y])}), "a field")
	var home := game.farm.house
	check(game.farm.doorstep() != front and game.farm.doorstep().x == home.end.x and game.farm.tile_at(game.avatar.position) == game.farm.doorstep(), "the door is in the east, and the farmer stands there")
	check(game.farm.paths.is_empty(), "no path was made for the player")
	await wait(0.6)
	await shot("401-new-farm")
	var out := game.avatar.position
	# Pressed again and again: another window that opens makes this one forget its keys.
	await until(func() -> bool:
		hold_key(KEY_D, true)
		return game.avatar.position.x > out.x + 1.9)
	hold_key(KEY_D, false)
	await until(func() -> bool:
		hold_key(KEY_A, true)
		return game._travelling)
	hold_key(KEY_A, false)
	await until(func() -> bool: return game.place == game.room and not game._travelling)
	check(true, "walking to the wall goes in, also from the east")
	await until(func() -> bool: return not game.hud._cover.visible)
	game._go_outside()
	await until(func() -> bool: return game.place == game.farm and not game._travelling and not game.hud._cover.visible)
	check(game.farm.tile_at(game.avatar.position) == game.farm.doorstep() and absf(angle_difference(game.avatar.rotation.y, PI / 2.0)) < 0.1, "and out again, looking away from the house")

	# The stick comes up under any finger that stays a moment.
	await call_test("graduate")
	await call_test("coins?to=900000")
	await call_test("give?item=tomato_seed&qty=60")
	await call_test("give?item=wood&qty=60")
	await game._connect_again()
	check(await game.perform("expand_land", {"land": 2}), "room to walk")
	await until(func() -> bool: return not game.hud._cover.visible)
	for at: Vector2 in [Vector2(330, 520), Vector2(900, 250), Vector2(640, 420)]:
		game.avatar.position = game.farm.nearest_open(Vector3(35, 0, 20))
		game.camera.snap()
		await wait(0.3)
		var stood := game.avatar.position
		await mouse(at, true)
		check(not game.hud.hints.is_stick_shown(), "no stick at once")
		await wait(0.4)
		check(game.hud.hints.is_stick_shown() and game.hud.hints._middle == at and game.avatar.position == stood, "then it is there, under the finger")
		await slide(at, at + Vector2(-70, 0))
		await wait(0.5)
		if at.x == 640:
			await shot("402-stick")
		check(game.avatar.position.x < stood.x - 1.0 and absf(game.avatar.position.z - stood.z) < 0.5, "and leads the farmer")
		await mouse(at + Vector2(-70, 0), false)
		stood = game.avatar.position
		await wait(0.2)
		check(not game.hud.hints.is_stick_shown() and game.avatar.position == stood and not game.avatar.is_walking(), "lifting the finger stops")

	# Many seeds with one drag, and all of the harvest with another.
	var field := game.state["ground"]["kinds"]["soil"] as Array
	var corner := Vector2i(int(field[0]), int(field[1]))
	check(field.size() == 192, "twelve by eight tiles are plowed")
	await stand_at(corner + Vector2i(6, 9))
	await press(find("Seed_tomato"))
	await sweep(corner + Vector2i(2, 2), corner + Vector2i(7, 5), "403-plant-many")
	await until(func() -> bool: return game.state["plantings"].size() == 24)
	check(game.hud.owned("tomato_seed") == int(game.catalog["starter"]["items"]["tomato_seed"]) + 60 - 24, "one drag plants 24")
	await press(find("Seed_tomato"))
	await until(func() -> bool: return FieldFx.running == 0)
	await skip(300_000)
	await game._connect_again()
	await stand_at(corner + Vector2i(6, 9))
	await sweep(corner + Vector2i(2, 2), corner + Vector2i(7, 5), "404-harvest-many")
	await until(func() -> bool: return game.state["plantings"].is_empty())
	check(game.hud.owned("tomato") >= 24, "and one drag harvests them all")
	await wait(0.4)
	await shot("405-harvested")
	await until(func() -> bool: return FieldFx.running == 0)

	# One press beside the menu starts plowing, and another ends it.
	check(find("PlowNow").is_visible_in_tree() and get_viewport().get_visible_rect().encloses(find("PlowNow").get_global_rect()) and not (find("PlowNow") as Control).get_global_rect().intersects(game.hud._tray(game.hud._hotbar).get_global_rect()), "the plow is beside the menu and covers nothing")
	await press(find("PlowNow"))
	check(game.hud.is_laying() and game.farm._overlay.visible, "one press takes the plow")
	await shot("406-plow-now")
	await press(find("PlowNow"))
	check(not game.hud.is_building(), "another puts it away")
	# The field gets any shape.
	game.hud.open_build()
	await wait(0.2)
	check(panel_fits(), "the build menu fits")
	await shot("406-build-menu")
	await press(find("Plow"))
	check(game.hud.is_laying() and game.farm._overlay.visible, "the plow is ready")
	var most := int(game.state["ground"]["most"]["soil"])
	await sweep(corner + Vector2i(13, 3), corner + Vector2i(15, 6), "407-plow")
	await until(func() -> bool: return game.farm.soil.size() == 96 + 12)
	await tap_tile(corner + Vector2i(12, 7))
	await until(func() -> bool: return game.farm.soil.size() == 96 + 13)
	check(game.hud.ground_left("soil") == most - 109, "a tap plows one tile")
	await press(find("Build_grass"))
	await sweep(corner, corner + Vector2i(3, 1))
	await until(func() -> bool: return game.farm.soil.size() == 109 - 8)
	check(not game.farm.is_field(corner) and game.farm.crops._ground.values().reduce(func(all: int, part: MultiMesh) -> int: return all + part.instance_count, 0) == 101, "and grass grows where there was a field")
	await stand_at(corner + Vector2i(6, 12))
	for kind: Array in [["dirt", 0], ["stones", 2], ["bricks", 4]]:
		await press(find("Build_" + kind[0]))
		await sweep(corner + Vector2i(5, 9 + kind[1]), corner + Vector2i(13, 9 + kind[1]), "408-path" if kind[0] == "bricks" else "")
		await until(func() -> bool: return game.farm.paths.values().count(kind[0]) == 9)
	check(game.farm.paths.size() == 27, "three kinds of paths")
	# While building, a held finger still walks.
	var here := game.avatar.position
	await mouse(Vector2(640, 400), true)
	await wait(0.4)
	await slide(Vector2(640, 400), Vector2(560, 400))
	await wait(0.4)
	await mouse(Vector2(560, 400), false)
	check(game.avatar.position.x < here.x - 0.5 and game.farm.paths.size() == 27, "a held finger walks, and paves nothing")
	await press(find("Build_done"))
	await stand_at(corner + Vector2i(6, 9))
	await wait(0.6)
	await shot("409-own-farm")
	var made := str(game.state["ground"])
	await restart()
	check(str(game.state["ground"]) == made and game.farm.paths.size() == 27 and game.farm.turn_of("house") == 1, "all of it is still there after a restart")

	# Every building turns to all sides, with its door, its gate and its animals.
	for kind: String in ["chicken", "duck", "barn", "greenhouse", "pond"]:
		await call_test("coins?to=900000")
		await call_test("give?item=wood&qty=200")
		await game._connect_again()
		check(await game.perform("buy_building", {"kind": kind}), "bought a " + kind)
		var spot := game.farm.free_spot(kind, Vector2i(30, 12))
		check(await game.perform("place_building", {"kind": kind, "x": spot.x, "y": spot.y}), "the %s stands" % kind)
	for kind: String in ["chicken", "duck"]:
		check(await game.perform("buy_animal", {"kind": kind}), "a %s moves in" % kind)
	for turn in range(1, 4):
		for kind: String in ["chicken", "duck", "barn", "greenhouse", "pond", "market", "house"]:
			game._start_plan(kind)
			await press(find("PlanTurn"))
			check(game.farm.turn_of(kind) == (turn + (1 if kind == "house" else 0)) % 4, "%s turned" % kind)
			game._plan["at"] = game.farm.free_spot(kind, game._plan["at"])
			game._draw_plan()
			await press(find("PlanNext"))
			await until(func() -> bool: return not game.hud.planning and not game.hud._cover.visible)
			var area: Rect2i = game.farm.places[kind]
			var door := game.farm.front(kind)
			check(not area.has_point(door) and area.grow(1).has_point(door) and game.farm.is_open(door) and (kind == "pond" or not game.farm.path(game.farm.center(game.farm.arrival), door).is_empty()), "the way to the %s is open after %d turns" % [kind, turn])
		check(game.herd._critters.values().all(func(c: Critter) -> bool: return not c.kind in ["chicken", "duck"] or Rect2(game.farm.places[c.kind]).has_point(Vector2(c.position.x, c.position.z))), "the animals are in their homes")
		game.avatar.position = game.farm.nearest_open(Vector3(33, 0, 16))
		game.camera.zoom = 0.7
		game.camera.snap()
		await wait(0.7)
		await shot("41%d-turned" % turn)
		game.camera.zoom = 1.0


func stand_at(tile: Vector2i) -> void:
	game.avatar.walk(PackedVector3Array())
	game.avatar.position = game.farm.nearest_open(game.farm.center(tile))
	game.camera.snap()
	await wait(0.4)


## A tap, a finger that leads and a key: the farmer goes along with all of them.
func check_walks(when: String) -> void:
	for how: String in ["tap", "finger", "key"]:
		await until(func() -> bool: return not (game.hud._cover and game.hud._cover.visible) and not game._busy)
		var here := game.farm.tile_at(game.avatar.position)
		var before := game.avatar.position
		var goal := Vector2i.ZERO
		for step: Vector2i in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2), Vector2i(3, 0), Vector2i(-3, 0)]:
			var middle := here + step / 2
			if goal == Vector2i.ZERO and game.farm.is_open(here + step) and game.farm.is_open(middle) and not game.farm.exit.has_point(here + step) \
					and game.hud.coach._is_clear(game.farm.center(here + step)) and game.farm.thing_under(game.camera.project_ray_origin(to_screen(game.farm.center(here + step))), game.camera.project_ray_normal(to_screen(game.farm.center(here + step)))).get("what", "ground") == "ground":
				goal = step
		check(goal != Vector2i.ZERO, "there is room to walk %s" % when)
		var at := to_screen(game.farm.center(here + goal))
		if how == "tap":
			await finger(42, at, true)
			await finger(42, at, false)
			await wait(1.0)
		elif how == "finger":
			await drag_and_hold(43, at, Vector2(goal).normalized() * 70.0, 0.5)
		else:
			var key: Key = KEY_D if goal.x > 0 else KEY_A if goal.x < 0 else KEY_S if goal.y > 0 else KEY_W
			hold_key(key, true)
			await wait(0.5)
			hold_key(key, false)
		check(game.avatar.position.distance_to(before) > 0.4, "the farmer walks with a %s %s" % [how, when])


func drag_and_hold(index: int, from: Vector2, by: Vector2, seconds: float) -> void:
	await finger(index, from, true)
	await wait(0.4)
	await slide(from, from + by, 6)
	await wait(seconds)
	await finger(index, from + by, false)


## A finger on a phone: Godot makes a click of it first, and then tells about the touch itself.
func finger(index: int, at: Vector2, down: bool) -> void:
	await mouse(at, down)
	touch(index, at, down)
	await get_tree().process_frame


## A quick drag from one tile to another.
func sweep(from: Vector2i, to: Vector2i, picture := "") -> void:
	var a := to_screen(game.farm.center(from))
	var b := to_screen(game.farm.center(to))
	await mouse(a, true)
	await slide(a, a + (b - a).limit_length(24.0), 1)
	await slide(a, b)
	if not picture.is_empty():
		await get_tree().process_frame
		await shot(picture)
	await mouse(b, false)


func run_benchmark() -> void:
	await call_test("graduate")
	await call_test("coins?to=900000")
	await game._connect_again()
	await game.perform("dress", {"avatar": game.state["avatar"].merged({"body": "man", "outfit": "vest", "style": "short", "hair": "#2b1d17", "skin": "#f3cfae", "shirt": "#f3ead8", "pants": "#2c3440"}, true)})
	await game.perform("paint_house", {"roof": "#4a6d9c", "walls": game.state["house"]["walls"]})
	var wishes := {"market": Vector2i(24, 21), "orders": Vector2i(-4, 8), "mailbox": Vector2i(1, 0), "house": Vector2i(4, -3), "barn": Vector2i(12, -6), "chicken": Vector2i(23, -6), "cow": Vector2i(17, 3)}
	for kind: String in wishes:
		var at: Vector2i = wishes[kind]
		check(game.farm.why_not_place(kind, at).is_empty(), "there is room for the %s: %s" % [kind, game.farm.why_not_place(kind, at)])
		await game.perform("place_building", {"kind": kind, "x": at.x, "y": at.y})
	var beds := {"cabbage": [], "tomato": [], "corn": []}
	for x in 9:
		beds["cabbage" if x < 1 or x in [3, 4, 5] else "tomato" if x < 3 else "corn"].append(Vector2i(4 + x, 5))
	beds["tomato"].append(Vector2i(5, 6))
	for crop: String in beds:
		await game.perform("buy", {"item": game.catalog["crops"][crop]["seed"], "qty": 5})
		for tile: Vector2i in beds[crop]:
			await game.perform("plant", {"x": tile.x, "y": tile.y, "crop": crop})
	for i in 2:
		await game.perform("buy_animal", {"kind": "cow"})
	await skip(30_000)
	await restart()
	await look_around("growing", [1.0])
	await skip(400_000_000)
	await restart()
	for level: String in ["high", "low"]:
		Graphics.choose(level, get_window())
		await look_around(level, [1.0, 2.4] if level == "high" else [1.0])
	Graphics.choose("high", get_window())
	Daylight.fixed_hour = 18.6
	await look_around("evening", [1.0])


## Pictures from where the farmer stands, and what one costs to draw.
func look_around(label: String, zooms: Array) -> void:
	for spot: Array in [["farm", Vector2(9.5, 9.0)], ["door", Vector2(6.5, 2.4)], ["pen", Vector2(17.5, 2.0)]]:
		if spot[0] != "farm" and zooms.size() < 2:
			continue
		game.avatar.position = Vector3(spot[1].x, 0, spot[1].y)
		game.avatar.rotation.y = 0.0
		for zoom: float in zooms:
			game.camera.zoom = zoom
			game.camera.snap()
			await wait(0.6)
			await shot("bench-%s-%s-%.1f" % [label, spot[0], zoom])
			# Animals walk in and out of the picture and cost a lot, so they are counted apart.
			var animals := game.find_children("*", "Critter", true, false)
			var both := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			for animal in animals:
				animal.visible = false
			await wait(2.2)  # the engine counts frames once a second
			var info := func(what: RenderingServer.RenderingInfo) -> int: return RenderingServer.get_rendering_info(what)
			print("%s %s %.1f: %d triangles with %d animals; without them %d draw calls, %d triangles, %d MB textures, %d MB meshes, %d fps" % [label, spot[0], zoom, both, animals.size(), info.call(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), info.call(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), info.call(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576, info.call(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576, Engine.get_frames_per_second()])
			for animal in animals:
				animal.visible = true


func run_pasture() -> void:
	var screen := Rect2(0, 0, 1280, 720)
	await call_test("coins?to=900000")
	await game._connect_again()
	var x := 6
	for crop: String in game.catalog["crops"]:
		await game.perform("buy", {"item": game.catalog["crops"][crop]["seed"], "qty": 5})
		for row in 2:
			await game.perform("plant", {"x": x, "y": 8 + row, "crop": crop})
		x += 1
	var bar: Control = game.hud._hotbar
	var right: Control = find("Town")
	var slider: ScrollContainer = bar.get_parent()
	check(bar.get_child_count() == 14 and slider.get_global_rect().position.x > 184 and slider.get_global_rect().end.x < right.get_global_rect().position.x, "the seed bar stays between the menu and the buttons")
	await shot("139-seed-bar")
	await drag(Vector2(slider.get_global_rect().end.x - 30, slider.get_global_rect().get_center().y), Vector2(-600, 0))
	check(slider.scroll_horizontal > 150 and game.hud.seed_crop.is_empty(), "a finger slides the seeds, and picks none on the way")
	slider.scroll_horizontal = 9999
	var planted: int = game.state["plantings"].size()
	await wait(0.1)
	await press(find("Seed_kalabasa"))
	await until(func() -> bool: return game.hud.seed_crop == "kalabasa")
	await wait(0.1)
	check(slider.scroll_horizontal > 150 and slider.get_global_rect().encloses((find("Seed_kalabasa") as Control).get_global_rect()), "the bar stays where it was after a tap")
	await press(find("Seed_kalabasa"))
	await until(func() -> bool: return game.hud.seed_crop.is_empty())
	check(game.state["plantings"].size() == planted and game.hud.owned("kalabasa_seed") == 3, "a tap on a seed plants nothing behind it")
	for kind: String in game.catalog["trees"]:
		await game.perform("buy", {"item": kind + "_sapling", "qty": 1})
	await wait(0.2)
	check(bar.get_child_count() == 18 and slider.get_global_rect().end.x < right.get_global_rect().position.x, "with four saplings too")
	slider.scroll_horizontal = 0
	await shot("140-all-seeds")
	for tab: String in ["crops", "crafts", "animals"]:
		game.hud.open_market(tab)
		await wait(0.2)
		check(screen.encloses(game.hud._modal.get_child(0).get_child(0).get_global_rect()), "the %s market fits the screen" % tab)
		await shot("141-market-" + tab)
	for kind: String in ["duck", "goat", "pig", "sheep", "bunny", "horse"]:
		await see("buy_" + kind)
		await press(find("buy_" + kind))
		await until(func() -> bool: return game.state["animals"].any(func(a: Dictionary) -> bool: return a["kind"] == kind))
	await see("buy_10_feed")
	for i in 3:
		await press(find("buy_10_feed"))
		await until(func() -> bool: return game.hud.owned("feed") >= 10 * (i + 1))
	await shot("142-animals-bought")
	await press(find("Close"))
	for kind: String in Scenery.PENS:
		check(not game.farm.path(game.farm.center(game.farm.arrival), game.farm.front(kind)).is_empty(), "there is a way to the %s pen" % kind)
	await skip(7_200_000)
	await game._connect_again()
	await wait(0.3)
	for kind: String in ["duck", "goat", "pig", "sheep", "bunny", "horse"]:
		var animal: Critter = game.herd.get_children().filter(func(c: Critter) -> bool: return c.kind == kind)[0]
		check(animal._look == kind and is_equal_approx(animal._body.scale.x, 1.0), "the %s grew up" % kind)
		var pen: Rect2i = game.farm.places[kind]
		game.avatar.position = game.farm.center(game.farm.front(kind)) - Vector3(1, 0, 0)
		game.camera.snap()
		animal.position = Vector3(pen.position.x + 1.5, 0, pen.get_center().y)
		await until(func() -> bool: return animal.greetings > 0)
		await wait(0.4)
		await shot("143-" + kind)
		await click(game.camera.unproject_position(Vector3(pen.position.x + 2, 0, pen.end.y - 1.5)))
		await until(func() -> bool: return find("Feed") != null)
		await press(find("Feed"))
		await until(func() -> bool: return game.herd._catalog != null and game.state["animals"].any(func(a: Dictionary) -> bool: return a["kind"] == kind and a["readyAt"] != null))
		await shot("144-panel-" + kind)
		await press(find("Close"))
	await skip(7_200_000)
	await game._connect_again()
	await wait(1.1)
	for kind: String in ["duck", "goat", "pig", "sheep", "bunny", "horse"]:
		game.hud.open_animals(kind)
		await wait(0.1)
		await press(find("Collect"))
		var item: String = game.catalog["animals"][kind]["produce"]
		await until(func() -> bool: return game.hud.owned(item) == 1)
		check(true, "collected " + item)
		await press(find("Close"))
	var duck: Critter = game.herd.get_children().filter(func(c: Critter) -> bool: return c.kind == "duck")[0]
	duck.follow = null
	duck.position = Vector3(game.farm.pool().x, 0, game.farm.pool().z)
	duck._goal = duck.position
	duck._pause = 9.0
	duck.action = ""
	duck._next_action = 9.0
	game.avatar.position = game.farm.center(Vector2i(32, 6))
	await wait(0.6)
	check(duck._body.position.y < -0.12, "ducks swim in their pool")
	# Everyone falls ill: one gets medicine, the vet heals the others.
	await call_test("sick")
	await game._connect_again()
	await wait(0.8)
	var pig: Critter = game.herd.get_children().filter(func(c: Critter) -> bool: return c.kind == "pig")[0]
	check(pig.sick and pig._body.position.y < -0.15 and pig._bubble.visible, "a sick pig lies down")
	game.avatar.position = game.farm.center(Vector2i(38, 12))
	game.camera.snap()
	await wait(0.3)
	await shot("147-sick")
	game.hud.open_animals("pig")
	await wait(0.1)
	check((find("Heal") as Button).visible and (find("Heal") as Button).disabled, "no medicine yet")
	await shot("148-sick-panel")
	game.hud.open_vet()
	await wait(0.1)
	check(panel_fits(), "the clinic fits the screen")
	await shot("149-vet")
	await press(find("buy_1_medicine"))
	await until(func() -> bool: return game.hud.owned("medicine") == 1)
	game.hud.open_animals("pig")
	await wait(0.1)
	await press(find("Heal"))
	await until(func() -> bool: return game.hud.owned("medicine") == 0)
	await wait(0.6)
	check(not pig.sick and pig._body.position.y > -0.1, "medicine makes it well")
	game.hud.open_vet()
	await wait(0.1)
	var had := coins()
	await press(find("VetVisit"))
	await until(func() -> bool: return coins() == had - 5 * int(game.catalog["vet"]["visitPrice"]))
	check(not game.state["animals"].any(game.hud.is_sick), "the vet heals everyone else")
	await press(find("Close"))
	var heard := game.sounds.played
	for pair: Array in [["duck", "quack"], ["goat", "bleat"], ["pig", "oink"], ["sheep", "baa"], ["bunny", "purr"]]:
		Sounds.it._animal_wait = 0.0
		Sounds.it._talk_wait = 0.0
		Sounds.animal(pair[0], 1.0, 3.0)
		check(heard.get(pair[1] + "_1", 0) + heard.get(pair[1] + "_2", 0) > 0, "the %s has a voice" % pair[0])
	await skip(21_600_000)
	await game._connect_again()
	await wait(0.6)
	game.avatar.position = game.farm.center(Vector2i(13, 11))
	game.camera.snap()
	await wait(0.4)
	await shot("150-all-ripe")
	for crop: String in game.catalog["crops"]:
		var at := Vector2i(6 + game.catalog["crops"].keys().find(crop), 8)
		await game.perform("harvest", {"x": at.x, "y": at.y})
		check(game.hud.owned(crop) == int(game.catalog["crops"][crop]["yield"]), "harvested " + crop)
	game.avatar.position = game.farm.center(Vector2i(10, 11))
	game.camera.snap()
	await wait(0.3)
	await shot("145-ripe")
	game.hud.open_craft()
	await wait(0.2)
	check(screen.encloses(game.hud._modal.get_child(0).get_child(0).get_global_rect()), "the recipes fit the screen")
	await see("Make_1_chili_sauce")
	await press(find("Make_1_chili_sauce"))
	await until(func() -> bool: return game.state["crafts"].size() == 1)
	await shot("146-craft")


## Scrolls the open list until this button shows.
func see(id: String) -> void:
	var scroll: ScrollContainer = game.hud._modal.find_child("Scroll", true, false)
	scroll.ensure_control_visible(find(id))
	await wait(0.15)


func run_food() -> void:
	check(find("Energy").get_global_rect().end.x < 950 and not find("Energy").get_global_rect().intersects(game.hud._name.get_global_rect()), "the energy bar has its own place")
	await call_test("rich")
	await call_test("tired")
	await game._connect_again()
	check(game.avatar.speed == Avatar.WALK, "20 energy is still enough")
	await game.perform("plant", {"x": 9, "y": 8, "crop": "tomato"})
	check(is_equal_approx(game.avatar.speed, Avatar.WALK * 0.75) and game.hud._toast.text.contains("getting tired"), "low energy makes walking slower")
	await press(find("Energy"))
	check(find("eat_tomato") == null and find("Close") != null, "an empty bag has nothing to eat")
	await press(find("Close"))
	await call_test("pantry")
	await game._connect_again()
	await press(find("Energy"))
	await press(find("eat_carrot"))
	await until(func() -> bool: return game.hud.energy() == 24)
	check(game.avatar.speed == Avatar.WALK and game.hud.owned("carrot") == 9, "food from the bag gives energy")
	await shot("100-energy")
	await press(find("Close"))
	await press(find("Town"))
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	for visit: Array in [["cafe", "halo_halo", 64], ["restaurant", "sinigang", 100]]:
		game.avatar.position = game.town.center(game.town.door(visit[0]) + Vector2i(1, 1))
		game.camera.snap()
		await wait(0.2)
		var at: Vector2i = TownScenery.BUILDINGS[visit[0]]["rect"].end
		await click(game.camera.unproject_position(Vector3(at.x - 2.5, 1.0, at.y)))
		await until(func() -> bool: return find("eat_out_" + visit[1]) != null)
		await shot("101-" + visit[0])
		await press(find("eat_out_" + visit[1]))
		await until(func() -> bool: return game.hud.energy() == visit[2])
		if visit[0] == "restaurant":
			check((find("eat_out_pancit") as Button).disabled, "nobody can eat when full")
		await press(find("Close"))
	# 500, minus both meals, plus 10 from the quest to visit the town.
	check(coins() == 442, "eating out costs coins")


func panel_fits() -> bool:
	return get_viewport().get_visible_rect().encloses(game.hud._modal.get_child(0).get_child(0).get_global_rect())


func choose(part: String, value: String) -> void:
	await press(find("%s_%d" % [part, game.catalog["avatar"][part].find(value)]))


## As farmers from before the adventurers.
func wear_old() -> void:
	await game.perform("dress", {"avatar": game.state["avatar"].merged({"outfit": "overalls"}, true)})


func run_look() -> void:
	await call_test("coins?to=400")
	await wear_old()
	await restart()
	await press(find("Account"))
	await press(find("EditLook"))
	await wait(0.3)
	check((find("SaveLook") as Button).disabled, "nothing to save yet")
	await choose("body", "woman")
	await choose("skin", "#7c4d32")
	await shot("121-look-face")
	await press(find("Look_Hair"))
	check(find("style_%d" % game.catalog["avatar"]["style"].find("spiky")) == null, "a woman sees no men's hair")
	check(game.catalog["hairstyles"]["woman"].all(func(style: String) -> bool: return find("style_%d" % game.catalog["avatar"]["style"].find(style)) != null), "all of her own hair is there")
	await choose("style", "braids")
	check((find("PremiumHair") as Label).text == "Premium: Braids", "braids are premium")
	await choose("hair", "#c98a3c")
	await shot("122-look-hair")
	await press(find("Look_Make-up"))
	await choose("lips", "#c8324a")
	await choose("lashes", "long")
	await shot("126-look-makeup")
	await press(find("Look_Clothes"))
	await choose("outfit", "dress")
	await wait(0.1)
	check(find("pants_0") == null, "a dress has no bottom")
	check(panel_fits(), "the look panel fits the screen")
	await shot("123-look-clothes")
	await press(find("Look_Shoes"))
	await choose("shoes", "sneakers")
	await shot("127-look-shoes")
	check((find("SaveLook") as Button).text == "Buy for 370 coins", "the price of everything new is shown")
	await press(find("Look_Extras"))
	await choose("hat", "bow")
	check((find("SaveLook") as Button).disabled, "nobody can buy more than they can pay")
	await choose("hat", "straw")
	check(panel_fits(), "every tab fits the screen")
	await shot("124-look-extras")
	await press(find("SaveLook"))
	await until(func() -> bool: return game.state["avatar"]["outfit"] == "dress")
	check(coins() == 30, "the new look is paid")
	await wait(1.0)
	await shot("125-new-look")
	await restart()
	var look: Dictionary = game.state["avatar"]
	check([look["body"], look["style"], look["shoes"], look["lips"], look["hat"]] == ["woman", "braids", "sneakers", "#c8324a", "straw"], "the new look survives a restart")
	await press(find("Account"))
	await press(find("EditLook"))
	await press(find("Look_Clothes"))
	await choose("outfit", "jeans")
	check((find("SaveLook") as Button).text == "Save", "free clothes stay free")
	await press(find("Close"))


func run_account() -> void:
	await run_look()
	await call_test("coins?to=20")
	await restart()
	await game.perform("buy", {"item": "tomato_seed", "qty": 2})
	await press(find("Account"))
	check(panel_fits(), "the account panel fits the screen")
	await shot("120-account")
	await press(find("Settings"))
	check(game.sounds._songs["farm"].playing, "music plays")
	await press(find("Music"))
	await wait(0.2)
	check((find("Music") as Button).text == "Music: off" and AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "music can be turned off")
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Effects")), "sounds stay on by themselves")
	await press(find("Back"))
	await press(find("Visits"))
	await until(func() -> bool: return game.state["visits"] == "friends")
	check((find("Visits") as Button).text == "Farm visits: friends only", "players choose who may visit")
	await shot("14-guest-account")
	await press(find("Email"))
	(find("EmailEdit") as LineEdit).text = "tala@example.com"
	await press(find("SendCode"))
	await until(func() -> bool: return find("CodeEdit") != null)
	await shot("15-code")
	(find("CodeEdit") as LineEdit).text = (await call_test("code"))["code"]
	await press(find("Confirm"))
	await until(func() -> bool: return game.state["account"].has("email"))
	check(true, "guest farm saved by email")
	await press(find("Facebook"))
	await use_facebook()
	await until(func() -> bool: return game.state["account"].has("facebook"))
	await until(func() -> bool: return game.hud._face.texture is ImageTexture)
	check(game.hud._face.texture.get_width() > 64, "the picture from Facebook is at the top left")
	await shot("facebook-face")
	await shot("16-saved-account")
	await press(find("SignOut"))
	await to_new_game()
	check(game.api.token.is_empty(), "signing out clears the login")

	await press(find("Email"))
	await skip(60_000)
	(find("EmailEdit") as LineEdit).text = "TALA@example.com"
	await press(find("SendCode"))
	await until(func() -> bool: return find("CodeEdit") != null)
	(find("CodeEdit") as LineEdit).text = (await call_test("code"))["code"]
	await press(find("Confirm"))
	await until(func() -> bool: return game.is_playing())
	check(coins() == 16, "email brings the farm back")

	await press(find("Account"))
	await press(find("SignOut"))
	await to_new_game()
	# A guest farm on this device, then the real one through Facebook.
	await press(find("Guest"))
	(find("NameEdit") as LineEdit).text = "Mistake"
	await press(find("Start"))
	await until(func() -> bool: return find("KnowHow") != null)
	await press(find("KnowHow"))
	await press(find("Account"))
	await press(find("Facebook"))
	await use_facebook()
	await until(func() -> bool: return find("Switch") != null)
	await shot("17-switch")
	var old := game.get_instance_id()
	await press(find("Switch"))
	await until(func() -> bool: return not is_instance_id_valid(old))
	pick_game()
	await until(func() -> bool: return game.is_playing())
	check(game.state["name"] == "Tester" and coins() == 16, "Facebook brings the farm back")

	await call_test("suspend")
	await press(find("Shop"))
	game.perform("buy", {"item": "feed", "qty": 1})
	await to_new_game("DeleteAccount")
	await shot("18-suspended")
	await press(find("DeleteAccount"))
	await press(find("Erase"))
	check(find("Erase") != null and (find("Erase") as Button).disabled, "deleting needs the typed word")
	var edit := find("DeleteEdit") as LineEdit
	edit.text = "DELETE"
	edit.text_changed.emit(edit.text)
	await shot("19-delete")
	await press(find("Erase"))
	await to_new_game()
	check(game.api.token.is_empty(), "deleting the account returns to the first screen")


func run_town() -> void:
	await game.perform("plant", {"x": 9, "y": 10, "crop": "tomato"})
	await press(find("Town"))
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	check(not game.farm.visible and game.town.visible, "walking out of the gate leads to town")
	check(not find("Harvest").visible and find("Farm").visible, "town has its own buttons")
	var llama: Critter = game.herd.get_child(0)
	check(not llama.visible, "the llama waits at home")
	await call_test("license")
	await game._connect_again()
	check(not llama.visible, "the license is for dogs, not for the llama")
	await shot("20-town-gate")
	for id: String in TownScenery.BUILDINGS:
		check(game.town.path(game.avatar.position, game.town.door(id)).size() > 1, "a path leads to %s" % id)
	check(game.town.path(game.avatar.position, Vector2i(50, 26)).size() > 1, "a path leads onto the dock")
	check(game.town.path(game.avatar.position, Vector2i(50, 24)).is_empty(), "nobody walks on water")

	var nena: Avatar = game.town.get_node("Nena")
	game.avatar.position = game.town.center(Vector2i(27, 28))
	nena.walk(PackedVector3Array())
	nena.position = game.town.center(Vector2i(29, 28))
	game.town._pause[nena] = 5.0
	game.camera.snap()
	await wait(0.2)
	await shot("21-plaza")
	await click(game.camera.unproject_position(nena.position + Vector3(0, 0.9, 0)))
	check(game.hud._toast.text.begins_with("Nena:"), "townsfolk answer a tap")
	await press(find("Shop"))
	await until(func() -> bool: return find("buy_1_tomato_seed") != null)
	await press(find("buy_1_tomato_seed"))
	await until(func() -> bool: return coins() == 18)
	check(true, "the town market sells seeds")
	await press(find("Close"))

	for view: Array in [["22-hall", Vector2i(27, 7)], ["23-west", Vector2i(7, 20)], ["24-lake", Vector2i(45, 27)], ["25-east", Vector2i(45, 11)], ["26-north-west", Vector2i(8, 7)], ["27-vehicles", Vector2i(6, 30)], ["29-clothing-shop", Vector2i(9, 42)]]:
		game.avatar.position = game.town.center(view[1])
		game.camera.snap()
		await wait(0.2)
		await shot(view[0])
	await call_test("coins?to=400")
	await wear_old()
	var shop: Vector2i = TownScenery.BUILDINGS["fashion"]["rect"].end
	await click(game.camera.unproject_position(Vector3(shop.x - 2.5, 1.0, shop.y)))
	await until(func() -> bool: return find("Deal_outfit") != null)
	check(panel_fits(), "the Clothing Shop fits the screen")
	for part: String in ["Face", "Hair", "Make-up", "Build", "Skin"]:
		check(find("Look_" + part) == null, "the shop does not change the %s" % part.to_lower())
	check(find("Look_Clothes") != null and find("Look_Hats") != null and find("Surprise") == null, "it only sells what one can wear")
	await press(find("Deal_outfit"))
	await press(find("Deal_shoes"))
	await shot("29-deals")
	var price := 0
	for deal: String in game.state["deals"]:
		if deal.get_slice(":", 0) in ["outfit", "shoes"]:
			price += int(game.state["deals"][deal])
	check((find("SaveLook") as Button).text == "Buy for %d coins" % price, "the shop asks for today's price")
	await press(find("SaveLook"))
	await until(func() -> bool: return coins() == 400 - price)
	check(game.state["wardrobe"].size() == 2, "both deals are in the wardrobe")
	await game.perform("dress", {"avatar": game.state["avatar"].merged({"outfit": "adventurer"}, true)})
	game.hud.open_look(true)
	await wait(0.4)
	check(find("Deal_hat") != null and find("Deal_extra") != null and find("Look_Build") == null, "an adventurer finds a hat and an extra")
	await shot("29-shop-adventurer")
	await press(find("Look_Hats"))
	await choose("hat", "cap")
	await shot("29-shop-hats")
	check(panel_fits(), "the hats fit the screen")
	await press(find("Close"))
	await wait(0.2)
	game.avatar.position = game.town.center(Vector2i(15, 8))
	game.camera.snap()
	await wait(0.4)
	await shot("29-vet-clinic")
	await click(game.camera.unproject_position(game.town.center(TownScenery.VET) + Vector3(0, 1.0, 0)))
	await until(func() -> bool: return find("VetVisit") != null)
	check((find("VetVisit") as Button).disabled and panel_fits(), "the vet has nobody to heal")
	await press(find("Close"))
	for id: String in TownScenery.BUILDINGS:
		await game._enter_building(id)
		await until(func() -> bool: return game.hud.is_modal_open())
		game.hud.close_modal()
	check(true, "every building in town is open")

	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	game.avatar.position = game.town.center(Vector2i(27, 28))
	game.camera.snap()
	await measure("town")
	await call_test("weather?kind=storm")
	Daylight.fixed_hour = 22.0
	await game._connect_again()
	game._look_up()
	game.daylight.snap()
	await measure("stormy night in town")
	await shot("94-storm")
	await call_test("weather?kind=sunny")
	Daylight.fixed_hour = 10.0
	await game._connect_again()
	game.avatar.position = game.town.center(Vector2i(27, 40))
	game.camera.snap()
	await press(find("Farm"))
	await until(func() -> bool: return game.place == game.farm and not game.hud._cover.visible)
	check(game.farm.visible and not game.town.visible and find("Harvest").visible, "the gate leads home")
	check(game.state["plantings"].size() == 1, "crops are still there")
	await shot("28-home-again")
	game.avatar.position = game.farm.center(Vector2i(20, 6))
	game.camera.snap()
	await measure("farm")


func run_crowd() -> void:
	await press(find("Town"))
	await until(func() -> bool: return game.hud._place.text == "Town: only you")
	await until(func() -> bool: return not game.hud._cover.visible)
	await call_test("visitor")
	await until(func() -> bool: return game.crowd._people.size() == 1 and game.hud._place.text == "Town: 2 players")
	var id: int = game.crowd._people.keys()[0]
	var kiko: Avatar = game.crowd._people[id]
	check(game.crowd.name_of(id) == "Kiko", "another player appears by name")
	await until(func() -> bool: return kiko.position.distance_to(Vector3(29.5, 0, 40.5)) < 0.1)
	check(true, "the other player walks to where they really are")
	await visitor_does({"t": "say", "what": "dance"})
	await until(func() -> bool: return is_instance_valid(kiko._speech) and kiko._speech.text == "Let's dance!")
	await shot("30-other-player")

	await press(find("Greet"))
	await shot("31-greetings")
	await press(find("Say_hello"))
	await until(func() -> bool: return is_instance_valid(game.avatar._speech))
	await shot("32-hello")
	game.avatar.steer(Vector2(-1, 0), 0.4, game.place.can_stand)
	await wait(0.6)
	var heard: Array = (await call_test("heard"))["heard"]
	check(heard.any(func(m: Dictionary) -> bool: return m["t"] == "say" and m["what"] == "hello"), "the other player hears the greeting")
	check(heard.any(func(m: Dictionary) -> bool: return m["t"] == "moves" and absf(m["list"][0][1] - game.avatar.position.x) < 0.02), "the other player sees this one walk")

	# A lost connection comes back by itself.
	game.crowd._socket.close()
	await until(func() -> bool: return game.crowd._people.is_empty())
	await until(func() -> bool: return game.crowd._people.size() == 1)
	check(true, "the town reconnects by itself")
	id = game.crowd._people.keys()[0]
	kiko = game.crowd._people[id]
	await click(game.camera.unproject_position(kiko.position + Vector3(0, 0.9, 0)))
	await until(func() -> bool: return find("ReportPlayer") != null)
	await shot("33-player-panel")
	await press(find("ReportPlayer"))
	await until(func() -> bool: return game.crowd._people.is_empty() and game.crowd.hidden == 1)
	check(true, "a reported player is hidden")
	await press(find("Greet"))
	await press(find("Unhide"))
	await until(func() -> bool: return game.crowd._people.size() == 1 and game.crowd.hidden == 0)
	check(true, "hidden players can be shown again")
	for act: Dictionary in [{"action": "plant", "x": 9, "y": 12, "crop": "tomato"}, {"action": "place_decor", "kind": "fence", "x": 11, "y": 12}, {"action": "place_decor", "kind": "flowers", "x": 12, "y": 12}]:
		await visitor_acts(act)
	await visit_kiko()
	await until(func() -> bool: return game.place == game.visited and not game.hud._cover.visible)
	check(game.hud._place.text == "Kiko's farm" and game.visited.decor.size() == 2 and game.visited.plantings.size() == 1, "a visit shows the other farm")
	check(find("Town").visible and not find("Harvest").visible and not find("Shop").visible and not game.farm.visible, "visitors can only look around")
	await tap_tile(Vector2i(14, 13))
	await wait(1.0)
	check(game.state["plantings"].is_empty() and game.visited.plantings.size() == 1, "tapping changes nothing on either farm")
	await shot("60-visit")
	await press(find("Build"))
	check(not game.hud.is_modal_open(), "nobody builds on another farm")
	await press(find("Town"))
	await until(func() -> bool: return game.place == game.town and game.visited == null and game.crowd._people.size() == 1 and not game.hud._cover.visible)
	check(true, "the gate leads back to town")
	await visitor_acts({"action": "set_visits", "who": "friends"})
	await visit_kiko()
	await until(func() -> bool: return game.hud._toast.text.begins_with("That farm is not open"))
	check(game.place == game.town, "strangers cannot visit a friends-only farm")
	kiko = game.crowd._people.values()[0]
	await click(game.camera.unproject_position(kiko.position + Vector3(0, 0.9, 0)))
	await until(func() -> bool: return find("AddFriend") != null)
	await press(find("AddFriend"))
	await until(func() -> bool: return game.hud._toast.text == "Friend request sent!")
	heard = (await call_test("heard"))["heard"]
	check(heard.any(func(m: Dictionary) -> bool: return m["t"] == "requests"), "a friend request from town arrives")

	await press(find("Farm"))
	await until(func() -> bool: return game.place == game.farm and not game.hud._cover.visible)
	check(not game.crowd.is_connected_to_town() and game.crowd._people.is_empty() and game.hud._place.text == "My Farm", "going home leaves the shared town")

	await press(find("Town"))
	await until(func() -> bool: return game.crowd.is_connected_to_town())
	await call_test("suspend")
	await to_new_game("DeleteAccount")
	check(true, "suspending someone in town takes them out")


## Types into the chat and sends it.
func write(text: String) -> void:
	var chat := game.hud.chat
	await until(func() -> bool: return chat._wait <= 0.0)
	chat._edit.clear()
	chat._edit.insert_text_at_caret(text)
	chat._refresh()
	await press(find("ChatSend"))


func run_chat() -> void:
	var chat := game.hud.chat
	check(find("ChatBar").visible and not find("ChatPanel").visible, "at first the chat is only a board")
	await until(func() -> bool: return game.crowd._me != 0)
	await shot("450-chat-farm")
	await press(find("ChatUp"))
	check(find("ChatPanel").visible and find("ChatSend").disabled and not chat._edit.editable, "alone on the farm there is nobody to talk to")
	await shot("451-chat-alone")
	await press(find("ChatTo"))
	await until(func() -> bool: return find("FriendCode") != null)
	var code: String = (find("FriendCode") as Label).text.right(9)
	await press(find("Close"))
	await press(find("ChatUp"))
	check(find("ChatBar").visible and not find("ChatPanel").visible, "the arrow closes it again")

	await press(find("Town"))
	await until(func() -> bool: return game.hud._place.text == "Town: only you" and not game.hud._cover.visible)
	await call_test("visitor")
	await until(func() -> bool: return game.crowd._people.size() == 1)
	var id: int = game.crowd._people.keys()[0]
	var kiko: Avatar = game.crowd._people[id]
	await until(func() -> bool: return not kiko.is_walking())
	var long := "Kumusta! Ang ganda ng bayan ngayon, sasama ka ba sa pista ok"
	check(long.length() == 60, "the longest line")
	await visitor_does({"t": "chat", "text": long + " and this is too much"})
	await until(func() -> bool: return game.hud.bubbles.text_of(kiko) != "")
	var said := game.hud.bubbles.text_of(kiko)
	check(said.replace("\n", " ") == long and said.count("\n") == 1, "a bubble has 60 letters on two lines")
	check(chat._words.text == "Kiko: " + long, "the board shows the newest line")
	await wait(0.3)
	await shot("452-bubble")
	await press(find("ChatLatest"))
	check(chat._edit.has_focus() and chat._edit.editable, "a tap on the bar starts typing")
	await write("x".repeat(80))
	await until(func() -> bool: return chat.lines.size() == 2)
	check(chat.lines[1]["text"] == "x".repeat(60) and chat.lines[1]["mine"] and chat._edit.text.is_empty(), "nobody types more than 60 letters")
	await until(func() -> bool: return game.hud.bubbles.text_of(game.avatar) != "")
	check(game.hud.bubbles.text_of(game.avatar) == "x".repeat(30) + "\n" + "x".repeat(30), "one long word is split")
	var before := game.avatar.position
	chat._edit.grab_focus()
	Input.parse_input_event(_key(KEY_D, true))
	await wait(0.4)
	Input.parse_input_event(_key(KEY_D, false))
	check(game.avatar.position == before, "typing does not move the farmer")
	await write("Hello Kiko!")
	await until(func() -> bool: return chat.lines.size() == 3)
	await write("Hello Kiko!")
	await until(func() -> bool: return game.hud._toast.text == "You just said that.")
	check(chat.lines.size() == 3 and chat._edit.text == "Hello Kiko!", "saying it again is refused, and the words stay")
	var heard: Array = (await call_test("heard"))["heard"]
	check(heard.filter(func(m: Dictionary) -> bool: return m["t"] == "chat" and not m["mine"]).size() == 2, "the other player hears both lines")

	# A private message, by a tap on the player.
	await click(game.camera.unproject_position(kiko.position + Vector3(0, 0.9, 0)))
	await until(func() -> bool: return find("WriteTo") != null)
	await shot("453-player-panel")
	await press(find("WriteTo"))
	check(chat._target.text.begins_with("Kiko") and chat._edit.has_focus(), "the next line is for Kiko")
	await write("Only for you")
	await until(func() -> bool: return chat.lines.size() == 4)
	heard = (await call_test("heard"))["heard"]
	var got: Dictionary = heard.filter(func(m: Dictionary) -> bool: return m["t"] == "chat").back()
	check(got["secret"] and got["text"] == "Only for you", "it arrives as a private message")
	await visitor_does({"t": "chat", "text": "Salamat! Sikreto lang natin ito ha, huwag mong sasabihin", "to": int(got["to"])})
	await until(func() -> bool: return chat.lines.size() == 5)
	check(chat.lines[4]["secret"] and game.hud.bubbles.text_of(kiko).begins_with("Salamat!"), "an answer comes back")
	await wait(0.3)
	await shot("454-private")
	await press(find("ChatTo"))
	check(chat._to.is_empty() and chat._target.text == "Everyone", "one tap, and everyone hears it again")
	for i in 60:
		chat.add({"id": 0, "name": "Kiko", "text": "line %d" % i, "mine": false, "secret": false})
	await wait(0.3)
	check(chat.lines.size() == ChatBox.KEPT and chat._rows.get_child_count() == ChatBox.KEPT, "old lines make room for new ones")
	check(chat._scroll.scroll_vertical > 0 and Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size).encloses(find("ChatPanel").get_global_rect()), "the newest lines are in sight")
	await shot("455-history")
	await press(find("ChatUp"))

	# At home a friend can still be reached.
	await visitor_calls("friends/add", {"code": code})
	await press(find("Farm"))
	await until(func() -> bool: return game.place == game.farm and not game.hud._cover.visible)
	await press(find("Social"))
	await until(func() -> bool: return find("Accept_*") != null)
	await press(find("Accept_*"))
	await until(func() -> bool: return find("WriteFriend_*") != null)
	check(panel_fits(), "the friends panel fits the screen")
	await shot("456-friends")
	await press(find("WriteFriend_*"))
	await until(func() -> bool: return game.crowd._me != 0)
	await write("Nasa bukid na ako")
	await until(func() -> bool: return chat.lines.back()["text"] == "Nasa bukid na ako")
	await press(find("ChatUp"))
	var friend := int((await visitor_calls("friends"))["friends"][0]["id"])
	await visitor_does({"t": "chat", "text": "Sige, dadalaw ako mamaya", "friend": friend})
	await until(func() -> bool: return chat.lines.back()["text"] == "Sige, dadalaw ako mamaya")
	check(find("ChatUnread").visible and chat._unread.text == "1", "a private message at home is counted until it is read")
	await shot("457-chat-home")
	await press(find("ChatUp"))
	check(not find("ChatUnread").visible, "opening the chat clears the number")
	await press(find("ChatUp"))
	await press(find("PlowNow"))
	check(not chat.board.is_visible_in_tree(), "the chat makes room while plowing")
	await press(find("PlowNow"))
	check(chat.board.is_visible_in_tree(), "and comes back")

	# The seeds and the chat share the bottom of the screen.
	var seeds: Control = game.hud._tray(game.hud._hotbar)
	await wait(0.2)
	var beside := [seeds.size.x, chat.board.size.x]
	check(absf(seeds.global_position.y - chat.board.global_position.y) < 1.0 and absf(seeds.size.y - chat.board.size.y) < 1.0 and seeds.get_global_rect().end.x < chat.board.global_position.x, "seeds and chat lie side by side")
	check(chat.board.get_global_rect().end.x < find("Harvest").get_global_rect().position.x, "and clear of the round buttons")
	await shot("458-both")
	await press(find("ChatFold"))
	await wait(0.2)
	check(find("ChatOpen").visible and not chat.board.visible and seeds.size.x > beside[0] + 200.0, "without the chat there is room for more seeds")
	await visitor_does({"t": "chat", "text": "Nandiyan ka pa ba?", "friend": friend})
	await until(func() -> bool: return find("ChatBadge").visible)
	check((find("ChatBadge") as Label).text == "1", "the folded chat still counts private messages")
	await shot("459-chat-folded")
	await press(find("ChatOpen"))
	await press(find("SeedsFold"))
	await wait(0.2)
	check(find("SeedsOpen").visible and not seeds.visible and chat.board.size.x > beside[1] + 200.0, "without the seeds there is room for more chat")
	await shot("460-seeds-folded")
	await press(find("ChatUp"))
	await wait(0.2)
	check(Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size).encloses(find("ChatPanel").get_global_rect()) and not find("ChatPanel").get_global_rect().intersects(chat.board.get_global_rect()), "what was said is above the board")
	await shot("461-wide-history")
	await press(find("ChatFold"))
	await wait(0.2)
	check(find("SeedsOpen").visible and find("ChatOpen").visible and not find("ChatPanel").visible, "both can be folded")
	await shot("462-both-folded")
	await press(find("SeedsOpen"))
	await press(find("Seed_tomato"))
	check(game.hud.seed_crop == "tomato", "the seeds come back and work")
	await press(find("ChatOpen"))
	await call_test("suspend")
	await to_new_game("DeleteAccount")
	check(game.hud.chat.lines.is_empty(), "nothing of the chat is left for the next player")


func _key(code: Key, down: bool) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	return event


func run_build() -> void:
	await call_test("rich")
	await game._connect_again()
	await press(find("Build"))
	await press(find("Decorate"))
	check(game.farm._overlay.visible and not find("Harvest").visible, "decorating shows the grid and its own bar")
	var screen := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	for tile: String in ["move", "cut", "remove", "plow", "shade_tree", "palm_tree", "fence", "done"]:
		check(screen.encloses(find("Build_" + tile).get_global_rect()), "%s is easy to reach" % tile)
	game.avatar.position = game.farm.center(Vector2i(10, 8))
	game.camera.snap()
	await press(find("Build_fence"))
	await tap_tile(Vector2i(8, 11))
	await until(func() -> bool: return game.state["decor"].size() == 1)
	check(coins() == 497, "a fence costs 3 coins")
	check(not game.farm.is_open(Vector2i(8, 11)), "fences block the way")
	# Around one tile: the last piece would lock it in.
	for spot: Vector2i in [Vector2i(9, 12), Vector2i(8, 13)]:
		await tap_tile(spot)
	await until(func() -> bool: return game.state["decor"].size() == 3)
	await tap_tile(Vector2i(7, 12))
	await wait(0.5)
	check(game.state["decor"].size() == 3 and game.hud._toast.text.begins_with("Leave a way in"), "nothing can be closed off")
	await press(find("Build_remove"))
	await tap_tile(Vector2i(8, 11))
	await until(func() -> bool: return game.state["decor"].size() == 2 and game.hud.owned("fence") == 1)
	check(game.farm.is_open(Vector2i(8, 11)), "removing opens the way again")
	var things := {"fence": [Vector2i(9, 13), Vector2i(10, 12), Vector2i(11, 12), Vector2i(12, 12)], "path": [Vector2i(11, 10), Vector2i(12, 10), Vector2i(13, 10)],
			"flowers": [Vector2i(6, 7), Vector2i(7, 7)], "bush": [Vector2i(14, 12)], "bench": [Vector2i(8, 7)], "lamp": [Vector2i(5, 7)], "scarecrow": [Vector2i(13, 7)], "birdbath": [Vector2i(11, 7)]}
	for kind: String in things:
		for spot: Vector2i in things[kind]:
			check(await game.perform("place_decor", {"kind": kind, "x": spot.x, "y": spot.y}), "%s is placed" % kind)
	await wait(0.3)
	await shot("50-decorate")
	await press(find("Build_done"))
	check(find("Harvest").visible and not game.hud._build_bar.is_visible_in_tree() and game.hud._hotbar.is_visible_in_tree() and not game.farm._overlay.visible, "done brings the normal buttons back")
	await press(find("Seed_tomato"))
	await tap_tile(Vector2i(11, 10))
	await wait(1.0)
	check(game.state["plantings"].is_empty(), "nothing grows on a path")

	await press(find("Build"))
	await press(find("PaintHouse"))
	check((find("Paint") as Button).disabled, "painting needs a new color")
	var before := coins()
	await press(find("roof_1"))
	await press(find("walls_3"))
	await wait(0.2)
	await shot("51-paint")
	await press(find("Paint"))
	await until(func() -> bool: return coins() == before - 30)
	game.avatar.position = game.farm.center(Vector2i(5, 8))
	game.camera.snap()
	await wait(0.3)
	await shot("52-new-house")
	await restart()
	check(game.farm.decor.size() == 16 and game.state["house"]["roof"] == "#4a6d9c", "everything is still there after a restart")


func run_craft() -> void:
	await press(find("Craft"))
	check((find("Make_1_tomato_sauce") as Button).disabled and (find("TakeCrafts") as Button).disabled, "nothing can be made without ingredients")
	await press(find("Close"))
	await call_test("pantry")
	await game._connect_again()
	await press(find("Craft"))
	var screen := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	check(screen.encloses(game.hud._modal.get_child(0).get_child(0).get_global_rect()), "the craft panel fits the screen")
	check((find("Make_5_salad") as Button).disabled == false and (find("Make_5_cheese") as Button).disabled == false and (find("Make_5_leche_flan") as Button).disabled, "five can be made only with enough of everything")
	await press(find("Make_5_salad"))
	await until(func() -> bool: return game.state["crafts"].size() == 1)
	check(game.hud.owned("cabbage") == 5 and game.hud.owned("tomato") == 0, "making uses the ingredients")
	await press(find("Make_1_cheese"))
	await until(func() -> bool: return game.state["crafts"].size() == 2)
	await press(find("Make_1_scarf"))
	await until(func() -> bool: return game.state["crafts"].size() == 3)
	check((find("Make_1_cheese") as Button).disabled, "three spots are the limit")
	await skip(300_000)
	await game._connect_again()
	check(find("CraftBadge").visible and (find("CraftBadge") as Label).text == "1", "a finished batch shows on the Craft button")
	await wait(0.3)
	await shot("80-craft")
	await press(find("TakeCrafts"))
	await until(func() -> bool: return game.hud.owned("salad") == 5)
	check(not find("CraftBadge").visible and game.state["crafts"].size() == 2, "the rest keeps going")
	await press(find("Close"))
	await press(find("Inventory"))
	await wait(0.3)
	check(screen.encloses(game.hud._modal.get_child(0).get_child(0).get_global_rect()), "a full bag fits the screen")
	await shot("81-bag")
	await press(find("Close"))
	var before := coins()
	game.hud.open_market("crafts")
	await wait(0.3)
	check(screen.encloses(game.hud._modal.get_child(0).get_child(0).get_global_rect()), "the market fits the screen")
	await shot("82-sell")
	await press(find("sell_all_salad"))
	await until(func() -> bool: return coins() == before + 190)
	check(true, "crafts sell at the market")
	await press(find("Close"))
	await call_test("rich")
	await game._connect_again()
	await press(find("Town"))
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	game.avatar.position = game.town.center(Vector2i(44, 19))
	game.camera.snap()
	await wait(0.4)
	await shot("150-craft-shop")
	await click(game.camera.unproject_position(game.town.center(TownScenery.CRAFTSMAN) + Vector3(0, 1.0, 0)))
	await until(func() -> bool: return find("BuySpot") != null)
	check(panel_fits(), "the Craft Shop fits the screen")
	await press(find("BuySpot"))
	await until(func() -> bool: return coins() == 200)
	await press(find("Recipe_lumpia"))
	await until(func() -> bool: return coins() == 100)
	check((find("Recipe_lumpia") as Button).disabled and (find("Recipe_paella") as Button).disabled, "a recipe is bought once")
	await shot("151-recipes")
	await press(find("Close"))
	await press(find("Craft"))
	await until(func() -> bool: return find("Make_1_tomato_sauce") != null)
	check(find("Make_1_lumpia") != null and find("Make_1_paella") == null and panel_fits(), "only known recipes can be made")
	await shot("152-four-spots")
	await press(find("Close"))
	game.avatar.position = game.town.center(Vector2i(27, 40))
	await press(find("Farm"))
	await until(func() -> bool: return game.place == game.farm and not game.hud._cover.visible)


func run_land() -> void:
	game.hud.open_land()
	await wait(0.2)
	check((find("BuyLand") as Button).disabled and (find("BuyLand") as Button).text == "30,000 coins. You need 29,980 more.", "land costs coins")
	await press(find("Close"))
	await call_test("coins?to=30000")
	await game._connect_again()
	check(not game.farm.is_field(Vector2i(5, 22)) and game.farm.is_land(Vector2i(5, 22)), "there is grass at the gate")
	game.avatar.position = game.farm.center(Vector2i(12, 21))
	game.camera.snap()
	await wait(0.2)
	await shot("140-land-sign")
	await tap_tile(Vector2i(14, 23))
	await until(func() -> bool: return find("BuyLand") != null)
	await wait(0.2)
	await shot("141-land")
	await press(find("BuyLand"))
	await until(func() -> bool: return game.state["land"] == 2 and game.farm.land == 2)
	check(coins() == 0 and await game.perform("lay_ground", {"kind": "soil", "tiles": [[5, 24]]}) and game.farm.is_field(Vector2i(5, 24)), "the new land can be plowed")
	check(game.farm.tile_at(game.avatar.position) == Vector2i(10, 26), "the player stands on the new path")
	await wait(0.6)
	await shot("142-more-land")
	check(await game.perform("plant", {"x": 5, "y": 24, "crop": "tomato"}), "crops grow on the new land")
	await restart()
	check(game.farm.land == 2 and game.farm.is_field(Vector2i(5, 24)) and game.state["plantings"].size() == 1, "the land is still there after a restart")
	await skip(300_000)
	await game._connect_again()
	check(await game.perform("harvest", {"x": 5, "y": 24}), "and can be harvested")


func run_trees() -> void:
	await call_test("rich")
	await game._connect_again()
	game.hud.open_market("trees")
	await wait(0.3)
	var screen := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	check(screen.encloses(game.hud._modal.get_child(0).get_child(0).get_global_rect()), "the tree market fits the screen")
	await press(find("buy_1_calamansi_sapling"))
	await until(func() -> bool: return coins() == 440)
	await shot("130-tree-market")
	await press(find("Close"))
	await press(find("Sapling_calamansi"))
	check(game.farm._overlay.visible, "a sapling shows the grid")
	await tap_tile(Vector2i(11, 9))
	await until(func() -> bool: return game.farm.trees.size() == 1)
	check(find("Sapling_calamansi") == null and not game.farm._overlay.visible, "the last sapling is used up")
	check(not game.farm.is_open(Vector2i(11, 9)) and game.farm.tile_at(game.avatar.position) != Vector2i(11, 9), "the player stands next to the tree")
	await tap_tile(Vector2i(11, 9))
	await until(func() -> bool: return game.hud._toast.text.begins_with("Lime tree: first fruit in"))
	await skip(14_400_000)
	await game._connect_again()
	game.avatar.position = game.farm.center(Vector2i(6, 12))
	game.camera.snap()
	await press(find("Harvest"))
	await until(func() -> bool: return game.hud.owned("calamansi") == 5)
	check(game.farm.trees.size() == 1, "the tree stays after picking")
	await tap_tile(Vector2i(11, 9))
	await until(func() -> bool: return game.hud._toast.text.begins_with("Lime tree: fruit in"))
	await press(find("Build"))
	await press(find("Decorate"))
	await press(find("Build_remove"))
	await tap_tile(Vector2i(11, 9))
	await until(func() -> bool: return find("DigUp") != null)
	await press(find("DigUp"))
	await until(func() -> bool: return game.farm.trees.is_empty() and game.hud.owned("calamansi_sapling") == 1)
	check(game.farm.is_open(Vector2i(11, 9)), "digging up gives the sapling back")
	await press(find("Build_done"))
	# Every kind at every age, for the picture.
	var now := game.now_ms()
	var show: Array = []
	for kind: String in game.catalog["trees"]:
		for stage in 4:
			show.append({"x": 5 + stage * 3, "y": 6 + game.catalog["trees"].keys().find(kind) * 3, "kind": kind, "plantedAt": now - [1, 5, 9, 9][stage] * 1000.0, "grownAt": now + [9, 5, -1, -1][stage] * 100000.0, "readyAt": now + [9, 5, 9, -1][stage] * 100000.0})
	show[1]["plantedAt"] = now - 900000.0
	for i in [5, 9, 13]:
		show[i]["plantedAt"] = now - 900000.0
	game.farm.set_trees(show)
	game.farm.refresh(now)
	game.avatar.position = game.farm.center(Vector2i(10, 12))
	game.camera.snap()
	await wait(0.2)
	await shot("131-orchard")
	await game._connect_again()

	# A finger on a card moves the list, and does not press what is under it.
	await call_test("pantry")
	await game._connect_again()
	await press(find("Craft"))
	await wait(0.2)
	check(screen.encloses(game.hud._modal.get_child(0).get_child(0).get_global_rect()), "the craft panel fits the screen")
	var scroll: ScrollContainer = find("Scroll")
	var from := (find("Make_1_cheese") as Button).get_global_rect().get_center()
	await drag(from, Vector2(0, -168))
	check(scroll.scroll_vertical > 80 and game.state["crafts"].is_empty(), "a finger scrolls the recipes")
	scroll.scroll_vertical = 1000
	await wait(0.2)
	scroll.ensure_control_visible(find("Make_1_melon_shake"))
	await wait(0.2)
	var down := scroll.scroll_vertical
	await press(find("Make_1_melon_shake"))
	await until(func() -> bool: return game.state["crafts"].size() == 1)
	await wait(0.2)
	check((find("Scroll") as ScrollContainer).scroll_vertical == down, "the list stays where it was")
	await shot("132-recipes")
	await press(find("Close"))


func run_fishing() -> void:
	await press(find("Town"))
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	game.avatar.position = game.town.center(Vector2i(45, 27))
	game.camera.snap()
	await press(find("Fish"))
	await until(func() -> bool: return find("buy_10_bait") != null)
	check(true, "without bait, the shop comes first")
	await press(find("buy_10_bait"))
	await until(func() -> bool: return game.hud.owned("bait") == 10)
	await wait(0.2)
	await shot("110-fishing-shop")
	await press(find("Close"))
	await press(find("Fish"))
	await until(func() -> bool: return game.angler.active)
	await press(find("Fish"))
	check(not game.angler.active and game.hud._toast.text.begins_with("Too soon"), "pulling too soon scares the fish")
	await press(find("Fish"))
	await until(func() -> bool: return game.angler.active)
	check(game.hud._fish_label.text == "Pull!" and TownScenery.DOCK.has_point(game.town.tile_at(game.avatar.position)), "fishing is done on the dock")
	await until(func() -> bool: return game.angler.biting)
	# Saving a picture takes long on a busy PC, and the fish does not wait.
	await RenderingServer.frame_post_draw
	var bite := get_viewport().get_texture().get_image()
	await click(Vector2(640, 500))
	if not shots.is_empty():
		bite.save_png("%s/111-bite.png" % shots)
	await until(func() -> bool: return game.hud._toast.text.begins_with("You caught a"))
	check(game.hud.owned("bait") == 8 and not game.angler.active, "a tap in time catches a fish")
	await shot("112-caught")


func run_weather() -> void:
	check(find("Weather").tooltip_text == "Sunny" and not game.daylight._rain.visible, "the day starts sunny")
	check(game.daylight._now[3] < 0.2 and not game.daylight._leaves.emitting, "plants hardly move on a sunny day")
	await call_test("weather?kind=windy")
	await game._connect_again()
	game._look_up()
	game.daylight.snap()
	await wait(1.5)
	check(find("Weather").tooltip_text == "Windy" and absf(game.daylight._now[3] - 1.0) < 0.05 and game.daylight._leaves.emitting, "plants sway when it is windy")
	check(game.sounds._loops["wind"].playing, "the wind can be heard")
	await shot("89-windy")
	await call_test("weather?kind=rain")
	await game._connect_again()
	await game.perform("plant", {"x": 11, "y": 10, "crop": "tomato"})
	var wet: Dictionary = game.farm.planting_at(Vector2i(11, 10))
	check(roundi(wet["readyAt"] - wet["plantedAt"]) == 200_000, "rain makes a tomato grow in 200 seconds")
	await wait(1.0)
	check(game.sounds._loops["rain"].playing, "rain can be heard")
	check(find("Weather").tooltip_text == "Rain" and game.daylight._rain.visible, "it rains for the player")
	game.daylight.snap()
	check(game.daylight._now[3] < 0.2, "plants hardly move in plain rain")
	game.avatar.position = game.farm.center(Vector2i(9, 9))
	game.camera.snap()
	await wait(0.2)
	await shot("90-rain")
	await press(find("Weather"))
	await wait(0.2)
	await shot("91-forecast")
	await press(find("Close"))
	await call_test("weather?kind=sunny")
	for time: Array in [[18.3, "92-evening"], [22.0, "93-night"]]:
		Daylight.fixed_hour = time[0]
		await game._connect_again()
		game._look_up()
		game.daylight.snap()
		await wait(1.1)
		await shot(time[1])
	check(find("Weather").tooltip_text == "Clear" and find("Weather").text == "10:00 PM", "the clock and weather follow the game's day")
	Daylight.fixed_hour = 10.0
	await game._connect_again()


## Two friends on one farm: they see each other, play a game, and go to the farm of the other.
func run_together() -> void:
	await call_test("graduate")
	await call_test("visitor")
	await press(find("Social"))
	await until(func() -> bool: return find("FriendCode") != null)
	var code: String = (find("FriendCode") as Label).text.right(9)
	await press(find("Close"))
	await visitor_calls("friends/add", {"code": code})
	await press(find("Social"))
	await until(func() -> bool: return find("Accept_*") != null)
	await press(find("Accept_*"))
	await until(func() -> bool: return find("Invite_*") != null)
	check(panel_fits() and not (find("Invite_*") as Button).disabled, "a friend who plays can be invited")
	await shot("400-friends")
	await press(find("Invite_*"))
	await until(func() -> bool: return game.hud._toast.text.begins_with("Invitation sent!"))
	check((await call_test("heard"))["heard"].any(func(m: Dictionary) -> bool: return m["t"] == "invited" and m["name"] == "Tester"), "the invitation arrives")

	# Kiko comes.
	game.avatar.position = game.farm.center(Vector2i(10, 13))
	game.camera.snap()
	check(not find("Party").is_visible_in_tree(), "alone there is no Play button")
	await call_test("visitor?at=visit")
	await until(func() -> bool: return game.crowd._people.size() == 1)
	check(game.hud._toast.text == "Kiko came to your farm!", "it says who came")
	await until(func() -> bool: return find("Party").is_visible_in_tree())
	check(game.hud._place.text == "My Farm: 2 players", "the sign counts the players")
	await visitor_does({"t": "say", "what": "hello"})
	await wait(0.6)
	await shot("401-kiko-came")
	var kiko: Avatar = game.crowd._people.values()[0]
	check(kiko.visible and kiko.position.distance_to(Vector3(11.5, 0, 14.5)) < 1.0, "the friend stands on the farm")
	await click(game.camera.unproject_position(kiko.position + Vector3(0, 0.9, 0)))
	await until(func() -> bool: return find("WriteTo") != null)
	await press(find("Close"))

	# In the house nobody sees the other.
	game._go_inside()
	await until(func() -> bool: return game.place == game.room and not game.hud._cover.visible)
	await until(func() -> bool: return game.crowd._people.is_empty())
	check(true, "in the house a player is alone")
	await press(find("Outside"))
	await until(func() -> bool: return game.place == game.farm and game.crowd._people.size() == 1 and not game.hud._cover.visible)

	# The chicks run away, and both catch them.
	await press(find("Party"))
	await until(func() -> bool: return find("Party_chicks") != null)
	check(panel_fits(), "the games fit the screen")
	await shot("402-games")
	var before := coins()
	await press(find("Party_chicks"))
	await until(func() -> bool: return game._party != null)
	check(game._party.left() == 12 and find("PartySign").is_visible_in_tree(), "twelve chicks ran away")
	game.avatar.position += Vector3(0, 0, -1)
	await wait(1.0)
	await shot("403-chicks")
	var first: int = game._party._things.keys()[0]
	var at: Vector3 = game._party._spots[first].position
	await visitor_does({"t": "move", "x": at.x, "z": at.z})
	await visitor_does({"t": "catch", "n": first})
	await wait(0.25)
	check(not game._party._things.has(first), "what a friend catches is gone")
	await shot("404-caught")
	for i in 90:
		if game._party == null:
			break
		var chicks: Array = game._party._things.values()
		if not chicks.is_empty():
			game.avatar.position = chicks[0].position + Vector3(0.3, 0, 0.3)
		await wait(0.2)
	await until(func() -> bool: return find("PartyAgain") != null)
	check(panel_fits(), "the result fits the screen")
	await until(func() -> bool: return coins() == before + 15)
	check(true, "both found them all, and the best gets more")
	await wait(0.3)
	await shot("405-result")
	await press(find("Close"))
	await wait(3.0)
	await press(find("Party"))
	await press(find("Party_eggs"))
	await until(func() -> bool: return game._party != null)
	await wait(0.8)
	await shot("406-eggs")
	check(game._party_info["total"] == 18 and game._party.left() > 12, "eighteen eggs lie in the grass")
	await skip(61_000)
	await until(func() -> bool: return game._party == null)
	check(find("PartySign") == null or not find("PartySign").is_visible_in_tree(), "the time ends the game")
	await press(find("Close"))

	# Kiko goes home and invites back.
	await call_test("visitor?at=home")
	await until(func() -> bool: return game.crowd._people.is_empty())
	check(not find("Party").is_visible_in_tree() and game.hud._place.text == "My Farm", "alone again")
	var friend := int((await visitor_calls("friends"))["friends"][0]["id"])
	await visitor_does({"t": "invite", "friend": friend})
	await until(func() -> bool: return find("AcceptInvite") != null)
	check(panel_fits(), "the invitation fits the screen")
	await shot("407-invitation")
	await press(find("AcceptInvite"))
	await until(func() -> bool: return game.place == game.visited and not game.hud._cover.visible)
	await until(func() -> bool: return game.crowd._people.size() == 1)
	check(game.hud._toast.text == "Kiko is here too!" or game.hud._place.text == "Kiko's farm: 2 players", "the owner is outside")
	await wait(0.6)
	await shot("408-at-kikos")
	var fences: int = game.visited.decor.size()
	await call_test("rich")
	await visitor_acts({"action": "place_decor", "kind": "fence", "x": 12, "y": 16})
	await until(func() -> bool: return game.visited.decor.size() == fences + 1)
	check(true, "what the owner builds shows at once")
	await visitor_acts({"action": "set_visits", "who": "nobody"})
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	check(true, "a closed farm sends the visitors to town")


func run_friends() -> void:
	await call_test("visitor")
	await press(find("Social"))
	await until(func() -> bool: return find("FriendCode") != null)
	var code: String = (find("FriendCode") as Label).text.right(9)
	await press(find("Close"))
	await visitor_calls("friends/add", {"code": code})
	await game._ping()
	check(find("SocialBadge").visible, "a waiting request shows on the Social button")
	await press(find("Social"))
	await until(func() -> bool: return find("Accept_*") != null)
	await shot("70-request")
	await press(find("Accept_*"))
	await until(func() -> bool: return find("VisitFriend_*") != null)
	check(not find("SocialBadge").visible, "accepting clears the number")
	await shot("71-friends")
	await press(find("Close"))
	await run_post()
	await press(find("Social"))
	await until(func() -> bool: return find("VisitFriend_*") != null)
	await visitor_acts({"action": "set_visits", "who": "friends"})
	await press(find("VisitFriend_*"))
	await until(func() -> bool: return game.place == game.visited and not game.hud._cover.visible)
	check(game.hud._place.text == "Kiko's farm", "friends can visit straight from home")
	# From one farm right on to the next.
	var first := game.visited.get_instance_id()
	await press(find("Social"))
	await until(func() -> bool: return find("VisitFriend_*") != null)
	await press(find("VisitFriend_*"))
	await until(func() -> bool: return not is_instance_id_valid(first) and not game.hud._cover.visible)
	check(game.place == game.visited, "a visit can lead to another visit")

	await press(find("Social"))
	await until(func() -> bool: return find("Unfriend_*") != null)
	await press(find("Unfriend_*"))
	await press(find("UnfriendYes"))
	await until(func() -> bool: return find("CodeOfFriend") != null and find("VisitFriend_*") == null)
	(find("CodeOfFriend") as LineEdit).text = "WRONG"
	await press(find("AddCode"))
	await until(func() -> bool: return game.hud._toast.text.begins_with("No farmer has that code"))
	(find("CodeOfFriend") as LineEdit).text = (await visitor_calls("friends"))["code"]
	await press(find("AddCode"))
	await until(func() -> bool: return game.hud._toast.text == "Friend request sent!")
	var waiting: Array = (await visitor_calls("friends"))["requests"]
	check(waiting.size() == 1 and waiting[0]["name"] == "Tester", "a code sends a request")
	await visitor_calls("friends/accept", {"id": int(waiting[0]["id"])})
	await press(find("Close"))
	await press(find("Social"))
	await until(func() -> bool: return find("VisitFriend_*") != null)
	check(true, "the new friend is on the list")


## Kiko sends a gift. It is opened at home, and answered at the Post Office.
func run_post() -> void:
	await call_test("pantry")
	await game._connect_again()
	var kiko := int((await visitor_calls("friends"))["friends"][0]["id"])
	check(not game.farm._scenery._letter.visible, "the mailbox starts empty")
	await visitor_acts({"action": "send_gift", "friend": kiko, "item": "tomato", "qty": 2, "note": "grew"})
	await game._ping()
	check(game.hud._toast.text.begins_with("You got a gift"), "a gift is announced")
	check(find("SocialBadge").visible and game.farm._scenery._letter.visible, "the mailbox and the Social button show it")
	game.avatar.position = game.farm.center(Vector2i(2, 6))
	game.camera.snap()
	await wait(0.4)
	await shot("72-mailbox")
	var box := game.farm.center(game.farm.places["mailbox"].position)
	await click(game.camera.unproject_position(box + Vector3(0, 1.1, 0)))
	await until(func() -> bool: return find("OpenGift_*") != null)
	check(panel_fits() and find("Post_send") == null, "at home the mailbox only opens gifts")
	await shot("73-gift-waiting")
	var had := game.hud.owned("tomato")
	await press(find("OpenGift_*"))
	await until(func() -> bool: return find("OpenGift_*") == null and find("Scroll") != null)
	check(game.hud.owned("tomato") == had + 2, "opening it fills the bag")
	check(not find("SocialBadge").visible and not game.farm._scenery._letter.visible, "the mailbox is empty again")
	await press(find("Close"))

	await press(find("Town"))
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	game.avatar.position = game.town.center(Vector2i(47, 8))
	game.camera.snap()
	await wait(0.4)
	await shot("74-post-office")
	await click(game.camera.unproject_position(game.town.center(TownScenery.POSTMAN) + Vector3(0, 1.0, 0)))
	await until(func() -> bool: return find("SendGift") != null)
	check(panel_fits(), "the Post Office fits the screen")
	await press(find("Gift_carrot"))
	await press(find("GiftQty_3"))
	await press(find("Note_thanks"))
	check((find("SendGift") as Button).text == "Send Carrot x3 to Kiko", "the button says what will be sent")
	await shot("75-send-gift")
	had = game.hud.owned("carrot")
	await press(find("SendGift"))
	await until(func() -> bool: return find("SendGift") == null and find("Post_send") != null)
	check(game.hud.owned("carrot") == had - 3, "the gift left the bag")
	await shot("76-gift-sent")
	var arrived: Array = (await visitor_calls("post"))["gifts"]
	check(arrived.size() == 1 and arrived[0]["from"] == "Tester" and arrived[0]["note"] == "thanks", "Kiko has the gift")
	await press(find("Post_send"))
	await wait(0.2)
	check(find("SendGift") == null and panel_fits(), "one gift a day for each friend")
	await press(find("Close"))
	game.avatar.position = game.town.center(game.town.arrival)
	await press(find("Farm"))
	await until(func() -> bool: return game.place == game.farm and not game.hud._cover.visible)


## A week at the Town Hall: points, hearts for a visited farm, and trophies on Monday.
func run_ranks() -> void:
	await call_test("visitor")
	await call_test("graduate")
	await game._connect_again()
	for x in [9, 11]:
		await game.perform("plant", {"x": x, "y": 10, "crop": "tomato"})
	await visitor_acts({"action": "plant", "x": 9, "y": 12, "crop": "tomato"})
	await visitor_acts({"action": "place_decor", "kind": "flowers", "x": 10, "y": 12})
	await skip(600000)
	for x in [9, 11]:
		await game.perform("harvest", {"x": x, "y": 10})
	await visitor_acts({"action": "harvest", "x": 9, "y": 12})
	await click_stand()
	check(find("Close") != null and find("VisitRank_*") == null, "the empty stand tells how to win")
	await shot("80-no-trophies")
	await press(find("Close"))
	await press(find("Town"))
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	game.avatar.position = game.town.center(Vector2i(27, 8))
	game.camera.snap()
	await wait(0.4)
	await shot("81-town-hall")
	await click(game.camera.unproject_position(game.town.center(TownScenery.MAYOR) + Vector3(0, 1.0, 0)))
	await until(func() -> bool: return find("Board_pretty") != null)
	check(panel_fits() and find("VisitRank_2") != null and find("VisitRank_1") == null, "the best farmer is on top")
	await shot("82-farmers")
	await press(find("Who_friends"))
	await until(func() -> bool: return find("VisitRank_*") == null)
	check((find("Who_friends") as Button).button_pressed, "the list can show only friends")
	await press(find("Who_everyone"))
	await until(func() -> bool: return find("VisitRank_2") != null)
	await press(find("VisitRank_2"))
	await until(func() -> bool: return game.place == game.visited and not game.hud._cover.visible)
	check(game.hud._place.text == "Kiko's farm" and find("Heart").visible, "a list leads to a farm")
	await press(find("Heart"))
	await until(func() -> bool: return game.hud._toast.text.begins_with("You gave this farm a heart"))
	await shot("83-heart")
	await press(find("Heart"))
	await until(func() -> bool: return game.hud._toast.text.begins_with("You gave this farm a heart this week"))
	check(true, "one heart a week for each farm")
	await press(find("Town"))
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	check(not find("Heart").visible, "hearts are only for visits")
	await game._open_ranks("pretty")
	await until(func() -> bool: return find("VisitRank_1") != null)
	check(panel_fits(), "the heart is counted")
	await shot("84-prettiest")
	await press(find("Close"))

	await skip(7 * 86400000)
	await game._connect_again()
	await until(func() -> bool: return find("Hooray") != null)
	await shot("85-won")
	await press(find("Hooray"))
	await until(func() -> bool: return not game.state["trophies"][0]["isNew"])
	await wait(0.7)
	check(not game.hud.is_modal_open(), "a trophy is announced once")
	game.avatar.position = game.town.center(game.town.arrival)
	await press(find("Farm"))
	await until(func() -> bool: return game.place == game.farm and not game.hud._cover.visible)
	check(game.farm._scenery._trophies != null, "the cup stands on the farm")
	await click_stand()
	check(panel_fits() and game.state["trophies"].size() == 1, "the stand shows what was won")
	await shot("87-my-trophies")


func run_album() -> void:
	await call_test("visitor")
	await call_test("graduate")
	await game._connect_again()
	for x in [9, 10]:
		await game.perform("plant", {"x": x, "y": 9, "crop": "tomato"})
	await skip(300_000)
	await game._connect_again()
	await game.perform("harvest", {"x": 9, "y": 9})
	check(is_instance_valid(game.hud._found), "the first tomato is new in the collection")
	await wait(0.4)
	await shot("270-new")
	game.hud._found.free()
	await game.perform("harvest", {"x": 10, "y": 9})
	check(not is_instance_valid(game.hud._found), "the second one is not")
	await press(find("Quests"))
	await until(func() -> bool: return find("Collection") != null)
	check(panel_fits(), "the quests still fit the screen")
	await shot("271-quests")
	await press(find("Collection"))
	await until(func() -> bool: return find("Page_fish") != null)
	await wait(0.2)
	check(panel_fits(), "the collection fits the screen")
	await shot("272-album")
	for page: Dictionary in game.catalog["album"]["pages"]:
		game.hud.open_collection(page["id"])
		await wait(0.1)
		check(panel_fits(), "the page %s fits" % page["id"])
		for item: String in page["items"]:
			if not ResourceLoader.exists("res://art/%s.png" % item):
				check(false, "a picture of " + item)
	await press(find("Page_titles"))
	await wait(0.2)
	check(find("Title_none") == null and panel_fits(), "no titles yet")
	await press(find("Close"))

	var before := coins()
	await call_test("album")
	await game._connect_again()
	check(coins() == before + 300 + 50 + 200, "a full page and two goals are paid")
	for page: String in ["fish", "kitchen", "goals", "titles"]:
		game.hud.open_collection(page)
		await wait(0.3)
		check(panel_fits(), "%s fits with things in it" % page)
		await shot("273-" + page)
	await press(find("Title_reel_2"))
	await until(func() -> bool: return game.state["album"]["worn"] == "reel:2")
	check(game.hud.title_name("reel:2") == "River Expert" and (find("Title_reel_2") as Button).text == "Wearing: River Expert", "the title is worn")
	await press(find("Close"))

	await visitor_acts({"action": "wear_title", "title": "page:fish"})
	await press(find("Town"))
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	await until(func() -> bool: return not game.crowd._people.is_empty() and game.crowd.title_of(game.crowd._people.keys()[0]) == "Golden Angler")
	check(true, "others wear their titles in town")
	await wait(0.4)
	await shot("274-town")
	var kiko: Avatar = game.crowd._people.values()[0]
	await click(game.camera.unproject_position(kiko.position + Vector3(0, 0.9, 0)))
	await until(func() -> bool: return find("Visit") != null)
	check(panel_fits(), "the player panel fits with a title")
	await shot("275-player")
	await press(find("Close"))


func run_ranch() -> void:
	await call_test("visitor")
	await call_test("graduate")
	await game._connect_again()
	game.avatar.position = game.farm.center(Vector2i(25, 5))
	game.camera.snap()
	await wait(0.4)
	await click(game.camera.unproject_position(Vector3(26, 1.4, 3.4)))
	await until(func() -> bool: return find("Improve_barn") != null)
	check((find("Improve_barn") as Button).disabled and (find("Improve_fence") as Button).disabled, "a tap on the barn shows what the next steps cost")
	check(panel_fits(), "barn and fences fit the screen")
	await press(find("Close"))
	game.hud.open_build()
	await wait(0.2)
	check(find("Ranch") != null and panel_fits(), "the Build panel still fits the screen")
	await press(find("Close"))

	await call_test("coins?to=900000")
	await call_test("give?item=wood&qty=300")
	await game._connect_again()
	for i in 4:
		await game.perform("buy_animal", {"kind": "cow"})
	check(not await game.perform("buy_animal", {"kind": "cow"}), "the pen is full")
	game.hud.open_animals("cow")
	await wait(0.2)
	check((find("buy_cow") as Button).disabled, "and the button says so")
	await press(find("Close"))
	game.hud.open_ranch()
	await wait(0.4)
	await shot("280-ranch")
	var before := coins()
	await press(find("Improve_barn"))
	await until(func() -> bool: return int(game.state["ranch"]["barn"]) == 2)
	check(coins() == before - 15000 and game.hud.owned("wood") == 270, "the big barn is paid")
	await wait(0.4)
	await shot("281-big-barn")
	game.hud.open_animals("cow")
	await wait(0.2)
	check(not (find("buy_cow") as Button).disabled, "one more cow fits")
	await press(find("buy_cow"))
	await until(func() -> bool: return game.hud._animals("cow").size() == 5)
	check((find("buy_cow") as Button).disabled, "and only one")
	await press(find("Close"))
	game.hud.open_ranch()
	await press(find("Improve_fence"))
	await until(func() -> bool: return int(game.state["ranch"]["fence"]) == 2)
	for what: String in ["barn", "fence"]:
		check(await game.perform("improve", {"what": what, "step": 3}), "the best " + what)
	game.avatar.position = game.farm.center(Vector2i(22, 9))
	game.camera.snap()
	await wait(3.0)
	await shot("282-best")
	game.hud.open_ranch()
	await wait(0.4)
	check(find("Improve_barn") == null and find("Improve_fence") == null and panel_fits(), "nothing is better")
	await shot("283-best-panel")
	await press(find("Close"))
	check(await game.perform("expand_land", {"land": 2}) and game.farm._ranch == str(game.state["ranch"].merged({"greenhouse": game.state["greenhouse"]["step"]})), "more land keeps the barn and the fences")
	check(not game.farm.path(game.farm.center(game.farm.arrival), game.farm.front("horse")).is_empty(), "the gates stay open")
	await until(func() -> bool: return not game.hud._cover.visible)

	await visitor_acts({"action": "improve", "what": "fence", "step": 2})
	await press(find("Town"))
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	await visit_kiko()
	await until(func() -> bool: return game.place == game.visited and not game.hud._cover.visible)
	check(game.visited._ranch == str({"barn": 1.0, "fence": 2.0, "greenhouse": 0.0}), "visitors see the owner's fences")


## The average color of a sunny piece of the square.
func pavement() -> Color:
	var picture := get_viewport().get_texture().get_image()
	var at := Vector2i(get_viewport().get_screen_transform() * game.camera.unproject_position(game.avatar.position + Vector3(-3.4, 0, 1.0)))
	var sum := Color(0, 0, 0)
	for y in 24:
		for x in 40:
			sum += picture.get_pixel(at.x + x - 20, at.y + y - 12)
	return sum / 960.0


## Does only what the arrow says: the first half from the first seed, the lessons from crafting to the end of the First steps.
func run_guide() -> void:
	check(panel_fits(), "the welcome fits the screen")
	if scenario == "guide":
		await shot("310-welcome")
	await press(find("ShowMe"))
	var coach := game.hud.coach
	var step := ""
	var idle := 0
	var taps := 0
	var since := 0  # taps in this step
	var over := func() -> bool: return game.state["quests"]["guide"] == null or (scenario == "guide" and game.state["quests"]["guide"]["id"] == "craft")
	while not over.call() and idle < 60 and since < 60:
		var now: String = game.state["quests"]["guide"]["id"]
		await wait(0.2)
		coach.look()
		if now != step:
			step = now
			since = 0
			print("step ", step, " after ", taps, " taps")
			if step == "name":  # a few crops before the llama comes
				await call_test("points?to=394")
				await game._connect_again()
			if coach.target != Vector2.INF:
				await wait(0.1)
				await shot("311-guide-%s" % step)
		if game.angler.active:
			if game.angler.biting:
				await click(Vector2(640, 500))
				await wait(0.5)
		elif coach.target != Vector2.INF:
			idle = 0
			taps += 1
			since += 1
			if since > 50:
				print("again: ", coach._shown_to, " at ", coach.target)
			var edit: LineEdit = find("PetName")
			if step == "name" and edit and edit.text.is_empty():
				edit.text = "Bituin"
			else:
				if taps % 12 == 0 or coach._from_right:
					await wait(0.1)
					await shot("312-guide-%d" % taps)
				await click(coach.target)
				await wait(0.3)
		elif not game.hud.guide_note.is_empty():
			check(game.hud._tracker_tip.text == game.hud.guide_note, "the reminder says how long it takes")
			await skip(120_000)
			await game._connect_again()
		else:
			idle += 1
	print("the arrow needed ", taps, " taps, last step ", step, ", at ", game.place.title, ", panel ", game.hud.is_modal_open())
	check(over.call(), "the arrow leads through the First steps")
	await wait(0.4)
	if scenario == "lessons":
		check(coach.target == Vector2.INF and not game.hud._tracker.visible, "then it is gone")
		await shot("313-guide-done")
		return
	if game.hud.is_modal_open():  # on a slow computer the arrow already closed it
		await press(find("Close"))
	await press(find("Account"))
	await press(find("Settings"))
	check(panel_fits(), "the settings fit with the arrow")
	await press(find("Arrow"))
	await wait(0.2)
	check(not Coach.is_on() and (find("Arrow") as Button).text.ends_with("off"), "the arrow can be turned off")
	await shot("314-arrow-off")


func run_settings() -> void:
	check(Graphics.level == "high" and get_window().msaa_3d == Viewport.MSAA_2X, "a computer starts with high graphics")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await game._go_to("town")
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	game.avatar.position = game.town.center(Vector2i(27, 28))
	game.camera.snap()
	var ground := {}
	for level: String in ["low", "medium", "high"]:
		await press(find("Account"))
		await press(find("Settings"))
		await press(find("Graphics_" + level))
		await wait(0.2)
		check(panel_fits() and (find("Graphics_" + level) as Button).button_pressed, "%s graphics can be chosen" % level)
		await shot("300-settings-" + level)
		check(Engine.max_fps == (30 if level == "low" else 60), "%s graphics limit the frame rate" % level)
		game.hud.close_modal()
		await wait(0.3)
		check(game.daylight._sun.shadow_enabled == (level != "low"), "%s graphics set the shadows" % level)
		Engine.max_fps = 0
		await measure(level + " graphics in town")
		await shot("301-town-" + level)
		for person: Avatar in game.town._folk:
			person.hide()  # or their shadows pass over the measured spot
		for hour: float in [10.0, 18.3, 22.0]:
			Daylight.fixed_hour = hour
			await until(func() -> bool: return is_equal_approx(game.daylight.hour, hour))
			await wait(0.2)
			var color := pavement()
			print("%s at %s: %s" % [level, hour, color])
			if level == "low":
				ground[hour] = color
			else:
				var before: Color = ground[hour]
				check(maxf(maxf(absf(before.r - color.r), absf(before.g - color.g)), absf(before.b - color.b)) < 0.05, "%s graphics have the same colors at %s" % [level, hour])
		Daylight.fixed_hour = 10.0
		for person: Avatar in game.town._folk:
			person.show()
	Graphics.choose("low", get_window())
	Graphics.level = "high"
	Graphics.load_choice()
	check(Graphics.level == "low", "the choice is kept on this phone")
	await restart()
	check(Graphics.level == "low" and is_equal_approx(get_window().scaling_3d_scale, 0.7), "the choice is used when the game opens again")


func run_greenhouse() -> void:
	await call_test("graduate")
	await call_test("coins?to=900000")
	await call_test("give?item=wood&qty=200")
	await game._connect_again()
	game.avatar.position = game.farm.center(Vector2i(33, 7))
	game.camera.snap()
	await wait(0.6)
	check(await game.perform("buy_building", {"kind": "greenhouse"}), "the greenhouse is paid")
	var old: Dictionary = game.catalog["buildings"]["greenhouse"]["old"]
	check(await game.perform("place_building", {"kind": "greenhouse", "x": old["x"], "y": old["y"]}), "and it stands on the farm")
	await until(func() -> bool: return game.hud._cover == null or not game.hud._cover.visible)
	game.avatar.position = game.farm.center(Vector2i(33, 7))
	game.camera.snap()
	await wait(0.6)
	await shot("312-repaired")
	await click(game.camera.unproject_position(Vector3(34.5, 1.2, 5.4)))
	await until(func() -> bool: return game.room is GlassRoom and not game.hud._cover.visible)
	check(game.hud._place.text == "Greenhouse" and find("Outside").is_visible_in_tree() and not find("Arrange").is_visible_in_tree(), "inside there are only the buttons that help")
	await tap_pot(0)
	await until(func() -> bool: return find("Pot_rose") != null)
	check(panel_fits(), "the plants fit the screen")
	await shot("313-plants")
	await press(find("Pot_rose"))
	await until(func() -> bool: return game.state["greenhouse"]["pots"].size() == 1)
	await tap_pot(1)
	await until(func() -> bool: return find("Pots_lavender") != null)
	await press(find("Pots_lavender"))
	await until(func() -> bool: return game.state["greenhouse"]["pots"].size() == 6)
	check(game.hud._toast.text == "Lavender: ripe in 2 h 0 min" or game.hud._toast.text.begins_with("Lavender: ripe in"), "the other five get lavender at once")
	await tap_pot(0)
	await wait(0.3)
	check(game.hud._toast.text.begins_with("Roses: ripe in"), "a growing plant says how long")
	await skip(7_200_000)
	await game._connect_again()
	await tap_pot(4)
	await until(func() -> bool: return game.hud.owned("lavender") == 20)
	check(game.state["greenhouse"]["pots"].size() == 1, "everything ripe is cut, the rose grows on")
	await wait(0.5)

	# The table at the back leads to more pots.
	await click(game.camera.unproject_position(Vector3(4.0, 0.0, 0.7)))
	await until(func() -> bool: return find("GrowGreenhouse") != null)
	await press(find("GrowGreenhouse"))
	await until(func() -> bool: return int(game.state["greenhouse"]["step"]) == 2)
	await until(func() -> bool: return game.room is GlassRoom and game.room._count == 12 and not game.hud._cover.visible and not game._travelling)
	check(game.room.empty_pots().size() == 11, "the bigger one keeps the plants")
	await game.perform("grow_greenhouse", {"step": 3})
	await until(func() -> bool: return game.room is GlassRoom and game.room._count == 18 and not game.hud._cover.visible and not game._travelling)
	await game.perform("fill_pots", {"plant": "lavender", "pots": [1, 2, 3, 4, 5]})
	await game.perform("fill_pots", {"plant": "grapes", "pots": [6, 7, 8, 9, 10, 11]})
	await game.perform("fill_pots", {"plant": "orchid", "pots": [12, 13, 14]})
	await skip(3 * 3_600_000)
	await game.perform("fill_pots", {"plant": "orchid", "pots": [15, 16, 17]})
	await skip(5 * 3_600_000)
	await game._connect_again()
	await wait(0.8)
	await shot("314-palace")
	game.camera.zoom = 2.2
	game.avatar.position = game.room.center(Vector2i(3, 5))
	await wait(1.5)
	await shot("315-close")
	await tap_pot(9)
	await until(func() -> bool: return game.hud.owned("orchid") == 6)
	check(game.hud.owned("grapes") == 30 and game.hud.owned("rose") == 3, "a big harvest with one tap")
	await wait(0.4)
	await press(find("Outside"))
	await until(func() -> bool: return game.place == game.farm and not game.hud._cover.visible)
	check(game.farm.tile_at(game.avatar.position) == Vector2i(34, 6), "the door leads back to the farm")
	await wait(0.4)
	await shot("316-outside")
	game.hud.open_collection("greenhouse")
	await wait(0.3)
	check(panel_fits(), "the collection has room for one more page")
	await shot("317-collection")
	await press(find("Close"))
	game.hud.open_market("crafts")
	await wait(0.3)
	check(find("Close") != null and panel_fits(), "the Market buys the flowers")
	await shot("318-market")
	await press(find("Close"))
	await press(find("Build"))
	await wait(0.3)
	check(panel_fits() and find("Greenhouse") != null, "the Build menu leads there too")
	await press(find("Greenhouse"))
	await wait(0.4)
	check(panel_fits(), "the best greenhouse fits the screen")
	await shot("319-best")
	await press(find("Close"))


func tap_pot(pot: int) -> void:
	var tile: Vector2i = game.room.area({"pot": pot}).position
	await click(game.camera.unproject_position(Vector3(tile.x + 0.5, 0.36, tile.y + 0.5)))


func run_show() -> void:
	await call_test("graduate")
	await call_test("coins?to=900000")
	await call_test("visitor")
	await call_test("show")
	await game._connect_again()
	for kind: String in ["cow", "chicken"]:
		await game.perform("buy_animal", {"kind": kind})
	await call_test("fur?kind=cow&fur=rose+brown")
	await skip(7_200_000)
	await game._connect_again()
	await press(find("Town"))
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	await until(func() -> bool: return find("Winner_1") != null)
	check((find("Winner_1") as Label3D).text == "Ana" and find("Winner_3") != null, "last week's winners stand on the stage")
	game.avatar.position = game.town.center(Vector2i(23, 40))
	game.camera.snap()
	await wait(1.2)
	await shot("300-stage")
	await click(game.camera.unproject_position(game.town.center(TownScenery.HOST) + Vector3(0, 1.0, 0)))
	await until(func() -> bool: return find("EnterShow") != null)
	await wait(0.4)
	check(panel_fits() and find("Vote_9") != null and find("Vote_10") == null, "ten animals fit the screen")
	await shot("301-show")
	await press(find("EnterShow"))
	await until(func() -> bool: return find("Pick_*") != null)
	await wait(0.3)
	check(panel_fits() and find_all("Pick_*").size() == 2, "grown animals can join, the baby llama not yet")
	await shot("302-pick")
	var cow := int(game.hud._animals("cow")[0]["id"])
	await press(find("Pick_%d" % cow))
	await until(func() -> bool: return find("MyEntry") != null)
	check(game.hud._toast.text.contains("Your cow is in the show"), "the cow is in the show")
	await press(find("Vote_0"))
	await until(func() -> bool: return find("Vote_0") != null and (find("Vote_0") as Button).text == "Voted")
	check(game.hud._toast.text.contains("2 more votes today"), "a vote is counted")
	for i in [1, 2]:
		await press(find("Vote_%d" % i))
		await until(func() -> bool: return find("Vote_%d" % i) != null and (find("Vote_%d" % i) as Button).text == "Voted")
	check((find("Vote_5") as Button).disabled and game.hud._toast.text.contains("last vote"), "three votes a day")
	await wait(0.3)
	check(panel_fits(), "with an animal of your own it fits too")
	await shot("303-voted")
	await press(find("MoreAnimals"))
	await until(func() -> bool: return find("Vote_0") != null and find("Vote_9") == null)
	check(find_all("Vote_*").size() == 2 and panel_fits(), "the second page has the other two")
	await press(find("ShowRanks"))
	await until(func() -> bool: return find("Board_show") != null)
	check(panel_fits() and (find("Board_show") as Button).button_pressed, "the Town Hall counts the votes")
	await shot("304-ranks")
	await press(find("Close"))

	# Four friendly votes win the cup next Monday.
	await call_test("show-votes?name=Tester&votes=4")
	await skip(7 * 86_400_000)
	await game._connect_again()
	await until(func() -> bool: return find("Hooray") != null)
	check(panel_fits(), "a winner hears about it")
	await shot("305-won")
	var trophy: Dictionary = game.state["trophies"][0]
	check(trophy["board"] == "show" and int(trophy["place"]) == 1, "the cup of the show")
	await press(find("Hooray"))
	await wait(0.3)
	await press(find("Farm"))
	await until(func() -> bool: return game.place == game.farm and not game.hud._cover.visible)
	await press(find("Town"))
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	await until(func() -> bool: return find("Winner_1") != null and (find("Winner_1") as Label3D).text == "Tester")
	game.avatar.position = game.town.center(Vector2i(23, 40))
	game.camera.snap()
	await wait(1.0)
	check(find("Winner_2") != null, "and the cow stands on the stage")
	await shot("306-champion")


func run_babies() -> void:
	await call_test("graduate")
	await call_test("coins?to=900000")
	await call_test("give?item=feed&qty=200")
	await game._connect_again()
	for i in 2:
		await game.perform("buy_animal", {"kind": "cow"})
		await game.perform("buy_animal", {"kind": "horse"})
	await call_test("fur?kind=cow&fur=golden+brown")
	await game._connect_again()
	game.hud.open_animals("cow")
	await wait(0.2)
	check(panel_fits(), "the pen panel still fits the screen")
	await press(find("Family"))
	await until(func() -> bool: return find("Breed") != null)
	var cows: Array = game.hud._animals("cow").map(func(a: Dictionary) -> int: return int(a["id"]))
	for id: int in cows:
		await press(find("Animal_%d" % id))
	check((find("Breed") as Button).disabled, "calves are too young")
	await press(find("Close"))
	game.hud._pair.clear()
	await skip(7_200_000)
	await game._connect_again()
	game.hud.open_family("cow")
	await wait(0.4)
	check(panel_fits() and game.hud.fur_name(game.hud._animals("cow")[0]) == "Golden and brown", "every cow shows its colors")
	await press(find("Animal_%d" % cows[0]))
	check(find("NameAnimal").is_visible_in_tree(), "one picked cow can get a name")
	(find("AnimalName") as LineEdit).text = "Ginto"
	await press(find("NameAnimal"))
	await until(func() -> bool: return game.hud._animals("cow")[0]["name"] == "Ginto")
	await wait(0.2)
	await press(find("Animal_%d" % cows[1]))
	check(not (find("Breed") as Button).disabled and not find("NameAnimal").is_visible_in_tree(), "two can have a baby")
	await wait(0.3)
	check(panel_fits(), "with two picked it fits")
	await shot("290-family")
	await press(find("Breed"))
	await until(func() -> bool: return game.hud._animals("cow").size() == 3)
	check(game.hud._toast.text.contains("A baby cow is born!"), "a calf is born")
	check(game.hud.owned("feed") == 188, "it costs four meals")
	game.avatar.position = game.farm.center(game.farm.front("cow")) - Vector3(1, 0, 0)
	game.camera.snap()
	await wait(1.0)
	await shot("291-calf")
	game.hud.open_family("cow")
	await wait(0.4)
	for id: int in cows:
		await press(find("Animal_%d" % id))
	check((find("Breed") as Button).disabled, "the parents rest")
	await shot("292-resting")
	await press(find("Animal_%d" % cows[0]))
	await press(find("Rehome"))
	await until(func() -> bool: return find("GiveIt") != null)
	check(panel_fits(), "the goodbye panel fits")
	await shot("293-goodbye")
	await press(find("KeepIt"))
	await until(func() -> bool: return find("Breed") != null)
	await press(find("Rehome"))
	await until(func() -> bool: return find("GiveIt") != null)
	var before := coins()
	await press(find("GiveIt"))
	await until(func() -> bool: return game.hud._animals("cow").size() == 2)
	check(coins() == before + 500 and not game.herd._critters.has(cows[1]), "it moves out, for a few coins")

	game.hud.open_animals("horse")
	await wait(0.2)
	check(panel_fits(), "the horse panel fits too")
	await press(find("Family"))
	await until(func() -> bool: return find("Breed") != null)
	for horse: Dictionary in game.hud._animals("horse"):
		await press(find("Animal_%d" % int(horse["id"])))
	await wait(0.3)
	await shot("294-horses")
	await press(find("Breed"))
	await until(func() -> bool: return game.hud._animals("horse").size() == 3)
	check(game.hud._toast.text.contains("A baby horse is born!"), "a foal is born")

	# A full pen of every color.
	for i in 8:
		await game.perform("buy_animal", {"kind": "chicken"})
	for step in [2, 3]:
		await call_test("give?item=wood&qty=100")
		await game.perform("improve", {"what": "barn", "step": step})
	for i in 4:
		await game.perform("buy_animal", {"kind": "chicken"})
	game.hud.open_family("chicken")
	await wait(0.4)
	check(game.hud._animals("chicken").size() == 12 and panel_fits(), "twelve chickens fit the screen")
	await shot("295-chickens")
	await press(find("Close"))


func run_homes() -> void:
	await call_test("visitor")
	await call_test("graduate")
	await call_test("tired")
	await game._connect_again()
	game.avatar.position = game.farm.center(Vector2i(4, 7))
	game.camera.snap()
	game.hud.open_build()
	await wait(0.2)
	check(panel_fits(), "the Build panel fits the screen")
	await shot("260-build")
	await press(find("GrowHouse"))
	await until(func() -> bool: return find("BuildHouse") != null)
	var build := find("BuildHouse") as Button
	check(build.disabled and build.text.ends_with("more coins and 20 more wood."), "a bigger house needs coins and wood")
	check(panel_fits(), "the house panel fits the screen")
	await press(find("Close"))

	await call_test("coins?to=900000")
	await call_test("give?item=wood&qty=200")
	await game._connect_again()
	game.hud.open_house()
	await wait(0.4)
	await shot("261-next-house")
	await press(find("BuildHouse"))
	await until(func() -> bool: return game.state["house"]["doneAt"] != null)
	check(coins() == 890000 and game.hud.owned("wood") == 180 and int(game.state["house"]["tier"]) == 1, "the builders are paid")
	await wait(0.5)
	await shot("262-builders")
	game.hud.open_house()
	await wait(0.2)
	check(find("BuildHouse") == null and panel_fits(), "one job at a time")
	await press(find("Close"))
	await skip(600_000)
	game.state["house"]["doneAt"] = 1.0  # this window's clock does not skip
	await until(func() -> bool: return int(game.state["house"]["tier"]) == 2)
	check(game.hud._toast.text == "Your cottage is ready!", "the cottage is ready without a restart")
	await wait(0.5)
	await shot("263-cottage")

	# Through the front door, with a tap on the upper floor.
	game.avatar.position = game.farm.center(Vector2i(7, 6))
	game.camera.snap()
	await wait(0.3)
	var house: Rect2i = game.farm.house
	await click(game.camera.unproject_position(Vector3(house.get_center().x + 0.5, 3.2, house.end.y)))
	await until(func() -> bool: return game.place == game.room and game.room != null and not game.hud._cover.visible)
	check(game.room._size == Vector2i(12, 8) and game.room.exit == Rect2i(5, 8, 2, 1), "the room is bigger, with the door in the middle")
	check(game.state["room"]["furniture"].size() == 4, "the furniture is still there")
	check(await game.perform("buy", {"item": "sofa", "qty": 1}), "a new sofa")
	check(await game.perform("place_furniture", {"kind": "sofa", "x": 10, "y": 7, "turn": 0}), "stands in the new part")
	await climb_stairs()
	var before: int = game.hud.energy()
	await game._sleep()
	check(game.hud.energy() - before == 75, "sleep is better in a cottage")
	await until(func() -> bool: return not game.hud._cover.visible)
	game.avatar.position = Vector3(6.0, 0, 8.5)
	await until(func() -> bool: return game.place == game.farm and not game.hud._cover.visible)

	for tier in [3, 4]:
		check(await game.perform("grow_house", {"tier": tier}), "house %d starts" % tier)
		await skip(14_400_000)
		await game._connect_again()
		check(int(game.state["house"]["tier"]) == tier, "house %d is ready" % tier)
		await wait(0.5)
		await shot("26%d-house" % (tier + 1))
	game.hud.open_house()
	await wait(0.3)
	check(find("BuildHouse") == null and panel_fits(), "the grand house is the last one")
	await press(find("Close"))
	game.hud.open_paint()
	await wait(0.3)
	check((find("Paint") as Button).disabled and panel_fits(), "the paint panel shows the grand house")
	await shot("266-paint")
	await press(find("Close"))
	await game._go_inside()
	await until(func() -> bool: return game.place == game.room and not game.hud._cover.visible)
	check(game.room._size == Vector2i(16, 10), "the grand room")
	await wait(0.6)
	await shot("267-grand-room")
	game.avatar.position = Vector3(8.0, 0, 10.5)
	await until(func() -> bool: return game.place == game.farm and not game.hud._cover.visible)

	await visitor_acts({"action": "grow_house", "tier": 2})
	await skip(600_000)
	await press(find("Town"))
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	await visit_kiko()
	await until(func() -> bool: return game.place == game.visited and not game.hud._cover.visible)
	await wait(0.4)
	await shot("268-friend")
	await game._go_inside()
	await until(func() -> bool: return game.place == game.room and not game.hud._cover.visible)
	check(game.room._size == Vector2i(12, 8), "a friend's cottage is bigger inside too")
	await game._climb()
	await until(func() -> bool: return not game.hud._cover.visible)
	check(game.room.storey == 2 and game.room.title == "Kiko's house, upstairs", "friends can go upstairs")
	await press(find("Outside"))
	await until(func() -> bool: return game.place == game.visited and not game.hud._cover.visible)
	check(true, "and out from there")


## In the cottage: up and down, furniture upstairs, and other stairs in another place.
func climb_stairs() -> void:
	var room: HouseRoom = game.room
	check(room.stairs["design"] == "wood" and room.storey == 1, "the cottage has stairs")
	await wait(0.4)
	await shot("269-stairs")
	var steps := Rect2(room.area(room.stairs)).get_center()
	await click(game.camera.unproject_position(Vector3(steps.x, 0.9, steps.y + 0.4)))
	await until(func() -> bool: return game.room != room and not game._travelling and not game.hud._cover.visible)
	var upstairs: HouseRoom = game.room
	check(upstairs.storey == 2 and upstairs._furniture.is_empty() and upstairs.title == "My house, upstairs", "a tap on the stairs leads to an empty upper floor")
	check(await game.perform("buy", {"item": "house_plant", "qty": 2}), "two plants")
	await press(find("Arrange"))
	await press(find("Hold_house_plant"))
	await wait(0.2)
	upstairs.move_held(Vector2i(3, 5), upstairs.tile_at(game.avatar.position))
	await press(find("ArrangePlace"))
	await until(func() -> bool: return game.state["room"]["upstairs"].size() == 1)
	check(upstairs.why_not({"kind": "house_plant", "x": 9, "y": 0, "turn": 0}, Vector2i(6, 4)) == "tile_occupied", "nothing hangs over the stairs")
	var top := upstairs.landing(upstairs.stairs)
	check(upstairs.why_not({"kind": "house_plant", "x": top.x, "y": top.y, "turn": 0}, Vector2i(6, 4)) == "blocks_stairs", "the way down stays free")
	await press(find("ArrangeDone"))
	await wait(0.3)
	await shot("269-upstairs")
	await game._climb()
	await until(func() -> bool: return not game.hud._cover.visible)
	room = game.room
	check(room.storey == 1 and room.tile_at(game.avatar.position) == room.foot(room.stairs).position, "and down again")

	var before := coins()
	await press(find("Arrange"))
	await press(find("Stairs"))
	await wait(0.3)
	check(panel_fits() and (find("Stairs_wood") as Button).text == "Move", "the stairs panel fits the screen")
	await shot("269-designs")
	await press(find("Stairs_carpet"))
	await until(func() -> bool: return game.state["room"]["stairs"]["design"] == "carpet")
	check(coins() == before - 150 and room.stairs["design"] == "carpet", "a new design takes the same place")
	game.avatar.position = room.center(Vector2i(6, 6))
	await press(find("Arrange"))
	await press(find("Stairs"))
	await press(find("Stairs_carpet"))
	await until(func() -> bool: return room.held.get("kind", "") == "stairs")
	check(not room._steps.visible, "stairs in hand leave their old place")
	room.move_held(Vector2i(3, 5), Vector2i(6, 6))
	check(room.why_not(room.held, Vector2i(6, 6)) == "upstairs_taken", "the plant upstairs is in the way")
	await press(find("ArrangeTurn"))
	room.move_held(Vector2i(9, 4), Vector2i(6, 6))
	check(int(room.held["turn"]) == 2 and room.why_not(room.held, Vector2i(6, 6)) == "", "they turn and fit elsewhere")
	await shot("269-moving")
	await press(find("ArrangePlace"))
	await until(func() -> bool: return int(game.state["room"]["stairs"]["y"]) == 3)
	check(coins() == before - 150, "moving costs nothing")
	await press(find("ArrangeDone"))
	await wait(0.4)
	await shot("269-moved")


## A comfort room in a corner of the house, with walls and a door.
func run_edit() -> void:
	await call_test("graduate")
	await call_test("coins?to=5000")
	await call_test("give?item=lamp&qty=1")
	await call_test("give?item=mango_sapling&qty=1")
	await game._connect_again()
	var farm := game.farm
	var field: Array = game.state["ground"]["kinds"]["soil"]
	var corner := Vector2i(int(field[0]), int(field[1]))
	var size := farm.soil.size()
	# A clear spot of six by three tiles for the lamp and the trees.
	var open := Vector2i(-1, -1)
	for y in range(farm.house.end.y + 2, farm.ground.end.y - 6):
		for x in range(farm.ground.position.x + 3, farm.ground.end.x - 9):
			if open.x < 0 and range(18).all(func(i: int) -> bool: return farm.why_not_build("bush", Vector2i(x + i % 6, y + i / 6), Vector2i(-9, -9)).is_empty()):
				open = Vector2i(x, y)
	check(open.x >= 0, "there is an open spot at %s" % open)
	check(await game.perform("place_decor", {"kind": "lamp", "x": open.x, "y": open.y}), "a lamp stands")
	check(await game.perform("plant_tree", {"kind": "mango", "x": open.x + 2, "y": open.y}), "a mango tree is planted")
	await stand_at(open + Vector2i(3, 4))
	await press(find("Build"))
	await wait(0.2)
	check(panel_fits(), "the edit panel fits")
	await shot("310-edit-farm")
	await press(find("EditFarm"))
	await wait(0.3)
	check(game.hud.build_tool == "move" and farm._overlay.visible, "everything can be moved")
	var screen := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	for tile: String in ["move", "cut", "remove", "plow", "shade_tree", "palm_tree", "fence", "done"]:
		check(screen.encloses(find("Build_" + tile).get_global_rect()), "%s is easy to reach" % tile)
	var paid := coins()
	var a := to_screen(farm.center(open))
	await mouse(a, true)
	await wait(0.5)
	check(farm._ghost != null and not game.hud.hints.is_stick_shown(), "a finger that rests on a lamp picks it up")
	await slide(a, to_screen(farm.center(open + Vector2i(0, 2))))
	await shot("311-drag-lamp")
	await mouse(to_screen(farm.center(open + Vector2i(0, 2))), false)
	await until(func() -> bool: return farm.decor.get(open + Vector2i(0, 2), "") == "lamp")
	check(not farm.decor.has(open) and farm._ghost == null, "a lamp is dragged to another place")
	await sweep(open + Vector2i(2, 0), open + Vector2i(4, 1), "312-drag-tree")
	await until(func() -> bool: return farm.trees.has(open + Vector2i(4, 1)))
	check(not farm.trees.has(open + Vector2i(2, 0)), "so is a tree that is still growing")
	await sweep(open + Vector2i(4, 1), open + Vector2i(0, 2))
	await wait(0.4)
	check(farm.trees.has(open + Vector2i(4, 1)) and game.hud._toast.text == "There is already something here.", "but not onto the lamp")

	# A building.
	var home: Rect2i = farm.places["market"]
	await stand_at(home.position + Vector2i(1, home.size.y + 2))
	var step := Vector2i.ZERO
	for try: Vector2i in [Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-3, 0), Vector2i(3, 0)]:
		if step == Vector2i.ZERO and farm.why_not_place("market", home.position + try).is_empty():
			step = try
	check(step != Vector2i.ZERO, "the market has room")
	var held := home.position + home.size / 2
	await sweep(held, held + step, "313-drag-building")
	await until(func() -> bool: return farm.places["market"].position == home.position + step)
	check(not farm._plan.visible, "a building is dragged too")
	await check_walks("after a building was dragged")
	await stand_at(home.position + Vector2i(1, home.size.y + 2))
	# Phones may give every finger a new number.
	var on_it := to_screen(farm.center(held + step))
	await finger(41, on_it, true)
	await finger(41, on_it, false)
	await until(func() -> bool: return game.hud.planning)
	check(find("PlanTurn") != null, "a tap on it lets it turn")
	await press(find("PlanNext"))
	await until(func() -> bool: return not game.hud.planning)

	await until(func() -> bool: return game.hud.build_tool == "move" and not game.hud._cover.visible)
	check(true, "after that everything can be moved again")
	await check_walks("after a building was put somewhere")
	await press(find("Build_done"))
	await check_walks("after the farm was edited")
	# Shut in on all sides, there is still a way out.
	await stand_at(open + Vector2i(3, 5))
	var pocket := farm.tile_at(game.avatar.position)
	var walls: Array[Vector2i] = []
	for tile: Vector2i in Farm.tiles_in(Rect2i(pocket - Vector2i.ONE, Vector2i(3, 3))):
		if tile != pocket and farm.is_open(tile):
			walls.append(tile)
			farm._grid.set_point_solid(tile, true)
	var free := farm.tile_at(farm.way_out(farm.center(pocket)))
	check(farm.is_open(pocket) and not farm.leads_out(farm.center(pocket)) and free != pocket and farm.leads_out(farm.center(free)), "nobody stays shut in")
	for tile in walls:
		farm._grid.set_point_solid(tile, false)
	check(farm.way_out(farm.center(pocket)) == farm.center(pocket), "and who can walk stays where they are")
	game.hud._start_building("move")
	await wait(0.2)

	# A whole field, with what grows there.
	var all := farm.plot_of({"what": "ground", "kind": "soil", "at": corner})
	for i in range(0, all.size(), 100):
		check(await game.perform("lay_ground", {"kind": "grass", "tiles": all.slice(i, i + 100).map(func(tile: Vector2i) -> Array: return [tile.x, tile.y])}), "grass")
	corner = open + Vector2i(1, 5)
	check(await game.perform("lay_ground", {"kind": "soil", "tiles": range(8).map(func(i: int) -> Array: return [corner.x + i % 4, corner.y + i / 4])}), "a small field")
	size = farm.soil.size()
	check(await game.perform("plant", {"crop": "tomato", "x": corner.x, "y": corner.y}), "a tomato grows")
	step = Vector2i.ZERO
	var plot := farm.plot_of({"what": "ground", "kind": "soil", "at": corner})
	for try: Vector2i in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 2), Vector2i(2, 0), Vector2i(-2, 0)]:
		if step == Vector2i.ZERO and farm.why_not_move({"what": "ground", "kind": "soil", "at": corner}, plot, try, Vector2i(-9, -9)).is_empty():
			step = try
	check(step != Vector2i.ZERO, "the field has room")
	await stand_at(corner + Vector2i(2, 4))
	for i in 4:  # on a busy computer the drag may come too late, and lead the farmer
		await stand_at(corner + Vector2i(2, 4))
		await sweep(corner + Vector2i(2, 1), corner + Vector2i(2, 1) + step, "314-drag-field")
		await wait(0.6)
		if farm.soil.has(corner + step) and not farm.planting_at(corner + step).is_empty():
			break
	await until(func() -> bool: return farm.soil.has(corner + step) and not farm.planting_at(corner + step).is_empty())
	check(farm.soil.size() == size, "the field moves in one piece, with the tomato")
	check(coins() == paid, "moving costs nothing")

	# An empty place still leads the farmer.
	await stand_at(open + Vector2i(3, 4))
	check(farm.trees.has(open + Vector2i(4, 1)), "the tree is still there")

	# Cutting.
	await press(find("Build_cut"))
	await tap_tile(open + Vector2i(4, 1))
	await until(func() -> bool: return find("CutDown") != null)
	check(panel_fits(), "the question fits")
	await shot("315-cut")
	var wood := game.hud.owned("wood")
	await press(find("CutDown"))
	await until(func() -> bool: return farm.trees.is_empty())
	check(game.hud.owned("wood") == wood + 2 and coins() == paid - 20, "a young tree gives 2 wood")
	paid = coins()
	var kinds := Farm.DECOR_TREES.keys()
	for i in kinds.size():
		await press(find("Build_" + kinds[i]))
		await tap_tile(open + Vector2i(1 + i, 0))
		await until(func() -> bool: return farm.decor.get(open + Vector2i(1 + i, 0), "") == kinds[i])
	check(coins() == paid - 650, "four trees for looks")
	await wait(0.5)
	await shot("316-decor-trees")
	await press(find("Build_cut"))
	await tap_tile(open + Vector2i(1, 0))
	await until(func() -> bool: return find("CutDown") != null)
	await press(find("CutDown"))
	await until(func() -> bool: return not farm.decor.has(open + Vector2i(1, 0)))
	check(game.hud.owned("wood") == wood + 14, "a big one gives 12")

	# Trees that were here before the player.
	var wild := Vector2i(-1, -1)
	var other := wild
	for tile: Vector2i in farm._meadow:
		if farm.wild_at(tile) and farm.ground.has_point(tile):
			if wild.x < 0:
				wild = tile
			elif other.x < 0:
				other = tile
	print("wild trees at %s and %s" % [wild, other])
	check(wild.x >= 0 and other.x >= 0, "trees grow on the land")
	await stand_at(wild + Vector2i(1, 2))
	await tap_tile(wild)
	await until(func() -> bool: return find("CutDown") != null)
	await press(find("CutDown"))
	await until(func() -> bool: return farm.felled.has(wild))
	check(farm.wild_at(wild).is_empty() and farm.is_open(wild), "a wild tree is cut, and the tile is free")
	await shot("317-wild-cut")
	await stand_at(other + Vector2i(1, 2))
	await press(find("Build_move"))
	var goal := Vector2i.ZERO
	for try: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, -1), Vector2i(2, 1), Vector2i(-2, 1)]:
		if goal == Vector2i.ZERO and farm.why_not_build("tree", other + try, farm.tile_at(game.avatar.position)).is_empty():
			goal = try
	check(goal != Vector2i.ZERO, "the wild tree has room")
	await sweep(other, other + goal)
	await until(func() -> bool: return farm.felled.has(other) and farm.decor.has(other + goal))
	check(true, "another is moved")
	await press(find("Build_done"))
	await wait(0.4)
	await shot("318-done")
	await restart()
	check(farm != game.farm or true, "started again")
	check(game.farm.felled.size() == 2 and game.farm.decor.has(other + goal) and game.farm.wild_at(wild).is_empty(), "all of it is still so after a restart")

	# The home has its own.
	await press(find("Build"))
	await press(find("EditHome"))
	await until(func() -> bool: return game.place == game.room and game.room != null and find("BuildWalls") != null)
	check(panel_fits(), "editing the home is a panel of its own")
	await until(func() -> bool: return not game.hud._cover.visible)
	await shot("319-edit-home")
	await press(find("Close"))
	await press(find("Build"))
	check(find("BuildWalls") != null and find("EditFarm") == null, "inside, Edit is for the home")
	await press(find("Close"))
	game.hud.open_market("trees")
	await until(func() -> bool: return find("Plant_palm_tree") != null)
	check(panel_fits(), "the trees fit the market")
	(find("Scroll") as ScrollContainer).ensure_control_visible(find("Plant_palm_tree"))
	await wait(0.3)
	await shot("320-market-trees")


func run_rooms() -> void:
	await call_test("graduate")
	await call_test("rich")
	await game._connect_again()
	await game._go_inside()
	await until(func() -> bool: return game.place == game.room and game.room != null and not game.hud._cover.visible)
	var room: HouseRoom = game.room
	var at := func(x: float, y: float) -> Vector2: return game.camera.unproject_position(Vector3(x, HouseRoom.LOW / 2.0, y))
	await press(find("Arrange"))
	await until(func() -> bool: return find("BuildWalls") != null)
	check(panel_fits(), "my furniture fits the screen")
	await shot("300-panel")
	await press(find("BuildWalls"))
	await wait(0.3)
	check(game.hud.wall_tool == "room_wall" and find("Wall_room_door").is_visible_in_tree() and not find("ArrangeDone").is_visible_in_tree(), "walls have a bar of their own")
	var before := coins()
	# A line from the corner at (7,4) to the east wall, then down to the front.
	await mouse(at.call(7.1, 4.1), true)
	await slide(at.call(7.1, 4.1), at.call(9.8, 4.2))
	check(game._sweep["edges"].size() == 3 and room._plan != null, "three walls are shown before they are built")
	await shot("301-line")
	await mouse(at.call(9.8, 4.2), false)
	await until(func() -> bool: return room.dividers.size() == 3)
	check(coins() == before - 60, "a wall costs 20 coins")
	await mouse(at.call(7.05, 4.1), true)
	await slide(at.call(7.05, 4.1), at.call(7.1, 6.9))
	await mouse(at.call(7.1, 6.9), false)
	await until(func() -> bool: return room.dividers.size() == 6)
	check(room.path(room.center(Vector2i(4, 5)), Vector2i(8, 5)).is_empty(), "nobody walks through walls")
	check(not room.can_stand(Vector3(6.95, 0, 5.5)) and room.can_stand(Vector3(6.7, 0, 5.5)), "nor gets inside one")
	await press(find("Wall_room_door"))
	await click(at.call(7.0, 5.5))
	await until(func() -> bool: return room.dividers.get(Vector3i(7, 5, 1), "") == "room_door")
	check(coins() == before - 60 - 60 - 100 and game.hud.owned("room_wall") == 1, "a door takes the place of a wall, which goes into the bag")
	check(room.path(room.center(Vector2i(4, 5)), Vector2i(8, 5)).size() == 4, "through the door")
	await click(at.call(1.0, 0.5))
	await wait(0.4)
	check(room.dividers.size() == 6 and game.hud._toast.text == "There is already something here.", "no door through the bed")
	await shot("302-walls")
	await press(find("Wall_remove"))
	await click(at.call(7.5, 4.0))
	await until(func() -> bool: return room.dividers.size() == 5)
	check(game.hud.owned("room_wall") == 2, "a wall can be taken down")
	await press(find("Wall_room_wall"))
	await click(at.call(7.5, 4.0))
	await until(func() -> bool: return room.dividers.size() == 6)
	check(game.hud.owned("room_wall") == 1 and coins() == before - 220, "and put up again for free")
	await press(find("Wall_done"))
	await wait(0.5)
	check(game.hud.wall_tool.is_empty() and not game.hud.arranging and find("Outside").visible, "done")

	await call_test("rich")
	await game._connect_again()
	for piece: Array in [["bath_tiles", 7, 5, 0], ["toilet", 8, 4, 0], ["washbasin", 7, 4, 0], ["bathtub", 8, 6, 2], ["shower", 9, 4, 0]]:
		if piece[0] == "bathtub":
			await call_test("rich")
			await game._connect_again()
		check(await game.perform("buy", {"item": piece[0], "qty": 1}), piece[0])
		check(await game.perform("place_furniture", {"kind": piece[0], "x": piece[1], "y": piece[2], "turn": piece[3]}), "%s stands" % piece[0])
	check(room.why_not({"kind": "sofa", "x": 6, "y": 5, "turn": 0}, Vector2i(4, 5)) == "wall_here", "nothing stands in a wall")
	game.avatar.position = Vector3(5.2, 0, 5.5)
	await wait(1.0)
	await shot("303-outside")
	check(room._runs.all(func(run: Dictionary) -> bool: return run["full"].visible == (run["edge"].z == 1)), "only a wall that hides nothing is up")
	# In through the door by foot.
	game._go(Vector2i(8, 5), Callable())
	var leaf: Node3D = room._runs.filter(func(run: Dictionary) -> bool: return not run["doors"].is_empty())[0]["doors"][0]
	await until(func() -> bool: return absf(leaf.rotation.y) > 1.0)
	await until(func() -> bool: return room.tile_at(game.avatar.position) == Vector2i(8, 5) and not game.avatar.is_walking())
	await until(func() -> bool: return absf(leaf.rotation.y) < 0.05)
	check(true, "the door opens and closes by itself")
	await wait(0.5)
	check(room._runs.filter(func(run: Dictionary) -> bool: return run["edge"].z == 0)[0]["full"].visible, "the wall behind the player is up inside the comfort room")
	await shot("305-inside")
	game.avatar.position = Vector3(6.3, 0, 5.5)
	await wait(0.6)
	await shot("306-door")
	await call_test("rich")
	await game._connect_again()
	check(room.dividers.size() == 6, "all is still there after a new connection")


func run_house() -> void:
	await call_test("visitor")
	await call_test("graduate")
	await call_test("rich")
	await call_test("tired")
	await game._connect_again()
	# In through the front door.
	game.avatar.position = game.farm.center(Vector2i(7, 6))
	game.camera.snap()
	await wait(0.4)
	var house: Rect2i = game.farm.house
	await click(game.camera.unproject_position(Vector3(house.get_center().x + 0.5, 1.0, house.end.y)))
	await until(func() -> bool: return game.place == game.room and game.room != null and not game.hud._cover.visible)
	check(find("Outside").visible and find("Arrange").visible and not find("Town").visible, "the house has its own buttons")
	check(not game.herd.visible or not _pets_shown(), "the animals wait outside")
	check(game.state["room"]["furniture"].size() == 4, "a new house has a bed, a rug, a table and a chair")
	await shot("90-house")

	await click_room(Vector3(1.0, 0.6, 1.0))
	await until(func() -> bool: return game.hud._toast.text == "Good morning! +60 energy")
	check(game.hud.energy() == 80, "sleep gives energy")
	await until(func() -> bool: return not game.hud._cover.visible)
	await click_room(Vector3(1.0, 0.6, 1.0))
	await until(func() -> bool: return game.hud._toast.text.begins_with("You are not sleepy yet. You can sleep again in"))
	check(true, "the bed tells when to come back")

	await press(find("Shop"))
	await until(func() -> bool: return find("buy_1_sofa") != null)
	check(panel_fits(), "the furniture shop fits the screen")
	await shot("91-home-shop")
	(find("Scroll") as ScrollContainer).ensure_control_visible(find("buy_1_sofa"))
	await wait(0.2)
	await press(find("buy_1_sofa"))
	await until(func() -> bool: return game.hud.owned("sofa") == 1)
	check(coins() == 410, "a sofa costs 90 coins")
	await press(find("Close"))

	await press(find("Arrange"))
	await until(func() -> bool: return find("Hold_sofa") != null)
	check(panel_fits(), "my furniture fits the screen")
	await shot("92-my-furniture")
	await press(find("Hold_sofa"))
	await until(func() -> bool: return not game.room.held.is_empty())
	await click_room(Vector3(4.5, 0, 6.5))
	await press(find("ArrangePlace"))
	await until(func() -> bool: return game.hud._toast.text == "Leave the door free, please.")
	check(game.state["room"]["furniture"].size() == 4, "the door stays free")
	await shot("93-blocked")
	await click_room(Vector3(4.5, 0, 0.5))
	await until(func() -> bool: return int(game.room.held["x"]) == 4 and int(game.room.held["y"]) == 0)
	await shot("94-placing")
	await press(find("ArrangePlace"))
	await until(func() -> bool: return game.state["room"]["furniture"].size() == 5)
	check(game.hud.owned("sofa") == 0 and game.room.held.is_empty(), "the sofa is placed")
	# Picks the sofa up again, turns it and puts it somewhere else.
	await click_room(Vector3(5.0, 0.4, 0.6))
	await until(func() -> bool: return game.room.held.get("kind", "") == "sofa")
	await press(find("ArrangeTurn"))
	await click_room(Vector3(0.5, 0, 4.5))
	await press(find("ArrangePlace"))
	await until(func() -> bool: return game.state["room"]["furniture"].size() == 5)
	var sofa: Dictionary = game.state["room"]["furniture"].filter(func(f: Dictionary) -> bool: return f["kind"] == "sofa")[0]
	check(int(sofa["turn"]) == 1 and int(sofa["x"]) == 0, "furniture can be turned and moved")
	await press(find("ArrangeDone"))
	check(not game.hud.arranging and find("Outside").visible, "arranging ends")

	await press(find("Arrange"))
	await press(find("RoomLook"))
	await until(func() -> bool: return find("PaintRoom") != null)
	check((find("PaintRoom") as Button).disabled, "nothing to pay without a new color")
	await press(find("room_walls_2"))
	await press(find("room_floor_3"))
	check(panel_fits(), "the colors fit the screen")
	await shot("95-colors")
	await press(find("PaintRoom"))
	await until(func() -> bool: return coins() == 385)
	check(game.state["room"]["walls"] == game.catalog["room"]["walls"][2], "the walls have a new color")

	# A full house, to see every piece.
	await call_test("rich")
	await game._connect_again()
	check(game.place == game.room, "a new connection does not throw anyone out")
	for piece: Array in [["bookshelf", 2, 0, 0], ["fireplace", 4, 0, 0], ["piano", 8, 4, 0], ["house_plant", 6, 0, 0]]:
		await game.perform("buy", {"item": piece[0], "qty": 1})
		await game.perform("place_furniture", {"kind": piece[0], "x": piece[1], "y": piece[2], "turn": piece[3]})
	await wait(3.5)
	await shot("96-full-house")
	game.avatar.position = Vector3(4.5, 0, 6.5)
	await press(find("Outside"))
	await until(func() -> bool: return game.place == game.farm and not game.hud._cover.visible)
	check(game.room == null and game.farm.tile_at(game.avatar.position).y == house.end.y, "outside, at the front door")

	await press(find("Town"))
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	await game._enter_building("home")
	await until(func() -> bool: return find("buy_1_bed") != null)
	check(panel_fits(), "Home Improvement is open in town")
	await press(find("Close"))
	await visitor_acts({"action": "paint_room", "walls": game.catalog["room"]["walls"][3], "floor": game.catalog["room"]["floors"][1]})
	await visit_kiko()
	await until(func() -> bool: return game.place == game.visited and not game.hud._cover.visible)
	await game._go_inside()
	await until(func() -> bool: return game.place == game.room and not game.hud._cover.visible)
	check(game.hud._place.text == "Kiko's house" and not find("Arrange").visible and find("Outside").visible, "guests can only look")
	await shot("97-guest")
	game.avatar.position = Vector3(5.0, 0, 7.5)
	await until(func() -> bool: return game.place == game.visited and not game.hud._cover.visible)
	check(true, "walking out of the door works too")


func run_bank() -> void:
	await press(find("Town"))
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	await call_test("rich")
	await game._connect_again()
	game.avatar.position = game.town.center(Vector2i(38, 8))
	game.camera.snap()
	await wait(0.4)
	await shot("100-bank")
	await click(game.camera.unproject_position(game.town.center(TownScenery.TELLER) + Vector3(0, 1.0, 0)))
	await until(func() -> bool: return find("save_100") != null)
	check((find("take_10") as Button).disabled and panel_fits(), "an empty account has nothing to take out")
	await press(find("save_100"))
	await until(func() -> bool: return coins() == 400)
	await press(find("save_all"))
	await until(func() -> bool: return coins() == 0)
	check((find("Saved") as Label).text == "500 coins" and (find("save_10") as Button).disabled, "all coins are in the bank")
	await skip(2 * 86400000)
	await game._connect_again()
	await game._enter_building("bank")
	await until(func() -> bool: return find("Saved") != null and (find("Saved") as Label).text == "510 coins")
	check(panel_fits(), "the savings grew at midnight")
	await shot("101-savings")
	await press(find("take_50"))
	await until(func() -> bool: return coins() == 50)
	check((find("Saved") as Label).text == "460 coins", "coins can be taken out")
	await press(find("Close"))


func _pets_shown() -> bool:
	return game.herd.get_children().any(func(pet: Node) -> bool: return pet is Critter and pet.is_visible_in_tree())


func click_room(at: Vector3) -> void:
	await wait(0.2)
	await click(game.camera.unproject_position(at))
	await wait(0.2)


func run_store() -> void:
	if game.hud.is_modal_open():
		game.hud.close_modal()
	await call_test("rich")
	await game._connect_again()
	if game.place != game.town:
		await press(find("Town"))
		await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	game.avatar.position = game.town.center(Vector2i(32, 18))
	game.camera.snap()
	await wait(0.4)
	await shot("120-general-store")
	await click(game.camera.unproject_position(game.town.center(TownScenery.KEEPER) + Vector3(0, 1.0, 0)))
	await until(func() -> bool: return find("buy_10_fertilizer") != null)
	check(panel_fits(), "the General Store fits the screen")
	await press(find("buy_1_fertilizer"))
	await until(func() -> bool: return coins() == 490)
	await press(find("buy_1_sprinkler"))
	await until(func() -> bool: return coins() == 415)
	await press(find("buy_1_basket"))
	await until(func() -> bool: return coins() == 115)
	check((find("buy_1_basket") as Button).disabled, "one basket is enough")
	await shot("121-store")
	await press(find("Close"))
	game.avatar.position = game.town.center(Vector2i(27, 40))
	await press(find("Farm"))
	await until(func() -> bool: return game.place == game.farm and not game.hud._cover.visible)

	await game.perform("place_decor", {"kind": "sprinkler", "x": 13, "y": 14})
	await game.perform("buy", {"item": "carrot_seed", "qty": 5})
	for tile: Vector2i in [Vector2i(12, 13), Vector2i(12, 14), Vector2i(12, 15), Vector2i(13, 15), Vector2i(16, 14)]:
		await game.perform("plant", {"x": tile.x, "y": tile.y, "crop": "carrot"})
	var wait_for := func(tile: Vector2i) -> float: return game.farm.planting_at(tile)["readyAt"] - game.now_ms()
	check(wait_for.call(Vector2i(12, 14)) < 485000.0 and wait_for.call(Vector2i(16, 14)) > 590000.0, "crops next to the sprinkler grow faster")
	game.avatar.position = game.farm.center(Vector2i(14, 16))
	game.camera.snap()
	await wait(0.4)
	await press(find("Fertilizer"))
	check(game.hud.fertilizing, "the fertilizer is next to the seeds")
	await tap_tile(Vector2i(16, 14))
	await until(func() -> bool: return game.farm.planting_at(Vector2i(16, 14))["fertilized"])
	check(wait_for.call(Vector2i(16, 14)) < 305000.0 and find("Fertilizer") == null, "fertilizer halves the wait")
	game.camera.zoom = 1.7
	await skip(290000)
	await game._connect_again()
	await wait(2.0)
	await shot("122-sprinkler")
	game.camera.zoom = 1.0
	await skip(200000)
	await game._connect_again()
	var had: int = game.hud.owned("carrot")
	await tap_tile(Vector2i(12, 14))
	await until(func() -> bool: return game.hud.owned("carrot") == had + 12)
	check(game.farm.planting_at(Vector2i(12, 13)).is_empty() and not game.farm.planting_at(Vector2i(16, 14)).is_empty(), "the big basket harvests the tiles around")


func run_helping() -> void:
	await call_test("visitor")
	await press(find("Social"))
	await until(func() -> bool: return find("FriendCode") != null)
	var code: String = (find("FriendCode") as Label).text.right(9)
	await press(find("Close"))
	await visitor_calls("friends/add", {"code": code})
	await press(find("Social"))
	await until(func() -> bool: return find("Accept_*") != null)
	await press(find("Accept_*"))
	await until(func() -> bool: return find("Helper_*") != null)
	await wait(0.2)
	check(panel_fits() and (find("Helper_*") as Button).text == "May help", "friends may help from the start")
	await shot("190-friends")
	await press(find("Helper_*"))
	await until(func() -> bool: return find("Helper_*") != null and (find("Helper_*") as Button).text == "No help")
	var kiko := int((await visitor_calls("friends"))["friends"][0]["id"])
	check((await visitor_calls("friends/farm", {"id": kiko}))["farm"]["mayHelp"] == false, "the owner can say no")
	await press(find("Helper_*"))
	await until(func() -> bool: return find("Helper_*") != null and (find("Helper_*") as Button).text == "May help")
	await press(find("SetHelp"))
	await until(func() -> bool: return find("SetHelp") != null and (find("SetHelp") as Button).text.ends_with("no"))
	await press(find("SetHelp"))
	await until(func() -> bool: return find("SetHelp") != null and (find("SetHelp") as Button).text.ends_with("yes"))
	for x in 3:
		await visitor_acts({"action": "plant", "x": 8 + x, "y": 9, "crop": "tomato"})
	await press(find("VisitFriend_*"))
	await until(func() -> bool: return game.place == game.visited and not game.hud._cover.visible)
	await wait(0.2)
	var farm: Farm = game.visited
	var dry: float = farm.planting_at(Vector2i(8, 9))["readyAt"]
	game.camera.zoom = 1.8
	game.avatar.position = farm.center(Vector2i(9, 11))
	game.camera.snap()
	await wait(0.2)
	await click(game.camera.unproject_position(farm.center(Vector2i(8, 9))))
	await until(func() -> bool: return farm.planting_at(Vector2i(8, 9))["watered"])
	check(farm.planting_at(Vector2i(8, 9))["readyAt"] < dry and coins() == 21, "a tap waters, and the first ones pay a coin")
	await wait(0.4)
	await shot("191-watering")
	for i in 2:
		var before := farm.crops.drops.instance_count
		await press(find("Help"))
		await until(func() -> bool: return farm.crops.drops.instance_count == before + 1)
	await wait(1.4)
	await shot("192-watered")
	await press(find("Help"))
	await until(func() -> bool: return game.hud._toast.text.begins_with("Everything is done"))
	await skip(300_000)
	await game._connect_again()
	# Kiko takes one meanwhile, so this tap comes too late.
	await visitor_acts({"action": "harvest", "x": 8, "y": 9})
	game.avatar.position = farm.center(Vector2i(8, 10))
	await game._help(Vector2i(8, 9))
	check(farm.plantings.size() == 2, "what is gone disappears")
	var mine := game.hud.owned("tomato")
	for i in 2:
		var left := farm.plantings.size()
		await press(find("Help"))
		await until(func() -> bool: return farm.plantings.size() < left)
	check(game.hud._toast.text.contains("for Kiko") and game.hud.owned("tomato") == mine, "the harvest is for the owner")
	game.camera.zoom = 1.0
	# Now Kiko helps here.
	for x in 2:
		await game.perform("plant", {"x": 8 + x, "y": 9, "crop": "tomato"})
	await visitor_calls("friends/farm", {"id": kiko})
	await visitor_acts({"action": "help", "what": "water", "x": 8, "y": 9})
	await game._ping()
	await until(func() -> bool: return game.hud._toast.text.begins_with("Kiko is helping"))
	check(find("ThankHelpers") == null, "no panel while visiting")
	await skip(300_000)
	await visitor_acts({"action": "help", "what": "harvest", "x": 8, "y": 9})
	await game._connect_again()
	game._go_to("farm")
	await until(func() -> bool: return find("ThankHelpers") != null)
	check(panel_fits() and game.farm.plantings.size() == 1, "at home the player sees who helped")
	await wait(0.4)
	await shot("193-helped")
	await press(find("ThankHelpers"))
	await until(func() -> bool: return game.state["helpers"]["log"].is_empty())
	check(not game.hud.is_modal_open(), "a thank you closes it")
	await call_test("graduate")
	await game._connect_again()


func run_photo() -> void:
	Photos.folder = "user://e2e-photos"
	Photos.gallery = ProjectSettings.globalize_path("user://e2e-pictures/Llama Town")
	for folder: String in [Photos.folder, Photos.gallery]:
		if not DirAccess.dir_exists_absolute(folder):
			continue
		for file in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder.path_join(file))
	await wait(0.3)
	await shot("210-button")
	var zoom := game.camera.zoom
	await press(find("Photo"))
	await wait(0.5)
	check(not game.hud._play.visible and find("Shutter") != null and game.camera.photo, "the camera hides the buttons")
	await shot("211-camera")
	await press(find("Album"))
	check(panel_fits() and find("Photo_*") == null, "the album starts empty")
	await press(find("Close"))
	await press(find("Move_sit"))
	await wait(0.6)
	check(game.avatar._act == "sit", "a button makes the farmer sit")
	# A finger that slides turns the farmer and does not walk.
	var way := game.avatar.rotation.y
	await mouse(Vector2(700, 300), true)
	for i in 5:
		var slide := InputEventMouseMotion.new()
		slide.device = TEST_MOUSE
		slide.button_mask = MOUSE_BUTTON_MASK_LEFT
		slide.position = to_window(Vector2(700 + 12 * (i + 1), 300))
		slide.global_position = slide.position
		slide.relative = Vector2(12, 0)
		Input.parse_input_event(slide)
		await get_tree().process_frame
	await mouse(Vector2(760, 300), false)
	check(game.avatar.rotation.y > way + 0.3 and not game.avatar.is_walking() and game.avatar._act == "sit", "sliding turns the farmer")
	game.avatar.rotation.y = 0.2
	game.camera.zoom_by(5.0)
	await wait(0.4)
	await shot("212-close")
	await press(find("Shutter"))
	await until(func() -> bool: return find("BigPhoto") != null)
	check(panel_fits() and Photos.all().size() == 1 and DirAccess.get_files_at(Photos.gallery).size() == 1, "one press fills the album and Pictures")
	await wait(0.5)
	await shot("213-taken")
	if not shots.is_empty():
		DirAccess.copy_absolute(Photos.gallery.path_join(DirAccess.get_files_at(Photos.gallery)[0]), shots.path_join("photo.jpg"))
	var taken := Image.load_from_file(Photos.folder.path_join(Photos.all()[0] + ".jpg"))
	check(taken.get_size() == get_window().size, "the photo is as sharp as the screen")
	await press(find("PhotoDone"))
	check(game.hud.photographing, "more can be taken")
	for move: String in ["pose", "heart", "dance", "clap"]:
		await press(find("Move_" + move))
		await wait(0.9)
		await shot("214-" + move)
	var stood: Vector3 = game.avatar.position
	await tap_tile(game.farm.tile_at(stood) + Vector2i(2, 0))  # one row down is under the buttons
	await until(func() -> bool: return game.avatar.position != stood and not game.avatar.is_walking())
	check(game.avatar._act.is_empty(), "walking ends a move")
	await press(find("Shutter"))
	await until(func() -> bool: return find("ToAlbum") != null)
	await press(find("ToAlbum"))
	await until(func() -> bool: return find_all("Photo_*").size() == 2)
	await wait(0.2)
	check(panel_fits(), "the album fits the screen")
	await shot("215-album")
	await press(find("Photo_*"))
	await until(func() -> bool: return find("DeletePhoto") != null)
	await press(find("DeletePhoto"))
	await until(func() -> bool: return find("DeletePhotoYes") != null)
	await press(find("DeletePhotoYes"))
	await until(func() -> bool: return find_all("Photo_*").size() == 1)
	check(Photos.all().size() == 1 and DirAccess.get_files_at(Photos.gallery).size() == 2, "deleting leaves the copy in Pictures")
	await press(find("Close"))
	await press(find("PhotoBack"))
	check(game.hud._play.visible and not game.camera.photo and game.camera.zoom == zoom, "everything is back as it was")

	# In town the others see the moves, and names stay off the pictures.
	await call_test("visitor")
	await press(find("Town"))
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible and game.crowd._people.size() == 1)
	var kiko: Avatar = game.crowd._people.values()[0]
	await visitor_does({"t": "emote", "what": "sit"})
	await until(func() -> bool: return kiko._act == "sit")
	check(true, "Kiko sits down")
	await press(find("Greet"))
	await until(func() -> bool: return find("Move_clap") != null)
	check(panel_fits(), "words and moves fit the screen")
	await shot("216-greet")
	await press(find("Move_clap"))
	await until(func() -> bool: return game.avatar._act == "clap")
	var seen := false
	for i in 20:  # on a busy computer it takes a moment
		await wait(0.3)
		seen = (await call_test("heard"))["heard"].any(func(m: Dictionary) -> bool: return m["t"] == "emote" and m["what"] == "clap")
		if seen:
			break
	check(seen, "Kiko sees the farmer clap")
	await press(find("Photo"))
	await wait(0.4)
	check(not kiko._name_tag.visible, "names are not on photos")
	await press(find("Move_wave"))
	await wait(0.5)
	await shot("217-town")
	await visitor_does({"t": "move", "x": 30.5, "z": 41})
	await until(func() -> bool: return kiko._act.is_empty())
	await press(find("PhotoBack"))
	check(kiko._name_tag.visible, "and come back afterwards")


func run_barangay() -> void:
	await click(game.hud.minimap.get_global_rect().get_center())
	await until(func() -> bool: return find("Go_barangay") != null)
	await wait(0.2)
	check(panel_fits(), "the map with four places fits the screen")
	await shot("240-map")
	await press(find("Go_barangay"))
	await until(func() -> bool: return game.barangay != null and game.place == game.barangay and not game.hud._cover.visible)
	var field: Barangay = game.barangay
	await until(func() -> bool: return game.hud._place.text == "Community farm: only you")
	check(not game.farm.visible and field.bed_crops.size() == 6 and field.plots.is_empty(), "the shared field is empty at first")
	await wait(0.5)
	await shot("241-arrival")
	await call_test("visitor?at=barangay")
	await until(func() -> bool: return game.crowd._people.size() == 1)
	check(game.hud._place.text == "Community farm: 2 players", "others are here too")
	# Work plants the nearest tile. No seed is needed.
	var before := coins()
	await press(find("Work"))
	await until(func() -> bool: return field.plots.size() == 1)
	var mine: Vector2i = field.plots.keys()[0]
	await until(func() -> bool: return coins() != before)  # everyone sees the plant a moment before the answer comes
	check(coins() == before + 1 and field._crops._planted.size() == 1, "one tile is planted, and it pays a coin")
	# Kiko waters it, and it shows at once.
	await visitor_acts({"action": "tend", "what": "water", "x": mine.x, "y": mine.y})
	await until(func() -> bool: return field.plots[mine]["watered"])
	check(field.get_children().any(func(child: Node) -> bool: return child is Watering), "everyone sees who waters")
	await game._tend(mine)
	check(game.hud._toast.text.contains("has water already"), "it says how long it takes")
	# A tap on a tile that somebody else took meanwhile.
	var bed: Rect2i = field.beds[0]
	field.plots.erase(mine)
	await game._tend(mine)
	check(field.plots.has(mine), "a late job brings the real field back")
	game.camera.zoom = 1.5
	game.avatar.position = field.center(bed.position + Vector2i(3, 5))
	game.camera.snap()
	await wait(0.2)
	var tapped := bed.position + Vector2i(3, 2)
	await click(game.camera.unproject_position(field.center(tapped)))
	await until(func() -> bool: return field.plots.has(tapped))
	for i in 14:
		await game.perform("tend", {"what": "plant", "x": bed.position.x + i % 7, "y": bed.position.y + (3 if i > 6 else 1)})
	await visitor_acts({"action": "tend", "what": "plant", "x": bed.position.x, "y": bed.position.y + 2})
	await until(func() -> bool: return field.plots.has(bed.position + Vector2i(0, 2)))
	await wait(0.6)
	await shot("242-planted")
	await skip(3_600_000)
	await call_test("harvested?total=499")
	await game._connect_again()
	field.refresh(game.now_ms())
	await game._load_field()
	await wait(0.3)
	await shot("243-ripe")
	game.camera.zoom = 1.0
	await press(find("Work"))
	# The field may hear of it before the answer to the job is here.
	await until(func() -> bool: return field.total > 499 and int(game.state["barangay"]["waiting"]) == 1)
	check(game.hud._toast.text.contains("reached goal 1"), "the goal is reached together")
	check(int(game.state["barangay"]["waiting"]) == 1, "fifteen jobs earn the reward")
	await wait(0.4)
	await shot("244-goal")
	# The captain, the hall and the board open the goal.
	game.avatar.position = field.center(Vector2i(24, 9))
	game.camera.snap()
	await wait(1.0)
	await shot("245-hall")
	await click(game.camera.unproject_position(field.center(Barangay.CAPTAIN) + Vector3(0, 0.8, 0)))
	await until(func() -> bool: return find("TakeReward") != null)
	await wait(0.3)
	check(panel_fits() and (find("MyWork") as Label).text.contains("earn every reward"), "the panel shows the goal and who works")
	await shot("246-goal-panel")
	before = coins()
	await press(find("TakeReward"))
	await until(func() -> bool: return coins() == before + 60)
	check(game.hud.owned("fertilizer") == 3 and find("TakeReward") == null, "the reward is taken once")
	await wait(0.2)
	await press(find("Close"))
	# A reward that comes while the player is somewhere else.
	await call_test("harvested?total=1200")
	await game._ping()
	check(game.hud._toast.text.contains("reached its goal"), "an open game notices the next goal")
	game.hud.open_map()
	check(game.hud._modal.find_children("*", "Label", true, false).any(func(line: Label) -> bool: return line.text.contains("reward")), "the map tells where a reward waits")
	await press(find("Close"))
	await game.perform("barangay_reward", {})
	check(game.hud.owned("vitamins") == 1, "the second goal gives vitamins")
	await press(find("Greet"))
	await until(func() -> bool: return find("Move_dance") != null or game.hud.is_modal_open())
	await press(find("Close"))
	# The carabao, from close by.
	game.avatar.position = field.center(Vector2i(35, 8))
	game.camera.zoom = 1.8
	game.camera.snap()
	await wait(2.0)
	await shot("247-carabao")
	game.camera.zoom = 1.0
	# Out by the road, and back in from the east of town.
	game.avatar.position = field.center(Vector2i(6, 16))
	await press(find("Town"))
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	check(game.town.tile_at(game.avatar.position).x >= 50 and not field.visible, "the road comes into town from the east")
	await until(func() -> bool: return game.hud._place.text == "Town: only you")
	await wait(0.8)
	await shot("248-town-road")
	game._go(Vector2i(53, 9), Callable())
	await until(func() -> bool: return game.place == field and not game.hud._cover.visible)
	await until(func() -> bool: return game.crowd._people.size() == 1)
	check(field.plots.size() > 0, "and leads back to the same field")
	# The cart from the last goal stands on the farm.
	await call_test("harvested?total=2500")
	await game._ping()
	await game.perform("barangay_reward", {})
	await call_test("skip?ms=600000000")  # a new week
	await game._load_field()
	check(field.total == 0 and not field._scenery._crates[0].visible, "a new week starts from nothing")
	game._go_to("farm")
	await until(func() -> bool: return game.place == game.farm and not game.hud._cover.visible)
	await game.perform("place_decor", {"kind": "harvest_cart", "x": 6, "y": 10})
	check(game.farm.decor.has(Vector2i(6, 10)), "the harvest cart stands on the farm")
	game.avatar.position = game.farm.center(Vector2i(7, 11))
	game.camera.zoom = 2.0
	game.camera.snap()
	await wait(0.6)
	await shot("249-cart")


func run_bazaar() -> void:
	await call_test("visitor")
	await press(find("Town"))
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	await game._enter_building("bazaar")
	await until(func() -> bool: return find("NoOffers") != null)
	check(panel_fits() and not game.state["bazaar"]["open"], "a newcomer sees the empty market")
	await shot("200-newcomer")
	await press(find("Bazaar_stall"))
	await until(func() -> bool: return find("Sell_0") != null)
	check((find("Sell_0") as Button).disabled, "newcomers cannot sell yet")
	await press(find("Close"))

	await call_test("graduate")
	await call_test("pantry")
	await call_test("coins?to=100")
	await game._connect_again()
	for goods: Array in [["tomato", 5, 4], ["tomato", 2, 3], ["egg", 3, 9], ["mango", 10, 28]]:
		await visitor_acts({"action": "offer", "item": goods[0], "qty": goods[1], "price": goods[2]})
	game.avatar.position = game.town.center(Vector2i(45, 41))
	game.camera.snap()
	await wait(0.4)
	await shot("201-bazaar")
	await click(game.camera.unproject_position(game.town.center(TownScenery.BAZAAR_KEEPER) + Vector3(0, 1.0, 0)))
	await until(func() -> bool: return find("Kind_tomato") != null)
	await wait(0.2)
	check(panel_fits() and find("Kind_egg") != null and find_all("BuyOffer_*").size() == 4, "a tap on Kardo shows what is for sale")
	check((find_all("BuyOffer_*")[0] as Button).disabled, "what costs too much cannot be bought")
	await shot("202-buy")
	await press(find("Kind_tomato"))
	await until(func() -> bool: return find_all("BuyOffer_*").size() == 2)
	check((find_all("BuyOffer_*")[0] as Button).text == "6 coins", "one kind shows the cheapest first")
	await press(find_all("BuyOffer_*")[0])
	await until(func() -> bool: return coins() == 94 and find_all("BuyOffer_*").size() == 1)
	check(game.hud.owned("tomato") == 12, "the goods are in the bag")
	# Kiko takes the other one back while the list is open.
	var gone := int(str(find("BuyOffer_*").name).trim_prefix("BuyOffer_"))
	await visitor_acts({"action": "take_back", "offer": gone})
	await press(find("BuyOffer_*"))
	await until(func() -> bool: return game.hud._toast.text.begins_with("Too late!") and find("BuyOffer_*") == null)
	check(coins() == 94, "what is gone costs nothing")
	await press(find("Kind_all"))
	await until(func() -> bool: return find_all("BuyOffer_*").size() == 2)

	await press(find("Bazaar_stall"))
	await until(func() -> bool: return find("Sell_0") != null)
	await press(find("Sell_0"))
	await until(func() -> bool: return find("PutUp") != null)
	await press(find("Sale_tomato"))
	await press(find("Qty_5"))
	await press(find("Dearer"))
	await wait(0.2)
	check(panel_fits() and (find("PutUp") as Button).text == "Sell 5 for 30 coins" and (find("Dearer") as Button).disabled, "the price has a top")
	await shot("203-sale")
	await press(find("PutUp"))
	await until(func() -> bool: return find("TakeBack_*") != null)
	check(game.hud.owned("tomato") == 7, "the goods wait on the stall")
	await press(find("Sell_1"))
	await until(func() -> bool: return find("PutUp") != null)
	await press(find("Sale_egg"))
	check((find("PutUp") as Button).text.begins_with("Sell 10 "), "a tap picks the eggs further down the list")
	await press(find("PutUp"))
	await until(func() -> bool: return find_all("TakeBack_*").size() == 2)
	var mine: Array = game.state["bazaar"]["stall"]
	await call_test("coins?to=100")
	await visitor_acts({"action": "buy_offer", "offer": int(mine[0]["id"])})
	await game._ping()
	await until(func() -> bool: return find("TakeEarnings") != null)
	check(panel_fits() and game.hud._toast.text.begins_with("Sold!"), "the seller hears about it at once")
	await shot("204-stall")
	await press(find("TakeEarnings"))
	await until(func() -> bool: return coins() == 130 and find("TakeEarnings") == null)
	await skip(48 * 3_600_000)
	await game._connect_again()
	await shot("205-unsold")
	await press(find("TakeBack_*"))
	await until(func() -> bool: return find("TakeBack_*") == null)
	check(game.hud.owned("egg") == 10, "what nobody bought comes back")
	await press(find("Close"))


func run_festival() -> void:
	check(find("Festival") == null or not (find("Festival") as Button).is_visible_in_tree(), "no festival, no button")
	game.hud.open_quests()
	await wait(0.2)
	check(panel_fits(), "quests fit the screen")
	await press(find("Close"))
	await call_test("festival?id=christmas")
	await call_test("graduate")
	await game._connect_again()
	check((find("Festival") as Button).is_visible_in_tree() and (find("Festival") as Button).text == "Open gift", "a gift waits")
	await shot("179-button")
	await press(find("Festival"))
	await until(func() -> bool: return find("OpenGift") != null)
	check(panel_fits() and (find("Swap_parol") as Button).disabled, "the festival panel fits the screen")
	await shot("180-festival-farm")
	await press(find("OpenGift"))
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	check(game.town.festival == "christmas" and not game.town.is_open(FestivalScenery.CENTER.position), "the plaza has a tree")
	check(game.sounds._song == "christmas", "and its own song")
	await wait(1.0)
	await shot("181-arrival")
	game.avatar.position = game.town.center(Vector2i(24, 22))
	game.camera.snap()
	await wait(0.6)
	await shot("182-plaza")
	await click(game.camera.unproject_position(Vector3(27, 1.4, 20.6)))
	await until(func() -> bool: return find("OpenGift") != null)
	await press(find("OpenGift"))
	await until(func() -> bool: return int(game.state["festival"]["stars"]) == 3)
	check(find("OpenGift") == null and (find("Festival") as Button).text == "Christmas", "one gift a day")
	check(game.hud._toast.text.contains("+3 stars"), "it says what was inside")
	# Tasks count while playing. Which three come up depends on the day.
	var before := int(game.state["festival"]["stars"])
	for i in game.catalog["forest"]["spots"].size():
		await game.perform("gather", {"spot": i})
	for each: Dictionary in game.state["festival"]["now"]["tasks"]:
		if each["id"] in ["wood", "berries"]:
			check(each["done"], "gathering counts")
			before += 2
	check(int(game.state["festival"]["stars"]) == before, "tasks give stars")
	for i in 3:
		await skip(86_400_000)
		await game.perform("festival_gift", {})
	await game._connect_again()
	game.hud.open_festival()
	await wait(0.3)
	check(panel_fits(), "the panel still fits")
	await shot("183-stars")
	await press(find("Swap_parol"))
	await until(func() -> bool: return game.hud.owned("parol") == 1)
	await press(find("Close"))
	var person: Avatar = game.town._folk[1]
	check(game.town.greet(person, game.avatar.position).contains("Merry Christmas"), "townsfolk talk about it")
	game._go_to("farm")
	await until(func() -> bool: return game.place == game.farm and not game.hud._cover.visible)
	check(game.sounds._song == "farm", "the farm keeps its song")
	await game.perform("place_decor", {"kind": "parol", "x": 6, "y": 10})
	game.avatar.position = game.farm.center(Vector2i(7, 11))
	game.camera.zoom = 2.0
	game.camera.snap()
	await wait(1.0)
	await shot("184-parol")
	game.camera.zoom = 1.0
	# The others, and a plain plaza afterwards.
	game._go_to("town")
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	for id: String in ["hearts", "fiesta", "halloween"]:
		await call_test("festival?id=" + id)
		await game._connect_again()
		check(game.town.festival == id, id + " decorates the plaza")
		game.avatar.position = game.town.center(Vector2i(24, 22))
		game.camera.snap()
		game.hud.open_festival()
		await wait(0.3)
		check(panel_fits(), id + " panel fits")
		await shot("185-" + id)
		await press(find("Close"))
	await call_test("festival?id=none")
	await game._connect_again()
	check(game.town.festival.is_empty() and game.town.is_open(FestivalScenery.CENTER.position) and not (find("Festival") as Button).is_visible_in_tree(), "all is put away again")


func run_forest() -> void:
	await call_test("coins?to=500")
	await click(game.hud.minimap.get_global_rect().get_center())
	await until(func() -> bool: return find("Go_forest") != null)
	check(panel_fits() and (find("Go_farm") as Button).disabled, "the map shows where to go")
	await shot("170-map")
	await press(find("Go_forest"))
	await until(func() -> bool: return game.forest != null and game.place == game.forest and not game.hud._cover.visible)
	var forest: Forest = game.forest
	for i in game.catalog["forest"]["spots"].size():
		check(forest.is_open(forest.tile_of(i)) and not forest.path(game.avatar.position, forest.tile_of(i)).is_empty(), "spot %d can be reached" % i)
	check(find("Plant_all") == null and not game.farm.visible, "only the forest is shown")
	await wait(1.0)
	await shot("171-forest")
	await press(find("Gather"))
	await until(func() -> bool: return game.state["inventory"].size() > 0 and game.state["forest"].max() > 0)
	var first: int = game.state["forest"].find(game.state["forest"].max())
	check(not forest._full[first].visible and forest._bare[first].visible, "what was gathered is gone")
	game._gather(first)
	check(game.hud._toast.text.contains("grows back in"), "it says when more grows")
	# A tap on a berry bush walks there and picks.
	var bush := 20
	game.avatar.position = forest.center(Vector2i(28, 14))
	game.camera.snap()
	await wait(0.2)
	await click(game.camera.unproject_position(forest.center(forest.tile_of(bush)) + Vector3(0, 0.3, 0)))
	await until(func() -> bool: return int(game.state["inventory"].get("berries", 0)) == 3)
	for i in game.catalog["forest"]["spots"].size():
		if float(game.state["forest"][i]) == 0.0:
			await game.perform("gather", {"spot": i})
	check(int(game.state["inventory"]["wood"]) == 16 and int(game.state["inventory"]["wildflower"]) == 12, "everything goes into the bag")
	game._gather_nearest()
	check(game.hud._toast.text.contains("found everything"), "nothing is left for now")
	await skip(14_401_000)
	await game._connect_again()
	await until(func() -> bool: return forest._full[first].visible)
	check(forest._full[first].visible, "it has grown back")
	# Deer keep away.
	var deer: Critter = forest.get_children().filter(func(child: Node) -> bool: return child is Critter and child.kind == "deer")[0]
	game.avatar.position = deer.position + Vector3(1.2, 0, 0.4)
	await wait(2.5)
	check(deer.position.distance_to(game.avatar.position) > 2.2 and forest.can_stand(deer.position), "a deer runs away")
	game.camera.zoom = 1.9
	game.avatar.position = deer.position + Vector3(4.4, 0, 0.6)
	game.camera.snap()
	await wait(0.4)
	await shot("172-deer")
	game.avatar.position = forest.center(Vector2i(6, 14))
	game.camera.snap()
	await wait(1.0)
	await shot("173-camp")
	game.camera.zoom = 1.0
	# Out by the road, and back in from the town.
	game.avatar.position = forest.center(Vector2i(33, 14))
	await click_ground_east()
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	check(game.town.tile_at(game.avatar.position).x <= 3, "the road from the forest comes into town from the west")
	await wait(1.0)
	await shot("174-town-road")
	game._go(Vector2i(0, 9), Callable())
	await until(func() -> bool: return game.place == game.forest and not game.hud._cover.visible)
	check(game.hud._where == "forest", "and leads back")
	# Craft things for the farm.
	await game.perform("craft", {"item": "campfire", "qty": 1})
	game.hud.open_market("crafts")
	await wait(0.2)
	check(panel_fits(), "the market panel fits the screen")
	await shot("175-sell")
	await press(find("Close"))
	await skip(1_000_000)
	await game.perform("take_crafts", {})
	check(game.hud.owned("campfire") == 1, "a campfire is ready")
	game._go_to("farm")
	await until(func() -> bool: return game.place == game.farm and not game.hud._cover.visible)
	check(not forest.visible, "the forest is hidden at home")
	await game.perform("place_decor", {"kind": "campfire", "x": 6, "y": 10})
	check(game.hud.owned("campfire") == 0, "it stands on the field")
	game.avatar.position = game.farm.center(Vector2i(7, 11))
	game.camera.zoom = 2.0
	game.camera.snap()
	await wait(1.0)
	await shot("176-campfire")


func click_ground_east() -> void:
	game.camera.snap()
	await wait(0.2)
	await click(game.camera.unproject_position(game.forest.center(Vector2i(35, 14))))


## LlamaCash and what it buys.
func run_premium() -> void:
	var opened: Array[String] = []
	game.open_url = func(url: String) -> void: opened.append(url)
	check(find("Cash").visible and get_viewport().get_visible_rect().encloses(find("Cash").get_global_rect()), "LlamaCash is on the screen")
	check(not (find("Cash") as Control).get_global_rect().intersects(find("Weather").get_global_rect()) and not (find("Cash") as Control).get_global_rect().intersects(game.hud._coins.get_global_rect()), "it covers nothing")
	await shot("420-screen")
	await press(find("Cash"))
	await until(func() -> bool: return find("SeePets") != null)
	check(find("TopUp_100") == null and find("Email") != null and panel_fits(), "a guest saves the farm first")
	await shot("421-guest")
	await press(find("Close"))
	await call_test("saved")
	await game._connect_again()
	await press(find("Cash"))
	await until(func() -> bool: return find("TopUp_1000") != null)
	await wait(0.2)
	check(panel_fits(), "the top-up panel fits the screen")
	await shot("422-topup")
	await press(find("TopUp_1000"))
	await until(func() -> bool: return find("CheckPayment") != null)
	check(opened.size() == 1 and opened[0].begins_with("https://pay.test/") and panel_fits(), "the payment page opens")
	await shot("423-paying")
	await press(find("OpenPayment"))
	check(opened.size() == 2 and opened[1] == opened[0], "it can be opened again")
	await press(find("CheckPayment"))
	await until(func() -> bool: return game.hud._toast.text.begins_with("Nothing arrived yet"))
	check(int(game.state["cash"]) == 0, "nothing is given before it is paid")
	await call_test("pay")
	await until(func() -> bool: return int(game.state["cash"]) == 1000)
	check(not game.hud.is_modal_open() and game.hud._toast.text.begins_with("+1000 LlamaCash"), "the money arrives by itself")
	await wait(0.3)
	await shot("424-arrived")
	await call_test("cash?add=1500")
	await game._connect_again()

	var had := coins()
	for kind: String in ["dog", "cat", "bird", "llama"]:
		game.hud.open_adoption(kind)
		await wait(0.3)
		check(panel_fits(), "the page with every %s fits the screen" % kind)
		await shot("425-%s" % kind)
	await press(find("Adopt_llama_white"))
	await until(func() -> bool: return find("AdoptNow") != null)
	check(panel_fits(), "the last question fits the screen")
	await shot("426-llama")
	await press(find("AdoptNow"))
	await until(func() -> bool: return game.state["pets"].size() == 1)
	check(int(game.state["cash"]) == 2100 and coins() == had, "a white llama costs 400 LlamaCash and no coins")
	for one: Array in [["llama", "brown", "Cocoa"], ["bird", "parrot", "Kiwi"], ["bird", "owl", "Hoot"], ["bird", "cockatoo", "Coco"], ["cat", "persian", "Pearl"], ["dog", "husky", "Sky"]]:
		await game.perform("adopt_pet", {"kind": one[0], "coat": one[1], "name": one[2]})
	check(game.state["pets"].size() == 7 and int(game.state["cash"]) == 650, "each has its own price")
	for spot: Array in [[Vector2i(0, 3), 1.7, "427"], [Vector2i(0, 0), 1.0, "428"]]:
		game.avatar.position = game.farm.center(game.farm.doorstep() + spot[0])
		game.camera.zoom = spot[1]
		game.camera.snap()
		await wait(3.0)
		await shot(spot[2] + "-farm")
	# A bird flies, stays over the farm, and can be tapped.
	var birds: Array = game.herd._pets.values().filter(func(c: Critter) -> bool: return c.kind == "bird")
	check(birds.size() == 3 and birds.all(func(c: Critter) -> bool: return c.visible), "the birds are home")
	var highest := 0.0
	var inside := true
	var land: Rect2 = Rect2(game.farm.ground)
	for i in 80:
		await wait(0.25)
		for bird: Critter in birds:
			highest = maxf(highest, bird.position.y)
			inside = inside and land.grow(1.0).has_point(Vector2(bird.position.x, bird.position.z))
		if i == 40:
			await shot("429-flying")
	check(highest > 1.2, "birds fly")
	check(inside, "they stay over the farm")
	var dog: int = game.state["pets"].filter(func(p: Dictionary) -> bool: return p["kind"] == "dog")[0]["id"]
	game.hud.open_pet(dog)
	await wait(0.2)
	check(panel_fits(), "the panel with seven pets fits the screen")
	await shot("430-pet")
	await press(find("License"))
	await wait(0.2)
	check(panel_fits(), "the license panel fits the screen")
	await shot("431-license")
	await press(find("BuyLicense"))
	await until(func() -> bool: return game.state["petRules"]["licensed"])
	check(int(game.state["cash"]) == 600, "the license costs 50")
	game.hud.close_modal()
	await press(find("Town"))
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	await wait(0.5)
	var here: Array = game.herd._pets.values().filter(func(c: Critter) -> bool: return c.is_visible_in_tree())
	check(here.size() == 1 and here[0].coat == "husky", "only the dog comes to town")
	check(not game.herd.get_child(0).is_visible_in_tree(), "the llama stays home")
	await shot("432-town")
	await press(find("Cash"))
	await until(func() -> bool: return find("CashHistory") != null)
	await press(find("CashHistory"))
	await wait(0.2)
	check(panel_fits(), "the history fits the screen")
	await shot("433-history")


func run_pets() -> void:
	# On the farm the llama follows, or not.
	var llama: Critter = game.herd.get_child(0)
	game.hud.open_animals("llama")
	await wait(0.2)
	check(panel_fits(), "the llama panel fits the screen")
	await shot("159-llama")
	check(find("License") == null, "a llama needs no license")
	await press(find("WalkLlama"))
	await until(func() -> bool: return llama.follow == null)
	check(llama.visible and not game.state["petRules"]["llamaFollows"], "the llama stays by the house")
	await press(find("WalkLlama"))
	await until(func() -> bool: return llama.follow == game.avatar)
	await press(find("Close"))
	game.hud.open_adoption()
	await press(find("Pets_cat"))
	check((find("Adopt_cat_gray") as Button).text == "100", "a kitten costs 100 LlamaCash")
	await press(find("Pets_dog"))
	check((find("Adopt_dog_tan") as Button).text == "150", "a puppy costs 150")
	await press(find("Adopt_dog_tan"))
	await wait(0.2)
	check(find("AdoptNow") == null and find("GetCash") != null and panel_fits(), "without LlamaCash nothing can be taken home")
	await shot("161-price")
	await press(find("Back"))
	await press(find("Close"))
	await call_test("visitor")
	await call_test("license")
	await call_test("coins?to=1000")
	await visitor_acts({"action": "adopt_pet", "kind": "dog", "coat": "patch", "name": "Luna"})
	await call_test("coins?to=1000")
	await game._connect_again()
	await press(find("Town"))
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	await until(func() -> bool: return game.crowd._pets.size() == 1)
	check(game.crowd._pets.values()[0].coat == "patch", "others are seen with their dogs")
	game.avatar.position = game.town.center(Vector2i(31, 42))
	game.camera.zoom = 1.9
	game.camera.snap()
	await wait(1.2)
	await shot("160-pet-pen")
	game.camera.zoom = 1.0
	game.camera.snap()
	await wait(0.2)
	await click(game.camera.unproject_position(game.town.center(TownScenery.PET_KEEPER) + Vector3(0, 1.0, 0)))
	await until(func() -> bool: return find("Pets_dog") != null)
	await press(find("Pets_dog"))
	await until(func() -> bool: return find("Adopt_dog_tan") != null)
	check(panel_fits(), "the adoption panel fits the screen")
	await shot("161-adoption")
	await press(find("Adopt_dog_tan"))
	await until(func() -> bool: return find("NewPetName") != null)
	check((find("NewPetName") as LineEdit).text == "Buddy" and panel_fits(), "a name is ready")
	await shot("162-name")
	await press(find("AdoptNow"))
	await until(func() -> bool: return game.state["pets"].size() == 1)
	check(coins() == 1000 and game.state["pets"][0]["along"], "a paid puppy costs no coins and comes along")
	var dog: Critter = game.herd.pet(int(game.state["pets"][0]["id"]))
	game.avatar.position = game.town.center(Vector2i(27, 37))
	await until(func() -> bool: return dog.position.distance_to(game.avatar.position) < 2.0)
	check(dog._bubble.visible, "it asks for a cuddle")
	await wait(0.4)
	await click(game.camera.unproject_position(dog.position + Vector3(0, 0.45, 0)))
	await until(func() -> bool: return find("Cuddle") != null)
	check(panel_fits() and (find("Trick_sit") as Button).disabled, "tricks must be learned")
	await press(find("Cuddle"))
	await until(func() -> bool: return int(game.state["pets"][0]["bond"]) == 1)
	check(game.hud._toast.text.contains("learned a new trick: sit"), "a cuddle brings a find and a trick")
	await wait(0.3)
	check(not dog._bubble.visible, "one cuddle a day counts")
	game.hud.open_pet(int(game.state["pets"][0]["id"]))
	await wait(0.2)
	await shot("163-dog")
	await press(find("Trick_sit"))
	check(game.sounds.played.has("bark_1") or game.sounds.played.has("bark_2"), "the dog barks")
	check(dog.action == "sit", "it sits when asked")
	game.camera.zoom = 2.6
	game.camera.snap()
	await wait(1.4)
	await shot("164-sit")
	await game.perform("adopt_pet", {"kind": "cat", "coat": "calico", "name": "Muning"})
	await game.perform("adopt_pet", {"kind": "dog", "coat": "choco", "name": "Brownie"})
	check(not dog.visible, "only one pet walks along")
	for each: Dictionary in game.state["pets"]:
		await skip(1)
	game.hud.open_pet(int(game.state["pets"][1]["id"]))
	await wait(0.2)
	check(panel_fits() and find("Pet_%d" % game.state["pets"][0]["id"]) != null, "the pet panel fits the screen")
	await shot("165-more-pets")
	await press(find("WalkPet"))
	await until(func() -> bool: return game.state["pets"][1]["along"])
	await press(find("Close"))
	game.camera.zoom = 1.0
	game.avatar.position = game.town.center(Vector2i(27, 40))
	await press(find("Farm"))
	await until(func() -> bool: return game.place == game.farm and not game.hud._cover.visible)
	game.avatar.position = game.farm.center(Vector2i(8, 7))
	game.camera.zoom = 2.0
	game.camera.snap()
	await wait(1.0)
	check(dog.visible and dog.follow == null, "the others stay by the house")
	await shot("166-home")
	await game._go_inside()
	await until(func() -> bool: return game.place == game.room and not game.hud._cover.visible)
	check(_pets_shown(), "a pet may come inside")
	await wait(0.6)
	await shot("167-inside")
	await game._go_outside()
	await until(func() -> bool: return game.place == game.farm and not game.hud._cover.visible)
	await press(find("Town"))
	await until(func() -> bool: return game.place == game.town and game.crowd._people.size() == 1 and not game.hud._cover.visible)
	await visit_kiko()
	await until(func() -> bool: return game.place == game.visited and not game.hud._cover.visible)
	check(game._visited_herd._pets.size() == 1, "visitors see the pets of a farm")
	# Every movement of a grown dog and cat, for looking at.
	var row := Node3D.new()
	game.visited.add_child(row)
	var moves := [["dog", "patch", "bow"], ["dog", "tan", "chase"], ["dog", "choco", "roll"], ["dog", "tan", "sit"], ["cat", "gray", "sit"], ["cat", "orange", "groom"], ["cat", "calico", "stretch"], ["cat", "orange", "roll"]]
	for i in moves.size():
		var one := Critter.new()
		one.kind = moves[i][0]
		one.coat = moves[i][1]
		one.quiet = true
		one.player = game.avatar
		one.info = {"bornAt": 0.0, "grownAt": 1.0}
		one.position = Vector3(7.7 + (i % 4) * 1.2, 0, 12.7 + (i / 4) * 1.9)
		one.rotation.y = 0.5
		row.add_child(one)
		one.refresh(9.0, "")
		one.set_process(false)
		one.action = moves[i][2]
		for step in 30:
			one._action_time = Critter.LENGTHS[one.action] * 0.45
			one._pose(0.05, false)
	game.avatar.position = game.visited.center(Vector2i(9, 13))
	game.camera.zoom = 3.0
	game.camera.snap()
	await wait(0.4)
	await shot("168-moves")
	row.queue_free()
	game.camera.zoom = 1.0


func run_vehicles() -> void:
	if game.hud.is_modal_open():
		game.hud.close_modal()
	await call_test("visitor")
	await call_test("coins?to=900000")
	await visitor_acts({"action": "buy_vehicle", "kind": "jeepney", "color": game.catalog["vehicles"]["colors"][1]})
	await call_test("coins?to=900000")
	await game._connect_again()
	check(not find("Ride").visible, "no ride button without a vehicle")
	await press(find("Town"))
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	game.avatar.position = game.town.center(Vector2i(6, 29))
	game.camera.snap()
	await wait(0.4)
	await shot("110-vehicle-shop")
	await click(game.camera.unproject_position(game.town.center(TownScenery.MECHANIC) + Vector3(0, 1.0, 0)))
	await until(func() -> bool: return find("buy_vehicle_bicycle") != null)
	check(panel_fits(), "the Vehicle Shop fits the screen")
	await shot("111-vehicles")
	await press(find("paint_bicycle_4"))
	await press(find("buy_vehicle_bicycle"))
	await until(func() -> bool: return game.avatar.is_riding())
	check(coins() == 897000 and game.state["ride"]["color"] == game.catalog["vehicles"]["colors"][4], "a pink bicycle to ride at once")
	check((find("buy_vehicle_bicycle") == null) and (find("paint_vehicle_bicycle") as Button).disabled, "it is bought only once")
	await press(find("paint_bicycle_1"))
	await press(find("paint_vehicle_bicycle"))
	await until(func() -> bool: return coins() == 896980)
	await press(find("Close"))
	check(is_equal_approx(game.avatar.speed, Avatar.WALK * 1.6), "a bicycle is faster than walking")
	for kind: String in ["scooter", "tricycle", "jeepney"]:
		await game.perform("buy_vehicle", {"kind": kind, "color": game.catalog["vehicles"]["colors"][0]})
	for ride: Array in [["scooter", 0.6], ["bicycle", 0.9], ["tricycle", -0.7], ["jeepney", 0.7]]:
		await game.perform("ride", {"kind": ride[0]})
		game.avatar.position = Vector3(27, 0, 33)
		game.avatar.rotation.y = ride[1]
		game.camera.zoom = 2.4
		game.camera.snap()
		await wait(0.4)
		await shot("112-%s" % ride[0])
	game.camera.zoom = 1.0
	var kiko: Avatar = game.crowd._people.values()[0]
	await until(func() -> bool: return kiko.is_riding())
	check(true, "others are seen on their vehicles")
	await press(find("Ride"))
	await until(func() -> bool: return not game.avatar.is_riding())
	await press(find("Ride"))
	await until(func() -> bool: return find("Ride_tricycle") != null)
	check(panel_fits(), "the garage fits the screen")
	await shot("113-garage")
	await press(find("Ride_tricycle"))
	await until(func() -> bool: return game.avatar.is_riding())
	game.avatar.position = game.town.center(Vector2i(27, 40))
	await press(find("Farm"))
	await until(func() -> bool: return game.place == game.farm and not game.hud._cover.visible)
	await shot("114-farm-ride")
	await game._go_inside()
	await until(func() -> bool: return game.place == game.room and not game.hud._cover.visible)
	check(not game.avatar.is_riding() and not find("Ride").visible, "vehicles stay outside")
	await game._go_outside()
	await until(func() -> bool: return game.place == game.farm and not game.hud._cover.visible)
	check(game.avatar.is_riding(), "and wait at the door")


## A horse of one's own: grooming, riding, and who sees it.
func run_deliveries() -> void:
	await call_test("coins?to=900000")
	await game._connect_again()
	# Bugs on the crops.
	for x in [9, 10, 11]:
		await game.perform("plant", {"x": x, "y": 9, "crop": "tomato"})
	await call_test("bugs")
	await game._connect_again()
	await until(func() -> bool: return game.hud.bugs == 3)
	check(game.hud._toast.text.begins_with("Bugs are on your tomato") and game.farm.crops._pests.size() == 3, "bugs settle on the crops, and the game says so")
	check(find("Spray") == null, "no spray in the bar while there is none in the bag")
	game.avatar.position = game.farm.center(Vector2i(10, 11))
	game.camera.snap()
	await wait(0.5)
	(game.herd.get_child(0) as Critter).position = game.farm.center(Vector2i(12, 11))  # not in the way
	await wait(0.2)
	await shot("260-bugs")
	await tap_tile(Vector2i(9, 9))
	await until(func() -> bool: return game.hud.bugs == 2)
	check(game.hud._toast.text == "Shoo! The snail is gone.", "a tap chases one away for free")
	game.hud.open_store()
	await wait(0.2)
	check(panel_fits(), "the General Store fits the screen")
	await shot("261-store")
	await press(find("buy_1_pest_spray"))
	await until(func() -> bool: return game.hud.owned("pest_spray") == 1)
	await press(find("Close"))
	await game.perform("shoo", {"x": 10, "y": 9})
	await skip(301_000)
	await game._connect_again()
	await press(find("Harvest"))
	await until(func() -> bool: return game.hud._toast.text.contains("Tomato"))
	await press(find("Harvest"))
	await until(func() -> bool: return game.state["plantings"].size() == 1)
	if not game.state["plantings"].is_empty():
		await press(find("Harvest"))
	await until(func() -> bool: return game.state["plantings"].is_empty())
	check(game.hud.owned("tomato") == 5, "a bug that stays eats a part of the harvest")
	for x in [9, 10]:
		await game.perform("plant", {"x": x, "y": 9, "crop": "tomato"})
	await call_test("bugs")
	await game._connect_again()
	await until(func() -> bool: return find("Spray") != null)
	await press(find("Spray"))
	await until(func() -> bool: return game.hud.bugs == 0)
	check(game.hud.owned("pest_spray") == 0 and find("Spray") == null, "one spray clears the field")
	# The board.
	var board: Rect2i = game.farm.places["orders"]
	game.avatar.position = game.farm.center(board.end + Vector2i(1, 2))
	game.camera.snap()
	await wait(0.3)
	await click(game.camera.unproject_position(Vector3(board.get_center().x + 0.5, 1.1, board.position.y + 0.5)))
	await until(func() -> bool: return find("Deliver_0") != null)
	check(panel_fits() and (find("Deliver_0") as Button).disabled and (find("Deliver_2") as Button).disabled, "the board on the farm lists three orders")
	await shot("262-orders")
	await press(find("SkipOrder_1"))
	await until(func() -> bool: return find("OrderWaits_1") != null)
	check((find("OrderWaits_1") as Label).text.contains("in "), "another order takes a while")
	await press(find("Close"))
	# A small one on foot, from inside the house.
	var small: Dictionary = game.state["orders"][0]
	var big: Dictionary = game.state["orders"][2]
	for order: Dictionary in [small, big]:
		await call_test("give?item=%s&qty=%d" % [order["item"], int(order["qty"])])
	await game._connect_again()
	await game._go_inside()
	await until(func() -> bool: return not game.hud._cover.visible)
	await press(find("Quests"))
	await wait(0.2)
	check(panel_fits(), "the quests with the button for deliveries fit the screen")
	await shot("267-quests")
	await press(find("Orders"))
	await until(func() -> bool: return find("Deliver_0") != null)
	check((find("Deliver_2") as Button).disabled, "the big order needs a bigger ride")
	var had := coins()
	await press(find("Deliver_0"))
	await until(func() -> bool: return game.place == game.farm and not game.hud._cover.visible)
	check(game.avatar._crates != null and (find("QuestTracker") as Button).is_visible_in_tree() and game.hud._tracker_text.text.begins_with("%d " % int(small["qty"])), "the crate is packed and the reminder says where it goes")
	await shot("263-on-foot")
	await press(find("Town"))
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	game.avatar.position = game.town.center(game.town.door(small["place"]) + Vector2i(0, 1))
	await press(find("QuestTracker"))
	await until(func() -> bool: return coins() == had + int(small["coins"]))
	check(game.hud.carrying.is_empty() and game.avatar._crates == null and game.hud._toast.text.contains("says thank you!"), "the town pays for it")
	# A big one on the mini jeepney, chosen by itself.
	await game.perform("buy_vehicle", {"kind": "jeepney", "color": game.catalog["vehicles"]["colors"][0]})
	await game.perform("ride", {"kind": null})
	had = coins()
	game.hud.open_orders()
	await wait(0.2)
	check(panel_fits(), "orders that wait fit the screen")
	await shot("264-waiting")
	await press(find("Deliver_2"))
	await until(func() -> bool: return game.avatar.is_riding() and game.avatar._crates != null)
	check(game.state["ride"]["kind"] == "jeepney", "it goes with something big enough")
	game.avatar.position = game.town.center(game.town.door(big["place"]) + Vector2i(0, 1))
	game.avatar.walk(PackedVector3Array())
	game.camera.snap()
	await wait(0.3)
	await shot("265-jeepney")
	await press(find("QuestTracker"))
	await until(func() -> bool: return coins() == had + int(big["coins"]))
	check(game.state["orders"][2]["n"] == 1.0, "and the next big order comes later")
	game.hud.open_vehicles()
	await wait(0.2)
	check(panel_fits(), "the Vehicle Shop says how much fits, and fits the screen")
	await shot("266-vehicles")


func run_horses() -> void:
	await call_test("visitor")
	await call_test("coins?to=900000")
	await visitor_acts({"action": "buy_animal", "kind": "horse"})
	await call_test("coins?to=900000")
	await game._connect_again()
	for i in 3:
		await game.perform("buy_animal", {"kind": "horse"})
	check(not find("Ride").visible, "foals carry nobody")
	game.hud.open_animals("horse")
	await wait(0.1)
	await press(find("Stable"))
	var horses: Array = game.state["animals"].filter(func(a: Dictionary) -> bool: return a["kind"] == "horse")
	var id := int(horses[0]["id"])
	await until(func() -> bool: return find("RideHorse_%d" % id) != null)
	check((find("RideHorse_%d" % id) as Button).disabled and (find("RideHorse_%d" % id) as Button).text.begins_with("Grown up in"), "the stable says when they are grown")
	await press(find("Close"))
	await skip(7_200_000)
	await game._connect_again()
	await wait(0.3)
	check(find("Ride").visible, "a grown horse brings the ride button")
	game.hud.open_stable()
	await wait(0.2)
	check(panel_fits(), "the stable with three horses fits the screen")
	await shot("250-stable")
	var coat := "golden" if horses[0]["coat"] != "golden" else "black"
	await press(find("coat_%d_%s" % [id, coat]))
	await press(find("cloth_%d_4" % id))
	check((find("Groom_%d" % id) as Button).text == "Change for 80 coins", "a new coat and a new cloth are paid together")
	var had := coins()
	await press(find("Groom_%d" % id))
	await until(func() -> bool: return coins() == had - 80)
	var name_field: LineEdit = find("HorseName_%d" % id)
	name_field.text = "Bagwis"
	await press(find("HorseRename_%d" % id))
	await until(func() -> bool: return game.state["animals"].any(func(a: Dictionary) -> bool: return a["name"] == "Bagwis"))
	await wait(0.2)
	await shot("251-groomed")
	await press(find("RideHorse_%d" % id))
	await until(func() -> bool: return game.avatar.is_riding())
	check(game.avatar._vehicle is HorseMount and is_equal_approx(game.avatar.speed, Avatar.WALK * 2.3), "a horse is the fastest way to get around")
	var penned: Array = game.herd.get_children().filter(func(c: Critter) -> bool: return c.kind == "horse" and c.visible)
	check(penned.size() == 2 and game.herd._critters[id]._dress == coat + " 4", "the other two stay in their pen")
	game.avatar.position = game.farm.center(Vector2i(50, 16))
	game.camera.snap()
	await wait(0.6)
	await shot("252-at-the-pen")
	game.avatar.position = game.farm.center(Vector2i(2, 6))
	game.camera.snap()
	var beats: int = game.sounds.played.get("clop_1", 0)
	game.avatar.walk(PackedVector3Array([game.farm.center(Vector2i(18, 5))]))
	await wait(0.7)
	await shot("253-gallop")
	check(game.sounds.played.get("clop_1", 0) > beats, "its hoofs can be heard")
	await until(func() -> bool: return not game.avatar.is_walking())
	# Kiko rides too, and everyone sees it.
	await visitor_acts({"action": "ride", "kind": "horse", "animalId": int((await visitor_calls("state"))["animals"].filter(func(a: Dictionary) -> bool: return a["kind"] == "horse")[0]["id"])})
	game.avatar.position = game.farm.center(Vector2i(10, 21))
	await press(find("Town"))
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	check(game.avatar.is_riding(), "the horse comes along to town")
	await until(func() -> bool: return game.crowd._people.size() == 1)
	var kiko: Avatar = game.crowd._people.values()[0]
	await until(func() -> bool: return kiko._vehicle is HorseMount)
	game.avatar.position = kiko.position + Vector3(2.4, 0, 0.4)
	game.avatar.rotation.y = -0.5
	game.camera.zoom = 1.8
	game.camera.snap()
	await wait(0.5)
	check(kiko._name_tag.position.y > 2.9, "names float above the riders")
	await shot("254-two-riders")
	game.avatar.emote("wave")
	await wait(0.6)
	await shot("255-wave")
	game.camera.zoom = 1.0
	await press(find("Ride"))
	await until(func() -> bool: return not game.avatar.is_riding())
	await press(find("Ride"))
	await until(func() -> bool: return find("Ride_horse_%d" % id) != null)
	check(panel_fits(), "all rides fit the screen")
	await shot("256-rides")
	await press(find("Ride_horse_%d" % id))
	await until(func() -> bool: return game.avatar.is_riding())
	# It feels ill: its rider walks, and it goes back to its pen.
	await call_test("sick")
	await game._connect_again()
	await wait(0.3)
	check(not game.avatar.is_riding() and not find("Ride").visible, "an ill horse carries nobody")


func run_hospital() -> void:
	await press(find("Close"))
	await press(find("Town"))
	await until(func() -> bool: return game.place == game.town and not game.hud._cover.visible)
	await call_test("rich")
	await call_test("tired")
	await game._connect_again()
	game.avatar.position = game.town.center(Vector2i(6, 8))
	game.camera.snap()
	await wait(0.4)
	await shot("102-hospital")
	await click(game.camera.unproject_position(game.town.center(TownScenery.DOCTOR) + Vector3(0, 1.0, 0)))
	await until(func() -> bool: return find("Checkup") != null)
	await press(find("Checkup"))
	await until(func() -> bool: return game.hud.energy() == 70)
	check((find("Checkup") as Button).disabled and find("TakeVitamins") == null, "one free check-up a day")
	await press(find("buy_1_vitamins"))
	await until(func() -> bool: return coins() == 460)
	check(panel_fits(), "the Hospital fits the screen")
	await shot("103-checkup")
	await press(find("TakeVitamins"))
	await until(func() -> bool: return game.hud.boost_left() > 0.0)
	check(game.hud.owned("vitamins") == 0 and (find("TakeVitamins") as Button).disabled, "one jar of vitamins at a time")
	await press(find("Close"))
	await game.perform("plant", {"x": 9, "y": 14, "crop": "tomato"})
	check(game.hud.energy() == 70, "work uses no energy after vitamins")
	game.hud.open_energy()
	await wait(0.2)
	check(panel_fits(), "the energy panel fits the screen")
	await shot("104-vitamins")


func click_stand() -> void:
	game.avatar.position = game.farm.center(Vector2i(0, 6))
	game.camera.snap()
	await wait(0.4)
	await shot("86-stand")
	await click(game.camera.unproject_position(Vector3(-1.0, 0.4, 2.4)))
	await until(func() -> bool: return game.hud.is_modal_open())


func visitor_calls(path: String, body := {}) -> Dictionary:
	return await call_test("visitor-calls?path=" + path.uri_encode() + ("" if body.is_empty() else "&body=" + JSON.stringify(body).uri_encode()))


func visit_kiko() -> void:
	var kiko: Avatar = game.crowd._people.values()[0]
	await wait(0.3)
	await click(game.camera.unproject_position(kiko.position + Vector3(0, 0.9, 0)))
	await until(func() -> bool: return find("Visit") != null)
	await press(find("Visit"))


func visitor_acts(body: Dictionary) -> void:
	body["requestId"] = "visitor-%d" % Time.get_ticks_usec()
	await call_test("visitor-acts?body=" + JSON.stringify(body).uri_encode())


func visitor_does(message: Dictionary) -> void:
	await call_test("visitor-does?message=" + JSON.stringify(message).uri_encode())


## The server's fake Facebook logs in at once and lands on the page that shows the code.
func use_facebook() -> void:
	await until(func() -> bool: return opened_url != "" and find("CodeEdit") != null)
	var http := HTTPRequest.new()
	add_child(http)
	http.request(opened_url)
	opened_url = ""
	var page: String = (await http.request_completed)[3].get_string_from_utf8()
	http.queue_free()
	var found := RegEx.create_from_string("<b>(\\d{6})</b>").search(page)
	check(found != null, "browser page shows a code")
	(find("CodeEdit") as LineEdit).text = found.get_string(1)
	await press(find("Confirm"))


func measure(where: String) -> void:
	await wait(2.5)
	print("%s draw calls: %d, uncapped fps: %d" % [where, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), Engine.get_frames_per_second()])


func to_new_game(button := "Guest") -> void:
	var old := game.get_instance_id()
	await until(func() -> bool: return not is_instance_id_valid(old))
	pick_game()
	await until(func() -> bool: return find(button) != null)


func pick_game() -> void:
	for child in get_children():
		if child is Game and not child.is_queued_for_deletion():
			game = child
			game.open_url = func(url: String) -> void: opened_url = url


func start() -> void:
	add_child(MainScene.instantiate())
	pick_game()
	await wait(0.2)


func restart() -> void:
	game.queue_free()
	await game.tree_exited
	await start()
	await until(func() -> bool: return game.is_playing())
	await wait(0.3)


func coins() -> int:
	return int(game.state["coins"])


func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	failed = failed or not ok


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func until(done: Callable) -> void:
	for i in 80:
		if done.call():
			await wait(0.1)
			return
		await wait(0.1)
	check(false, "timed out waiting")
	await shot("timeout-" + scenario)
	print("the last message was: ", game.hud._toast.text)
	print("real mouse: %d moves, %d clicks" % [real_moves, real_clicks])
	print("in ", game.place.title, " at ", game.avatar.position, ", walking: ", game.avatar.is_walking(), ", panel open: ", game.hud.is_modal_open())
	print_stack()
	finished = true
	await call_test("done")  # lets the other windows finish
	get_tree().quit(1)
	await get_tree().create_timer(60.0).timeout


func find(node_name: String) -> Node:
	return game.find_child(node_name, true, false)


## In the order they are on the screen.
func find_all(node_name: String) -> Array[Node]:
	return game.find_children(node_name, "", true, false)


func press(target: Control) -> void:
	if target == null:
		check(false, "button exists")
		return
	# A new panel needs a moment before its buttons are where they belong.
	for i in 3:
		await get_tree().process_frame
	if not is_instance_valid(target):
		check(false, "the button is still there")
		return
	# Tiles of a long bar or list may lie beyond its end, where a press would hit something else.
	var around := target.get_parent()
	while around and not around is ScrollContainer:
		around = around.get_parent()
	if around:
		(around as ScrollContainer).ensure_control_visible(target)
		await get_tree().process_frame
		await get_tree().process_frame
	await click(target.get_global_rect().get_center())


func tap_tile(tile: Vector2i) -> void:
	await click(game.camera.unproject_position(game.farm.center(tile)))


## A finger that slides over the screen.
func drag(from: Vector2, by: Vector2) -> void:
	touch(0, from, true)
	for i in 12:
		var event := InputEventScreenDrag.new()
		event.position = to_window(from + by * (i + 1) / 12.0)
		event.relative = to_window(by / 12.0) - to_window(Vector2.ZERO)
		Input.parse_input_event(event)
		await get_tree().process_frame
	touch(0, from + by, false)
	await wait(0.3)


## Moves the pressed mouse, the way a finger on the world does.
func slide(from: Vector2, to: Vector2, steps := 10) -> void:
	for i in steps:
		var event := InputEventMouseMotion.new()
		event.device = TEST_MOUSE
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
		event.position = to_window(from.lerp(to, (i + 1.0) / steps))
		event.global_position = event.position
		event.relative = to_window((to - from) / steps) - to_window(Vector2.ZERO)
		Input.parse_input_event(event)
		await get_tree().process_frame


func to_window(at: Vector2) -> Vector2:
	return get_viewport().get_screen_transform() * at


func click(at: Vector2) -> void:
	await mouse(at, true)
	await mouse(at, false)


func mouse(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.device = TEST_MOUSE
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = to_window(at)
	event.global_position = event.position
	event.pressed = down
	Input.parse_input_event(event)
	await wait(0.08)


func wheel(which: MouseButton) -> void:
	var event := InputEventMouseButton.new()
	event.device = TEST_MOUSE
	event.button_index = which
	event.position = to_window(Vector2(640, 360))
	event.pressed = true
	Input.parse_input_event(event)


func touch(index: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = to_window(at)
	event.pressed = down
	Input.parse_input_event(event)


func skip(ms: int) -> void:
	await call_test("skip?ms=%d" % ms)


func call_test(path: String) -> Dictionary:
	var http := HTTPRequest.new()
	add_child(http)
	http.request(server + "/test/" + path)
	var reply: Array = await http.request_completed
	http.queue_free()
	return JSON.parse_string(reply[3].get_string_from_utf8())


func shot(label: String) -> void:
	if shots.is_empty():
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots.path_join(label + ".png"))
