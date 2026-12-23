class_name Angler
extends Node3D
## One cast of the fishing line: the float waits, dips, and must be pulled in time. The server decides what bites.

signal finished(result: String)  # "caught", "early" or "late"

const ROD_TIP := Vector3(0.45, 2.1, -0.9)
const FLOAT_AT := Vector3(1.1, 0.1, -2.6)  # from the player: in the water beside the dock

var active := false
var biting := false
var _left := 0.0
var _window := 0.0
var _clock := 0.0
var _float: Node3D
var _line: MeshInstance3D
var _bang: Label3D


func _ready() -> void:
	visible = false
	var rod := MeshInstance3D.new()
	var from := Vector3(0.2, 1.0, -0.2)
	rod.mesh = MeshKit.new().box(Vector3.ZERO, Vector3(0.05, 0.05, 1.0), Color("#7a4a24")).build()
	add_child(rod)
	_stretch(rod, from, ROD_TIP)
	_line = MeshInstance3D.new()
	_line.mesh = MeshKit.new().box(Vector3.ZERO, Vector3(0.018, 0.018, 1.0), Color("#f4f4f4")).build()
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_line)
	_float = MeshKit.new() \
		.ball(Vector3(0, 0.02, 0), Vector3(0.3, 0.3, 0.3), Color("#fffaf0"), 10) \
		.ball(Vector3(0, 0.1, 0), Vector3(0.27, 0.24, 0.27), Color("#e2412c"), 10) \
		.tube(Vector3(0, 0.27, 0), 0.03, 0.03, 0.18, Color("#e2412c")).node()
	add_child(_float)
	_bang = Label3D.new()
	_bang.text = "!"
	_bang.font_size = 160
	_bang.outline_size = 40
	_bang.pixel_size = 0.008
	_bang.modulate = Color("#ffd23c")
	_bang.outline_modulate = Color("#5a2412")
	_bang.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bang.no_depth_test = true
	_bang.position = FLOAT_AT + Vector3(0, 1.1, 0)
	add_child(_bang)


## Places a one metre long box between two points.
func _stretch(box: Node3D, from: Vector3, to: Vector3) -> void:
	box.basis = Basis.looking_at(to - from) * Basis.from_scale(Vector3(1, 1, from.distance_to(to)))
	box.position = (from + to) / 2.0


func start(at: Vector3, wait_seconds: float, window_seconds: float) -> void:
	position = at
	_left = wait_seconds
	_window = window_seconds
	active = true
	biting = false
	visible = true
	_process(0.0)


func stop() -> void:
	active = false
	biting = false
	visible = false


func pull() -> void:
	if active:
		_finish("caught" if biting else "early")


func _finish(result: String) -> void:
	stop()
	finished.emit(result)


func _process(delta: float) -> void:
	if not active:
		return
	_clock += delta
	_left -= delta
	if _left <= 0.0:
		if biting:
			_finish("late")
			return
		biting = true
		Sounds.play("bite")
		_left = _window
	var dip := -0.16 + 0.08 * sin(_clock * 22.0) if biting else 0.03 * sin(_clock * 2.4)
	_float.position = FLOAT_AT + Vector3(0, dip, 0)
	_bang.visible = biting
	_stretch(_line, ROD_TIP, _float.position + Vector3(0, 0.3, 0))
