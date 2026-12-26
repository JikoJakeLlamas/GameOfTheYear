class_name TouchHints
extends Control
## What the player sees around the finger: the stick that leads the farmer, and how many tiles are picked.

const REACH := 74.0  # how far the knob goes from the middle
const KNOB := 31.0
const RING := Color(1.0, 0.8, 0.32, 0.95)
const DISC := Color(0.16, 0.08, 0.03, 0.42)

var _middle := Vector2.INF
var _knob := Vector2.ZERO  # from the middle
var _words := ""
var _words_at := Vector2.ZERO


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func is_stick_shown() -> bool:
	return _middle != Vector2.INF


## Both in points of the whole screen. INF hides it.
func show_stick(middle: Vector2, finger := Vector2.ZERO) -> void:
	_middle = middle
	_knob = (finger - middle).limit_length(REACH) if middle != Vector2.INF else Vector2.ZERO
	queue_redraw()


## Above the finger, where it can be read. Empty hides it.
func show_words(words: String, finger := Vector2.ZERO) -> void:
	_words = words
	_words_at = finger - Vector2(0, 58)
	queue_redraw()


func _draw() -> void:
	var here := get_global_transform().affine_inverse()
	if _middle != Vector2.INF:
		var at := here * _middle
		draw_circle(at, REACH + 12.0, DISC, true, -1.0, true)
		draw_arc(at, REACH + 12.0, 0.0, TAU, 64, RING, 3.0, true)
		for i in 4:  # little arrows
			var way := Vector2.UP.rotated(i * PI / 2.0)
			var tip := at + way * (REACH + 3.0)
			draw_colored_polygon([tip, tip - way * 11.0 + way.orthogonal() * 9.0, tip - way * 11.0 - way.orthogonal() * 9.0], Color(RING, 0.6))
		draw_circle(at + _knob, KNOB + 3.0, Color(0.16, 0.08, 0.03, 0.6), true, -1.0, true)
		draw_circle(at + _knob, KNOB, Ui.GOLD, true, -1.0, true)
		draw_circle(at + _knob - Vector2(0, 5), KNOB * 0.72, Color(1, 1, 1, 0.28), true, -1.0, true)
	if not _words.is_empty():
		var font := get_theme_default_font()
		var wide := font.get_string_size(_words, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		var at := here * _words_at
		at = at.clamp(Vector2(wide / 2.0 + 20.0, 40.0), size - Vector2(wide / 2.0 + 20.0, 40.0))
		draw_style_box(Ui.plate(), Rect2(at - Vector2(wide / 2.0 + 22.0, 21.0), Vector2(wide + 44.0, 42.0)))
		draw_string(font, at + Vector2(-wide / 2.0, 8.0), _words, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Ui.BRIGHT)
