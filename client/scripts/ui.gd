class_name Ui
extends RefCounted
## How the buttons, panels and words of the game look: carved wood, paper, brass and painted buttons. hud.gd puts them on the screen.
## The pieces in art/ui are made in Blender by tools/blender/ui_kit.py, twice as big as they are shown.

# On the screen, over the world.
const BRIGHT := Color("#fff6e0")
const SUN := Color("#ffd84a")  # words that matter, on wood
const DARK := Color("#3a1f0a")  # around words over the world
# In panels.
const INK := Color("#5a3312")
const QUIET := Color("#8c6238")
const ACCENT := Color("#b85a00")
const GOOD := Color("#37801a")
const BAD := Color("#c93424")
# Cards of paper.
const CREAM := Color("#fff4dc")
const CARD := Color("#fffdf8")
const CARD_EDGE := Color("#ecd2a2")
const PICKED := Color("#e4f7c9")
const EMPTY := Color("#ecdcbb")  # for what is not there yet
const FINE := Color("#f1e4ff")  # for what costs LlamaCash
# Paints of the buttons.
const GREEN := Color("#6cc02e")
const BLUE := Color("#429bd8")
const PLAIN := Color("#de9c55")  # another page, back, later
const RED := Color("#f9513e")
const PURPLE := Color("#965dd6")  # LlamaCash
const ORANGE := Color("#ff9927")  # to buy
const GREY := Color("#a89578")
const GOLD := Color("#ffc22e")

const SIGN := 78.0  # how tall the sign with the title of a panel is
const SIGN_UP := 30.0  # how much of it is above the panel
const BESIDE := 14.0  # how far the round buttons at the corners stick out
const _PAINTS := {"green": GREEN, "blue": BLUE, "tan": PLAIN, "red": RED, "purple": PURPLE, "orange": ORANGE, "grey": GREY}
const _EDGES := {"green": Color("#274d0c"), "blue": Color("#123f63"), "tan": Color("#6b4015"), "red": Color("#7c1610"), "purple": Color("#3d1a6b"), "orange": Color("#84420a"), "grey": Color("#5b5044")}  # around the words

static var _fonts := {}
static var _boxes := {}


## Round and strong for titles, buttons and numbers from a weight of 700, and a plainer one for everything that is read.
static func font(weight := 600) -> Font:
	var name := "lilita" if weight >= 700 else "baloo"
	if not _fonts.has(name):
		var made := FontVariation.new()
		made.base_font = load("res://art/fonts/%s.ttf" % name)
		made.fallbacks = [font(400), ThemeDB.fallback_font] if name == "lilita" else [ThemeDB.fallback_font]
		_fonts[name] = made
	return _fonts[name]


## What controls look like over the world: light words with a dark edge.
static func theme() -> Theme:
	var made := _words(BRIGHT)
	made.set_color("font_outline_color", "Label", DARK)
	made.set_constant("outline_size", "Label", 7)
	return made


## What they look like on the paper of a panel: brown words without an edge.
static func panel_theme() -> Theme:
	var made := _words(INK)
	made.set_constant("outline_size", "Label", 0)
	made.set_stylebox("panel", "PanelContainer", card())
	return made


static func _words(color: Color) -> Theme:
	var made := Theme.new()
	made.default_font = font()
	made.default_font_size = 21
	made.set_color("font_color", "Label", color)
	made.set_constant("line_spacing", "Label", 0)
	made.set_font("font", "Button", font(700))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		made.set_color(state, "Button", Color.WHITE)
	made.set_color("font_disabled_color", "Button", Color("#f3ebdd"))
	made.set_color("icon_disabled_color", "Button", Color(1, 1, 1, 0.55))
	made.set_constant("h_separation", "Button", 7)
	made.set_constant("icon_max_width", "Button", 34)
	made.set_stylebox("normal", "LineEdit", flat(Color("#fffdf6"), 14, 12, Color("#c99a5b"), 3))
	made.set_stylebox("read_only", "LineEdit", flat(Color("#ecdcbb"), 14, 12, Color("#c9ab7c"), 3))
	made.set_color("font_uneditable_color", "LineEdit", QUIET)
	made.set_stylebox("focus", "LineEdit", flat(Color.TRANSPARENT, 14, 12, GREEN, 4))
	made.set_color("font_color", "LineEdit", INK)
	made.set_color("font_placeholder_color", "LineEdit", Color("#a88a68"))
	made.set_color("caret_color", "LineEdit", INK)
	made.set_stylebox("background", "ProgressBar", trough())
	made.set_stylebox("fill", "ProgressBar", juice(GREEN))
	for kind: String in ["VScrollBar", "HScrollBar"]:
		made.set_stylebox("scroll", kind, flat(Color(0.36, 0.21, 0.09, 0.14), 6, 0))
		for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
			var grip := flat(Color("#b9793a"), 6, 0)
			grip.set_content_margin_all(5)
			made.set_stylebox(state, kind, grip)
	return made


