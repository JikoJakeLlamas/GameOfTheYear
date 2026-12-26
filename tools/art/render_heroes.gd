extends SceneTree
## Draws adventurers next to each other, to check them by eye:
##   godot --path client -s ../tools/art/render_heroes.gd -- <list.json> <picture.png>
## The list: {"columns": 5, "size": 300, "cells": [{"look": {...}, "turn": 0, "of": "face", "act": "clap", "after": 0.5, "speed": 4.5, "ride": "horse", "model": "whole"}, {"picture": "<file>"}]}
## model: whole as in the editor, light as in the world, or far. Without "shadows" the light is that of the editor.

const FRAMES := {"near": [1.49, 0.32], "eyes": [1.51, 0.24], "face": [1.5, 0.62], "head": [1.5, 0.9], "body": [0.86, 2.1], "wide": [1.1, 2.8], "low": [0.55, 1.3]}

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var list: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var size := int(list.get("size", 300))
	var columns := int(list.get("columns", 5))
	var view := SubViewport.new()
	view.size = Vector2i(size, size)
	view.msaa_3d = Viewport.MSAA_4X
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -30, 0)
	sun.shadow_enabled = list.get("shadows", false)
	sun.light_energy = float(list.get("sun", 1.0))
	sun.light_color = Color(list.get("sun_color", "#ffffff"))
	view.add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(list.get("background", "#8fc4dd"))
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(list.get("around_color", "#ffffff"))
	world.environment.ambient_light_energy = float(list.get("around", 0.5))
	view.add_child(world)
	var lens := Camera3D.new()
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(lens)
	lens.make_current()
	var cells: Array = list["cells"]
	var sheet := Image.create(size * columns, size * ceili(cells.size() / float(columns)), false, Image.FORMAT_RGBA8)
	var i := 0
	for cell: Dictionary in cells:
		if cell.has("picture"):
			var other := Image.load_from_file(cell["picture"])
			other.convert(Image.FORMAT_RGBA8)
			other.resize(size, size, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(other, Rect2i(0, 0, size, size), Vector2i(i % columns, i / columns) * size)
			i += 1
			continue
		var person: Node3D = load("res://scripts/avatar.gd").new()
		view.add_child(person)
		var frame: Array = FRAMES[cell.get("of", "body")]
		var far: bool = cell.get("model", "") == "far"
		person.whole = cell.get("model", "") == "whole"
		lens.size = frame[1]
		lens.rotation.x = -float(cell.get("tilt", 0.12))
		lens.position = Vector3(0, frame[0] + float(cell.get("up", 0.0)), 0) + lens.basis.z * (40.0 if far else 8.0)
		var began := Time.get_ticks_usec()
		person.dress({"skin": "#f3cfae", "hair": "#2b1d17", "shirt": "#e2574c", "outfit": "adventurer"}.merged(cell.get("look", {}), true))
		if person.whole:
			while person._size != Hero.WHOLE:
				await process_frame
		var took := (Time.get_ticks_usec() - began) / 1000.0
		person.rotation.y = float(cell.get("turn", 0.0))
		person._clock = 1.0
		person._blink = 9.0
		if cell.has("ride"):
			person.ride(cell["ride"], cell.get("paint", "#3f8fd2"))
		if cell.has("act"):
			person.emote(cell["act"])
		if cell.has("speed"):  # caught in the middle of a step
			person.speed = cell["speed"]
			person.set_process(false)
			person._stride = 1.0
			person._phase = float(cell.get("step", 0.0)) * TAU
			person._fit_distance()
			person._pose()
			if person._far:
				person._send_bones()
		if cell.has("open"):
			for m: ShaderMaterial in person._materials:
				m.set_shader_parameter("open", cell["open"])
		await create_timer(float(cell.get("after", 0.05))).timeout
		await process_frame
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var picture := view.get_texture().get_image()
		picture.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(picture, Rect2i(0, 0, size, size), Vector2i(i % columns, i / columns) * size)
		if i < 3:
			print("dressed in %.1f ms" % took)
		person.free()
		i += 1
	sheet.save_png(args[1])
	quit()
