class_name Joystick
extends Control
## Round thumb stick. `value` is a direction with length 0 to 1.

const RADIUS := 82.0
const KNOB := 36.0
const DEAD_ZONE := 0.15

var value := Vector2.ZERO
var _held := false


func _init() -> void:
	custom_minimum_size = Vector2.ONE * RADIUS * 2.0
	size = custom_minimum_size


func _has_point(point: Vector2) -> bool:
	return point.distance_to(size / 2.0) <= RADIUS


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_held = event.pressed
	elif not (event is InputEventMouseMotion and _held):
		return
	var pull: Vector2 = ((event.position - size / 2.0) / (RADIUS - KNOB * 0.5)).limit_length() if _held else Vector2.ZERO
	value = pull if pull.length() > DEAD_ZONE else Vector2.ZERO
	accept_event()
	queue_redraw()


func release() -> void:
	_held = false
	value = Vector2.ZERO
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_VISIBILITY_CHANGED:
		release()


func _draw() -> void:
	var middle := size / 2.0
	draw_circle(middle, RADIUS, Color(0.08, 0.07, 0.05, 0.45), true, -1.0, true)
	draw_arc(middle, RADIUS - 2.0, 0, TAU, 64, Color(1, 0.95, 0.85, 0.55), 3.0, true)
	for i in 4:
		var out := Vector2.RIGHT.rotated(TAU * i / 4.0)
		var side := out.orthogonal() * 7.0
		draw_colored_polygon([middle + out * 72.0, middle + out * 62.0 + side, middle + out * 62.0 - side], Color(1, 1, 1, 0.55))
	var knob := middle + value * (RADIUS - KNOB)
	draw_circle(knob, KNOB, Color(0.86, 0.83, 0.76, 0.85), true, -1.0, true)
	draw_arc(knob, KNOB, 0, TAU, 48, Color(1, 1, 1, 0.8), 2.5, true)