# --- Surfaces ---

static func flat(color: Color, radius: int, padding: int, edge := Color.TRANSPARENT, width := 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.corner_detail = 10
	box.set_content_margin_all(padding)
	if padding > 0:
		box.content_margin_left = padding + 6
		box.content_margin_right = padding + 6
	if edge.a > 0.0:
		box.border_color = edge
		box.set_border_width_all(width)
	return box


## One of the pictures in art/ui, stretched between its corners. corner: how much of it at each end keeps its shape.
static func piece(name: String, corner: float, sides := 0.0, top := 0.0, bottom := -1.0) -> Piece:
	var box := Piece.new()
	box.texture = load("res://art/ui/%s.png" % name)
	box.corner = Vector2(corner, corner) * 2.0
	box.set_content_margin(SIDE_LEFT, sides)
	box.set_content_margin(SIDE_RIGHT, sides)
	box.set_content_margin(SIDE_TOP, top)
	box.set_content_margin(SIDE_BOTTOM, top if bottom < 0.0 else bottom)
	return box


## Dark wood in a brass rim, for words over the world. When there is more than a line it is a board.
static func plate(sides := 20.0, padding := 8.0) -> Piece:
	var box := piece("plate", 22.0, sides, padding)
	box.whole_height = true
	box.board = load("res://art/ui/tray.png")
	return box


## The wooden sign that carries a title.
static func sign(sides := 58.0) -> Piece:
	var box := piece("sign", 90.0, sides, 4.0, 6.0)
	box.whole_height = true
	return box


## A card in a panel. Its color says what it is for.
static func card(padding := 10, color := CARD, _edge := CARD_EDGE) -> Piece:
	return piece({CARD: "card", CREAM: "card", PICKED: "card_on", EMPTY: "card_dim", FINE: "card_fine"}.get(color, "card"), 30.0, padding + 6.0, padding + 1.0, padding + 4.0)


static func trough() -> StyleBox:
	return bar(Color("#c9a569"), Color("#e2c893"), 0.0)


## What fills a progress bar.
static func juice(color: Color) -> StyleBox:
	return bar(color.lightened(0.38), color.darkened(0.08), 0.4)


## A round bar whose color goes from top to bottom.
static func bar(top: Color, bottom: Color, shine := 0.0) -> StyleBox:
	var key := "bar %s %s" % [top.to_html(), bottom.to_html()]
	if not _boxes.has(key):
		var box := Bar.new()
		box.top = top
		box.bottom = bottom
		box.shine = shine
		_boxes[key] = box
	return _boxes[key]


## The paint in art/ui that comes closest to a color.
static func paint_of(color: Color) -> String:
	var best := "tan"
	var nearest := INF
	for name: String in _PAINTS:
		var other: Color = _PAINTS[name]
		var far := Vector3(color.r - other.r, color.g - other.g, color.b - other.b).length_squared()
		if far < nearest:
			nearest = far
			best = name
	return best


## A painted wooden button in one of its states.
static func board(paint_name: String, state := "normal", sides := 16.0, padding := 8.0) -> StyleBox:
	var key := "%s %s %.0f %.0f" % [paint_name, state, sides, padding]
	if not _boxes.has(key):
		var down := state == "pressed"
		var file: String = "button_grey" if state == "disabled" else ("pushed_" if down else "button_") + paint_name
		var box := piece(file, 32.0, sides, padding - 3.0 + (2.0 if down else 0.0), padding + 3.0 - (2.0 if down else 0.0))
		if state == "hover":
			box.tint = Color(1.06, 1.06, 1.06)
		_boxes[key] = box
	return _boxes[key]


## Dresses a button in the paint nearest to a color, with words that stand out on it. CREAM makes it a card of paper.
static func paint(button: Button, color: Color, _radius := 18.0, padding := 8.0) -> void:
	if color == CREAM:
		for state: String in ["normal", "hover", "disabled"]:
			button.add_theme_stylebox_override(state, piece("card", 30.0, padding, padding))
		for state: String in ["pressed", "hover_pressed"]:
			button.add_theme_stylebox_override(state, piece("card_on", 30.0, padding, padding))
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			button.add_theme_color_override(state, INK)
		button.add_theme_color_override("font_disabled_color", QUIET)
		button.add_theme_constant_override("outline_size", 0)
		return
	var name := paint_of(color)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, board(name, state, padding + 8.0, padding))
	button.add_theme_stylebox_override("hover_pressed", board(name, "pressed", padding + 8.0, padding))
	button.add_theme_color_override("font_outline_color", _EDGES[name])
	button.add_theme_constant_override("outline_size", 8)
	if not button.has_meta("edge"):
		button.set_meta("edge", true)
		button.draw.connect(func() -> void:  # words on grey have a grey edge
			var edge: Color = _EDGES["grey"] if button.disabled else button.get_meta("ink", _EDGES[name])
			if button.get_theme_color("font_outline_color") != edge:
				button.add_theme_color_override.call_deferred("font_outline_color", edge))
	button.set_meta("ink", _EDGES[name])


