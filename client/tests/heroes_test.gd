class_name HeroesTest
## The adventurers: makes one with every tab, wears every choice of both bodies, and finds the look again after a restart.
## `on` is e2e.gd, with its fingers and its checks.

const PARTS := {"Skin": "skin", "Face": "face", "Eyes": "eye_shape", "Eyebrows": "brows", "Nose": "nose", "Chin": "chin", "Ears": "ears", "Hair": "hairdo"}


static func farmer(on: Node) -> Avatar:
	return on.find("Farmer") if on.find("Farmer") else on.game.hud.find_child("Farmer", true, false)


## At the panel for new farmers.
static func create(on: Node) -> void:
	on.check(Hero.is_one(farmer(on)._look), "a new farmer is an adventurer")
	for body: String in ["woman", "man"]:
		await on.press(on.find("Look_Build"))
		await on.choose("body", body)
		await on.wait(0.1)
		for i in 5:
			await on.choose("build", str(i + 1))
			on.check(farmer(on)._look["build"] == str(i + 1), "%s: build %d" % [body, i + 1])
		on.check(on.panel_fits(), "build fits the screen")
		await on.shot("320-%s-build" % body)
		for tab: String in PARTS:
			await on.press(on.find("Look_" + tab))
			var part: String = PARTS[tab]
			var values: Array = Hero.SKINS if part == "skin" else ["1", "2", "3", "4", "5"]
			for value: String in values:
				await on.choose(part, value)
				on.check(farmer(on)._look[part] == value and farmer(on)._bones.get_child_count() >= 2, "%s: %s %s" % [body, part, value])
			on.check(on.panel_fits(), tab + " fits the screen")
			await on.wait(0.1)
			await on.shot("321-%s-%s" % [body, tab.to_lower()])
	# He keeps a mix of everything
	for pick: Array in [["Build", "build", "4"], ["Skin", "skin", "#b57a50"], ["Face", "face", "3"], ["Eyes", "eye_shape", "2"], ["Eyebrows", "brows", "4"], ["Nose", "nose", "5"], ["Chin", "chin", "2"], ["Ears", "ears", "4"], ["Hair", "hairdo", "3"]]:
		await on.press(on.find("Look_" + pick[0]))
		await on.choose(pick[1], pick[2])
	await on.press(on.find("Look_Extras"))
	await on.choose("hat", "straw")
	var before := farmer(on).rotation.y
	var preview: Control = on.game.hud.find_child("Preview", true, false)
	var from := preview.get_global_rect().get_center()
	await on.mouse(from, true)
	for i in 8:
		var motion := InputEventMouseMotion.new()
		motion.device = on.TEST_MOUSE
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		motion.position = on.to_window(from + Vector2(8 * i, 0))
		motion.relative = on.to_window(Vector2(8, 0)) - on.to_window(Vector2.ZERO)
		Input.parse_input_event(motion)
		await on.get_tree().process_frame
	await on.mouse(from + Vector2(64, 0), false)
	on.check(absf(farmer(on).rotation.y - before) > 0.3, "the farmer turns under the finger")
	await on.shot("322-turned")


const KEPT := {"outfit": "adventurer", "build": "4", "skin": "#b57a50", "face": "3", "eye_shape": "2", "brows": "4", "nose": "5", "chin": "2", "ears": "4", "hairdo": "3", "hat": "straw"}

static func run(on: Node) -> void:
	var same := func() -> bool: return KEPT.keys().all(func(part: String) -> bool: return on.game.state["avatar"][part] == KEPT[part])
	on.check(same.call(), "the server keeps every choice")
	await on.restart()
	on.check(same.call(), "and still has them after a restart")
	on.check(on.game.avatar._hero and on.game.avatar._look["hairdo"] == "3", "the farmer in the world wears them")
	await on.shot("323-in-the-world")
	for move: String in ["dance", "sit"]:
		on.game.avatar.emote(move)
		await on.wait(0.7)
		await on.shot("324-" + move)
	# A change later on, and the way back to clothes from before
	await on.press(on.find("Account"))
	await on.press(on.find("EditLook"))
	await on.press(on.find("Look_Hair"))
	await on.choose("hairdo", "5")
	await on.choose("hair", "#4a6fc4")
	await on.shot("325-edit")
	await on.press(on.find("SaveLook"))
	await on.until(func() -> bool: return on.game.state["avatar"]["hairdo"] == "5")
	await on.press(on.find("Account"))
	await on.press(on.find("EditLook"))
	await on.press(on.find("Look_Clothes"))
	await on.choose("outfit", "overalls")
	await on.wait(0.2)
	on.check(on.find("Look_Make-up") != null and on.find("Look_Nose") == null, "other clothes have their own tabs")
	await on.choose("outfit", "adventurer")
	await on.wait(0.2)
	on.check(on.find("Look_Nose") != null, "and back")
	on.check((on.find("SaveLook") as Button).disabled, "nothing changed in the end")
	await on.press(on.find("Close"))
