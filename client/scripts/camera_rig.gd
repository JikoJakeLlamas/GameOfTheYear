class_name CameraRig
extends Camera3D
## Fixed high aerial view. Zoom only changes distance, never the angle.

const PITCH := deg_to_rad(48.0)
const BASE_DISTANCE := 21.0
const MIN_ZOOM := 0.8
const MAX_ZOOM := 1.3

var zoom := 1.0
var target: Node3D
var _focus := Vector3.ZERO


func _ready() -> void:
	fov = 40.0
	near = 1.0
	far = 90.0
	rotation = Vector3(-PITCH, 0.0, 0.0)


func zoom_by(factor: float) -> void:
	zoom = clampf(zoom * factor, MIN_ZOOM, MAX_ZOOM)


func snap() -> void:
	_focus = target.position
	_place()


func _process(delta: float) -> void:
	if target:
		_focus = _focus.lerp(target.position, 1.0 - exp(-6.0 * delta))
		_place()


func _place() -> void:
	position = _focus + Vector3(0.0, sin(PITCH), cos(PITCH)) * BASE_DISTANCE / zoom
