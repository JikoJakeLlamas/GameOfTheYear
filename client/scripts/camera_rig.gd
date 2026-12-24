class_name CameraRig
extends Camera3D
## Fixed high aerial view. Zoom only changes distance, never the angle, except while taking a photo.

const PITCH := deg_to_rad(44.0)
const BASE_DISTANCE := 39.0
const MIN_ZOOM := 0.8
const MAX_ZOOM := 2.4  # close enough to enjoy new clothes
const PHOTO_ZOOM := 4.0
const PHOTO_PITCH := deg_to_rad(20.0)  # a portrait is taken from lower down

var photo := false  # only then the angle changes, the closer the lower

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
	zoom = clampf(zoom * factor, MIN_ZOOM, PHOTO_ZOOM if photo else MAX_ZOOM)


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
	var pitch := lerpf(PITCH, PHOTO_PITCH, smoothstep(1.2, PHOTO_ZOOM, zoom)) if photo else PITCH
	rotation.x = -pitch
	position = _focus + Vector3.UP * clampf((zoom - 1.3) * 0.7, 0.0, 0.95) + Vector3(0.0, sin(pitch), cos(pitch)) * BASE_DISTANCE / zoom