## A round button in a brass rim: "" is wood, others are green, red, blue, orange and purple.
static func disc(button: Button, color := "") -> void:
	var name := "disc" if color.is_empty() else "disc_" + color
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var box := piece(name, 20.0)
		box.whole = true
		box.tint = {"hover": Color(1.08, 1.08, 1.08), "pressed": Color(0.86, 0.86, 0.86), "hover_pressed": Color(0.86, 0.86, 0.86)}.get(state, Color.WHITE)
		button.add_theme_stylebox_override(state, box)


## A place in a wooden bar, lit up when it is the one in use.
static func slot(button: Button, on: bool) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var box := piece("slot_on" if on else "slot", 28.0)
		if state == "pressed":
			box.tint = Color(0.88, 0.88, 0.88)
		button.add_theme_stylebox_override(state, box)


## A drop of paint to choose a color with. The chosen one gets a brass rim.
static func swatch(button: Button, color: Color) -> void:
	for state: String in ["normal", "hover", "disabled", "pressed", "hover_pressed"]:
		var box := piece("swatch", 24.0)
		box.tint = color
		if state.ends_with("pressed"):
			box.over = load("res://art/ui/frame.png")
		button.add_theme_stylebox_override(state, box)


## A picture close before the words of a button. Godot itself would put it at the far left.
static func icon(button: Button, picture: Texture2D, side := 34.0) -> void:
	var room := side + 6.0 - float(button.get_meta("room", 0.0))
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var box: StyleBox = button.get_theme_stylebox(state).duplicate()
		box.content_margin_left += room
		button.add_theme_stylebox_override(state, box)
	if not button.has_meta("picture"):
		button.draw.connect(func() -> void:
			var drawn: Texture2D = button.get_meta("picture")
			var wide := float(button.get_meta("room"))
			var box := button.get_theme_stylebox("pressed" if button.is_pressed() else "normal")
			var words := button.get_theme_font("font").get_multiline_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size("font_size")).x
			var middle := Vector2(box.content_margin_left + button.size.x - box.content_margin_right, box.content_margin_top + button.size.y - box.content_margin_bottom) / 2.0
			var corner := Vector2(middle.x - words / 2.0 - wide, middle.y - wide / 2.0 + 3.0)
			if button.text.is_empty():
				corner.x = (button.size.x - wide + 6.0) / 2.0
			button.draw_texture_rect(drawn, Rect2(corner, Vector2.ONE * (wide - 6.0)), false, Color(1, 1, 1, 0.55) if button.disabled else Color.WHITE))
	button.set_meta("picture", picture)
	button.set_meta("room", side + 6.0)
	button.queue_redraw()


## A button that gives way under the finger and springs back.
static func springy(button: BaseButton) -> void:
	var to := func(size: float, seconds: float, how: Tween.TransitionType) -> void:
		if button.is_inside_tree():
			button.pivot_offset = button.size / 2.0
			button.create_tween().tween_property(button, "scale", Vector2.ONE * size, seconds).set_trans(how).set_ease(Tween.EASE_OUT)
	button.button_down.connect(to.bind(0.95, 0.06, Tween.TRANS_QUAD))
	button.button_up.connect(to.bind(1.0, 0.22, Tween.TRANS_BACK))


