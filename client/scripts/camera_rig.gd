class_name CameraRig
extends Camera3D
## Fixed high aerial view. Zoom only changes distance, never the angle.

const PITCH := deg_to_rad(44.0)
const BASE_DISTANCE := 39.0
const MIN_ZOOM := 0.8
const MAX_ZOOM := 2.4  # close enough to enjoy new clothes

var zoom := 1.0
var target: Node3D
var room_middle: Variant = null  # indoors the camera stays here, unless the player zooms in
var _focus := Vector3.ZERO


func _ready() -> void:
	fov = 22.0  # a long lens from far away, so buildings stand straight up
	near = 10.0
	far = 95.0
	rotation = Vector3(-PITCH, 0.0, 0.0)


func zoom_by(factor: float) -> void:
	zoom = clampf(zoom * factor, MIN_ZOOM, MAX_ZOOM)


func snap() -> void:
	_focus = _wanted()
	_place()


func _process(delta: float) -> void:
	if target:
		_focus = _focus.lerp(_wanted(), 1.0 - exp(-6.0 * delta))
		_place()


func _wanted() -> Vector3:
	if room_middle == null:
		return target.position
	return target.position.lerp(room_middle, clampf(remap(zoom, 1.75, MAX_ZOOM, 0.85, 0.0), 0.0, 0.85))


func _place() -> void:
	near = 10.0 if zoom < 1.4 else 4.0
	position = _focus + Vector3.UP * maxf(0.0, zoom - 1.3) * 0.7 + Vector3(0.0, sin(PITCH), cos(PITCH)) * BASE_DISTANCE / zoom
