class_name ChatBox
extends Control
## What players write to each other: a board at the bottom of the screen with the newest lines, and above it what was said since the game was opened.
## The board lies beside the seeds on the farm, so the Hud decides how wide it is and folds it away.
## Nothing is saved. Closing the game or signing out forgets it all.

signal written(text: String, to: Dictionary)  # to: empty for everyone, or {"to": who is here} or {"friend": which friendship}
signal friends_wanted
signal refreshed(missed: int)  # so many private lines are not read yet
signal folded  # the player puts the board away

const MOST := 60  # letters, as in server/src/chat.ts
const KEPT := 50  # lines
const WIDE := 540.0
const TALL := 212.0  # of the part with what was said
const WAIT := 1.6  # between two lines, a little more than the server asks for
const SECRET := Color("#7a3fb0")
const HINT := "Tap to chat"
const ROOMY := 480.0  # a board this wide shows three lines, a smaller one only the newest

var lines: Array[Dictionary] = []
var is_open := false
var keyboard := Callable()  # how much of the screen the keyboard covers, from 0 to 1
var _to := {}  # who gets the next line: {"name", "to", "friend"}, or empty for everyone
var _public := false  # there are others here
var board := PanelContainer.new()
var _panel := PanelContainer.new()
var _latest := Button.new()
var _words := Label.new()
var _up: Button
var _unread := Label.new()
var _missed := 0  # private lines that came while closed
var _rows := VBoxContainer.new()
var _scroll := ScrollContainer.new()
var _edit := LineEdit.new()
var _count := Label.new()
var _target := Button.new()
var _send := Button.new()
var _sent := ""
var _wait := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_panel()
	open(false)


func _init() -> void:
	board.name = "ChatBar"
	board.mouse_filter = Control.MOUSE_FILTER_STOP
	board.add_theme_stylebox_override("panel", Ui.piece("tray", 40.0, 15.0, 11.0, 12.0))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.custom_minimum_size.y = 84  # as tall as the seeds
	_up = _round("ChatUp", "up", func() -> void: open(not is_open))
	row.add_child(_up)
	_latest.name = "ChatLatest"
	_latest.focus_mode = Control.FOCUS_NONE
	_latest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		_latest.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_latest.pressed.connect(func() -> void: open(true, true))
	_words.set_anchors_preset(Control.PRESET_FULL_RECT)
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.clip_text = true
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_words.max_lines_visible = 3
	_words.add_theme_font_size_override("font_size", 17)
	_words.add_theme_constant_override("line_spacing", 0)
	_latest.add_child(_words)
	row.add_child(_latest)
	_unread.name = "ChatUnread"
	_unread.add_theme_font_size_override("font_size", 15)
	_unread.add_theme_stylebox_override("normal", Ui.flat(Color("#e23a2c"), 13, 2, Color.WHITE, 2))
	_unread.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_unread)
	row.add_child(_round("ChatFold", "send", func() -> void:
		open(false)
		folded.emit(), "", 34))
	board.add_child(row)


func _build_panel() -> void:
	_panel.name = "ChatPanel"
	_panel.theme = Ui.panel_theme()
	_panel.add_theme_stylebox_override("panel", Ui.card(6))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = 10
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	_rows.add_theme_constant_override("separation", 3)
	_scroll.add_child(_rows)
	box.add_child(_scroll)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_target.name = "ChatTo"
	_target.focus_mode = Control.FOCUS_NONE
	_target.add_theme_font_size_override("font_size", 16)
	_target.custom_minimum_size = Vector2(112, 44)
	_target.clip_text = true
	_target.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_target.pressed.connect(func() -> void:
		if _to.is_empty() and not _public:
			friends_wanted.emit()
		elif not _to.is_empty():
			write_to({}))
	row.add_child(_target)
	_edit.name = "ChatEdit"
	_edit.max_length = MOST
	_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_edit.keep_editing_on_text_submit = true
	_edit.context_menu_enabled = false
	_edit.add_theme_font_size_override("font_size", 18)
	_edit.text_changed.connect(func(_text: String) -> void: _refresh())
	_edit.text_submitted.connect(func(_text: String) -> void: _say())
	row.add_child(_edit)
	_count.add_theme_font_size_override("font_size", 14)
	_count.add_theme_color_override("font_color", Ui.QUIET)
	_count.custom_minimum_size.x = 38
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(_count)
	_send = _round("ChatSend", "send", _say, "green")
	row.add_child(_send)
	box.add_child(row)
	_panel.add_child(box)
	add_child(_panel)


static func _round(id: String, sign: String, on_press: Callable, color := "", wide := 44) -> Button:
	var button := Button.new()
	button.name = id
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(wide, wide)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Ui.disc(button, color)
	Ui.springy(button)
	Ui.glyph(button, sign, wide * 0.18)
	button.pressed.connect(on_press)
	return button


## Whether there are other players here to talk to.
func settle(public: bool) -> void:
	if public != _public:
		_public = public
		if _to.get("friend", 0) == 0:
			_to = {}  # that player stayed behind
	_place()
	_refresh()


func _place() -> void:
	# Above the board, and as wide as fits between the menu and the round buttons.
	var spot := board.get_global_rect()
	var here := get_global_transform().affine_inverse() * spot.position
	var side := Vector2(maxf(WIDE, spot.size.x), _panel.get_combined_minimum_size().y)
	_panel.size = side
	_panel.position = Vector2(here.x + spot.size.x - side.x, here.y - side.y - 6.0)