## A cross, an arrow back, a plus or a minus, drawn in the middle of a button.
static func glyph(button: Button, what: String, reach := 9.0) -> void:
	button.draw.connect(func() -> void:
		var at := button.size / 2.0
		var sign: String = button.get_meta("glyph", what)  # it can become another one
		var lines: Array = {
			"close": [[Vector2(-1, -1), Vector2(1, 1)], [Vector2(1, -1), Vector2(-1, 1)]],
			"back": [[Vector2(0.5, -1), Vector2(-0.6, 0), Vector2(0.5, 1)]],
			"plus": [[Vector2(-1, 0), Vector2(1, 0)], [Vector2(0, -1), Vector2(0, 1)]],
			"minus": [[Vector2(-1, 0), Vector2(1, 0)]],
			"up": [[Vector2(-1, 0.5), Vector2(0, -0.6), Vector2(1, 0.5)]],
			"down": [[Vector2(-1, -0.5), Vector2(0, 0.6), Vector2(1, -0.5)]],
			"left": [[Vector2(0.45, -1), Vector2(-0.65, 0), Vector2(0.45, 1)]],
			"send": [[Vector2(-0.45, -1), Vector2(0.65, 0), Vector2(-0.45, 1)]],
		}[sign]
		for shade: Array in [[Color(0.25, 0.08, 0.02, 0.6), reach * 0.8, Vector2(0, 2)], [Color("#fff8ea"), reach * 0.62, Vector2.ZERO]]:
			for line: Array in lines:
				var points := PackedVector2Array(line.map(func(p: Vector2) -> Vector2: return at + shade[2] + p * reach))
				button.draw_polyline(points, shade[0], shade[1], true)
				for point in points:
					button.draw_circle(point, shade[1] / 2.0, shade[0], true, -1.0, true))


## Rounds the corners of a picture. The two colors are behind it where it is empty.
static func round_picture(picture: CanvasItem, size: Vector2, radius: float, top := Color.TRANSPARENT, bottom := Color.TRANSPARENT) -> void:
	var paper := ShaderMaterial.new()
	paper.shader = _rounding()
	paper.set_shader_parameter("size", size)
	paper.set_shader_parameter("radius", radius)
	paper.set_shader_parameter("top", top)
	paper.set_shader_parameter("bottom", bottom)
	picture.material = paper


static func _rounding() -> Shader:
	if not _boxes.has("rounding"):
		var shader := Shader.new()
		shader.code = """
shader_type canvas_item;
uniform vec2 size;
uniform float radius;
uniform vec4 top;
uniform vec4 bottom;
void fragment() {
	vec4 behind = mix(top, bottom, UV.y);
	behind.rgb += 0.16 * behind.a * smoothstep(0.62, 0.0, distance(UV, vec2(0.5, 0.45)));
	vec4 picture = texture(TEXTURE, UV);
	// A model on an empty ground already has its edge mixed with black.
	COLOR = behind.a > 0.0 ? vec4(behind.rgb * (1.0 - picture.a) + picture.rgb, 1.0) : picture;
	vec2 corner = abs(UV * size - size * 0.5) - size * 0.5 + radius;
	float outside = length(max(corner, 0.0)) + min(max(corner.x, corner.y), 0.0) - radius;
	COLOR.a *= clamp(0.5 - outside, 0.0, 1.0);
}
"""
		_boxes["rounding"] = shader
	return _boxes["rounding"]


## The corners of a rectangle with round corners, once around.
static func _outline(rect: Rect2, radius: float) -> PackedVector2Array:
	var r := minf(radius, minf(rect.size.x, rect.size.y) / 2.0)
	var points := PackedVector2Array()
	var steps := clampi(int(r / 2.0), 3, 14)
	for corner: Array in [[Vector2(rect.end.x - r, rect.position.y + r), -PI / 2.0], [rect.end - Vector2(r, r), 0.0], [Vector2(rect.position.x + r, rect.end.y - r), PI / 2.0], [rect.position + Vector2(r, r), PI]]:
		for i in steps + 1:
			points.append(corner[0] + Vector2.RIGHT.rotated(corner[1] + PI / 2.0 * i / steps) * r)
	return points


