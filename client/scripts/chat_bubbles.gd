class_name ChatBubbles
extends Control
## What players say, on paper over their heads, for a few seconds.

const SECONDS := 5.0
const LONG := 27  # letters that fit well on one line
const TAIL := 13.0
const SECRET_INK := Color("#5d2a8f")

var _bubbles := {}  # Avatar -> its bubble


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_line(speaker: Avatar, text: String, secret: bool) -> void:
	hush(speaker)
	var bubble := PanelContainer.new()
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paper := Color("#f3e6ff") if secret else Color("#fffaf0")
	var edge := Color("#965dd6") if secret else Color("#8a5a2b")
	bubble.add_theme_stylebox_override("panel", Ui.flat(paper, 16, 8, edge, 3))
	bubble.draw.connect(func() -> void:
		var middle := Vector2(bubble.size.x / 2.0, bubble.size.y - 3.0)
		bubble.draw_colored_polygon(PackedVector2Array([middle + Vector2(-10, 0), middle + Vector2(10, 0), middle + Vector2(0, TAIL)]), paper)
		bubble.draw_polyline(PackedVector2Array([middle + Vector2(-11, 1.5), middle + Vector2(0, TAIL), middle + Vector2(11, 1.5)]), edge, 3.0, true))
	var words := Label.new()
	words.text = two_lines(text)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_theme_font_size_override("font_size", 19)
	words.add_theme_color_override("font_color", SECRET_INK if secret else Ui.INK)
	words.add_theme_constant_override("outline_size", 0)
	words.add_theme_constant_override("line_spacing", -2)
	bubble.add_child(words)
	add_child(bubble)
	_bubbles[speaker] = bubble
	_follow()
	bubble.pivot_offset = bubble.get_combined_minimum_size() * Vector2(0.5, 1.0)
	var tween := bubble.create_tween()
	tween.tween_property(bubble, "scale", Vector2.ONE, 0.18).from(Vector2.ONE * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(SECONDS)
	tween.tween_property(bubble, "modulate:a", 0.0, 0.4)
	tween.tween_callback(hush.bind(speaker))


func text_of(speaker: Avatar) -> String:
	return (_bubbles[speaker].get_child(0) as Label).text if _bubbles.has(speaker) else ""


func hush(speaker: Variant) -> void:
	if _bubbles.has(speaker):
		_bubbles[speaker].queue_free()
		_bubbles.erase(speaker)


## Never more than two lines, about as long as each other.
static func two_lines(text: String) -> String:
	if text.length() <= LONG:
		return text
	var middle := text.length() / 2
	var best := -1
	for i in text.length():
		if text[i] == " " and (best < 0 or absi(i - middle) < absi(best - middle)):
			best = i
	if best < 0 or absi(best - middle) > 12:  # one very long word
		return text.left(middle) + "\n" + text.substr(middle)
	return text.left(best) + "\n" + text.substr(best + 1)


func _process(_delta: float) -> void:
	_follow()


func _follow() -> void:
	if _bubbles.is_empty():
		return
	var camera := get_viewport().get_camera_3d()
	var here := get_global_transform().affine_inverse()
	var taken: Array[Rect2] = []
	for speaker: Variant in _bubbles.keys():
		if not is_instance_valid(speaker) or not speaker.is_inside_tree():
			hush(speaker)
			continue
		var bubble: Control = _bubbles[speaker]
		var head: Vector3 = speaker.global_position + Vector3(0, speaker.over_head(), 0)
		bubble.visible = camera != null and speaker.is_visible_in_tree() and not camera.is_position_behind(head)
		if bubble.visible:
			var side := bubble.get_combined_minimum_size()
			var spot := Rect2(here * camera.unproject_position(head) - Vector2(side.x / 2.0, side.y + TAIL), side)
			for other in taken:  # people close together: the newer words go above the older
				if spot.intersects(other):
					spot.position.y = other.position.y - side.y - 5.0
			taken.append(spot)
			bubble.position = spot.position
			bubble.size = side
