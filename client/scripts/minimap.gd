class_name Minimap
extends Control
## Live round map of the current place, centred on the player.

const SCALE := 3.6
const FRAME := Color("#d9b36c")

var place: Place
var avatar: Avatar


func _init() -> void:
	custom_minimum_size = Vector2(150, 150)
	mouse_filter = MOUSE_FILTER_IGNORE
	var timer := Timer.new()
	timer.wait_time = 0.1
	timer.autostart = true
	timer.timeout.connect(queue_redraw)
	add_child(timer)


func _draw() -> void:
	var middle := size / 2.0
	var radius := size.x / 2.0 - 5.0
	draw_circle(middle, radius, Color("#5f9c34"), true, -1.0, true)
	if avatar:
		for patch: Array in place.map_patches():
			_patch(patch[0], patch[1], middle, radius)
		var ahead := Vector2(0, 11).rotated(-avatar.rotation.y)
		var side := ahead.orthogonal() * 0.65
		draw_colored_polygon([middle + ahead, middle - ahead * 0.7 + side, middle - ahead * 0.3, middle - ahead * 0.7 - side], Color("#ffd23c"))
	draw_arc(middle, radius, 0, TAU, 72, Color("#2a2018"), 8.0, true)
	draw_arc(middle, radius, 0, TAU, 72, FRAME, 3.5, true)


func _patch(world: Rect2, color: Color, middle: Vector2, radius: float) -> void:
	var here := Vector2(avatar.position.x, avatar.position.z)
	var box := Rect2(middle + (world.position - here) * SCALE, world.size * SCALE)
	var corners := PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])
	var circle := PackedVector2Array()
	for i in 32:
		circle.append(middle + Vector2.RIGHT.rotated(TAU * i / 32.0) * radius)
	color.a = 1.0  # elsewhere it says what a thing is made of
	for piece in Geometry2D.intersect_polygons(corners, circle):
		if not Geometry2D.triangulate_polygon(piece).is_empty():  # a sliver at the rim cannot be drawn
			draw_colored_polygon(piece, color)