## A shape whose color goes from top to bottom.
static func _fade(item: RID, rect: Rect2, radius: float, top: Color, bottom: Color) -> void:
	if rect.size.x < 2.0 or rect.size.y < 2.0:
		return
	var points := _outline(rect, radius)
	var colors := PackedColorArray()
	for point in points:
		colors.append(top.lerp(bottom, clampf((point.y - rect.position.y) / rect.size.y, 0.0, 1.0)))
	# The shape has no hollows, so its triangles all start at the first point. Cutting it up fails for some very small bars.
	var corners := PackedInt32Array()
	for i in range(1, points.size() - 1):
		corners.append_array([0, i, i + 1])
	RenderingServer.canvas_item_add_triangle_array(item, corners, points, colors)


## A picture of art/ui whose corners keep their shape while the rest stretches.
class Piece extends StyleBox:
	@export var texture: Texture2D  # exported, or a copy would come without them
	@export var board: Texture2D  # instead, when it is taller than one line
	@export var over: Texture2D  # drawn on top
	@export var corner := Vector2(40, 40)  # in the picture
	@export var tint := Color.WHITE
	@export var whole_height := false  # the height is not stretched but scaled
	@export var whole := false  # nothing is stretched

	func _draw(item: RID, rect: Rect2) -> void:
		if rect.size.x < 2.0 or rect.size.y < 2.0:
			return
		if board and rect.size.y > 58.0:
			_put(item, rect, board, Vector2(80, 80), minf(0.5, rect.size.y / 170.0))
		elif whole:
			RenderingServer.canvas_item_add_texture_rect(item, rect, texture.get_rid(), false, tint)
		elif whole_height:
			_put(item, rect, texture, Vector2(corner.x, 0.0), rect.size.y / texture.get_height())
		else:
			_put(item, rect, texture, corner, 0.5)
		if over:
			_put(item, rect, over, corner, 0.5, Color.WHITE)

	func _put(item: RID, rect: Rect2, picture: Texture2D, ends: Vector2, size: float, color := tint) -> void:
		size = minf(size, rect.size.x / (ends.x * 2.0 + 2.0))
		if ends.y > 0.0:
			size = minf(size, rect.size.y / (ends.y * 2.0 + 2.0))
		# Where the middle is narrower than in the picture only a part of it is shown: pressed together it would leave a line at the edges.
		var whole_size := picture.get_size()
		var across := _cuts(rect.size.x / size, whole_size.x, ends.x)
		var down := _cuts(rect.size.y / size, whole_size.y, ends.y)
		for row: Array in down:
			for column: Array in across:
				RenderingServer.canvas_item_add_texture_rect_region(item, Rect2(rect.position + Vector2(column[0], row[0]) * size, Vector2(column[1], row[1]) * size), picture.get_rid(),
						Rect2(column[2], row[2], column[3], row[3]), color, false, true)

	## The start, middle and end along one side: [where, how long, where in the picture, how much of it].
	func _cuts(length: float, all: float, end: float) -> Array:
		if end <= 0.0:
			return [[0.0, length, 0.0, all]]
		var middle := maxf(length - end * 2.0, 0.0)
		var taken := minf(middle, all - end * 2.0)
		return [[0.0, end, 0.0, end], [end, middle, (all - taken) / 2.0, taken], [end + middle, end, all - end, end]]


## Round at the ends, for energy and progress.
class Bar extends StyleBox:
	var top := Color.WHITE
	var bottom := Color.WHITE
	var shine := 0.0

	func _draw(item: RID, rect: Rect2) -> void:
		Ui._fade(item, rect, 14.0, top, bottom)
		if shine > 0.0 and rect.size.x > 12.0:
			Ui._fade(item, Rect2(rect.position + Vector2(5, 2), Vector2(rect.size.x - 10.0, rect.size.y * 0.32)), 5.0, Color(1, 1, 1, shine), Color(1, 1, 1, shine * 0.4))


## The paper in its wooden frame. There is room above it for the sign and beside it for the round buttons.
class Sheet extends StyleBox:
	var titled := true
	var frame: Piece

	func _init() -> void:
		frame = Ui.piece("panel", 60.0)

	func _draw(item: RID, rect: Rect2) -> void:
		var beside := Ui.BESIDE if titled else 0.0
		var up := Ui.SIGN_UP if titled else 0.0
		frame.draw(item, Rect2(rect.position + Vector2(beside, up), rect.size - Vector2(beside * 2.0, up)))