func open(on: bool, typing := false) -> void:
	is_open = on
	_up.set_meta("glyph", "down" if on else "up")
	_up.queue_redraw()
	_panel.visible = on
	if on:
		_missed = 0
		_place()
		_to_the_end()
		if typing and (_public or not _to.is_empty()):
			_edit.grab_focus()
	else:
		_edit.release_focus()
	_refresh()
	_place()


## The next lines go to this player only: {"name", "to", "friend"}. Empty for everyone.
func write_to(who: Dictionary) -> void:
	_to = who
	open(true, true)


func add(line: Dictionary) -> void:
	lines.append(line)
	_rows.add_child(_row_of(line))
	if lines.size() > KEPT:
		lines.pop_front()
		var first := _rows.get_child(0)
		_rows.remove_child(first)
		first.queue_free()
	if line["mine"] and _sent == _edit.text:
		_edit.clear()
	if line["mine"]:
		_sent = ""
	if is_open:
		_to_the_end()
	else:
		_missed += int(line["secret"] and not line["mine"])
	_refresh()


## The server did not pass on the last line, so it stays in the box to be sent again.
func refused() -> void:
	_sent = ""
	_refresh()


static func who_said(line: Dictionary) -> String:
	if line["secret"]:
		return "To %s" % line["with"] if line["mine"] else "%s to you" % line["name"]
	return "You" if line["mine"] else line["name"]


func _row_of(line: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var ink: Color = SECRET if line["secret"] else Ui.GOOD if line["mine"] else Ui.ACCENT
	var name_of := Button.new()
	name_of.name = "ChatName"
	name_of.text = who_said(line) + ":"
	name_of.focus_mode = Control.FOCUS_NONE
	name_of.mouse_filter = Control.MOUSE_FILTER_PASS  # the finger can also slide the list here
	name_of.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	name_of.add_theme_font_size_override("font_size", 17)
	name_of.add_theme_constant_override("outline_size", 0)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		name_of.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]:
		name_of.add_theme_color_override(state, ink)
	name_of.disabled = line["mine"] and not line["secret"]
	name_of.pressed.connect(func() -> void:
		write_to({"name": line["with"], "to": int(line["to"]), "friend": int(line["friend"])} if line["secret"] else {"name": line["name"], "to": int(line["id"]), "friend": 0}))
	row.add_child(name_of)
	var text := Label.new()
	text.text = line["text"]
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.max_lines_visible = 2
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_font_size_override("font_size", 17)
	text.add_theme_color_override("font_color", SECRET if line["secret"] else Ui.INK)
	row.add_child(text)
	return row


func _to_the_end() -> void:
	await get_tree().process_frame
	_scroll.custom_minimum_size.y = minf(_rows.get_combined_minimum_size().y, TALL)  # no bigger than what was said
	_place()
	await get_tree().process_frame
	_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)


func _say() -> void:
	var text := _edit.text.strip_edges()
	if text.is_empty() or _send.disabled:
		return
	var to := {}
	if int(_to.get("friend", 0)) > 0:
		to = {"friend": int(_to["friend"])}
	elif not _to.is_empty():
		to = {"to": int(_to["to"])}
	_sent = _edit.text
	_wait = WAIT
	written.emit(text, to)
	_refresh()


func _refresh() -> void:
	var alone := _to.is_empty() and not _public
	_edit.editable = not alone
	_edit.placeholder_text = "Pick a friend to write to" if alone else "Write to %s..." % _to.get("name", "everyone")
	_target.text = "Friends" if alone else "%s  x" % _to["name"] if not _to.is_empty() else "Everyone"
	Ui.paint(_target, Ui.BLUE if alone else Ui.PURPLE if not _to.is_empty() else Ui.PLAIN, 14.0, 4.0)
	_count.text = "%d/%d" % [_edit.text.length(), MOST]
	_send.disabled = alone or _wait > 0.0 or _edit.text.strip_edges().is_empty()
	_send.modulate.a = 0.5 if _send.disabled else 1.0
	var roomy := board.custom_minimum_size.x >= ROOMY
	var newest := lines.slice(-3 if roomy else -1).map(func(line: Dictionary) -> String: return "%s: %s" % [who_said(line), line["text"]])
	_words.autowrap_mode = TextServer.AUTOWRAP_OFF if roomy else TextServer.AUTOWRAP_WORD_SMART
	_words.text = HINT if lines.is_empty() else "\n".join(newest)
	_words.add_theme_color_override("font_color", Color(Ui.BRIGHT, 0.7) if lines.is_empty() else Color("#e6c8ff") if lines[-1]["secret"] else Ui.BRIGHT)
	_unread.text = str(_missed)
	_unread.visible = _missed > 0
	refreshed.emit(_missed)


func _process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_refresh()
	if not is_open:
		return
	# Over the on-screen keyboard.
	var lift := 0.0
	if is_open and _edit.has_focus() and keyboard.is_valid():
		var covered: float = keyboard.call()
		if covered > 0.0:
			lift = maxf(0.0, get_viewport().get_visible_rect().size.y * covered - (get_viewport().get_visible_rect().size.y - board.get_global_rect().position.y))
	position.y = -lift


## A tap on the world ends the typing.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and _edit.has_focus():
		_edit.release_focus()
