class_name Hud
extends CanvasLayer
## All on-screen UI. Emits what the player asked for; main.gd decides what to do.

signal create_requested(profile: Dictionary)
signal guest_chosen
signal email_entered(email: String)
signal facebook_chosen
signal code_entered(code: String, switch_farm: bool)
signal sign_out_pressed
signal delete_confirmed
signal back_to_start
signal retry_requested
signal server_changed(url: String)
signal action_requested(action: String, params: Dictionary)
signal plan_pressed(what: String)  # start, next, back or cancel
signal harvest_pressed
signal plant_pressed
signal shop_pressed
signal travel_pressed
signal greet_pressed
signal fish_pressed
signal greeting_chosen(what: String)
signal hide_chosen(id: int, report: bool)
signal unhide_chosen
signal visit_chosen(id: int)
signal friend_chosen(id: int)
signal chat_written(text: String, to: Dictionary)
signal social_pressed
signal outside_pressed
signal gather_pressed
signal help_pressed
signal work_pressed
signal goal_pressed
signal photo_pressed
signal photo_closed
signal shutter_pressed
signal move_chosen(what: String)
signal map_chosen(where: String)  # farm, town, forest or barangay
signal cash_pressed
signal topup_chosen(pesos: int)
signal payment_page_pressed(url: String)
signal payment_checked
signal trick_pressed(id: int, trick: String)
signal ride_pressed(on: Dictionary)  # what the ride action wants: a kind of vehicle, a horse, or null to get off
signal inside_pressed
signal edit_home_pressed
signal cut_picked(tile: Vector2i)
signal furniture_picked(kind: String)
signal stairs_picked(design: String)
signal arrange_pressed(what: String)  # turn, place, away or done
signal ranks_pressed(board: String, who: String)
signal show_pressed(page: int)  # of the animals in the Animal Show
signal ranked_visit(key: String)
signal heart_pressed
signal post_pressed(page: String)
signal bazaar_pressed(item: String)  # what to look for, or empty for everything
signal friend_action(path: String, body: Dictionary)
signal seed_changed
signal deliver_pressed(order: Dictionary)
signal carry_on_pressed  # to where the delivery goes

const GREEN := Ui.GREEN
const BLUE := Ui.BLUE
const BROWN := Ui.PLAIN
const RED := Ui.RED
const ALBUM_ICONS := {"crops": "tomato", "wild": "mango", "animals": "egg", "fish": "tilapia", "kitchen": "paella", "handmade": "wooden_llama", "greenhouse": "rose", "goals": "quests", "titles": "star"}
const MARKET_ROOM := 440.0  # how tall a list in the market can be
static var shelf_file := "user://shelf.cfg"  # tests replace it
const HOTBAR_ROOM := 826.0  # clear of the round buttons. The seeds and the chat share it
const CHAT_BESIDE := 312.0  # how wide the chat is beside the seeds
const FOLDED := 76.0  # a folded one is only a button
const PORTRAIT := 138.0  # how wide the picture of the farmer is, with its frame

var clock := Callable()  # returns server time in ms
var build_tool := ""  # what a tap builds, "remove", or empty when not building
var seed_crop := ""  # selected in the hotbar, or empty
var carrying := {}:  # the order that is on its way
	set(value):
		carrying = value
		if not _state.is_empty():
			_draw_tracker()
var bugs := 0:  # on the own field right now
	set(value):
		if value != bugs:
			bugs = value
			_draw_hotbar()
var fertilizing := false  # the fertilizer is selected in the hotbar
var sapling := ""  # the kind of tree selected in the hotbar, or empty
var _scrolled_to := {}  # panel title -> how far down it is
var chat := ChatBox.new()
var bubbles := ChatBubbles.new()
var planning := false  # the player looks for a place for a building
var _plan_layer: Control
var coach := Coach.new()
var guide_note := "":  # how long the next step still takes, instead of its tip
	set(value):
		if value != guide_note:
			guide_note = value
			_draw_tracker()
var minimap := Minimap.new()
var _root: Control
var _play: Control
var _backdrop: TextureRect  # a farm, until there is a world
var _name: Label
var _coins: Label
var _cash: Button
var _pet_page := "llama"  # of the pets to adopt
var paying := false  # the panel about a payment is open
var _level: Label
var _level_ring: Control
var hints := TouchHints.new()  # around the finger
var _festival: Button  # only there while one is held
var _place: Label
var _weather: Button
var _plow_button: Button
var _fish_label: Label
var _badges := {}  # sidebar button -> number on its corner
var _tracker: Button
var _build_bar: HBoxContainer
var _tracker_text: Label
var _tracker_tip: Label
var _tracker_bar: ProgressBar
var _where := "farm"  # farm, town or visit
signal invite_pressed(friend: int)
signal party_pressed(kind: String)
var company := 0  # other players outside on this farm
var _party_button: Button
var _party_sign: Label
var _shown_in := {}  # button -> the places where it is useful
var _cover: ColorRect
var _cover_text: Label
var _portrait: SubViewport
var _face: TextureRect  # the farmer, or their picture from Facebook
var _hotbar: HBoxContainer
var _bottom := HBoxContainer.new()  # the seeds and the chat, side by side
var _seeds_wide := HOTBAR_ROOM
var _folded := {"seeds": false, "chat": false}
var _seeds_button: Button  # what is left of them when folded
var _chat_button: Button
var _modal: Control
var auth_config := {"email": "test", "facebook": false}
var _guest_note: Label
var _energy_bar: ProgressBar
var _energy_text: Label
var _fps: Label  # test builds on a phone only
var _toast: Label
var _toast_tween: Tween
var _redraw_modal := Callable()
var _pair: Array[int] = []  # the animals picked to have a baby
var _found: PanelContainer  # says what is new in the album
var _update_modal := Callable()  # runs every second while a panel shows a countdown
var _state: Dictionary
var _waiting := {"requests": 0, "gifts": 0}  # what the Friends button counts
var _bazaar_page := ""  # of the Players' Market, or empty while it is closed
var _bazaar_item := ""  # the kind of goods shown there, or empty for everything
var photographing := false  # the buttons make way for the picture
var _photo_layer: Control
var _photo_tools: Control
var _caption: Label
var _sale := {}  # what the player is about to put on their stall
var show_page := -1  # of the Animal Show, or -1 while it is closed
var _post_page := ""  # of the Post Office, or empty while it is closed
var _gift := {}  # what the player is about to send
var _help_button: Button
var _may_help := false
var _heart_button: Button
var arranging := false  # furniture, inside the house
var _arrange_bar: HBoxContainer
var wall_tool := ""  # while building inside: room_wall, room_door or remove
var _wall_bar: HBoxContainer
var _ride_button: Button
var _groom_pick := {}  # horse id -> the coat and the cloth chosen in the stable
var _paint_pick := {}  # vehicle -> the color chosen in the shop
var _in_shop := false  # the look panel was opened at the Clothing Shop
var _catalog: Dictionary


func _ready() -> void:
	_root = _layer()
	_root.theme = Ui.theme()
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS  # the pictures are bigger than they are shown
	add_child(_root)
	_backdrop = _farm_picture()
	_root.add_child(_backdrop)
	_play = _layer()
	_play.visible = false
	_root.add_child(_play)
	_play.add_child(bubbles)
	_root.add_child(hints)
	_build_profile()
	_build_top_right()
	_build_sidebar()
	_build_controls()
	_build_tracker()
	chat.keyboard = _keyboard_part if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) else Callable()
	chat.written.connect(chat_written.emit)
	chat.friends_wanted.connect(func() -> void: social_pressed.emit())
	_play.add_child(chat)

	if OS.is_debug_build() and OS.has_feature("mobile"):
		_fps = _label("", 15)
		_fps.position = Vector2(20, 696)
		_play.add_child(_fps)
	get_viewport().size_changed.connect(_fit_safe_area)
	_fit_safe_area()

	_party_sign = _label("", 21)
	_party_sign.name = "PartySign"
	_party_sign.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_party_sign.offset_top = 18
	_party_sign.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_party_sign.add_theme_stylebox_override("normal", Ui.plate(26.0, 11.0))
	_party_sign.visible = false
	_play.add_child(_party_sign)

	_toast = _label("")
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.offset_top = 96
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.add_theme_stylebox_override("normal", Ui.plate(26.0, 11.0))
	_toast.visible = false
	_toast.z_index = 10
	_root.add_child(_toast)
	_root.add_child(coach)


func _farm_picture() -> TextureRect:
	var farm := TextureRect.new()
	farm.texture = load("res://art/ui/farm.jpg")
	farm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	farm.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	farm.set_anchors_preset(Control.PRESET_FULL_RECT)
	farm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return farm


## Hides the world while the player changes places. Finished when nothing shows through.
func cover(text: String) -> void:
	_toast.hide()
	if _cover == null:
		_cover = ColorRect.new()
		_cover.color = Color("#7a4a22")
		_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
		_cover.z_index = 20
		var farm := _farm_picture()
		farm.modulate = Color(0.62, 0.55, 0.48)
		_cover.add_child(farm)
		_cover_text = _label("", 30)
		_cover_text.set_anchors_preset(Control.PRESET_FULL_RECT)
		_cover_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_cover_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_cover_text.offset_top = 260
		_cover.add_child(_cover_text)
		var emblem := _picture("app_icon", 210)
		emblem.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
		emblem.offset_top -= 40
		emblem.offset_bottom -= 40
		Ui.round_picture(emblem, Vector2(210, 210), 44.0)
		_cover.add_child(emblem)
		_root.add_child(_cover)
	_cover_text.text = text
	_cover.modulate.a = 0.0
	_cover.visible = true
	var tween := create_tween()
	tween.tween_property(_cover, "modulate:a", 1.0, 0.25)
	tween.tween_interval(0.1)
	await tween.finished


func uncover() -> void:
	var tween := create_tween()
	tween.tween_property(_cover, "modulate:a", 0.0, 0.35)
	tween.tween_callback(_cover.hide)


## How many others are outside on this farm.
func show_company(count: int) -> void:
	if count != company:
		company = maxi(0, count)
		_show_buttons()


## The game with friends that goes on, at the top of the screen. Empty for none.
func show_party(kind: String, found: int, total: int, left_ms: float) -> void:
	_party_sign.visible = not kind.is_empty() and not photographing
	if _party_sign.visible:
		_party_sign.text = "%s  %d of %d    %d s" % [_catalog["party"]["games"][kind]["name"], found, total, ceili(left_ms / 1000.0)]


func open_party() -> void:
	var box := _open_panel("Play together")
	var rules: Dictionary = _catalog["party"]
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	rows.custom_minimum_size.x = 680
	for kind: String in rules["games"]:
		var game: Dictionary = rules["games"][kind]
		var row := _card(rows, 8)
		row.add_child(_picture({"chicks": "chicken", "eggs": "egg"}[kind], 84))
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.add_child(_label(game["name"], 22))
		words.add_child(_label({"chicks": "%d chicks ran away and keep running.\nCatch them all in %d seconds!", "eggs": "%d painted eggs lie around the farm.\nFind them all in %d seconds!"}[kind] % [int(game["things"]), int(game["seconds"])], 17))
		row.add_child(words)
		row.add_child(_button("Party_" + kind, "Start", func() -> void:
			close_modal()
			party_pressed.emit(kind), GREEN))
	box.add_child(rows)
	box.add_child(_centered_line("Everyone on this farm plays. All found: %d coins each, and %d more for the best.\nThe first %d games of a day give coins." % [int(rules["coins"]), int(rules["best"]), int(rules["paidPerDay"])]))
	_closable(box)
	box.add_child(_button("PartySay", "Say or show something", func() -> void: greet_pressed.emit(), BLUE))


func open_party_result(kind: String, result: Dictionary) -> void:
	var box := _open_panel("You found them all!" if result["all"] else "Time is up!")
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	rows.custom_minimum_size.x = 460
	for i in mini(5, result["scores"].size()):
		var row := _card(rows, 6)
		row.add_child(_picture("star" if i == 0 else {"chicks": "chicken", "eggs": "egg"}[kind], 44))
		var who := _label(result["scores"][i]["name"], 21)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(who)
		row.add_child(_label(str(int(result["scores"][i]["count"])), 24))
	box.add_child(rows)
	if result["scores"].is_empty():
		box.add_child(_centered_line("Nobody found one this time."))
	if int(result["coins"]) > 0:
		box.add_child(_centered_line("+%d coins for you!" % int(result["coins"])))
	if company > 0:
		box.add_child(_button("PartyAgain", "Play again", func() -> void:
			close_modal()
			party_pressed.emit(kind), GREEN))
	_closable(box)


func open_invitation(who: String, friend: int) -> void:
	var box := _open_panel("%s invites you!" % who)
	box.add_child(_centered_line("Come to their farm. You can help there,\nchat and play games together."))
	box.add_child(_button("AcceptInvite", "Go there now", func() -> void: friend_action.emit("/farm", {"id": friend}), GREEN))
	box.add_child(_button("Later", "Not now", close_modal, BROWN))


func set_place_title(title: String) -> void:
	_place.text = title


func show_place(title: String, where: String) -> void:
	set_place_title(title)
	_where = where
	_show_buttons()


func _show_buttons() -> void:
	for control: Control in _shown_in:
		control.visible = _where in _shown_in[control] and not is_building() and not arranging
	_arrange_shelf()
	chat.settle(_where in ["town", "barangay"] or company > 0 and _where in ["farm", "visit"])
	if _party_button and company == 0:
		_party_button.visible = false
	if _plow_button:
		_plow_button.visible = _where == "farm" and not arranging
		Ui.disc(_plow_button, "green" if is_laying() else "")
	if _help_button and not _may_help:
		_help_button.visible = false
	if _ride_button and (_state.is_empty() or _rides().is_empty()):
		_ride_button.visible = false


## Keeps controls clear of camera notches and rounded corners.
func _fit_safe_area() -> void:
	if not OS.has_feature("mobile"):
		return
	var safe := DisplayServer.get_display_safe_area()
	var window := DisplayServer.window_get_size()
	var factor := get_viewport().get_visible_rect().size.x / maxf(window.x, 1.0)
	_play.offset_left = maxf(safe.position.x, 0) * factor
	_play.offset_top = maxf(safe.position.y, 0) * factor
	_play.offset_right = -maxf(window.x - safe.end.x, 0) * factor
	_play.offset_bottom = -maxf(window.y - safe.end.y, 0) * factor


## How much of the screen the on-screen keyboard covers, from 0 to 1.
func _keyboard_part() -> float:
	if OS.has_feature("web"):
		# window.keyboardPart is in tools/web/shell.html.
		return float(JavaScriptBridge.get_interface("window").keyboardPart())
	return DisplayServer.virtual_keyboard_get_height() / maxf(DisplayServer.window_get_size().y, 1.0)


## Lifts the open panel so the on-screen keyboard does not cover the text box.
func _process(_delta: float) -> void:
	if _modal == null or not DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		return
	var lift := 0.0
	var box := get_viewport().gui_get_focus_owner()
	var covered := _keyboard_part() if box is LineEdit else 0.0
	if covered > 0.0:
		var view := get_viewport().get_visible_rect().size.y
		var top_of_keyboard := view * (1.0 - covered)
		var bottom := box.get_global_rect().end.y - _modal.position.y
		lift = maxf(bottom + 16.0 - top_of_keyboard, 0.0)
	_modal.position.y = -lift


func show_state(state: Dictionary, catalog: Dictionary) -> void:
	var new_look: bool = _state.is_empty() or _state["avatar"] != state["avatar"]
	_state = state
	_catalog = catalog
	_play.visible = not photographing
	_backdrop.hide()
	_name.text = state["name"]
	_level.text = "%d" % int(state["level"]["level"])
	_level_ring.queue_redraw()
	_guest_note.visible = state["account"].is_empty()
	_coins.text = _number(int(state["coins"]))
	_cash.text = _number(int(state["cash"]))
	if new_look:
		_draw_portrait(state["avatar"])
	_draw_hotbar()
	_draw_build_bar()
	_draw_wall_bar()
	_draw_tracker()
	_show_badge("craft", _finished_crafts())
	_draw_sky()
	_draw_energy()
	show_gifts(int(state["gifts"]))
	_draw_ride()
	_draw_festival()
	if _redraw_modal.is_valid():
		_redraw_modal.call()


func owned(item: String) -> int:
	return int(_state["inventory"].get(item, 0))


func toast(text: String, seconds := 2.2) -> void:
	_toast.text = text
	_toast.reset_size()
	# Over the lower edge of a panel, or under the reminder.
	_toast.offset_top = get_viewport().get_visible_rect().size.y - _toast.get_minimum_size().y - 6.0 if is_modal_open() else 200.0 if _tracker.visible else 128.0
	_toast.offset_bottom = _toast.offset_top
	_toast.visible = true
	_toast.modulate.a = 1.0
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(seconds)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.4)
	_toast_tween.tween_callback(_toast.hide)


func is_modal_open() -> bool:
	return _modal != null


func close_modal() -> void:
	_redraw_modal = Callable()
	_update_modal = Callable()
	paying = false
	_post_page = ""
	show_page = -1
	_bazaar_page = ""
	if _modal:
		_root.remove_child(_modal)
		_modal.queue_free()
		_modal = null


# --- Screens ---

func show_loading() -> void:
	_logo_row(_open_panel("")).add_child(_label("Opening your farm..."))


func show_offline(server_url: String) -> void:
	var box := _open_panel("Can't reach the town")
	box.add_child(_label("Your farm is safe on the server.\nCheck your connection, then try again."))
	if OS.is_debug_build():
		var address := LineEdit.new()
		address.name = "ServerAddress"
		address.text = server_url
		address.custom_minimum_size = Vector2(460, 56)
		box.add_child(_label("Test build: server address", 17))
		box.add_child(address)
		address.text_changed.connect(func(text: String) -> void: server_changed.emit(text.strip_edges()))
	box.add_child(_button("Retry", "Try again", func() -> void: retry_requested.emit(), GREEN))


func show_title() -> void:
	_backdrop.show()
	var box := _logo_row(_open_panel(""))
	box.add_theme_constant_override("separation", 14)
	box.add_child(_label("Welcome!", 32))
	box.add_child(_label("Sign in to keep your farm safe,\nor to get your old farm back.", 18))
	_sign_in_buttons(box, {}, show_title)
	box.add_child(_button("Guest", "Play as guest", func() -> void: guest_chosen.emit(), BROWN))


func _sign_in_buttons(box: VBoxContainer, account: Dictionary, back: Callable) -> void:
	if not account.has("email"):
		var ready: bool = auth_config["email"] != "off"
		var email := _button("Email", "Continue with email" if ready else "Email (not ready yet)", func() -> void: show_email(back), GREEN)
		email.disabled = not ready
		box.add_child(email)
	if not account.has("facebook"):
		var on: bool = auth_config["facebook"]
		var facebook := _button("Facebook", "Continue with Facebook" if on else "Facebook (not ready yet)", func() -> void: facebook_chosen.emit(), BLUE)
		facebook.disabled = not on
		box.add_child(facebook)
	if account.size() < 2:
		box.add_child(_button("HaveCode", "I already have a code", func() -> void: show_code("", back), BROWN))


func show_email(back: Callable) -> void:
	var box := _open_panel("Your email")
	box.add_child(_label("We will send a 6-digit code. No password needed.", 18))
	var edit := LineEdit.new()
	edit.name = "EmailEdit"
	edit.placeholder_text = "name@example.com"
	edit.max_length = 254
	if not OS.has_feature("web"):  # browsers do not let the engine move the cursor in these kinds of boxes
		edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	edit.custom_minimum_size = Vector2(480, 58)
	box.add_child(edit)
	box.add_child(_button("SendCode", "Send code", func() -> void: email_entered.emit(edit.text.strip_edges()), GREEN))
	_go_back(box, func() -> void: back.call_deferred())


func show_code(hint: String, back: Callable) -> void:
	var box := _open_panel("Type your code")
	if not hint.is_empty():
		box.add_child(_label(hint, 18))
	var edit := LineEdit.new()
	edit.name = "CodeEdit"
	edit.placeholder_text = "6 digits"
	edit.max_length = 7
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not OS.has_feature("web"):
		edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	edit.custom_minimum_size = Vector2(480, 58)
	box.add_child(edit)
	box.add_child(_button("Confirm", "Confirm", func() -> void: code_entered.emit(edit.text, false), GREEN))
	_go_back(box, func() -> void: back.call_deferred())


## The account already has a farm, and this device has a different one open.
func ask_switch(other_name: String, code: String) -> void:
	var box := _open_panel("You already have a farm")
	var text := "That account has %s's farm. Open it now?" % other_name
	if _state["account"].is_empty():
		text += "\n\nThis guest farm is not saved. If you switch,\nyou cannot come back to it."
	box.add_child(_label(text, 19))
	box.add_child(_button("Switch", "Open %s's farm" % other_name, func() -> void: code_entered.emit(code, true), BLUE))
	box.add_child(_button("Stay", "Stay on this farm", close_modal, GREEN))


func open_account() -> void:
	var box := _open_panel(_state["name"])
	_redraw_modal = open_account
	var account: Dictionary = _state["account"]
	if account.is_empty():
		box.add_child(_label("You are playing as a guest.\nSave your farm so you can get it back on any phone.", 19))
	else:
		box.add_child(_label("Your farm is saved. To open it on another phone,\nsign in there the same way.", 19))
		for provider: String in account:
			box.add_child(_label("%s: %s" % [provider.capitalize(), account[provider]], 19))
	box.add_child(_button("EditLook", "Edit look", func() -> void: open_look.call_deferred(), GREEN))
	_sign_in_buttons(box, account, open_account)
	var who: String = _state["visits"]
	var next: String = {"everyone": "friends", "friends": "nobody", "nobody": "everyone"}[who]
	box.add_child(_button("Visits", "Farm visits: %s" % {"everyone": "everyone", "friends": "friends only", "nobody": "closed"}[who], func() -> void:
		action_requested.emit("set_visits", {"who": next}), BROWN if who == "nobody" else GREEN))
	box.add_child(_button("Settings", "Settings", open_settings, BLUE))
	if not account.is_empty():
		box.add_child(_button("SignOut", "Sign out", func() -> void: sign_out_pressed.emit(), BLUE))
	var last := HBoxContainer.new()
	last.add_theme_constant_override("separation", 12)
	last.alignment = BoxContainer.ALIGNMENT_CENTER
	last.add_child(_button("DeleteAccount", "Delete account", func() -> void: ask_delete(open_account), RED))
	box.add_child(last)
	_closable(box)


## For this phone, so it is not kept with the account.
func open_settings() -> void:
	var box := _open_panel("Settings")
	var sound := HBoxContainer.new()
	sound.add_theme_constant_override("separation", 12)
	for bus: String in ["Music", "Effects"]:
		var on := Sounds.it.is_on(bus)
		var button := _button(bus, "%s: %s" % ["Music" if bus == "Music" else "Sounds", "on" if on else "off"], func() -> void:
			Sounds.it.turn(bus, not on)
			open_settings.call_deferred(), GREEN if on else BROWN)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sound.add_child(button)
	box.add_child(sound)
	var arrow := coach.visible
	box.add_child(_button("Arrow", "Arrow for the First steps: %s" % ("on" if arrow else "off"), func() -> void:
		coach.turn(not arrow)
		open_settings.call_deferred(), GREEN if arrow else BROWN))
	box.add_child(_centered_line("Graphics"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var group := ButtonGroup.new()
	for level: String in Graphics.LEVELS:
		var button := _choice("Graphics_" + level, level.capitalize(), group, func() -> void:
			Graphics.choose(level, get_window())
			open_settings.call_deferred())
		button.custom_minimum_size = Vector2(170, 56)
		button.set_pressed_no_signal(level == Graphics.level)
		row.add_child(button)
	box.add_child(row)
	box.add_child(_centered_line({
		"low": "No shadows and a softer picture. Best for a slow or hot phone.",
		"medium": "Shadows, with a slightly softer picture. Good for most phones.",
		"high": "Everything as sharp and smooth as it can be.",
	}[Graphics.level]))
	if OS.has_feature("web") and JavaScriptBridge.get_interface("window").canInstall():
		box.add_child(_button("Install", "Install the game on this device", func() -> void:
			JavaScriptBridge.get_interface("window").installGame()
			open_account.call_deferred(), BLUE))
	_go_back(box, func() -> void: open_account.call_deferred())


## The first thing a new farmer sees.
func open_welcome() -> void:
	var box := _open_panel("Welcome to Llama Town, %s!" % _state["name"])
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	row.add_child(_picture("llama", 150))
	var words := _label("%s\n\nTap a place to walk there, or hold your finger down and lead the way.\nThe golden arrow shows you what to tap." % ("This farm is yours now: a house, a few seeds and some coins.\nFarm well! At level 5 a baby llama moves in with you." if _state["layout"]["settled"] else "This empty land is yours now, with a few seeds and some coins.\n\n1.  Build your house\n2.  Plow the ground\n3.  Plant, harvest and sell your first crops\n\nAt level 5 a baby llama moves in with you."), 19)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	box.add_child(row)
	for choice: Array in [["ShowMe", "Show me how", true, GREEN], ["KnowHow", "I will find out by myself", false, BROWN]]:
		box.add_child(_button(choice[0], choice[1], func() -> void:
			coach.turn(choice[2])
			close_modal(), choice[3]))


func ask_delete(back: Callable) -> void:
	var box := _open_panel("Delete account?")
	box.add_child(_label("This erases your farm, animals, coins and account\ninformation forever. Nobody can bring them back.\n\nType DELETE to confirm.", 19))
	var edit := LineEdit.new()
	edit.name = "DeleteEdit"
	edit.max_length = 6
	edit.custom_minimum_size = Vector2(480, 58)
	box.add_child(edit)
	var erase := _button("Erase", "Delete forever", func() -> void: delete_confirmed.emit(), RED)
	erase.disabled = true
	edit.text_changed.connect(func(text: String) -> void: erase.disabled = text.strip_edges().to_upper() != "DELETE")
	box.add_child(erase)
	box.add_child(_button("Back", "Keep my farm", func() -> void: back.call_deferred(), GREEN))


func show_suspended(reason: String) -> void:
	var box := _open_panel("Account suspended")
	var text := _label("Reason: %s" % reason, 19)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 480
	box.add_child(text)
	box.add_child(_label("Your farm is kept while the account is suspended.", 19))
	box.add_child(_button("Retry", "Check again", func() -> void: retry_requested.emit(), GREEN))
	box.add_child(_button("SignOut", "Use another account", func() -> void: sign_out_pressed.emit(), BROWN))
	box.add_child(_button("DeleteAccount", "Delete account", func() -> void: ask_delete(show_suspended.bind(reason)), RED))


func show_creator(catalog: Dictionary) -> void:
	_in_shop = false
	_catalog = catalog
	var box := _open_panel("Create your farmer")
	box.add_theme_constant_override("separation", 12)
	var name_edit := LineEdit.new()
	name_edit.name = "NameEdit"
	name_edit.placeholder_text = "Your name (2 to 16 letters)"
	name_edit.max_length = 16
	name_edit.custom_minimum_size.y = 52
	# Only what is free. The rest can be bought in the game.
	var look := {}
	var free := {}
	for part: String in catalog["avatar"]:
		var prices: Dictionary = catalog["wardrobePrices"].get(part, {})
		free[part] = catalog["avatar"][part].filter(func(choice: String) -> bool: return not prices.has(choice))
		look[part] = free[part][0]
	free["outfit"] = [look["outfit"]]  # everyone begins in the same clothes, and others are sold in the game
	var start := _button("Start", "Start farming", func() -> void:
		create_requested.emit({"name": name_edit.text.strip_edges(), "avatar": look}), GREEN)
	_go_back(box, func() -> void: back_to_start.emit())
	_look_editor(box, look, free, [start], Callable(), name_edit)


## Coins still to pay for one choice of a look. In the Clothing Shop some cost less today.
func _look_price(part: String, choice: String) -> int:
	if _state.is_empty() or "%s:%s" % [part, choice] in _state["wardrobe"]:
		return 0
	var full: int = _catalog["wardrobePrices"].get(part, {}).get(choice, 0)
	return int(_state["deals"].get("%s:%s" % [part, choice], full)) if _in_shop else full


func open_look(shop := false) -> void:
	stop_building()
	_in_shop = shop
	var box := _open_panel("Clothing Shop" if shop else "Edit look")
	box.add_theme_constant_override("separation", 12)
	var look: Dictionary = _state["avatar"].duplicate()
	var to_pay := func() -> int:
		var price := 0
		for part: String in look:
			price += _look_price(part, look[part])
		return price
	var save := _button("SaveLook", "Save", func() -> void:
		var price: int = to_pay.call()
		close_modal()
		action_requested.emit("dress", {"avatar": look, "shop": shop, "price": price}), GREEN)
	var refresh := func() -> void:
		var price: int = to_pay.call()
		save.disabled = look == _state["avatar"] or price > int(_state["coins"])
		save.text = ("Wear it" if shop else "Save") if price == 0 else "Buy for %d coins" % price
	refresh.call()
	_closable(box)
	_look_editor(box, look, _wearable(look), [save], refresh)


## All choices, but for an adventurer only clothes made for them. Those of before belong to other people: wearing them would change who the farmer is.
func _wearable(look: Dictionary) -> Dictionary:
	var options: Dictionary = _catalog["avatar"].duplicate()
	if Hero.is_one(look):
		options["outfit"] = options["outfit"].filter(func(outfit: String) -> bool: return outfit == look["outfit"] or "outfit:" + outfit in _state["wardrobe"])
	if _in_shop:
		options["extra"] = options["extra"].filter(func(extra: String) -> bool: return not extra in ["mustache", "beard"] or extra == look["extra"])
	return options


## What the shop sells cheaper today. A tap tries it on.
func _deal_rows(page: VBoxContainer, look: Dictionary, on_change: Callable) -> void:
	var deals: Array = _state["deals"].keys()
	if Hero.is_one(look):
		deals = deals.filter(func(deal: String) -> bool: return deal.get_slice(":", 0) in ["hat", "extra"])
	page.add_child(_label("Today's deals. Tap to try them on." if deals else "No deals for you today. Look at the other pages,\nor come back tomorrow!", 19))
	for deal: String in deals:
		var part := deal.get_slice(":", 0)
		var choice := deal.get_slice(":", 1)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		var button := _choice("Deal_" + part, choice.capitalize() + {"print": " print"}.get(part, ""), null, func() -> void:
			look[part] = choice if look[part] != choice else (_state["avatar"][part] if _state["avatar"][part] != choice else _catalog["avatar"][part][0])
			on_change.call())
		button.custom_minimum_size = Vector2(190, 56)
		button.set_pressed_no_signal(look[part] == choice)
		row.add_child(button)
		var full: int = _catalog["wardrobePrices"][part][choice]
		row.add_child(_label("In your wardrobe" if deal in _state["wardrobe"] else "%d coins instead of %d" % [_state["deals"][deal], full], 19))
		page.add_child(row)


const LOOK_TABS := {
	"Face": ["body", "skin", "eyes", "freckles"], "Hair": ["style", "hair"], "Make-up": ["lips", "shadow", "blush", "lashes"],
	"Clothes": ["outfit", "print", "shirt", "pants"], "Shoes": ["shoes", "shoe_color"], "Extras": ["hat", "extra", "accent"],
}
## An adventurer has a face and a body with five choices for each part, and clothes of their own.
const HERO_TABS := {
	"Build": ["body", "build"], "Skin": ["skin"], "Face": ["face"], "Eyes": ["eye_shape", "eyes"], "Eyebrows": ["brows"], "Nose": ["nose"],
	"Chin": ["chin"], "Ears": ["ears"], "Hair": ["hairdo", "hair"], "Clothes": ["outfit"], "Extras": ["hat", "extra", "accent"],
}
## The Clothing Shop sells what one can wear. Faces, bodies and hair are chosen with Edit look.
const SHOP_TABS := {"Clothes": ["outfit", "print", "shirt", "pants"], "Shoes": ["shoes", "shoe_color"], "Hats": ["hat"], "Extras": ["extra", "accent"]}
const HERO_SHOP_TABS := {"Clothes": ["outfit"], "Hats": ["hat"], "Extras": ["extra", "accent"]}
const HAIR_NAMES := {"short": "Short", "crew": "Crew cut", "parted": "Side part", "swept": "Swept back", "spiky": "Spiky", "undercut": "Undercut", "topknot": "Man bun", "locks": "Dreadlocks",
	"halfup": "Half up", "twinbuns": "Twin buns", "sidebraid": "Side braid", "curls": "Long curls", "none": "No hair"}
const LOOK_NAMES := {"hairdo": "Hair", "eye_shape": "Shape", "brows": "Eyebrows", "style": "Hair", "hair": "Color", "shadow": "Eyes", "blush": "Cheeks", "shirt": "Top", "pants": "Bottom", "shoe_color": "Color", "extra": "Extra", "accent": "Color"}

## Hair for this body with a picture of each: the free ones first, then the premium ones with their price.
## What cannot be chosen yet, as when making a farmer, is shown with a lock.
func _hair_choices(page: VBoxContainer, look: Dictionary, options: Array, on_change: Callable) -> void:
	var styles: Array = _catalog["hairstyles"][look["body"]].duplicate()
	if not look["style"] in styles:
		styles.append(look["style"])  # from before men and women had their own
	var prices: Dictionary = _catalog["wardrobePrices"]["style"]
	var group := ButtonGroup.new()
	for premium: bool in [false, true]:
		var list := styles.filter(func(style: String) -> bool: return prices.has(style) == premium)
		var title := _label("", 19)
		title.name = "PremiumHair" if premium else "FreeHair"
		var worn: String = look["style"]
		title.text = ("Premium" if premium else "Free") + (": " + HAIR_NAMES.get(worn, worn.capitalize()) if worn in list else "")
		if premium:
			title.add_theme_color_override("font_color", Ui.ACCENT)
		page.add_child(title)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 5)
		page.add_child(line)
		for style: String in list:
			var button := _choice("style_%d" % _catalog["avatar"]["style"].find(style), "", group, func() -> void:
				look["style"] = style
				on_change.call())
			button.custom_minimum_size = Vector2(71, 90 if premium else 74)
			button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			button.tooltip_text = HAIR_NAMES.get(style, style.capitalize())
			button.set_pressed_no_signal(style == worn)
			button.disabled = not style in options
			var face := TextureRect.new()
			face.texture = load("res://art/hair_%s.png" % style)
			face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			face.mouse_filter = Control.MOUSE_FILTER_IGNORE
			face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
			face.modulate.a = 0.6 if button.disabled else 1.0
			button.add_child(face)
			if premium:
				face.offset_bottom = -21.0
				var price := _look_price("style", style)
				var tag := _label("Yours" if price == 0 and not _state.is_empty() else str(int(prices[style]) if price == 0 else price), 16)
				tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
				tag.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
				tag.offset_top = -23.0
				tag.offset_bottom = -2.0
				button.add_child(tag)
			line.add_child(button)
	if styles.any(func(style: String) -> bool: return not style in options):
		page.add_child(_label("You can buy premium hair with coins in the game.", 17))


## A farmer that turns under the finger, with everything about them that can be chosen. Choices go into `look`.
func _look_editor(box: VBoxContainer, look: Dictionary, options: Dictionary, buttons: Array, changed := Callable(), above: Control = null) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	box.add_child(row)
	var scene := SubViewport.new()
	scene.size = Vector2i(300, 480)
	scene.own_world_3d = true
	scene.msaa_3d = Viewport.MSAA_4X
	if Hero.is_one(look):
		Hero.light_up(scene)
	else:
		_light_up(scene)
	var lens := Camera3D.new()
	lens.fov = 28.0
	scene.add_child(lens)
	lens.make_current()
	var farmer := Avatar.new()
	farmer.name = "Farmer"
	farmer.chin_up = 0.0
	farmer.whole = true  # with every detail
	farmer.dress(look)
	farmer.rotation.y = 0.3
	scene.add_child(farmer)
	var picture := TextureRect.new()
	picture.name = "Preview"
	picture.texture = scene.get_texture()
	Ui.round_picture(picture, scene.size, 26.0, Color("#6cc7f5"), Color("#d8f3ff"))
	picture.mouse_filter = Control.MOUSE_FILTER_STOP
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			farmer.rotation.y += event.relative.x * 0.012)
	picture.add_child(scene)
	row.add_child(picture)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.custom_minimum_size.x = 612
	row.add_child(column)
	if above:
		column.add_child(above)
	var tabs := GridContainer.new()
	tabs.add_theme_constant_override("h_separation", 6)
	tabs.add_theme_constant_override("v_separation", 6)
	column.add_child(tabs)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	column.add_child(page)
	if not _in_shop and not above:
		column.add_child(_label("Some things cost less today at the Clothing Shop in town.", 17))
	var open := {"tab": "Today" if _in_shop else ("Build" if Hero.is_one(look) else "Face"), "hero": null}
	var last_hair := {}
	var last_hairdo := {}
	var tabs_for := func(hero: bool) -> Dictionary:
		return (HERO_SHOP_TABS if hero else SHOP_TABS) if _in_shop else HERO_TABS if hero else LOOK_TABS
	# The tabs of an adventurer are others than those of everyone else.
	var draw_tabs := func(again: Callable) -> void:
		var hero := Hero.is_one(look)
		if open["hero"] == hero:
			return
		open["hero"] = hero
		_clear(tabs)
		var all: Dictionary = tabs_for.call(hero)
		if open["tab"] != "Today" and not all.has(open["tab"]):
			open["tab"] = "Clothes"
		var tab_group := ButtonGroup.new()
		var ids: Array = (["Today"] if _in_shop else []) + all.keys()
		ids = ids.filter(func(id: String) -> bool: return id == "Today" or all[id].any(func(part: String) -> bool: return options[part].size() > 1))
		tabs.columns = 6 if hero and not _in_shop else ids.size()
		page.custom_minimum_size.y = 266 if hero else 322  # the same for every tab, so nothing jumps
		for id: String in ids:
			var tab := _choice("Look_" + id, id, tab_group, func() -> void:
				open["tab"] = id
				again.call(again))
			tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tab.custom_minimum_size.x = 0
			tab.add_theme_font_size_override("font_size", 17 if _in_shop or hero else 18)
			tab.set_pressed_no_signal(id == open["tab"])
			tabs.add_child(tab)
	var draw := func(again: Callable) -> void:
		draw_tabs.call(again)
		var full_length := [Vector3(0, 0.95, 4.2), 0.0]
		var view: Array = {"Today": full_length, "Clothes": full_length, "Build": full_length, "Shoes": [Vector3(0, 0.95, 1.9), -0.4], "Extras": [Vector3(0, 1.5, 2.2), 0.0], "Hats": [Vector3(0, 1.5, 2.2), 0.0]}.get(open["tab"], [Vector3(0, 1.45, 1.75), 0.0])
		if open["hero"] and open["tab"] in ["Face", "Eyes", "Eyebrows", "Nose", "Chin", "Ears"]:
			view = [Vector3(0, 1.47 if look["body"] == "man" else 1.43, 1.3), 0.0]
		lens.position = view[0]
		lens.rotation.x = view[1]
		_clear(page)
		if open["tab"] == "Today":
			_deal_rows(page, look, func() -> void:
				farmer.dress(look)
				changed.call())
			return
		for part: String in tabs_for.call(open["hero"])[open["tab"]]:
			var values: Array = options[part] if part != "skin" or not open["hero"] else Hero.SKINS
			if options[part].size() < 2 or part == "pants" and look["outfit"] == "dress":
				continue
			if part == "style":
				_hair_choices(page, look, options["style"], func() -> void:
					farmer.dress(look)
					again.call_deferred(again)
					if changed.is_valid():
						changed.call())
				continue
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 8)
			var title := _label(LOOK_NAMES.get(part, part.capitalize()), 19)
			title.custom_minimum_size.x = 82
			line.add_child(title)
			var choices := GridContainer.new()
			choices.columns = 4 if part == "outfit" else 5 if not options[part].back().begins_with("#") else 8
			choices.add_theme_constant_override("h_separation", 6)
			choices.add_theme_constant_override("v_separation", 6)
			line.add_child(choices)
			var group := ButtonGroup.new()
			for each: String in values:
				var i: int = options[part].find(each)
				var value := each
				var choose := func() -> void:
					if part == "body" and look["body"] != value:
						# Each body remembers its own hair.
						last_hair[look["body"]] = look["style"]
						look["style"] = last_hair.get(value, _catalog["hairstyles"][value][0])
						last_hairdo[look["body"]] = look["hairdo"]
						look["hairdo"] = last_hairdo.get(value, "1")
						if look["hair"] == Hero.OWN_HAIR[look["body"]]:
							look["hair"] = Hero.OWN_HAIR[value]
						if value == "woman" and look["extra"] in ["mustache", "beard"]:
							look["extra"] = "none"
					look[part] = value
					farmer.dress(look)
					if part == "outfit" or part == "body" and open["hero"]:
						again.call_deferred(again)
					if changed.is_valid():
						changed.call()
				var button := _swatch(value, group, choose) if value.begins_with("#") else _choice("Choice", Hero.NAMES[part][i] if Hero.NAMES.has(part) else value.capitalize(), group, choose)
				if part == "hairdo":
					button.text = ""
					button.tooltip_text = Hero.HAIR_NAMES[look["body"]][i]
					button.custom_minimum_size = Vector2(92, 104)
					var face := TextureRect.new()
					face.texture = load("res://art/heroes/hairdo_%s_%s.png" % [look["body"], value])
					face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					face.mouse_filter = Control.MOUSE_FILTER_IGNORE
					face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
					button.add_child(face)
				button.name = "%s_%d" % [part, i]
				button.set_pressed_no_signal(value == look[part])
				var price := _look_price(part, value)
				if price > 0:
					button.text = (button.text + "\n%d coins" % price).strip_edges() if not value.begins_with("#") else str(price)
					button.add_theme_font_size_override("font_size", 15 if not value.begins_with("#") else 18)
					button.add_theme_constant_override("outline_size", 5)
					button.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.02, 0.8))
				choices.add_child(button)
			page.add_child(line)
	draw.call(draw)
	var last := HBoxContainer.new()
	last.add_theme_constant_override("separation", 12)
	column.add_child(last)
	var surprise := _button("Surprise", "Surprise me", func() -> void:
		for part: String in options:
			look[part] = options[part].filter(func(choice: String) -> bool: return _look_price(part, choice) == 0).pick_random()
		look["style"] = _catalog["hairstyles"][look["body"]].filter(func(style: String) -> bool: return style in options["style"] and style != "none" and _look_price("style", style) == 0).pick_random()
		if look["body"] == "woman" and look["extra"] in ["mustache", "beard"]:
			look["extra"] = "none"
		farmer.dress(look)
		draw.call(draw)
		if changed.is_valid():
			changed.call(), BLUE)
	if _in_shop:
		surprise.free()
	else:
		buttons.push_front(surprise)
	for button: Button in buttons:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		last.add_child(button)


func open_market(tab := "crops") -> void:
	var box := _open_panel("Market")
	_redraw_modal = open_market.bind(tab)
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 12)
	for id: String in ["crops", "animals", "trees", "crafts"]:
		var button := _button("Tab_" + id, id.capitalize(), func() -> void: open_market.call_deferred(id), GREEN if id == tab else BROWN)
		button.custom_minimum_size = Vector2(196, 56)
		tabs.add_child(button)
	box.add_child(tabs)
	if tab == "crops":
		_crop_rows(box)
	elif tab == "animals":
		_animal_rows(box)
	elif tab == "trees":
		_tree_rows(box)
	else:
		var grid := _shop_grid()
		if int(_state["greenhouse"]["step"]) > 0:
			for plant: Dictionary in _catalog["greenhouse"]["plants"].values():
				_sell_part(_shop_card(grid, plant["produce"], _catalog["items"][plant["produce"]]["name"]), plant["produce"])
		for kind: String in _catalog["forest"]["kinds"]:
			var found: String = _catalog["forest"]["kinds"][kind]["item"]
			_sell_part(_shop_card(grid, found, _catalog["items"][found]["name"]), found)
		for item: String in _catalog["craft"]["recipes"]:
			_sell_part(_shop_card(grid, item, _catalog["items"][item]["name"]), item)
		_scrolled(box, grid, "Market_crafts", MARKET_ROOM)
	_closable(box)


func _tree_rows(box: VBoxContainer) -> void:
	var grid := _shop_grid()
	for kind: String in _catalog["trees"]:
		var tree: Dictionary = _catalog["trees"][kind]
		var card := _shop_card(grid, kind + "_tree", tree["name"], "%d hours • You have %d" % [int(tree["growSeconds"]) / 3600, owned(tree["sapling"])])
		_buy_part(card, tree["sapling"], [1])
		_sell_part(card, tree["produce"])
	_scrolled(box, grid, "Market_trees", MARKET_ROOM)
	for kind: String in Farm.DECOR_TREES:
		var card := _shop_card(grid, kind, _catalog["items"][kind]["name"], "Only for looks • You have %d" % owned(kind))
		var price := 0 if owned(kind) > 0 else int(_catalog["decor"][kind]["price"])
		var plant := _button("Plant_" + kind, "Plant it" if price == 0 else "Plant: %d coins" % price, func() -> void:
			close_modal()
			if _where == "farm":
				_start_building(kind)
			else:
				toast("Go home to your farm to plant it."), BLUE)
		plant.disabled = price > int(_state["coins"])
		card.add_child(_small(plant))
	box.add_child(_centered_line("Trees stay and give fruit again every few hours. You have %d of %d trees." % [_state["trees"].size(), int(_catalog["land"][int(_state["land"]) - 1]["trees"])]))


func ask_dig_up(tile: Vector2i, kind: String) -> void:
	var box := _open_panel("Dig up this %s?" % _catalog["trees"][kind]["name"].to_lower())
	box.add_child(_label("You get the sapling back, but it must grow from the start again.", 19))
	box.add_child(_button("DigUp", "Dig it up", func() -> void:
		close_modal()
		action_requested.emit("remove_tree", {"x": tile.x, "y": tile.y}), RED))
	box.add_child(_button("CutInstead", "Cut it down for wood", func() -> void: cut_picked.emit(tile), BROWN))
	box.add_child(_button("Back", "Leave it", close_modal, GREEN))


## thing: as Farm.thing_under says it. grown: whether it gives all its wood.
func ask_cut(thing: Dictionary, grown: bool) -> void:
	var rules: Dictionary = _catalog["cutting"]
	var kind: String = thing["kind"]
	var called: String = _catalog["trees"][kind]["name"] if thing["what"] == "tree" else _catalog["items"][kind]["name"]
	var wood := int(rules["wood"][kind]) if grown else int(rules["young"])
	var box := _open_panel("Cut down this %s?" % called.to_lower())
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	for icon: String in ["axe", "wood"]:
		row.add_child(_picture(icon, 72))
	row.add_child(_label("You get %d wood.\nThe market buys it for %d coins each." % [wood, int(_catalog["items"]["wood"]["sellPrice"])], 20))
	box.add_child(row)
	var order := {"x": thing["at"].x, "y": thing["at"].y}
	if thing["what"] == "wild":
		order["wild"] = kind
	var cut := _button("CutDown", "Cut it down: %d coins" % int(rules["price"]), func() -> void:
		close_modal()
		action_requested.emit("cut_tree", order), RED)
	cut.disabled = int(_state["coins"]) < int(rules["price"])
	box.add_child(cut)
	box.add_child(_button("Back", "Leave it", close_modal, GREEN))


func _animal_rows(box: VBoxContainer) -> void:
	var grid := _shop_grid()
	_buy_part(_shop_card(grid, "feed", "Animal feed", "For all • You have %d" % owned("feed")), "feed", [1, 10])
	for kind: String in _catalog["animals"]:
		var animal: Dictionary = _catalog["animals"][kind]
		var gift := not animal.has("buyPrice")
		var note := "%d of %d" % [_animals(kind).size(), places(kind)]
		if gift:
			note = "Our gift to you" if not _animals(kind).is_empty() else "A gift at level %d" % int(animal["level"])
		elif is_waiting(kind):
			note = "Find a place for it"
		elif not has_pen(kind):
			note = "Needs a home: %d" % int(_catalog["buildings"][kind]["price"])
		var card := _shop_card(grid, kind, animal["name"], note)
		if gift:
			card.add_child(_centered_line("Tap your llama to see it." if not _animals(kind).is_empty() else "It moves in with you."))
		else:
			card.add_child(_small(_buy_animal_button(kind, 0)))
		_sell_part(card, animal["produce"])
	_scrolled(box, grid, "Market_animals", MARKET_ROOM)


# Cards with something to buy or sell on them.

func _shop_grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	return grid


## Name, picture and a line about it. What it costs is put into the returned column.
func _shop_card(grid: Container, icon: String, title: String, note := "") -> VBoxContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Ui.card(5))
	var stack := VBoxContainer.new()
	stack.custom_minimum_size.x = 172
	stack.add_theme_constant_override("separation", 3)
	card.add_child(stack)
	var name := _centered_line(title)
	name.add_theme_font_override("font", Ui.font(700))
	name.add_theme_font_size_override("font_size", 20)
	stack.add_child(name)
	var picture := _picture(icon, 78)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(picture)
	if not note.is_empty():
		var line := _centered_line(note)
		line.add_theme_font_size_override("font_size", 16)
		line.add_theme_color_override("font_color", Ui.QUIET)
		stack.add_child(line)
	grid.add_child(card)
	return stack


func _small(button: Button) -> Button:
	button.custom_minimum_size = Vector2(0, 44)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 19)
	for state: String in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		var box: StyleBox = button.get_theme_stylebox(state).duplicate()
		box.content_margin_left = 8
		box.content_margin_right = 8
		button.add_theme_stylebox_override(state, box)
	if button.has_meta("picture"):
		button.set_meta("room", 0.0)
		Ui.icon(button, button.get_meta("picture"), 26.0)
	return button


func _shop_buttons(card: VBoxContainer, action: String, item: String, choices: Array, limit: int) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	var price := int(_catalog["items"][item]["buyPrice" if action == "buy" else "sellPrice"])
	for choice: Array in choices:
		var qty: int = choice[1]
		var button := _button("%s_%s_%s" % [action, choice[0], item], choice[2], func() -> void: action_requested.emit(action, {"item": item, "qty": qty}), Ui.ORANGE if action == "buy" else GREEN)
		if qty == 1:
			Ui.icon(button, load("res://art/coin.png"))
			button.text = ("+" if action == "sell" else "") + str(price)
		button.disabled = qty > limit
		row.add_child(_small(button))
	card.add_child(row)


## The price of one is on the button. Others say how many.
func _buy_part(card: VBoxContainer, item: String, counts: Array) -> void:
	_shop_buttons(card, "buy", item, counts.map(func(count: int) -> Array: return [str(count), count, "Buy %d" % count]), int(_state["coins"]) / int(_catalog["items"][item]["buyPrice"]))


func _sell_part(card: VBoxContainer, produce: String) -> void:
	var stock := owned(produce)
	var line := _centered_line("%s: %d" % [_catalog["items"][produce]["name"], stock] if stock > 0 else "Sells for %d" % int(_catalog["items"][produce]["sellPrice"]))
	line.add_theme_font_size_override("font_size", 16)
	line.add_theme_color_override("font_color", Ui.GOOD if stock > 0 else Ui.QUIET)
	card.add_child(line)
	if stock > 0:
		_shop_buttons(card, "sell", produce, [["1", 1, ""], ["all", clampi(stock, 1, 999), "Sell all"]], stock)


func _list() -> VBoxContainer:
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 7)
	return list


func has_pen(kind: String) -> bool:
	return not _catalog["buildings"].has(kind) or _state["layout"]["places"].get(kind) != null


## Bought, but without a place on the farm yet.
func is_waiting(kind: String) -> bool:
	return _state["layout"]["places"].has(kind) and _state["layout"]["places"][kind] == null


## How many more places a step of the barn gives than the first barn. Without a barn there are fewer.
func _barn_more(step: int) -> int:
	return int(_catalog["ranch"]["barn"][step - 1]["more"]) if step > 0 else -1


## How many animals of a kind fit, with the barn as it is.
func places(kind: String) -> int:
	var animal: Dictionary = _catalog["animals"][kind]
	return int(animal["max"]) + int(animal.get("perBarn", 0)) * _barn_more(int(_state["ranch"]["barn"]))


func _buy_animal_button(kind: String, width: int) -> Button:
	var animal: Dictionary = _catalog["animals"][kind]
	if not has_pen(kind):
		var ready := is_waiting(kind)
		var build := _button("pen_" + kind, "Place it" if ready else "Get one built", func() -> void:
			close_modal()
			_picked_building = kind
			plan_pressed.emit(kind if ready else "builder"), GREEN)
		build.custom_minimum_size.x = width
		return build
	var full := _animals(kind).size() >= places(kind)
	var button := _button("buy_" + kind, "Pen is full" if full else "Baby: %s" % _number(int(animal["buyPrice"])), func() -> void: action_requested.emit("buy_animal", {"kind": kind}), Ui.ORANGE)
	if not full:
		Ui.icon(button, load("res://art/coin.png"))
	button.custom_minimum_size.x = width
	button.disabled = full or int(_state["coins"]) < int(animal["buyPrice"])
	return button


func _row(box: Container, icon: String, text: String, width := 150) -> HBoxContainer:
	var row := _card(box, 4)
	row.add_theme_constant_override("separation", 12)
	row.add_child(_picture(icon, 58))
	var title := _label(text, 18)
	title.custom_minimum_size.x = width
	row.add_child(title)
	return row


func _animals(kind: String) -> Array:
	return _state["animals"].filter(func(a: Dictionary) -> bool: return a["kind"] == kind)


func open_animals(kind: String) -> void:
	if not has_pen(kind) or (_catalog["animals"][kind].has("gift") and _animals(kind).is_empty()):
		return
	var animal: Dictionary = _catalog["animals"][kind]
	var pet: Dictionary = _animals(kind)[0] if animal.has("gift") else {}
	var box := _open_panel(animal["plural"] if pet.is_empty() else pet["name"])
	_redraw_modal = open_animals.bind(kind)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 20)
	top.add_child(_picture(kind, 110))
	var status := _label("", 20)
	status.name = "Status"
	status.custom_minimum_size = Vector2(400, 116)
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(status)
	box.add_child(top)
	if not pet.is_empty():
		var naming := HBoxContainer.new()
		naming.add_theme_constant_override("separation", 12)
		var edit := LineEdit.new()
		edit.name = "PetName"
		edit.placeholder_text = "Give your llama a name"
		edit.max_length = 16
		edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		naming.add_child(edit)
		naming.add_child(_button("Rename", "Save name", func() -> void:
			action_requested.emit("rename", {"animalId": int(pet["id"]), "name": edit.text.strip_edges()}), BLUE))
		box.add_child(naming)
		var follows: bool = _state["petRules"]["llamaFollows"]
		box.add_child(_button("WalkLlama", "Stay at home" if follows else "Follow me", func() -> void: action_requested.emit("walk_llama", {"follow": not follows}), BLUE))
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	var collect := _button("Collect", "Collect", func() -> void: action_requested.emit("collect", {"kind": kind}), GREEN)
	var feed := _button("Feed", "Feed", func() -> void: action_requested.emit("feed", {"kind": kind}), GREEN)
	for button: Button in [collect, feed]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buttons.add_child(button)
	if animal.has("buyPrice"):
		buttons.add_child(_buy_animal_button(kind, 150))
	box.add_child(buttons)
	var heal := _button("Heal", "", func() -> void: action_requested.emit("heal", {"kind": kind}), BLUE)
	box.add_child(heal)
	if kind == "horse" and not _animals(kind).is_empty():
		box.add_child(_button("Stable", "Ride and groom", func() -> void:
			_groom_pick.clear()
			open_stable(), BLUE))
	if pet.is_empty() and not _animals(kind).is_empty():
		box.add_child(_button("Family", "Babies and colors", func() -> void:
			_pair.clear()
			open_family.call_deferred(kind), BLUE))
	_closable(box)
	_update_modal = func() -> void:
		var count := _count(kind)
		var medicine := owned(_catalog["vet"]["medicine"])
		heal.visible = count["sick"] > 0
		heal.disabled = medicine == 0
		heal.text = "Give medicine (you have %d)" % medicine if medicine > 0 else "No medicine. The Vet Clinic in town has some."
		var produce: String = _catalog["items"][animal["produce"]]["name"].to_lower()
		var lines := PackedStringArray()
		if not pet.is_empty():
			var days := int((clock.call() - pet["bornAt"]) / 86400000.0)
			lines.append("%s, %s" % [_stage(pet), "born today" if days == 0 else "%d day%s old" % [days, "" if days == 1 else "s"]])
		elif _animals(kind).is_empty():
			lines.append("No %s yet. Buy a baby for %s coins." % [animal["plural"].to_lower(), _number(int(animal["buyPrice"]))])
		if count["growing"] > 0:
			lines.append("%sGrown up in %s" % ["%d growing. " % count["growing"] if pet.is_empty() else "", duration(count["next_grown"])])
		if count["sick"] > 0:
			lines.append("%s ill. Better by itself in %s." % ["%d feels" % count["sick"] if count["sick"] == 1 else "%d feel" % count["sick"], duration(count["next_well"])])
		if count["hungry"] > 0:
			lines.append("%d hungry. You have %d feed." % [count["hungry"], owned("feed")])
		if count["busy"] > 0:
			lines.append("Next %s in %s" % [produce, duration(count["next_ready"])])
		if count["ready"] > 0:
			lines.append("%d %s ready!" % [count["ready"], produce])
		status.text = "\n".join(lines)
		collect.text = "Collect %d" % count["ready"] if count["ready"] > 0 else "Collect"
		collect.disabled = count["ready"] == 0
		feed.text = "Feed (%d feed)" % (count["hungry"] * int(animal["feed"])) if count["hungry"] > 0 else "Feed"
		feed.disabled = count["hungry"] == 0
	_update_modal.call()


## Every animal of a kind with its colors. Two picked ones can have a baby, one can get a name or a new family.
func open_family(kind: String) -> void:
	var animal: Dictionary = _catalog["animals"][kind]
	var rules: Dictionary = _catalog["nursery"]
	var all := _animals(kind)
	var box := _open_panel("%s: %d of %d" % [animal["plural"], all.size(), places(kind)])
	box.add_theme_constant_override("separation", 12)
	_redraw_modal = open_family.bind(kind)
	_pair = _pair.filter(func(id: int) -> bool: return all.any(func(a: Dictionary) -> bool: return int(a["id"]) == id))
	var grid := GridContainer.new()
	grid.columns = clampi(all.size(), 1, 6)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER | Control.SIZE_EXPAND
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	var portraits := {}
	var notes := {}
	var cards := {}
	var refresh := []
	for a: Dictionary in all:
		var id := int(a["id"])
		var card := Button.new()
		card.name = "Animal_%d" % id
		card.focus_mode = Control.FOCUS_NONE
		card.custom_minimum_size = Vector2(132, 164)
		card.pressed.connect(func() -> void:
			if id in _pair:
				_pair.erase(id)
			else:
				_pair.append(id)
				if _pair.size() > 2:
					_pair.pop_front()
			refresh[0].call())
		var stack := VBoxContainer.new()
		stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
		stack.add_theme_constant_override("separation", 0)
		stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var picture := TextureRect.new()
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.texture = _portrait_of(a, card, portraits)
		Ui.round_picture(picture, Vector2(122, 96), 14.0, Color("#a9e2fb"), Color("#a6da62"))
		stack.add_child(picture)
		var lines := [a["name"], fur_name(a), ""]
		for i in 3:
			var text := _label(lines[i], 15 if i == 0 else 13)
			text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			text.clip_text = true
			text.mouse_filter = Control.MOUSE_FILTER_IGNORE
			stack.add_child(text)
			if i == 2:
				notes[id] = text
		card.add_child(stack)
		cards[id] = card
		grid.add_child(card)
	_scrolled(box, grid, "Family_" + kind, 340.0)
	var hint := _centered_line("")
	box.add_child(hint)
	var row := HBoxContainer.new()
	row.custom_minimum_size.x = 620
	row.add_theme_constant_override("separation", 12)
	var edit := LineEdit.new()
	edit.name = "AnimalName"
	edit.max_length = 16
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(edit)
	var save := _button("NameAnimal", "Save name", func() -> void:
		action_requested.emit("rename", {"animalId": _pair[0], "name": edit.text.strip_edges()}), BLUE)
	var home := _button("Rehome", "Find it a new family", func() -> void: _ask_rehome.call_deferred(kind, _pair[0]), BROWN)
	row.add_child(save)
	row.add_child(home)
	box.add_child(row)
	var meals := int(animal["feed"]) * int(rules["feedTimes"])
	var breed := _button("Breed", "Have a baby (%d feed)" % meals, func() -> void:
		var pair := {"one": _pair[0], "other": _pair[1]}
		_pair.clear()
		close_modal()
		action_requested.emit("breed", pair), GREEN)
	box.add_child(breed)
	_closable(box)
	refresh.append(func() -> void:
		for id: int in cards:
			var style := Ui.card(4, Ui.PICKED if id in _pair else Ui.CARD, GREEN if id in _pair else Ui.CARD_EDGE)
			for state: String in ["normal", "hover", "pressed"]:
				cards[id].add_theme_stylebox_override(state, style)
		var one: Array = all.filter(func(a: Dictionary) -> bool: return _pair.size() == 1 and int(a["id"]) == _pair[0])
		row.visible = not one.is_empty()
		if row.visible:
			edit.text = one[0]["name"]
		_update_modal.call())
	_update_modal = func() -> void:
		for a: Dictionary in all:
			notes[int(a["id"])].text = _family_note(a)
		var picked := all.filter(func(a: Dictionary) -> bool: return int(a["id"]) in _pair)
		var problem := ""
		if all.size() >= places(kind):
			problem = "The pen is full. A bigger barn has more room." if int(_state["ranch"]["barn"]) < _catalog["ranch"]["barn"].size() else "The pen is full."
		elif picked.size() < 2:
			problem = "Pick two grown animals for a baby." if picked.is_empty() else "Pick one more for a baby."
		elif picked.any(func(a: Dictionary) -> bool: return not _family_note(a).is_empty()):
			problem = "Both must be grown, well and rested."
		elif owned("feed") < meals:
			problem = "You need %d feed. You have %d." % [meals, owned("feed")]
		breed.disabled = not problem.is_empty()
		hint.text = problem if problem else "The coat comes from one parent, the markings from the other." if kind != "horse" else "The foal gets the coat of one parent."
	refresh[0].call()


## Why an animal cannot have a baby now, or empty.
func _family_note(a: Dictionary) -> String:
	var now: float = clock.call()
	if now < a["grownAt"]:
		return "Grows: " + duration(a["grownAt"] - now)
	if is_sick(a):
		return "Feels ill"
	if now < a["restUntil"]:
		return "Rests: " + duration(a["restUntil"] - now)
	return ""


## The colors of an animal in words.
func fur_name(a: Dictionary) -> String:
	if a["kind"] == "llama":
		return "Llama"
	if a["kind"] == "horse":
		return _catalog["horses"]["coats"].filter(func(c: Dictionary) -> bool: return c["id"] == a["coat"])[0]["name"]
	var names: Array = Array(a["fur"].split(" ")).map(func(id: String) -> String:
		return _catalog["nursery"]["colors"].filter(func(c: Dictionary) -> bool: return c["id"] == id)[0]["name"])
	return names[0] if names[0] == names[1] else "%s and %s" % [names[0], names[1].to_lower()]


## A picture of one animal as it looks now. Animals that look the same share it.
func _portrait_of(a: Dictionary, holder: Node, made: Dictionary) -> Texture2D:
	var grown := clampf((clock.call() - a["bornAt"]) / (a["grownAt"] - a["bornAt"]), 0.0, 1.0)
	var key := "%s %s %.1f" % [a.get("fur"), a.get("coat"), grown]
	if not made.has(key):
		var scene := SubViewport.new()
		scene.size = Vector2i(122, 96)
		scene.own_world_3d = true
		_light_up(scene)
		var model := Critter.new()
		model.kind = a["kind"]
		model.info = a
		model.quiet = true
		model.process_mode = Node.PROCESS_MODE_DISABLED
		scene.add_child(model)
		var tall: float = Critter.HEIGHTS.get(a["kind"], 1.9) * lerpf(0.62, 1.0, grown)
		var lens := Camera3D.new()
		lens.fov = 26.0
		lens.position = Vector3(1.9, 1.5, 2.5) * tall * 0.72
		scene.add_child(lens)
		lens.look_at_from_position(lens.position, Vector3(0, tall * 0.5, 0))
		lens.make_current()
		model.ready.connect(func() -> void: model.refresh(clock.call(), ""))
		holder.add_child(scene)
		_take_picture(scene)
		made[key] = scene.get_texture()
	return made[key]


func _ask_rehome(kind: String, id: int) -> void:
	var animal: Dictionary = _catalog["animals"][kind]
	var one: Dictionary = _animals(kind).filter(func(a: Dictionary) -> bool: return int(a["id"]) == id)[0]
	var box := _open_panel("Say goodbye to %s?" % one["name"])
	box.add_child(_centered_line("A kind family in town will take care of it and gives you %s coins.\nIt cannot come back." % _number(floori(int(animal["buyPrice"]) * float(_catalog["nursery"]["rehome"])))))
	box.add_child(_button("KeepIt", "Keep it", func() -> void: open_family.call_deferred(kind), GREEN))
	box.add_child(_button("GiveIt", "Let it go", func() -> void:
		close_modal()
		action_requested.emit("rehome", {"animalId": id}), RED))


func _count(kind: String) -> Dictionary:
	var now: float = clock.call()
	var count := {"growing": 0, "hungry": 0, "busy": 0, "ready": 0, "sick": 0, "next_grown": INF, "next_ready": INF, "next_well": INF}
	for a: Dictionary in _animals(kind):
		if is_sick(a):
			count["sick"] += 1
			count["next_well"] = minf(count["next_well"], a["sickUntil"] - now)
		elif now < a["grownAt"]:
			count["growing"] += 1
			count["next_grown"] = minf(count["next_grown"], a["grownAt"] - now)
		elif a["readyAt"] == null:
			count["hungry"] += 1
		elif now < a["readyAt"]:
			count["busy"] += 1
			count["next_ready"] = minf(count["next_ready"], a["readyAt"] - now)
		else:
			count["ready"] += 1
	return count


func is_sick(a: Dictionary) -> bool:
	return a.get("sickUntil") != null and clock.call() < a["sickUntil"]


func _stage(a: Dictionary) -> String:
	var grown: float = (clock.call() - a["bornAt"]) / (a["grownAt"] - a["bornAt"])
	return "Adult" if grown >= 1.0 else "Young" if grown >= 0.5 else "Baby"


func duration(ms: float) -> String:
	var seconds := ceili(ms / 1000.0)
	if seconds >= 86400:
		return "%d d %d h" % [seconds / 86400, seconds % 86400 / 3600]
	if seconds >= 3600:
		return "%d h %d min" % [seconds / 3600, seconds % 3600 / 60]
	return "%d:%02d" % [seconds / 60, seconds % 60]


func _crop_rows(box: VBoxContainer) -> void:
	var grid := _shop_grid()
	for crop: String in _catalog["crops"]:
		var about: Dictionary = _catalog["crops"][crop]
		var minutes := int(about["growSeconds"]) / 60
		var time := "%d min" % minutes if minutes < 60 else "%s h" % String.num(minutes / 60.0, 1).trim_suffix(".0")
		var card := _shop_card(grid, crop, about["name"], "%s • Seeds: %d" % [time, owned(about["seed"])])
		_buy_part(card, about["seed"], [1, 5])
		_sell_part(card, about["produce"])
	_scrolled(box, grid, "Market_crops", MARKET_ROOM)


func is_building() -> bool:
	return not build_tool.is_empty()


## Whether a tap or a drag plows, paves or brings back the grass.
func is_laying() -> bool:
	return build_tool in LAID


## How many more tiles can be plowed, or be paths.
func ground_left(kind: String) -> int:
	var used := 0
	for other: String in _state["ground"]["kinds"]:
		if (other == "soil") == (kind == "soil"):
			used += _state["ground"]["kinds"][other].size() / 2
	return maxi(0, int(_state["ground"]["most"]["soil" if kind == "soil" else "paths"]) - used)


func open_build() -> void:
	if _where == "room":
		open_furniture()
		return
	if _where != "farm":
		toast("Go home to your farm to build.")
		return
	stop_building()
	var box := _open_panel("Edit farm")
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	box.add_child(grid)
	for kind: String in _state["layout"]["places"]:
		if is_waiting(kind):
			grid.add_child(_picture_button("Place_" + kind, kind if ResourceLoader.exists("res://art/%s.png" % kind) else "build", "Place your %s" % _catalog["buildings"][kind]["name"].to_lower(), func() -> void:
				close_modal()
				plan_pressed.emit(kind), Ui.GOLD))
	grid.add_child(_picture_button("EditFarm", "move", "Move anything on the farm", func() -> void:
		close_modal()
		_start_building("move"), Ui.GOLD))
	grid.add_child(_picture_button("CutTrees", "axe", "Cut down trees", func() -> void:
		close_modal()
		_start_building("cut")))
	grid.add_child(_picture_button("Plow", "ground_soil", "Plow and make paths, free", func() -> void:
		close_modal()
		_start_building("soil")))
	grid.add_child(_picture_button("Decorate", "decorate", "Decorate and plant trees", func() -> void:
		close_modal()
		_start_building()))
	grid.add_child(_picture_button("MoveThings", "farm", "Move or turn buildings", open_moving))
	grid.add_child(_picture_button("Builder", "build", "Buy buildings in town", func() -> void:
		close_modal()
		plan_pressed.emit("builder")))
	grid.add_child(_picture_button("EditHome", "armchair", "Edit home, inside", func() -> void:
		close_modal()
		edit_home_pressed.emit()))
	grid.add_child(_picture_button("GrowHouse", "town", "Make the house bigger", open_house))
	grid.add_child(_picture_button("PaintHouse", "paint", "Paint the house", open_paint))
	var places: Dictionary = _state["layout"]["places"]
	if places.has("barn") or _catalog["animals"].keys().any(func(kind: String) -> bool: return places.has(kind)):
		grid.add_child(_picture_button("Ranch", "fence", "Barn and fences", open_ranch))
	if places.get("greenhouse") != null:
		grid.add_child(_picture_button("Greenhouse", "rose", "Greenhouse", open_greenhouse))
	grid.add_child(_picture_button("MoreLand", "land", "Get more land", open_land))
	_closable(box)


## Everything on the farm that can get another place.
func open_moving() -> void:
	var box := _open_panel("What do you want to move or turn?")
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER | Control.SIZE_EXPAND
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for kind: String in _catalog["buildings"]:
		if _state["layout"]["places"].has(kind):
			var button := _button("Move_" + kind, _catalog["buildings"][kind]["name"], func() -> void:
				close_modal()
				plan_pressed.emit(kind), GREEN if is_waiting(kind) else BLUE)
			button.custom_minimum_size.x = 250
			grid.add_child(button)
	_scrolled(box, grid, "Moving", 400)
	box.add_child(_centered_line("Moving is free. For decorations and trees, press Decorate and plant trees."))
	_closable(box)


const EDIT := {"move": "Drag anything to another place: lamps, trees, fields and buildings.", "cut": "Tap a tree to cut it down. You get wood, which you can sell.", "remove": "Tap something to put it back in your bag."}  # what else a finger can do on the farm
const LAID := {"soil": "Plow", "dirt": "Dirt path", "stones": "Stone path", "bricks": "Brick path", "grass": "Grass"}  # what the ground can become
const BUILDING_GROUPS := {"Animal homes": ["chicken", "duck", "cow", "sheep", "goat", "bunny", "pig", "horse"], "Farm": ["barn", "greenhouse", "shed", "well", "windmill"], "Garden": ["sunflowers", "lavender", "tulips", "trophies", "hives", "pergola", "pond", "gazebo"]}
var _picked_building := "chicken"  # at the Construction Company


## The Construction Company: a list of buildings, and a picture of the one that is picked.
func open_builder() -> void:
	var box := _open_panel("Construction Company")
	_redraw_modal = open_builder
	var group: String = BUILDING_GROUPS.keys().filter(func(id: String) -> bool: return _picked_building in BUILDING_GROUPS[id])[0]
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 12)
	for id: String in BUILDING_GROUPS:
		var tab := _button("Group_" + BUILDING_GROUPS[id][0], id, func() -> void:
			_picked_building = BUILDING_GROUPS[id][0]
			open_builder.call_deferred(), GREEN if id == group else BROWN)
		tab.custom_minimum_size = Vector2(210, 46)
		tabs.add_child(tab)
	box.add_child(tabs)
	var sides := HBoxContainer.new()
	sides.add_theme_constant_override("separation", 20)
	box.add_child(sides)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	for kind: String in BUILDING_GROUPS[group]:
		var about: Dictionary = _catalog["buildings"][kind]
		var mine: bool = _state["layout"]["places"].has(kind)
		var button := _button("Pick_" + kind, "%s   %s" % [about["name"], "needs a place" if is_waiting(kind) else "yours" if mine else "%s coins" % _number(int(about["price"]))], func() -> void:
			_picked_building = kind
			open_builder.call_deferred(), GREEN if kind == _picked_building else BROWN)
		button.custom_minimum_size = Vector2(330, 46)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override("font_size", 18)
		list.add_child(button)
	sides.add_child(list)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	sides.add_child(right)
	var kind := _picked_building
	var about: Dictionary = _catalog["buildings"][kind]
	var model := Scenery.model(kind)
	model.scale = Vector3.ONE * minf(1.5, 5.6 / maxf(float(about["w"]), float(about["h"]) + (1.5 if kind in ["barn", "windmill", "greenhouse"] else 0.0)))
	_model_picture(right, Vector2i(480, 270), Vector3(0, 7.0, 11.2)).call(model)
	right.add_child(_centered_line("%s\nTakes %d x %d tiles." % [about["text"], int(about["w"]), int(about["h"])]))
	var price := int(about["price"])
	var wood := int(about.get("wood", 0))
	if is_waiting(kind):
		right.add_child(_button("PlaceIt", "Find a place for it", func() -> void:
			close_modal()
			plan_pressed.emit(kind), GREEN))
	elif _state["layout"]["places"].has(kind):
		right.add_child(_centered_line("It stands on your farm."))
	else:
		var missing := _missing(price, wood)
		var buy := _button("BuyBuilding", "Buy: %s coins%s" % [_number(price), ", %d wood" % wood if wood > 0 else ""], func() -> void: action_requested.emit("buy_building", {"kind": kind}), GREEN)
		buy.disabled = not missing.is_empty()
		right.add_child(buy)
		if buy.disabled:
			right.add_child(_centered_line("You need %s." % missing))
	_closable(box)


## A big moment: the llama is here.
func open_llama_came(level: int) -> void:
	var box := _open_panel("Level %d! A llama moves in!" % level)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	row.add_child(_picture("llama", 150))
	var words := _label("You are a real farmer now, and a baby llama\nwants to live with you. It follows you around.\n\nFeed it well, and it gives you wool when it is grown.", 20)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	box.add_child(row)
	box.add_child(_button("SayHello", "Give it a name", func() -> void: open_animals.call_deferred("llama"), GREEN))
	box.add_child(_button("Later", "Later", close_modal, BROWN))


## The words and buttons while the player looks for a place. kind: what it is for, or empty when that is over.
## first: a new farm, where there is nothing to go back to. fresh: it was just bought.
func show_planning(kind: String, first: bool, fresh: bool) -> void:
	planning = not kind.is_empty()
	_play.visible = not planning
	if _plan_layer:
		_plan_layer.queue_free()
		_plan_layer = null
	if not planning:
		return
	var called: String = _catalog["buildings"][kind]["name"].to_lower()
	_plan_layer = _layer()
	for side: String in ["offset_left", "offset_top", "offset_right", "offset_bottom"]:
		_plan_layer.set(side, _play.get(side))
	_root.add_child(_plan_layer)
	_root.move_child(_plan_layer, _play.get_index() + 1)
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", Ui.plate(34.0, 14.0))
	sheet.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 16)
	sheet.grow_horizontal = Control.GROW_DIRECTION_BOTH
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := "First, build your house. Where should it stand?" if first else "Where should your %s be?" % called
	for line: Array in [[title, 26], ["Drag the %s anywhere on your land, or tap a place. Green means it fits." % called, 18]]:
		var label := _label(line[0], line[1])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_child(label)
	sheet.add_child(words)
	_plan_layer.add_child(sheet)
	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 24)
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.add_theme_constant_override("separation", 12)
	if not first:
		bar.add_child(_button("PlanCancel", "Later" if fresh else "Leave it there", func() -> void: plan_pressed.emit("cancel"), BROWN))
	bar.add_child(_button("PlanTurn", "Turn", func() -> void: plan_pressed.emit("turn"), BLUE))
	bar.add_child(_button("PlanNext", "Build it here" if first or fresh else "Move it here", func() -> void: plan_pressed.emit("next"), GREEN))
	for button: Button in bar.get_children():
		button.custom_minimum_size.x = 210
	_plan_layer.add_child(bar)


func open_land() -> void:
	var box := _open_panel("Your land")
	var tiers: Array = _catalog["land"]
	var land := int(_state["land"])
	var now: Dictionary = tiers[land - 1]
	var steps := HBoxContainer.new()
	steps.alignment = BoxContainer.ALIGNMENT_CENTER
	steps.add_theme_constant_override("separation", 10)
	for i in tiers.size():
		var step := ColorRect.new()
		step.custom_minimum_size = Vector2(26 + i * 6, 14 + i * 8)
		step.size_flags_vertical = Control.SIZE_SHRINK_END
		step.color = GREEN if i < land else Color("#e3c998")
		steps.add_child(step)
	box.add_child(steps)
	box.add_child(_label("Land %d of %d: %d x %d tiles, up to %d plowed and %d fruit trees." % [land, tiers.size(), int(now["w"]), int(now["h"]), int(_state["ground"]["most"]["soil"]), int(now["trees"])], 20))
	if land < tiers.size():
		var next: Dictionary = tiers[land]
		var price := int(next["price"])
		box.add_child(_label("Next: %d x %d tiles, up to %d plowed and %d fruit trees.\nEverything on your farm stays where it is." % [int(next["w"]), int(next["h"]), int(next["soil"]), int(next["trees"])], 20))
		var buy := _button("BuyLand", "Buy for %s coins" % _number(price), func() -> void:
			close_modal()
			action_requested.emit("expand_land", {"land": land + 1}), GREEN)
		buy.disabled = int(_state["coins"]) < price
		if buy.disabled:
			buy.text = "%s coins. You need %s more." % [_number(price), _number(price - int(_state["coins"]))]
		box.add_child(buy)
	else:
		box.add_child(_label("All the land here is yours. Well done!", 20))
	_closable(box)


func _start_building(tool := "") -> void:
	build_tool = _catalog["decor"].keys()[0] if tool.is_empty() else tool
	if tool in EDIT or _catalog["decor"].has(tool):
		seed_crop = ""
		sapling = ""
		fertilizing = false
		_show_building(true)
		toast(EDIT.get(tool, "Tap your land to put it there."), 3.5)
		return
	seed_crop = ""
	sapling = ""
	fertilizing = false
	_show_building(true)
	toast("Pick something below, then tap your land." if tool.is_empty() else "Plowing is free: drag over the ground. You can plow %d more tiles." % ground_left("soil") if ground_left("soil") > 0 else "You plowed all you can on this land. Get more land to plow more.", 3.5)


func stop_building() -> void:
	if is_building():
		build_tool = ""
		_show_building(false)


func _show_building(on: bool) -> void:
	_tray(_build_bar).visible = on
	_show_buttons()
	_draw_hotbar()
	_draw_build_bar()
	seed_changed.emit()


func _draw_build_bar() -> void:
	if not is_building() or _held(_build_bar, _draw_build_bar):
		return
	_clear(_build_bar)
	if not build_tool in EDIT and not is_laying() and not _catalog["decor"][build_tool].has("price") and owned(build_tool) == 0:
		build_tool = _catalog["decor"].keys()[0]
	for kind: String in ["move"] if is_laying() else EDIT.keys():
		var tile := _bar_tile("Build_" + kind, {"cut": "axe"}.get(kind, kind), build_tool == kind, str(int(_catalog["cutting"]["price"])) if kind == "cut" else "")
		tile.pressed.connect(func() -> void:
			build_tool = kind
			toast(EDIT[kind], 3.0)
			_show_building.call_deferred(true))
		_build_bar.add_child(tile)
	if not is_laying():
		var plow := _bar_tile("Build_plow", "ground_soil", false, "")
		plow.pressed.connect(func() -> void: _start_building.call_deferred("soil"))
		_build_bar.add_child(plow)
	# The tools for the ground have a bar of their own.
	for kind: String in LAID if is_laying() else {}:
		var left := ground_left(kind) if kind != "grass" else 0
		var tile := _bar_tile("Build_" + kind, "ground_" + kind, build_tool == kind, str(left) if kind != "grass" else "")
		tile.pressed.connect(func() -> void:
			build_tool = kind
			toast({"soil": "Drag to plow. %d more tiles on this land." % left, "grass": "Drag to turn soil or a path back into grass."}.get(kind, "%s: drag to draw it. %d more tiles on this land." % [LAID[kind], left]))
			_draw_build_bar.call_deferred())
		_build_bar.add_child(tile)
	var kinds: Array = [] if is_laying() else Farm.DECOR_TREES.keys()
	for kind: String in [] if is_laying() else _catalog["decor"]:
		if not kind in kinds:
			kinds.append(kind)
	for kind: String in kinds:
		var stock := owned(kind)
		if stock == 0 and not _catalog["decor"][kind].has("price"):
			continue  # made with Craft first
		var price := 0 if stock > 0 else int(_catalog["decor"][kind]["price"])
		var tile := _bar_tile("Build_" + kind, kind, build_tool == kind, "x%d" % stock if stock > 0 else str(price) if price > 0 else "")
		tile.modulate.a = 1.0 if price <= int(_state["coins"]) else 0.45
		tile.pressed.connect(func() -> void:
			build_tool = kind
			toast("%s, %s" % [_catalog["items"][kind]["name"], "from your bag" if stock > 0 else "%d coins each" % price])
			_draw_build_bar.call_deferred())
		_build_bar.add_child(tile)
	_fit_bar(_build_bar)


func _centered(text: String) -> Label:
	var label := _label(text, 20)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


## Adds a picture of a house. Call what it returns with a look to draw it.
func _house_picture(box: Container, pixels: Vector2i, tier: int) -> Callable:
	var show_model := _model_picture(box, pixels, Vector3(0, 7.2, 11.5) * [1.0, 1.1, 1.3, 1.42][tier - 1] + Vector3(0, Scenery.STOREYS[tier - 1] * 0.4, 0))
	return func(look: Dictionary) -> void: show_model.call(Scenery.house_model(Color(look["roof"]), Color(look["walls"]), tier))


## Adds a picture of something built. Call what it returns with a model to draw it.
func _model_picture(box: Container, pixels: Vector2i, from: Vector3) -> Callable:
	var scene := SubViewport.new()
	scene.size = pixels
	scene.own_world_3d = true
	_light_up(scene)
	var lens := Camera3D.new()
	lens.fov = 30.0
	lens.position = from
	lens.rotation.x = -0.46
	scene.add_child(lens)
	lens.make_current()
	box.add_child(scene)
	var picture := TextureRect.new()
	picture.texture = scene.get_texture()
	Ui.round_picture(picture, pixels, 22.0, Color("#a9e2fb"), Color("#9fd65a"))
	box.add_child(picture)
	var model := [null]
	return func(fresh: Node3D) -> void:
		if model[0]:
			model[0].queue_free()
		model[0] = fresh
		scene.add_child(model[0])
		_take_picture(scene)


## The barn and the fences side by side, each with its next step.
func open_ranch() -> void:
	stop_building()
	var box := _open_panel("Barn and fences" if int(_state["ranch"]["barn"]) > 0 else "Fences")
	_redraw_modal = open_ranch
	var sides := HBoxContainer.new()
	sides.add_theme_constant_override("separation", 18)
	box.add_child(sides)
	for what: String in ["barn", "fence"] if int(_state["ranch"]["barn"]) > 0 else ["fence"]:
		var steps: Array = _catalog["ranch"][what]
		var now := int(_state["ranch"][what])
		var best := now == steps.size()
		var shown := now if best else now + 1
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 10)
		sides.add_child(column)
		if what == "barn":
			_model_picture(column, Vector2i(420, 260), Vector3(0, 9.6, 15.5) + Vector3(0, Scenery.LOFTS[shown - 1] * 0.8, 0)).call(Scenery.barn_model(shown))
		else:
			var kit := MeshKit.new()
			Scenery.fence(kit, Vector2(-2.4, -0.9), Vector2(2.4, -0.9), 0.7, shown)
			Scenery.fence(kit, Vector2(2.4, -0.9), Vector2(2.4, 1.6), 0.7, shown)
			_model_picture(column, Vector2i(420, 260), Vector3(0, 4.2, 7.6)).call(kit.node())
		column.add_child(_centered_line("Now: %s. Next: %s." % [steps[now - 1]["name"], steps[now]["name"]] if not best else steps[now - 1]["name"]))
		var good: String
		if what == "barn":
			good = "Room for %d more chickens and %d more of each other animal" % [(_barn_more(shown) + 1) * int(_catalog["animals"]["chicken"]["perBarn"]), _barn_more(shown) + 1]
		else:
			good = "Animals feel ill %d%% less often" % roundi(100.0 * (1.0 - float(steps[shown - 1]["ill"])))
		column.add_child(_centered_line(good + (" than without a barn." if what == "barn" else " than at first.")))
		if best:
			column.add_child(_centered_line("The best there is. Well done!"))
			continue
		var next: Dictionary = steps[now]
		var missing := _missing(int(next["price"]), int(next["wood"]))
		var buy := _button("Improve_" + what, "%s: %s coins, %d wood" % [next["name"], _number(int(next["price"])), int(next["wood"])], func() -> void:
			close_modal()
			action_requested.emit("improve", {"what": what, "step": now + 1}), GREEN)
		buy.disabled = not missing.is_empty()
		column.add_child(buy)
		if buy.disabled:
			column.add_child(_centered_line("You need %s." % missing))
	_closable(box)


## The greenhouse with its next step.
func open_greenhouse() -> void:
	stop_building()
	var steps: Array = _catalog["greenhouse"]["steps"]
	var now := int(_state["greenhouse"]["step"])
	var best := now == steps.size()
	var box := _open_panel("Greenhouse")
	_redraw_modal = open_greenhouse
	var inside := GlassRoom.new()
	inside.build(_catalog, mini(now + 1, steps.size()))
	var names: Array = _catalog["greenhouse"]["plants"].keys()
	inside.show_pots(range(int(steps[mini(now, steps.size() - 1)]["pots"])).map(func(pot: int) -> Dictionary: return {"pot": pot, "plant": names[(pot + pot / 6) % names.size()], "plantedAt": 0.0, "readyAt": 1.0}), 1.0)
	var deep := float(inside.exit.position.y)
	var away := 9.0 + deep * 0.9
	_model_picture(box, Vector2i(620, 300), Vector3(inside.middle().x, 1.2 + 0.444 * away, deep / 2.0 + 0.896 * away)).call(inside)
	if best:
		box.add_child(_centered_line("%s: %d pots. The best there is. Well done!" % [steps[now - 1]["name"], int(steps[now - 1]["pots"])]))
	else:
		var next: Dictionary = steps[now]
		box.add_child(_centered_line("Now: %d pots. Next: %d pots." % [int(steps[now - 1]["pots"]), int(next["pots"])]))
		var missing := _missing(int(next["price"]), int(next["wood"]))
		var buy := _button("GrowGreenhouse", "%s: %s coins, %d wood" % [next["name"], _number(int(next["price"])), int(next["wood"])], func() -> void:
			close_modal()
			action_requested.emit("grow_greenhouse", {"step": now + 1}), GREEN)
		buy.disabled = not missing.is_empty()
		box.add_child(buy)
		if buy.disabled:
			box.add_child(_centered_line("You need %s." % missing))
	_closable(box)


## What to plant in an empty pot. empty: all pots without a plant.
func open_pot(pot: int, empty: Array) -> void:
	var box := _open_panel("What will grow here?")
	_redraw_modal = open_pot.bind(pot, empty)
	var coins := int(_state["coins"])
	for id: String in _catalog["greenhouse"]["plants"]:
		var plant: Dictionary = _catalog["greenhouse"]["plants"][id]
		var price := int(plant["price"])
		var item: Dictionary = _catalog["items"][plant["produce"]]
		var row := _card(box)
		row.add_child(_picture(plant["produce"], 64))
		var text := _label("%s: ripe in %d hours\nGives %d, sold for %d coins each" % [plant["name"], int(plant["growSeconds"]) / 3600, int(plant["yield"]), int(item["sellPrice"])], 17)
		text.custom_minimum_size.x = 330
		row.add_child(text)
		var one := _button("Pot_" + id, "This pot\n%d coins" % price, func() -> void:
			close_modal()
			action_requested.emit("fill_pots", {"plant": id, "pots": [pot]}), GREEN)
		one.disabled = coins < price
		row.add_child(one)
		var many := mini(empty.size(), coins / price)
		if many > 1:
			row.add_child(_button("Pots_" + id, "%d pots\n%d coins" % [many, many * price], func() -> void:
				close_modal()
				var others := empty.filter(func(n: int) -> bool: return n != pot)
				action_requested.emit("fill_pots", {"plant": id, "pots": [pot] + others.slice(0, many - 1)}), BLUE))
	if int(_state["greenhouse"]["step"]) < _catalog["greenhouse"]["steps"].size():
		box.add_child(_button("MorePots", "Get more pots", open_greenhouse, BLUE))
	_closable(box)


## What the player still lacks to pay this, in words.
func _missing(price: int, wood: int) -> String:
	var parts := PackedStringArray()
	if int(_state["coins"]) < price:
		parts.append("%s more coins" % _number(price - int(_state["coins"])))
	if owned("wood") < wood:
		parts.append("%d more wood" % (wood - owned("wood")))
	return " and ".join(parts)


## The next size of the house: how it looks, what it costs and how long the builders need.
func open_house() -> void:
	stop_building()
	var box := _open_panel("Your house")
	var look: Dictionary = _state["house"]
	var tier := int(look["tier"])
	var tiers: Array = _catalog["house"]["tiers"]
	var pictures := HBoxContainer.new()
	pictures.alignment = BoxContainer.ALIGNMENT_CENTER
	pictures.add_theme_constant_override("separation", 16)
	box.add_child(pictures)
	for size: int in [tier, tier + 1]:
		if size > tiers.size():
			continue
		var column := VBoxContainer.new()
		pictures.add_child(column)
		_house_picture(column, Vector2i(380, 250), size).call(look)
		column.add_child(_label("%s: %s" % ["Now" if size == tier else "Next", tiers[size - 1]["name"]], 20))
	if tier == tiers.size():
		box.add_child(_label("No house in town is bigger. Well done!", 20))
	elif look["doneAt"] != null:
		var left: float = look["doneAt"] - clock.call()
		box.add_child(_label("The builders are at work. Ready in %s.\nYou can still use your house." % duration(maxf(left, 1000.0)), 20))
	else:
		var next: Dictionary = tiers[tier]
		var room: Dictionary = _catalog["room"]
		box.add_child(_label("Inside: %d x %d tiles. A good sleep gives +%d energy.\nThe builders need %s. Your furniture stays where it is." % [
				int(room["w"]) + int(room["perTier"]["w"]) * tier, int(room["h"]) + int(room["perTier"]["h"]) * tier,
				int(room["sleep"]["energy"]) + int(next["moreSleep"]), _minutes(int(next["minutes"]))], 20))
		var price := int(next["price"])
		var wood := int(next["wood"])
		var build := _button("BuildHouse", "Build for %s coins and %d wood" % [_number(price), wood], func() -> void:
			close_modal()
			action_requested.emit("grow_house", {"tier": tier + 1}), GREEN)
		var missing := _missing(price, wood)
		if not missing.is_empty():
			build.disabled = true
			build.text = "%s coins and %d wood. You need %s." % [_number(price), wood, missing]
		box.add_child(build)
	_closable(box)


func _minutes(count: int) -> String:
	return "%d minutes" % count if count < 60 else "1 hour" if count == 60 else "%d hours" % (count / 60)


func open_paint() -> void:
	stop_building()
	var box := _open_panel("Paint the house")
	var look: Dictionary = _state["house"].duplicate()
	var price := int(_catalog["house"]["paintPrice"])
	var show_look := _house_picture(box, Vector2i(560, 280), int(look["tier"]))
	show_look.call(look)
	var paint := _button("Paint", "", func() -> void:
		close_modal()
		action_requested.emit("paint_house", look), GREEN)
	var refresh := func() -> void:
		var same: bool = look == _state["house"]
		paint.disabled = same or int(_state["coins"]) < price
		paint.text = "Pick a new color" if same else "Paint for %d coins" % price
	for part: String in ["roof", "walls"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var title := _label(part.capitalize())
		title.custom_minimum_size.x = 80
		row.add_child(title)
		var group := ButtonGroup.new()
		for hex: String in _catalog["house"][part]:
			var swatch := _swatch(hex, group, func() -> void:
				look[part] = hex
				show_look.call(look)
				refresh.call())
			swatch.name = "%s_%d" % [part, group.get_buttons().size() - 1]
			swatch.set_pressed_no_signal(hex == look[part])
			row.add_child(swatch)
		box.add_child(row)
	refresh.call()
	box.add_child(paint)
	_closable(box)


func reward_text(reward: Dictionary) -> String:
	var parts := PackedStringArray()
	if reward.get("coins", 0) > 0:
		parts.append("+%d coins" % reward["coins"])
	if reward.get("stars", 0) > 0:
		parts.append("+%d stars" % reward["stars"])
	var items: Dictionary = reward.get("items", {})
	for item: String in items:
		parts.append("+%d %s" % [items[item], _catalog["items"][item]["name"].to_lower()])
	return ", ".join(parts)


func _quest(list: String, id: String) -> Dictionary:
	for quest: Dictionary in _catalog["quests"][list]:
		if quest["id"] == id:
			return quest
	return {}


func open_quests() -> void:
	var box := _open_panel("Quests")
	_redraw_modal = open_quests
	var quests: Dictionary = _state["quests"]
	if quests["guide"] != null:
		var guide := _quest("guide", quests["guide"]["id"])
		box.add_child(_label("First steps, %d of %d" % [int(quests["guide"]["step"]) + 1, _catalog["quests"]["guide"].size()], 18))
		_quest_row(box, guide, int(quests["guide"]["amount"]), false)
	if quests["daily"] == null:
		var opener := _quest("guide", _catalog["quests"]["dailyAfter"])
		box.add_child(_label("Daily quests open after \"%s\"." % opener["text"], 18))
	else:
		var heading := _label("", 18)
		box.add_child(heading)
		for entry: Dictionary in quests["daily"]:
			_quest_row(box, _quest("daily", entry["id"]), int(entry["amount"]), entry["done"])
		_update_modal = func() -> void:
			var left: float = quests["nextDayAt"] - clock.call()
			heading.text = "Today's quests. New ones in %s" % duration(left) if left > 0.0 else "New quests are ready. Play a little to see them."
		_update_modal.call()
	var more := HBoxContainer.new()
	more.add_theme_constant_override("separation", 12)
	for button: Button in [_button("Orders", "Deliveries for the town", func() -> void: open_orders.call_deferred(), BLUE), _button("Collection", "Collection and titles", func() -> void: open_collection.call_deferred(), BLUE)]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		more.add_child(button)
	box.add_child(more)
	var next: Variant = _state["festival"]["next"]
	if _state["festival"]["now"] == null and next != null:
		box.add_child(_centered_line("Next festival in town: %s, in %s." % [festival(next["id"])["name"], duration(next["startsAt"] - clock.call())]))
	_closable(box)


## Everything the player ever grew, caught, found or made. The last two tabs are goals and titles.
func open_collection(tab := "crops") -> void:
	var box := _open_panel("My collection")
	box.add_theme_constant_override("separation", 12)
	_redraw_modal = open_collection.bind(tab)
	box.custom_minimum_size.x = 850
	var album: Dictionary = _state["album"]
	var about: Dictionary = _catalog["album"]
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 8)
	for page: Dictionary in about["pages"] + [{"id": "goals"}, {"id": "titles"}]:
		var id: String = page["id"]
		var button := _button("Page_" + id, "", func() -> void: open_collection.call_deferred(id), GREEN if id == tab else BROWN)
		button.custom_minimum_size = Vector2(88, 62)
		var picture := _picture(ALBUM_ICONS[id], 50)
		picture.position = Vector2(19, 6)
		button.add_child(picture)
		tabs.add_child(button)
	box.add_child(tabs)
	if tab == "goals":
		box.add_child(_centered_line("These count for as long as you play."))
		var list := _list()
		for goal: Dictionary in about["goals"]:
			var amount := int(album["deeds"].get(goal["event"], 0))
			var left: Array = goal["levels"].filter(func(l: Dictionary) -> bool: return amount < int(l["qty"]))
			var level: Dictionary = goal["levels"][-1] if left.is_empty() else left[0]
			_quest_row(list, {"text": goal["text"], "tip": "Title: %s" % level["title"], "qty": level["qty"], "reward": {"coins": int(level["coins"])}}, mini(amount, int(level["qty"])), left.is_empty())
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_scrolled(box, list, "Album_goals", 356.0)
	elif tab == "titles":
		_title_choice(box, album)
	else:
		var page: Dictionary = about["pages"].filter(func(p: Dictionary) -> bool: return p["id"] == tab)[0]
		var have: int = page["items"].filter(func(item: String) -> bool: return album["items"].has(item)).size()
		var heading := _centered_line("%s: %d of %d" % [page["name"], have, page["items"].size()])
		heading.add_theme_color_override("font_color", Ui.ACCENT)
		box.add_child(heading)
		var grid := GridContainer.new()
		grid.columns = 7
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		for item: String in page["items"]:
			_album_tile(grid, item, int(album["items"].get(item, 0)))
		_scrolled(box, grid, "Album_" + tab, 300.0).custom_minimum_size.x = 850
		box.add_child(_centered_line("This page is full. Well done, %s!" % page["title"] if have == page["items"].size() else "Fill the page for %d coins and the title %s." % [int(page["coins"]), page["title"]]))
	_closable(box)


## What is still missing is shown in the dark.
func _album_tile(grid: GridContainer, item: String, count: int) -> void:
	var cell := PanelContainer.new()
	cell.add_theme_stylebox_override("panel", Ui.card(6) if count > 0 else Ui.card(6, Ui.EMPTY))
	var stack := VBoxContainer.new()
	stack.custom_minimum_size.x = 100
	stack.add_theme_constant_override("separation", 0)
	var picture := _picture(item, 66)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	picture.modulate = Color.WHITE if count > 0 else Color(0.36, 0.24, 0.13, 0.4)
	stack.add_child(picture)
	var hint: String = _catalog["fishing"]["fish"].get(item, {}).get("hint", "")
	for line: String in [_catalog["items"][item]["name"], "x%s" % _number(count) if count > 0 else hint if hint else "Not yet"]:
		var text := _label(line, 14)
		text.custom_minimum_size.x = 100
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.size_flags_vertical = Control.SIZE_EXPAND_FILL
		if count == 0:
			text.modulate = Color(1, 1, 1, 0.75)
		stack.add_child(text)
	cell.add_child(stack)
	grid.add_child(cell)


## The title that other players see under the name.
func _title_choice(box: VBoxContainer, album: Dictionary) -> void:
	if album["titles"].is_empty():
		box.add_child(_centered_line("No titles yet. Reach a goal or fill a page to earn one."))
		return
	box.add_child(_centered_line("Pick a title. Other players see it under your name in town."))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for id: Variant in [null] + album["titles"]:
		var worn: bool = album["worn"] == id
		var button := _button("Title_" + (str(id).replace(":", "_") if id != null else "none"), ("Wearing: " if worn else "") + (title_name(id) if id != null else "no title" if worn else "No title"), func() -> void:
			if not worn:
				action_requested.emit("wear_title", {"title": id}), GREEN if worn else BROWN)
		button.custom_minimum_size = Vector2(276, 52)
		grid.add_child(button)
	_scrolled(box, grid, "Album_titles", 356.0)


func title_name(id: String) -> String:
	var about: Dictionary = _catalog["album"]
	var parts := id.split(":")
	if id == "full":
		return about["full"]["title"]
	if parts[0] == "page":
		return about["pages"].filter(func(p: Dictionary) -> bool: return p["id"] == parts[1])[0]["title"]
	return about["goals"].filter(func(g: Dictionary) -> bool: return g["event"] == parts[0])[0]["levels"][int(parts[1]) - 1]["title"]


## A small card above the seeds when something is the first of its kind. It never catches a tap.
func show_found(items: Array) -> void:
	if items.is_empty():
		return
	if is_instance_valid(_found):
		_found.free()
	_found = PanelContainer.new()
	_found.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_found.add_theme_stylebox_override("panel", Ui.plate(24.0, 10.0))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	for item: String in items.slice(0, 4):
		row.add_child(_picture(item, 56))
	var names := items.map(func(item: String) -> String: return _catalog["items"][item]["name"])
	var text := _label("New in your collection!\n%s" % (", ".join(names) if items.size() < 4 else "%d things" % items.size()), 18)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(text)
	_found.add_child(row)
	_found.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_found.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_found.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_found.offset_bottom = -124
	_root.add_child(_found)
	var tween := _found.create_tween()
	tween.tween_property(_found, "modulate:a", 1.0, 0.2).from(0.0)
	tween.tween_interval(3.0)
	tween.tween_property(_found, "modulate:a", 0.0, 0.4)
	tween.tween_callback(_found.queue_free)


func _quest_row(box: VBoxContainer, quest: Dictionary, amount: int, done: bool) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Ui.card(10, Ui.PICKED if done else Ui.CARD, GREEN if done else Ui.CARD_EDGE))
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 560
	card.add_child(column)
	var top := HBoxContainer.new()
	var title := _label(quest["text"], 21)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var reward := _label("Done!" if done else reward_text(quest["reward"]), 18)
	reward.add_theme_color_override("font_color", Ui.GOOD if done else Ui.ACCENT)
	top.add_child(reward)
	column.add_child(top)
	if quest.has("tip"):
		column.add_child(_label(quest["tip"], 16))
	var bar := ProgressBar.new()
	bar.max_value = quest["qty"]
	bar.value = amount
	bar.show_percentage = false
	bar.custom_minimum_size.y = 24
	var count := _label("%d / %d" % [amount, quest["qty"]], 16)
	count.set_anchors_preset(Control.PRESET_FULL_RECT)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(count)
	column.add_child(bar)
	box.add_child(card)


func festival(id: String) -> Dictionary:
	for each: Dictionary in _catalog["festivals"]["list"]:
		if each["id"] == id:
			return each
	return {}


func _draw_festival() -> void:
	var now: Variant = _state["festival"]["now"]
	_festival.visible = now != null
	if now != null:
		var about := festival(now["id"])
		var opened := _gift_opened()
		_festival.text = about["name"] if opened else "Open gift"
		_festival.icon = load("res://art/%s.png" % (about["icon"] if opened else "gift"))


## A new gift waits after midnight, also while the game stays open.
func _gift_opened() -> bool:
	return _state["festival"]["now"]["giftOpened"] and clock.call() < _state["quests"]["nextDayAt"]


## Today's gift and tasks on the left, what stars can buy on the right.
func open_festival() -> void:
	var now: Variant = _state["festival"]["now"]
	if now == null:
		close_modal()
		return
	stop_building()
	var about := festival(now["id"])
	var stars := int(_state["festival"]["stars"])
	var box := _open_panel(about["name"])
	_redraw_modal = open_festival
	var purse := HBoxContainer.new()
	purse.alignment = BoxContainer.ALIGNMENT_CENTER
	purse.add_theme_constant_override("separation", 8)
	purse.add_child(_picture("star", 34))
	purse.add_child(_label("You have %d stars" % stars, 20))
	var ends := _label("", 18)
	purse.add_child(ends)
	_update_modal = func() -> void: ends.text = "   Ends in %s" % duration(maxf(now["endsAt"] - clock.call(), 0.0))
	_update_modal.call()
	box.add_child(purse)
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", 14)
	box.add_child(halves)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	halves.add_child(left)
	var gift := _card(left)
	gift.add_child(_picture("gift", 56))
	var rules: Dictionary = _catalog["festivals"]
	if _gift_opened():
		var line := _label("You opened today's gift. There is a new one tomorrow.", 18)
		line.custom_minimum_size = Vector2(480, 56)
		line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		gift.add_child(line)
	else:
		var text := _label("Today's gift\n%s" % reward_text({"stars": rules["giftStars"], "coins": rules["giftCoins"]}), 18)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gift.add_child(text)
		var here := _where == "town"
		var open := _button("OpenGift", "Open it" if here else "It is on the plaza. Go!", func() -> void:
			if here:
				action_requested.emit("festival_gift", {})
			else:
				close_modal()
				map_chosen.emit("town"), GREEN)
		open.disabled = not here and _where not in ["farm", "forest", "barangay", "visit"]
		gift.add_child(open)
	for entry: Dictionary in now["tasks"]:
		for task: Dictionary in about["tasks"]:
			if task["id"] == entry["id"]:
				var quest := task.duplicate()
				quest["reward"] = {"stars": rules["taskStars"]}
				_quest_row(left, quest, int(entry["amount"]), entry["done"])
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	halves.add_child(right)
	for prize: String in about["prizes"]:
		var card := _card(right)
		card.add_child(_picture(prize, 92))
		var side := VBoxContainer.new()
		side.custom_minimum_size.x = 170
		side.alignment = BoxContainer.ALIGNMENT_CENTER
		side.add_child(_label(_catalog["items"][prize]["name"] + (" (%d)" % owned(prize) if owned(prize) else ""), 19))
		var cost := int(about["prizes"][prize])
		var get_it := _button("Swap_" + prize, "%d stars" % cost, func() -> void: action_requested.emit("swap_stars", {"prize": prize}), BLUE)
		get_it.disabled = stars < cost
		side.add_child(get_it)
		card.add_child(side)
	box.add_child(_centered_line("These decorations are for your farm. Stars are kept for the next festival."))
	_closable(box)


## The goal of the barangay farm: how far everyone is, who works the most, and the rewards.
func open_goal(field: Dictionary) -> void:
	stop_building()
	var rules: Dictionary = _catalog["barangay"]
	var mine: Dictionary = _state["barangay"]
	var total := int(field["total"])
	var box := _open_panel("Community farm")
	_redraw_modal = open_goal.bind(field)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 8)
	top.add_child(_picture("basket", 38))
	top.add_child(_label("%s vegetables for the festival" % _number(total), 20))
	var ends := _label("", 18)
	top.add_child(ends)
	_update_modal = func() -> void: ends.text = "   New week in %s" % duration(maxf(field["endsAt"] - clock.call(), 0.0))
	_update_modal.call()
	box.add_child(top)
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", 14)
	box.add_child(halves)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	halves.add_child(left)
	for goal: Dictionary in rules["goals"]:
		var most := int(goal["vegetables"])
		_quest_row(left, {"text": "%s vegetables" % _number(most), "qty": most, "reward": goal}, mini(total, most), total >= most)
	var prize := _card(left)
	prize.add_child(_picture("harvest_cart", 78))
	var about := _label("The harvest cart is for your farm.\nOnly the last goal gives one.", 18)
	about.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prize.add_child(about)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.custom_minimum_size.x = 330
	halves.add_child(right)
	var jobs := int(mine["jobs"])
	var missing := int(rules["minJobs"]) - jobs
	var work := _card(right)
	work.add_child(_picture("work", 64))
	var words := _label("Your work: %d this week\nToday: %d of %d\n%s" % [jobs, mine["today"], rules["perDay"], "%d more to earn the rewards" % missing if missing > 0 else "You earn every reward!"], 18)
	words.name = "MyWork"
	work.add_child(words)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 5)
	for worker: Dictionary in field["workers"]:
		var row := HBoxContainer.new()
		var who := _label("%s (you)" % worker["name"] if worker["me"] else worker["name"], 19)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var did := _label("%d" % worker["jobs"], 19)
		for text: Label in [who, did]:
			text.add_theme_color_override("font_color", Ui.ACCENT if worker["me"] else Ui.INK)
		row.add_child(who)
		row.add_child(did)
		list.add_child(row)
	if field["workers"].is_empty():
		list.add_child(_label("Nobody has worked here yet.\nBe the first this week!", 18))
	else:
		right.add_child(_label("Most helpful this week", 19))
	_scrolled(right, list, "Workers", 190)
	if int(mine["waiting"]) > 0:
		right.add_child(_button("TakeReward", "Take your reward", func() -> void: action_requested.emit("barangay_reward", {}), GREEN))
	box.add_child(_centered_line("The seeds are free, and the harvest is for everyone. Plant, water or harvest: each one counts."))
	_closable(box)


## Small reminder of the next step for new players. Gone once the guide is finished.
func _build_tracker() -> void:
	_tracker = Button.new()
	_tracker.name = "QuestTracker"
	_tracker.focus_mode = Control.FOCUS_NONE
	_tracker.position = Vector2(164, 124)
	_tracker.visible = false
	for style: String in ["normal", "hover", "pressed"]:
		_tracker.add_theme_stylebox_override(style, Ui.piece("card", 30.0))
	Ui.springy(_tracker)
	_tracker_text = _label("", 18)
	_tracker_text.position = Vector2(16, 5)
	_tracker_text.add_theme_color_override("font_color", Ui.INK)
	_tracker_tip = _label("", 15)
	_tracker_tip.position = Vector2(16, 26)
	_tracker_tip.add_theme_color_override("font_color", Ui.QUIET)
	for line: Label in [_tracker_text, _tracker_tip]:
		line.add_theme_constant_override("outline_size", 0)
	_tracker_bar = ProgressBar.new()
	_tracker_bar.show_percentage = false
	_tracker_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tracker_bar.position = Vector2(16, 47)
	_tracker_bar.add_theme_stylebox_override("fill", Ui.juice(Ui.ORANGE))
	_tracker_bar.add_theme_stylebox_override("background", Ui.trough())
	_tracker.add_child(_tracker_bar)
	_tracker.add_child(_tracker_text)
	_tracker.add_child(_tracker_tip)
	_tracker.pressed.connect(func() -> void:
		if carrying.is_empty():
			open_quests()
		else:
			carry_on_pressed.emit())
	_play.add_child(_tracker)


func _draw_tracker() -> void:
	var guide: Variant = _state["quests"]["guide"]
	_tracker.visible = guide != null or not carrying.is_empty()
	_tracker_bar.visible = carrying.is_empty()
	if not carrying.is_empty():
		_tracker_text.text = "%d %s for the %s" % [carrying["qty"], _catalog["items"][carrying["item"]]["name"], place_name(carrying["place"])]
		_tracker_tip.text = "Tap here to go there."
	elif guide != null:
		var quest := _quest("guide", guide["id"])
		_tracker_text.text = "%s  %d/%d" % [quest["text"], guide["amount"], quest["qty"]]
		_tracker_tip.text = guide_note if not guide_note.is_empty() else quest["tip"]
		_tracker_bar.max_value = quest["qty"]
		_tracker_bar.value = guide["amount"]
	_tracker.size = Vector2(maxf(maxf(_tracker_text.get_minimum_size().x, _tracker_tip.get_minimum_size().x) + 32.0, 250.0), 66 if _tracker_bar.visible else 54)
	_tracker_bar.size = Vector2(_tracker.size.x - 32.0, 11)


func place_name(id: String) -> String:
	return TownScenery.BUILDINGS[id]["name"]


## How much fits on what the player is on.
func cargo() -> int:
	var ride: Variant = _state["ride"]
	if ride == null:
		return int(_catalog["deliveries"]["onFoot"])
	return int(_catalog["horses"]["cargo"] if ride["kind"] == "horse" else _catalog["vehicles"]["kinds"][ride["kind"]]["cargo"])


## The smallest ride of the player that can carry so much, or nothing.
func ride_for(qty: int) -> Dictionary:
	var able := _rides().filter(func(one: Dictionary) -> bool: return one["cargo"] >= qty)
	able.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["cargo"] < b["cargo"])
	return {} if able.is_empty() else able[0]


## What the town asks for today.
func open_orders() -> void:
	var box := _open_panel("Deliveries")
	_redraw_modal = open_orders
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	var waits := []
	for order: Dictionary in _state["orders"]:
		var job := int(order["job"])
		var frame := PanelContainer.new()
		frame.add_theme_stylebox_override("panel", Ui.card(12))
		row.add_child(frame)
		var card := VBoxContainer.new()
		card.custom_minimum_size = Vector2(300, 372)
		card.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_theme_constant_override("separation", 8)
		frame.add_child(card)
		if order["readyAt"] > clock.call():
			var crate := _picture("crate", 110)
			crate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			crate.modulate.a = 0.55
			card.add_child(crate)
			var words := _centered_line("")
			words.name = "OrderWaits_%d" % job
			card.add_child(words)
			waits.append([words, order["readyAt"]])
			continue
		var qty := int(order["qty"])
		var have := owned(order["item"])
		var title := _centered_line(place_name(order["place"]))
		title.add_theme_font_size_override("font_size", 23)
		title.add_theme_color_override("font_color", Ui.ACCENT)
		card.add_child(title)
		var goods := _picture(order["item"], 104)
		goods.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		card.add_child(goods)
		card.add_child(_centered_line("%d %s" % [qty, _catalog["items"][order["item"]]["name"]]))
		var bag := _centered_line("You have %d" % have)
		bag.add_theme_color_override("font_color", Ui.GOOD if have >= qty else Ui.BAD)
		card.add_child(bag)
		var how := "You can carry this"
		if qty > cargo():
			var ride := ride_for(qty)
			how = "Goes with: %s" % ride["name"] if not ride.is_empty() else "Needs a bigger ride"
		card.add_child(_centered_line(how))
		var on_way: bool = not carrying.is_empty() and int(carrying["job"]) == job
		var go := _button("Deliver_%d" % job, "On the way" if on_way else "Deliver for %s" % _coins_text(int(order["coins"])), func() -> void:
			close_modal()
			deliver_pressed.emit(order), GREEN)
		go.disabled = have < qty or (qty > cargo() and ride_for(qty).is_empty())
		card.add_child(go)
		var other := _button("SkipOrder_%d" % job, "Another order", func() -> void: action_requested.emit("skip_order", {"job": job, "n": int(order["n"])}), BROWN)
		other.custom_minimum_size.y = 44
		card.add_child(other)
	if not waits.is_empty():
		_update_modal = func() -> void:
			for wait: Array in waits:
				if wait[1] <= clock.call():
					open_orders.call_deferred()
					return
				(wait[0] as Label).text = "The next order comes\nin %s" % duration(wait[1] - clock.call())
		_update_modal.call()
	var names := PackedStringArray(["On foot %d" % int(_catalog["deliveries"]["onFoot"])])
	for kind: Dictionary in _catalog["vehicles"]["kinds"].values():
		names.append("%s %d" % [kind["name"].to_lower(), int(kind["cargo"])])
	names.append("horse %d" % int(_catalog["horses"]["cargo"]))
	box.add_child(_centered_line("The town pays more than the Market. How much fits:\n" + ", ".join(names) + "."))
	_closable(box)


## Ready-made lines only, so strangers cannot send each other free text.
func open_greetings(greetings: Dictionary, hidden: int) -> void:
	var box := _open_panel("Say or show something")
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	box.add_child(columns)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	for id: String in greetings:
		var button := _button("Say_" + id, greetings[id]["text"], func() -> void:
			close_modal()
			greeting_chosen.emit(id), GREEN)
		button.custom_minimum_size.x = 250
		grid.add_child(button)
	columns.add_child(grid)
	var moves := GridContainer.new()
	moves.columns = 3
	moves.add_theme_constant_override("h_separation", 10)
	moves.add_theme_constant_override("v_separation", 10)
	for id: String in _catalog["moves"]:
		moves.add_child(_move_button(id, func() -> void:
			close_modal()
			move_chosen.emit(id)))
	columns.add_child(moves)
	if hidden > 0:
		box.add_child(_button("Unhide", "Show hidden players again (%d)" % hidden, func() -> void:
			close_modal()
			unhide_chosen.emit(), BLUE))
	_closable(box)


## A picture of the farmer doing it, with its name.
func _move_button(id: String, on_press: Callable) -> Button:
	var button := _button("Move_" + id, "", on_press, BROWN)
	button.custom_minimum_size = Vector2(88, 92)
	Ui.paint(button, Ui.CREAM, 18, 0)
	var picture := _picture("move_" + id, 58)
	picture.position = Vector2(15, 8)
	button.add_child(picture)
	var text := _label(_catalog["moves"][id]["name"], 16)
	text.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	text.grow_vertical = Control.GROW_DIRECTION_BEGIN
	text.offset_bottom = -10
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.add_theme_color_override("font_color", Ui.INK)
	text.add_theme_constant_override("outline_size", 0)
	button.add_child(text)
	return button


# --- Photos ---

## Hides everything but what a photographer needs.
func show_photo_tools(on: bool) -> void:
	photographing = on
	_play.visible = not on
	if _photo_layer:
		_photo_layer.queue_free()
		_photo_layer = null
	if not on:
		return
	_photo_layer = _layer()
	for side: String in ["offset_left", "offset_top", "offset_right", "offset_bottom"]:
		_photo_layer.set(side, _play.get(side))
	_root.add_child(_photo_layer)
	_root.move_child(_photo_layer, _play.get_index() + 1)
	_photo_tools = _layer()
	_photo_layer.add_child(_photo_tools)
	var top := HBoxContainer.new()
	top.position = Vector2(20, 18)
	top.add_theme_constant_override("separation", 12)
	top.add_child(_button("PhotoBack", "Back", func() -> void: photo_closed.emit(), BROWN))
	top.add_child(_button("Album", "My photos", open_album, BLUE))
	_photo_tools.add_child(top)
	var hint := _label("Drag to turn, pinch to zoom, tap to walk", 18)
	hint.add_theme_stylebox_override("normal", Ui.plate(24.0, 9.0))
	hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_photo_tools.add_child(hint)
	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 18)
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.add_theme_constant_override("separation", 8)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for id: String in _catalog["moves"]:
		bar.add_child(_move_button(id, func() -> void: move_chosen.emit(id)))
	_photo_tools.add_child(bar)
	var shutter := _icon_button("camera", "", func() -> void: shutter_pressed.emit(), 116, "red")
	shutter.name = "Shutter"
	shutter.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 22)
	shutter.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	shutter.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_photo_tools.add_child(shutter)
	_caption = _label("", 19)
	_caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 18)
	_caption.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_caption.add_theme_stylebox_override("normal", Ui.plate(24.0, 9.0))
	_caption.visible = false
	_photo_layer.add_child(_caption)


## For the moment of the picture only the caption stays. Afterwards the screen flashes.
func hold_still(on: bool, caption := "") -> void:
	if _photo_layer == null:
		return
	_photo_tools.visible = not on
	_caption.text = caption
	_caption.visible = on
	if on:
		_toast.hide()
		return
	var flash := ColorRect.new()
	flash.color = Color.WHITE
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(flash)
	var tween := flash.create_tween()
	tween.tween_property(flash, "modulate:a", 0.0, 0.4)
	tween.tween_callback(flash.queue_free)


func open_photo(id: String, news := "") -> void:
	var box := _open_panel("")
	box.add_theme_constant_override("separation", 12)
	var picture := TextureRect.new()
	picture.name = "BigPhoto"
	picture.texture = Photos.picture(id)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(940, 500)
	box.add_child(picture)
	if not news.is_empty():
		box.add_child(_centered_line(news))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.add_child(_button("PhotoDone", "Done", close_modal, GREEN))
	row.add_child(_button("ToAlbum", "My photos", func() -> void: open_album.call_deferred(), BLUE))
	row.add_child(_button("DeletePhoto", "Delete", func() -> void: _ask_delete_photo.call_deferred(id), RED))
	box.add_child(row)


func _ask_delete_photo(id: String) -> void:
	var box := _open_panel("Delete this photo?")
	var picture := TextureRect.new()
	picture.texture = Photos.picture(id, true)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(420, 230)
	box.add_child(picture)
	box.add_child(_centered_line("It leaves this album. A copy in your Pictures stays there."))
	box.add_child(_button("DeletePhotoYes", "Delete", func() -> void:
		Photos.remove(id)
		open_album.call_deferred(), RED))
	box.add_child(_button("Back", "Keep it", func() -> void: open_photo.call_deferred(id), GREEN))


func open_album() -> void:
	var ids := Photos.all()
	var box := _open_panel("My photos  %d/%d" % [ids.size(), Photos.MOST])
	if ids.is_empty():
		box.add_child(_centered_line("No photos yet. Press the camera to take one!"))
	else:
		var grid := GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 12)
		for id in ids:
			var button := _button("Photo_" + id, "", func() -> void: open_photo.call_deferred(id), Ui.CREAM)
			button.custom_minimum_size = Vector2(236, 138)
			var picture := TextureRect.new()
			picture.texture = Photos.picture(id, true)
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			picture.position = Vector2(6, 6)
			picture.size = Vector2(224, 126)
			picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.add_child(picture)
			grid.add_child(button)
		_scrolled(box, grid, "Album", 440).custom_minimum_size.x = 990
	_closable(box)


func open_player(id: int, player_name: String, title := "") -> void:
	var box := _open_panel(player_name)
	if not title.is_empty():
		box.add_child(_centered_line(title))
	var choose := func(report: bool) -> void:
		close_modal()
		hide_chosen.emit(id, report)
	box.add_child(_button("SayHello", "Say hello", func() -> void:
		close_modal()
		greeting_chosen.emit("hello"), GREEN))
	box.add_child(_button("WriteTo", "Private message", func() -> void:
		close_modal()
		_fold("chat", false)
		chat.write_to({"name": player_name, "to": id, "friend": 0}), Ui.PURPLE))
	box.add_child(_button("Visit", "Visit their farm", func() -> void:
		close_modal()
		visit_chosen.emit(id), GREEN))
	box.add_child(_button("AddFriend", "Add friend", func() -> void:
		close_modal()
		friend_chosen.emit(id), GREEN))
	box.add_child(_button("HidePlayer", "Hide this player", choose.bind(false), BLUE))
	box.add_child(_button("ReportPlayer", "Report and hide", choose.bind(true), RED))
	_closable(box)


func show_requests(count: int) -> void:
	_waiting["requests"] = count
	_show_badge("social", count + int(_waiting["gifts"]))


func show_gifts(count: int) -> void:
	_waiting["gifts"] = count
	_show_badge("social", count + int(_waiting["requests"]))


func _show_badge(id: String, count: int) -> void:
	_badges[id].text = str(count)
	_badges[id].visible = count > 0


func open_friends(list: Dictionary) -> void:
	show_requests(list["requests"].size())
	var box := _open_panel("Friends")
	var code: String = list["code"]
	var mine := _label("Your friend code:  %s-%s" % [code.left(4), code.right(4)], 21)
	mine.name = "FriendCode"
	box.add_child(mine)
	box.add_child(_label("Give it only to people you know. Invite friends who play now to your farm, and play games together there!", 16))
	var adding := HBoxContainer.new()
	adding.add_theme_constant_override("separation", 12)
	var edit := LineEdit.new()
	edit.name = "CodeOfFriend"
	edit.placeholder_text = "Type a friend's code"
	edit.max_length = 12
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	adding.add_child(edit)
	adding.add_child(_button("AddCode", "Add", func() -> void: friend_action.emit("/add", {"code": edit.text}), GREEN))
	box.add_child(adding)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 10)
	for request: Dictionary in list["requests"]:
		var id := int(request["id"])
		_friend_row(rows, request["name"], "wants to be friends", Ui.ACCENT, [
			_button("Accept_%d" % id, "Accept", func() -> void: friend_action.emit("/accept", {"id": id}), GREEN),
			_button("Decline_%d" % id, "No", func() -> void: friend_action.emit("/remove", {"id": id}), BROWN)])
	for friend: Dictionary in list["friends"]:
		var id := int(friend["id"])
		var status: Array = {"town": ["In town", Ui.GOOD], "online": ["Playing now", Ui.GOOD], "offline": ["Not playing", Ui.QUIET]}[friend["status"]]
		var invite := _button("Invite_%d" % id, "Invite", func() -> void:
			close_modal()
			invite_pressed.emit(id), GREEN)
		invite.disabled = friend["status"] == "offline"
		_friend_row(rows, friend["name"], status[0], status[1], [
			invite,
			_button("WriteFriend_%d" % id, "Chat", func() -> void:
				close_modal()
				_fold("chat", false)
				chat.write_to({"name": friend["name"], "to": 0, "friend": id}), Ui.PURPLE),
			_button("VisitFriend_%d" % id, "Visit", func() -> void: friend_action.emit("/farm", {"id": id}), BLUE),
			_button("Helper_%d" % id, "May help" if friend["helps"] else "No help", func() -> void: action_requested.emit("set_helper", {"friend": id, "ok": not friend["helps"]}), GREEN if friend["helps"] else BROWN),
			_button("Unfriend_%d" % id, "Remove", func() -> void: _ask_unfriend(id, friend["name"], list), BROWN)])
	if rows.get_child_count() == 0:
		rows.add_child(_label("No friends yet. Trade codes with someone you know,\nor tap a player in town and press Add friend.", 18))
	_scrolled(box, rows, "Friends", 280).custom_minimum_size = Vector2(800, 280)
	var gifts := int(_waiting["gifts"])
	var open: bool = _state["helpers"]["open"]
	box.add_child(_button("SetHelp", "Friends may water and harvest for me: %s" % ("yes" if open else "no"), func() -> void: action_requested.emit("set_help", {"open": not open}), GREEN if open else BROWN))
	var last := HBoxContainer.new()
	last.add_theme_constant_override("separation", 12)
	var mailbox := _button("Mailbox", "Mailbox (%d)" % gifts if gifts > 0 else "Mailbox", func() -> void: post_pressed.emit("mail"), GREEN if gifts > 0 else BLUE)
	mailbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	last.add_child(mailbox)
	_closable(box)
	box.add_child(last)


## While arranging, taps pick up furniture and move it. `holding` tells whether a piece is in hand.
func show_arranging(on: bool, holding := false) -> void:
	arranging = on
	_arrange_bar.visible = on
	_tray(_wall_bar).visible = false
	wall_tool = ""
	for button: Button in _arrange_bar.get_children():
		if str(button.name) in ["ArrangeTurn", "ArrangePlace", "ArrangeAway"]:
			button.disabled = not holding
	_show_buttons()


## Building walls and doors inside the house: a bar of its own instead of the one for moving things.
func start_walls() -> void:
	close_modal()
	show_arranging(true)
	_arrange_bar.visible = false
	_tray(_wall_bar).visible = true
	wall_tool = "room_wall"
	_draw_wall_bar()
	toast("Drag over the floor to build a wall. Then pick Door and tap a wall.", 4.0)


func _draw_wall_bar() -> void:
	if wall_tool.is_empty() or _held(_wall_bar, _draw_wall_bar):
		return
	_clear(_wall_bar)
	for kind: String in ["room_wall", "room_door", "remove"]:
		var stock := owned(kind) if kind != "remove" else 0
		var price := 0 if kind == "remove" else int(_catalog["items"][kind]["buyPrice"])
		var tile := _bar_tile("Wall_" + kind, kind, wall_tool == kind, "x%d" % stock if stock > 0 else str(price) if price > 0 else "")
		tile.pressed.connect(func() -> void:
			wall_tool = kind
			toast({"room_wall": "Drag over the floor to build a wall. %d coins for each part.", "room_door": "Tap a wall to make a door in it. %d coins each."}[kind] % price if price > 0 else "Tap or drag over walls to take them down. They go into your bag.")
			_draw_wall_bar.call_deferred())
		_wall_bar.add_child(tile)
	var done := _bar_tile("Wall_done", "", false, "")
	done.add_child(_centered("Done"))
	done.pressed.connect(func() -> void: arrange_pressed.emit.call_deferred("done"))
	_wall_bar.add_child(done)
	_fit_bar(_wall_bar)


func open_furniture() -> void:
	var box := _open_panel("Edit home")
	_redraw_modal = open_furniture
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for kind: String in _catalog["room"]["furniture"]:
		if owned(kind) == 0:
			continue
		var button := _button("Hold_" + kind, "", func() -> void:
			close_modal()
			furniture_picked.emit(kind), Ui.CREAM)
		button.custom_minimum_size = Vector2(130, 124)
		var picture := _picture(kind, 74)
		picture.position = Vector2(28, 6)
		button.add_child(picture)
		var text := _label("%s x%d" % [_catalog["items"][kind]["name"], owned(kind)], 15)
		text.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		text.grow_vertical = Control.GROW_DIRECTION_BEGIN
		text.offset_bottom = -8
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.add_child(text)
		grid.add_child(button)
	if grid.get_child_count() == 0:
		grid.free()
		box.add_child(_label("Nothing is in your bag. Buy something nice in the shop,\nor press Move things to pick up what is in the room.", 19))
	else:
		_scrolled(box, grid, "Furniture", 270)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	row.add_child(_button("MoveThings", "Move things", func() -> void:
		close_modal()
		show_arranging(true)
		toast("Tap something to pick it up."), GREEN))
	row.add_child(_button("FurnitureShop", "Shop", func() -> void: open_home_shop(), BLUE))
	if int(_state["house"]["tier"]) >= int(_catalog["room"]["stairs"]["tier"]):
		row.add_child(_button("Stairs", "Stairs", open_stairs, BLUE))
	row.add_child(_button("BuildWalls", "Build rooms", start_walls, BLUE))
	row.add_child(_button("RoomLook", "Walls and floor", func() -> void: open_room_look(), BLUE))
	_closable(box)
	box.add_child(row)


## The designs of the stairs. A design is bought once.
func open_stairs() -> void:
	var box := _open_panel("Stairs")
	_redraw_modal = open_stairs
	var now: Variant = _state["room"]["stairs"]
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	for design: Dictionary in _catalog["room"]["stairs"]["designs"]:
		var id: String = design["id"]
		var used: bool = now != null and now["design"] == id
		var price := 0 if now != null and id in now["owned"] else int(design["price"])
		var card := VBoxContainer.new()
		card.add_theme_constant_override("separation", 6)
		var picture := _picture("stairs_" + id, 150)
		picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		card.add_child(picture)
		card.add_child(_centered_line(design["name"]))
		var pick := _button("Stairs_" + id, "Move" if used else "%d coins" % price if price > 0 else "Use", func() -> void:
			close_modal()
			stairs_picked.emit(id), GREEN if used else BLUE)
		pick.custom_minimum_size = Vector2(168, 50)
		pick.disabled = not used and int(_state["coins"]) < price
		card.add_child(pick)
		row.add_child(card)
	box.add_child(row)
	box.add_child(_centered_line("Move lets you put the stairs somewhere else and turn them.\nEach design is paid once and stays yours."))
	_go_back(box, open_furniture)


func open_home_shop() -> void:
	var box := _open_panel("Home Improvement")
	_redraw_modal = open_home_shop
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for kind: String in _catalog["room"]["furniture"]:
		var price := int(_catalog["items"][kind]["buyPrice"])
		var card := _card(grid)
		card.add_child(_picture(kind, 88))
		var side := VBoxContainer.new()
		side.custom_minimum_size.x = 144
		side.add_theme_constant_override("separation", 4)
		side.add_child(_label(_catalog["items"][kind]["name"], 18))
		var stock := _label("In your bag: %d" % owned(kind), 14)
		stock.modulate.a = 1.0 if owned(kind) > 0 else 0.0
		side.add_child(stock)
		var buy := _button("buy_1_" + kind, "%d coins" % price, func() -> void: action_requested.emit("buy", {"item": kind, "qty": 1}), BLUE)
		buy.custom_minimum_size = Vector2(130, 44)
		buy.disabled = int(_state["coins"]) < price
		side.add_child(buy)
		card.add_child(side)
	_scrolled(box, grid, "HomeShop", 400)
	box.add_child(_centered_line("Things go into your bag. Press Edit home inside your house to place them."))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	row.add_child(_button("RoomLook", "Walls and floor", func() -> void: open_room_look(), BLUE))
	_closable(box)
	box.add_child(row)


func open_room_look() -> void:
	var box := _open_panel("Walls and floor")
	var look := {"walls": _state["room"]["walls"], "floor": _state["room"]["floor"]}
	var price := int(_catalog["room"]["paintPrice"])
	var paint := _button("PaintRoom", "", func() -> void:
		close_modal()
		action_requested.emit("paint_room", look), GREEN)
	# A corner of the room in the chosen colors.
	var sample := Control.new()
	sample.custom_minimum_size = Vector2(520, 170)
	sample.draw.connect(func() -> void:
		sample.draw_rect(Rect2(0, 0, 520, 104), Color(look["walls"]))
		sample.draw_rect(Rect2(0, 88, 520, 16), Color("#fbf3e2"))
		for i in 4:
			for k in 5:
				sample.draw_rect(Rect2(k * 130 - 65 * (i % 2), 104 + i * 17, 128, 15), Color(look["floor"]).darkened(0.05 * ((i * 2 + k) % 3))))
	sample.clip_contents = true
	box.add_child(sample)
	var refresh := func() -> void:
		var same: bool = look["walls"] == _state["room"]["walls"] and look["floor"] == _state["room"]["floor"]
		paint.disabled = same or int(_state["coins"]) < price
		paint.text = "Pick a new color" if same else "Change for %d coins" % price
		sample.queue_redraw()
	for part: Array in [["walls", "walls", "Walls"], ["floor", "floors", "Floor"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var title := _label(part[2])
		title.custom_minimum_size.x = 80
		row.add_child(title)
		var group := ButtonGroup.new()
		for hex: String in _catalog["room"][part[1]]:
			var swatch := _swatch(hex, group, func() -> void:
				look[part[0]] = hex
				refresh.call())
			swatch.name = "room_%s_%d" % [part[0], group.get_buttons().size() - 1]
			swatch.set_pressed_no_signal(hex == look[part[0]])
			row.add_child(swatch)
		box.add_child(row)
	refresh.call()
	box.add_child(paint)
	_closable(box)


## The button fades once this farm has a heart from the player.
## Whether the owner of the visited farm lets this player help.
func show_help(may: bool) -> void:
	_may_help = may
	_show_buttons()


## Who helped since the last thank you.
func open_helpers() -> void:
	var box := _open_panel("Your friends helped!")
	var picture := _picture("watering_can", 120)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(picture)
	for entry: Dictionary in _state["helpers"]["log"].slice(0, 6):
		var parts := PackedStringArray()
		if int(entry["watered"]) > 0:
			parts.append("watered %d" % entry["watered"])
		if int(entry["harvested"]) > 0:
			parts.append("harvested %d" % entry["harvested"])
		var line := _centered_line("%s %s" % [entry["name"], " and ".join(parts)])
		line.add_theme_font_size_override("font_size", 22)
		box.add_child(line)
	box.add_child(_centered_line("Everything they harvested is in your bag."))
	box.add_child(_button("ThankHelpers", "Thank you!", func() -> void:
		close_modal()
		action_requested.emit("thank_helpers", {}), GREEN))


func show_heart(given: bool) -> void:
	_heart_button.modulate.a = 0.45 if given else 1.0


const BOARDS := {
	"farming": {"title": "Best farmers", "one": "point", "many": "points", "how": "Harvest, collect, fish and cook to earn points."},
	"pretty": {"title": "Prettiest farms", "one": "heart", "many": "hearts", "how": "Visitors give hearts. Decorate your farm and invite friends!"},
	"show": {"title": "Animal Show", "one": "vote", "many": "votes", "how": "Enter an animal at the stage by the town gate."},
}
const PLACES: Array[String] = ["1st", "2nd", "3rd"]


func open_ranks(view: Dictionary) -> void:
	var box := _open_panel("Town Hall")
	box.add_theme_constant_override("separation", 10)
	var board: String = view["board"]
	var who: String = view["who"]
	for choice: Array in [
		["Board_", BOARDS.keys().map(func(id: String) -> Array: return [id, BOARDS[id]["title"]]), board, func(id: String) -> void: ranks_pressed.emit(id, who)],
		["Who_", [["everyone", "Everyone"], ["friends", "Friends"]], who, func(id: String) -> void: ranks_pressed.emit(board, id)],
	]:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 12)
		var group := ButtonGroup.new()
		for option: Array in choice[1]:
			var button := _choice(choice[0] + option[0], option[1], group, func() -> void: choice[3].call(option[0]))
			button.custom_minimum_size = Vector2(210 if choice[0] == "Board_" else 140, 46)
			button.set_pressed_no_signal(option[0] == choice[2])
			row.add_child(button)
		box.add_child(row)
	var words: Dictionary = BOARDS[board]
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 6)
	var here := false
	for entry: Dictionary in view["rows"]:
		here = here or entry["me"]
		_rank_row(rows, entry, board, words)
	if view["rows"].is_empty():
		rows.add_child(_label("Nobody is here yet this week. Be the first!", 20))
	_scrolled(box, rows, "Ranks_" + board + who, 290).custom_minimum_size = Vector2(640, 290)
	if not here:
		box.add_child(_centered_line("You are not on this list yet. " + words["how"]))
	box.add_child(_centered_line("The 3 best of all players win a trophy. New week in %s." % duration(view["endsAt"] - clock.call())))
	var last := HBoxContainer.new()
	last.alignment = BoxContainer.ALIGNMENT_CENTER
	last.add_theme_constant_override("separation", 12)
	last.add_child(_button("MyTrophies", "My trophies (%d)" % _state["trophies"].size(), open_trophies, BLUE))
	_closable(box)
	box.add_child(last)


func _centered_line(text: String) -> Label:
	var line := _label(text, 17)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return line


func _rank_row(rows: VBoxContainer, entry: Dictionary, board: String, words: Dictionary) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Ui.card(4, Ui.PICKED if entry["me"] else Ui.CARD, GREEN if entry["me"] else Ui.CARD_EDGE))
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 50
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	var place := int(entry["place"])
	if place <= 3:
		row.add_child(_picture("trophy_%s_%d" % [board, place], 48))
	else:
		var number := _label(str(place), 21)
		number.custom_minimum_size.x = 48
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(number)
	var title := _label("%s (you)" % entry["name"] if entry["me"] else entry["name"], 21)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	var points := int(entry["points"])
	var score := _label("%s %s" % [_number(points), words["one" if points == 1 else "many"]], 19)
	score.add_theme_color_override("font_color", Ui.ACCENT)
	row.add_child(score)
	if entry["key"] != null:
		var visit := _button("VisitRank_%d" % place, "Visit", func() -> void: ranked_visit.emit(entry["key"]), BLUE)
		visit.custom_minimum_size = Vector2(90, 44)
		row.add_child(visit)
	else:
		var gap := Control.new()
		gap.custom_minimum_size.x = 90
		row.add_child(gap)
	rows.add_child(card)


func open_trophies() -> void:
	var box := _open_panel("My trophies")
	var won: Array = _state["trophies"]
	if won.is_empty():
		var row := _card(box)
		row.add_child(_picture("trophy_farming_1", 90))
		row.add_child(_label("No trophies yet.\nEvery Monday the 3 best farmers, the 3 prettiest farms\nand the 3 winners of the Animal Show get one.", 19))
	else:
		var grid := GridContainer.new()
		grid.columns = 5
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 12)
		for kind: String in BOARDS:
			for place in [1, 2, 3]:
				var count := won.filter(func(t: Dictionary) -> bool: return t["board"] == kind and int(t["place"]) == place).size()
				if count > 0:
					_trophy_card(grid, kind, place, "x%d" % count)
		grid.columns = mini(3, grid.get_child_count())
		box.add_child(grid)
		box.add_child(_centered_line("Your best cups stand next to your house, where visitors can see them."))
	_closable(box)


## Shown once, when a week ended well.
func open_won() -> void:
	var box := _open_panel("You won a trophy!")
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	for trophy: Dictionary in _state["trophies"].filter(func(t: Dictionary) -> bool: return t["isNew"]).slice(0, 4):
		_trophy_card(row, trophy["board"], int(trophy["place"]), PLACES[int(trophy["place"]) - 1] + " place")
	box.add_child(row)
	box.add_child(_centered_line("Well done! It is on the stand next to your house."))
	for trophy: Dictionary in _state["trophies"].filter(func(t: Dictionary) -> bool: return t["isNew"] and t["board"] == "show").slice(0, 1):
		box.add_child(_centered_line("The Animal Show also paid you %d coins." % int(_catalog["show"]["prizes"][int(trophy["place"]) - 1])))
	box.add_child(_button("Hooray", "Hooray!", func() -> void:
		close_modal()
		action_requested.emit("see_trophies", {}), GREEN))


func _trophy_card(parent: Container, board: String, place: int, note: String) -> void:
	var cell := PanelContainer.new()
	cell.add_theme_stylebox_override("panel", Ui.card(10))
	var stack := VBoxContainer.new()
	stack.custom_minimum_size.x = 170
	var picture := _picture("trophy_%s_%d" % [board, place], 104)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(picture)
	for line: String in [BOARDS[board]["title"], note]:
		stack.add_child(_centered_line(line))
	cell.add_child(stack)
	parent.add_child(cell)


func is_show_open() -> bool:
	return show_page >= 0


## Your own animal on the left, those of others to vote for on the right.
func open_show(view: Dictionary) -> void:
	var box := _open_panel("Animal Show")
	show_page = int(view["page"])
	box.add_theme_constant_override("separation", 10)
	var left := int(view["votesLeft"])
	box.add_child(_centered_line("Vote for the animals you like best! Votes left today: %d" % left))
	var parts := HBoxContainer.new()
	parts.add_theme_constant_override("separation", 16)
	box.add_child(parts)
	var portraits := {}
	var mine := VBoxContainer.new()
	mine.custom_minimum_size.x = 176
	mine.add_theme_constant_override("separation", 8)
	parts.add_child(mine)
	mine.add_child(_centered_line("Your animal"))
	if view["mine"] == null:
		var note := _centered_line("Show your\nprettiest animal\nto the whole town!")
		note.custom_minimum_size.y = 150
		note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mine.add_child(note)
	else:
		var votes := int(view["mine"]["votes"])
		var card := _show_card(view["mine"], "%d %s" % [votes, "vote" if votes == 1 else "votes"], portraits)
		card.name = "MyEntry"
		card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		mine.add_child(card)
	mine.add_child(_button("EnterShow", "Join the show" if view["mine"] == null else "Change", func() -> void: open_show_pick(view), GREEN if view["mine"] == null else BLUE))
	var others := VBoxContainer.new()
	others.custom_minimum_size = Vector2(700, 384)
	others.alignment = BoxContainer.ALIGNMENT_CENTER
	parts.add_child(others)
	if view["entries"].is_empty():
		others.add_child(_centered_line("No animals of other players yet this week.\nCome back later!"))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	others.add_child(grid)
	for i in view["entries"].size():
		var entry: Dictionary = view["entries"][i]
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 3)
		cell.add_child(_show_card(entry, entry["name"], portraits))
		var vote := _button("Vote_%d" % i, "Voted" if entry["voted"] else "Vote", func() -> void:
			action_requested.emit("vote_show", {"key": entry["key"]}), RED)
		vote.custom_minimum_size = Vector2(132, 40)
		vote.disabled = entry["voted"] or left == 0
		cell.add_child(vote)
		grid.add_child(cell)
	box.add_child(_centered_line("The 3 best win a cup and %s coins. Ends in %s." % [" / ".join(view["prizes"].map(func(coins: float) -> String: return str(int(coins)))), duration(view["endsAt"] - clock.call())]))
	var last := HBoxContainer.new()
	last.alignment = BoxContainer.ALIGNMENT_CENTER
	last.add_theme_constant_override("separation", 12)
	if int(view["pages"]) > 1:
		last.add_child(_button("MoreAnimals", "More animals", func() -> void: show_pressed.emit(show_page + 1), BLUE))
	last.add_child(_button("ShowRanks", "Who is ahead?", func() -> void: ranks_pressed.emit("show", "everyone"), BLUE))
	_closable(box)
	box.add_child(last)


## An animal with its colors in words and one more line.
func _show_card(a: Dictionary, line: String, portraits: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Ui.card(4))
	var stack := VBoxContainer.new()
	stack.custom_minimum_size.x = 122
	stack.add_theme_constant_override("separation", 0)
	var picture := TextureRect.new()
	picture.texture = _portrait_of(a.merged({"bornAt": 0.0, "grownAt": 1.0}), card, portraits)
	Ui.round_picture(picture, Vector2(122, 96), 14.0, Color("#a9e2fb"), Color("#a6da62"))
	stack.add_child(picture)
	for i in 2:
		var text := _label([line, fur_name(a)][i], 15 if i == 0 else 13)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.clip_text = true
		stack.add_child(text)
	card.add_child(stack)
	return card


## Which of your grown animals goes to the show.
func open_show_pick(view: Dictionary) -> void:
	var now: float = clock.call()
	var able: Array = _state["animals"].filter(func(a: Dictionary) -> bool: return now >= a["grownAt"] and not is_sick(a))
	var box := _open_panel("Who joins the show?")
	show_page = int(view["page"])
	var entered: int = -1 if view["mine"] == null else int(view["mine"]["animalId"])
	var grid := GridContainer.new()
	grid.columns = clampi(able.size(), 1, 6)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER | Control.SIZE_EXPAND
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	var portraits := {}
	for a: Dictionary in able:
		var id := int(a["id"])
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 3)
		cell.add_child(_show_card(a, a["name"], portraits))
		var pick := _button("Pick_%d" % id, "In the show" if id == entered else "Pick", func() -> void:
			action_requested.emit("enter_show", {"animalId": id}), GREEN)
		pick.custom_minimum_size = Vector2(132, 40)
		pick.disabled = id == entered
		cell.add_child(pick)
		grid.add_child(cell)
	if able.is_empty():
		box.add_child(_centered_line("Only grown and healthy animals can join. Come back when yours are ready!"))
	else:
		_scrolled(box, grid, "ShowPick", 400.0)
		if entered >= 0:
			box.add_child(_centered_line("Your votes start again from 0 when you change your animal."))
	_go_back(box, func() -> void: open_show(view))


func is_post_open() -> bool:
	return not _post_page.is_empty()


## The page is "mail" for gifts to open, or "send". Sending is only possible in town, at the Post Office.
func open_post(post: Dictionary, page: String, can_send: bool) -> void:
	var box := _open_panel("Post Office" if can_send else "Mailbox")
	_post_page = page
	box.add_theme_constant_override("separation", 12)
	if can_send:
		var tabs := HBoxContainer.new()
		tabs.alignment = BoxContainer.ALIGNMENT_CENTER
		tabs.add_theme_constant_override("separation", 12)
		var waiting: int = post["gifts"].size()
		var group := ButtonGroup.new()
		for tab: Array in [["mail", "My mail (%d)" % waiting if waiting > 0 else "My mail"], ["send", "Send a gift"]]:
			var button := _choice("Post_" + tab[0], tab[1], group, func() -> void: open_post.call_deferred(post, tab[0], can_send))
			button.custom_minimum_size.x = 200
			button.set_pressed_no_signal(tab[0] == page)
			tabs.add_child(button)
		box.add_child(tabs)
	if page == "send":
		_gift_page(box, post)
	else:
		_mail_page(box, post, can_send)
		_closable(box)


func _mail_page(box: VBoxContainer, post: Dictionary, can_send: bool) -> void:
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 10)
	for gift: Dictionary in post["gifts"]:
		var id := int(gift["id"])
		var card := _card(rows)
		card.add_child(_picture("gift", 64))
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.add_theme_constant_override("separation", 0)
		words.add_child(_label("From %s" % (gift["from"] if gift["from"] != null else "a friend"), 21))
		var note := _label("\"%s\"" % _catalog["post"]["notes"].get(gift["note"], "For you!"), 18)
		note.add_theme_color_override("font_color", Ui.ACCENT)
		words.add_child(note)
		card.add_child(words)
		card.add_child(_button("OpenGift_%d" % id, "Open", func() -> void: action_requested.emit("open_gift", {"gift": id}), GREEN))
	if post["gifts"].is_empty():
		rows.add_child(_label("No gifts are waiting." if can_send else "No gifts are waiting.\nYou can send one to a friend at the Post Office in town.", 19))
	if not post["sent"].is_empty():
		rows.add_child(_label("Gifts you sent", 18))
		for gift: Dictionary in post["sent"]:
			var opened: bool = gift["opened"]
			_friend_row(rows, "%s x%d for %s" % [_catalog["items"][gift["item"]]["name"], gift["qty"], gift["to"]], "Opened!" if opened else "Not opened yet", Ui.GOOD if opened else Ui.QUIET, [])
	_scrolled(box, rows, "Mail", 380).custom_minimum_size.x = 620


## Three lists side by side: who gets it, what is inside, and what the note says.
func _gift_page(box: VBoxContainer, post: Dictionary) -> void:
	var goods: Array = _catalog["items"].keys().filter(func(item: String) -> bool: return _catalog["items"][item].has("sellPrice") and owned(item) > 0)
	var free: Array = post["friends"].filter(func(f: Dictionary) -> bool: return not f["given"])
	var left := int(post["left"])
	var problem := ""
	if post["friends"].is_empty():
		problem = "You have no friends here yet.\nPress Friends to add someone you know."
	elif left == 0:
		problem = "You sent all your gifts for today.\nCome back tomorrow!"
	elif free.is_empty():
		problem = "All your friends got a gift from you today.\nCome back tomorrow!"
	elif goods.is_empty():
		problem = "Your bag has nothing to give yet.\nHarvest, cook or catch something first."
	if not problem.is_empty():
		var row := _card(box)
		row.add_child(_picture("gift", 84))
		var words := _label(problem, 20)
		words.custom_minimum_size.x = 480
		words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(words)
		_closable(box)
		return
	var ids := free.map(func(f: Dictionary) -> int: return int(f["id"]))
	if not _gift.get("friend", 0) in ids:
		_gift["friend"] = ids[0]
	if not _gift.get("item", "") in goods:
		_gift["item"] = goods[0]
	var notes: Dictionary = _catalog["post"]["notes"]
	if not notes.has(_gift.get("note", "")):
		_gift["note"] = notes.keys()[0]
	var send := _button("SendGift", "", func() -> void: action_requested.emit("send_gift", _gift.duplicate()), GREEN)
	send.custom_minimum_size.x = 470
	var amounts := HBoxContainer.new()
	var update := func() -> void:
		_gift["qty"] = clampi(_gift.get("qty", 1), 1, owned(_gift["item"]))
		for button: Button in amounts.get_children():
			button.disabled = int(button.text) > owned(_gift["item"])
			button.set_pressed_no_signal(int(button.text) == _gift["qty"])
		send.text = "Send %s x%d to %s" % [_catalog["items"][_gift["item"]]["name"], _gift["qty"], free[ids.find(_gift["friend"])]["name"]]
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 18)
	box.add_child(columns)
	var column := func(title: String, content: Control, id: String, width: float) -> void:
		var part := VBoxContainer.new()
		part.add_theme_constant_override("separation", 6)
		part.add_child(_label(title, 18))
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_scrolled(part, content, id, 330).custom_minimum_size = Vector2(width, 330)
		columns.add_child(part)

	var people := VBoxContainer.new()
	var who := ButtonGroup.new()
	for friend: Dictionary in post["friends"]:
		var id := int(friend["id"])
		var button := _choice("GiftTo_%d" % id, friend["name"], who, func() -> void:
			_gift["friend"] = id
			update.call())
		button.disabled = friend["given"]
		button.set_pressed_no_signal(id == _gift["friend"])
		if friend["given"]:
			button.text += " (sent)"
		people.add_child(button)
	column.call("1. To", people, "GiftTo", 220)

	var shelf := _shelf("Gift_", goods, _gift["item"], func(item: String) -> void:
		_gift["item"] = item
		update.call())
	column.call("2. Gift", shelf, "GiftWhat", 430)

	var cards := VBoxContainer.new()
	var words := ButtonGroup.new()
	for note: String in notes:
		var button := _choice("Note_" + note, notes[note], words, func() -> void: _gift["note"] = note)
		button.set_pressed_no_signal(note == _gift["note"])
		cards.add_child(button)
	column.call("3. Note", cards, "GiftNote", 330)

	var last := HBoxContainer.new()
	last.alignment = BoxContainer.ALIGNMENT_CENTER
	last.add_theme_constant_override("separation", 12)
	last.add_child(_label("How many?", 19))
	var many := ButtonGroup.new()
	for qty in range(1, int(_catalog["post"]["most"]) + 1):
		var button := _choice("GiftQty_%d" % qty, str(qty), many, func() -> void:
			_gift["qty"] = qty
			update.call())
		button.custom_minimum_size.x = 60
		amounts.add_child(button)
	last.add_child(amounts)
	last.add_child(send)
	_closable(box)
	box.add_child(last)
	var rest := _label("You can send %d more %s today, one to each friend." % [left, "gift" if left == 1 else "gifts"], 17)
	rest.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(rest)
	update.call()


## Things from the bag to pick one from.
func _shelf(prefix: String, goods: Array, chosen: String, on_pick: Callable) -> GridContainer:
	var shelf := GridContainer.new()
	shelf.columns = 4
	shelf.add_theme_constant_override("h_separation", 8)
	shelf.add_theme_constant_override("v_separation", 8)
	var group := ButtonGroup.new()
	for item: String in goods:
		var button := _item_choice(prefix + item, item, "x%d" % owned(item), group, on_pick.bind(item))
		button.set_pressed_no_signal(item == chosen)
		shelf.add_child(button)
	return shelf


func _item_choice(id: String, icon: String, note: String, group: ButtonGroup, on_press: Callable) -> Button:
	var button := _choice(id, "", group, on_press)
	button.custom_minimum_size = Vector2(100, 100)
	var picture := _picture(icon, 60)
	picture.position = Vector2(20, 9)
	button.add_child(picture)
	var text := _label(note, 16)
	text.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	text.grow_vertical = Control.GROW_DIRECTION_BEGIN
	text.offset_bottom = -9
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_child(text)
	return button


# --- Players' Market ---

func is_bazaar_open() -> bool:
	return not _bazaar_page.is_empty()


func _open_bazaar_page(page: String) -> VBoxContainer:
	var box := _open_panel("Players' Market")
	_bazaar_page = page
	box.add_theme_constant_override("separation", 12)
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 12)
	var sold := _sold_offers().size()
	var group := ButtonGroup.new()
	for tab: Array in [["buy", "Buy", func() -> void: bazaar_pressed.emit(_bazaar_item)], ["stall", "My stall (%d sold!)" % sold if sold > 0 else "My stall", func() -> void: open_stall.call_deferred()]]:
		var button := _choice("Bazaar_" + tab[0], tab[1], group, tab[2])
		button.custom_minimum_size.x = 220
		button.set_pressed_no_signal(tab[0] == page)
		tabs.add_child(button)
	box.add_child(tabs)
	if not _state["bazaar"]["open"]:
		box.add_child(_centered_line("Kardo: Welcome! Finish your First steps quests, then you can trade here."))
	return box


func _sold_offers() -> Array:
	return _state["bazaar"]["stall"].filter(func(o: Dictionary) -> bool: return o["sold"])


## What other players sell.
func open_bazaar(view: Dictionary) -> void:
	_bazaar_item = view["item"]
	var box := _open_bazaar_page("buy")
	var left := int(_state["bazaar"]["left"])
	if view["kinds"].is_empty():
		var empty := _card(box)
		empty.add_child(_picture("basket", 110))
		var words := _label("Nothing is for sale right now.\nBe the first! Open My stall and sell something.", 20)
		words.name = "NoOffers"
		words.custom_minimum_size.x = 520
		words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty.add_child(words)
		_closable(box)
		return
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 18)
	box.add_child(columns)
	var kinds := GridContainer.new()
	kinds.columns = 3
	kinds.add_theme_constant_override("h_separation", 8)
	kinds.add_theme_constant_override("v_separation", 8)
	var group := ButtonGroup.new()
	var all := _item_choice("Kind_all", "basket", "All", group, func() -> void: bazaar_pressed.emit(""))
	all.set_pressed_no_signal(_bazaar_item.is_empty())
	kinds.add_child(all)
	for kind: Dictionary in view["kinds"]:
		var button := _item_choice("Kind_" + kind["item"], kind["item"], str(int(kind["offers"])), group, func() -> void: bazaar_pressed.emit(kind["item"]))
		button.set_pressed_no_signal(kind["item"] == _bazaar_item)
		kinds.add_child(button)
	var side := VBoxContainer.new()
	columns.add_child(side)
	_scrolled(side, kinds, "BazaarKinds", 400).custom_minimum_size = Vector2(326, 400)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 10)
	for offer: Dictionary in view["offers"]:
		var id := int(offer["id"])
		var cost := int(offer["qty"]) * int(offer["price"])
		var card := _card(rows)
		card.add_child(_picture(offer["item"], 64))
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.add_theme_constant_override("separation", 0)
		words.add_child(_label("%s x%d" % [_catalog["items"][offer["item"]]["name"], offer["qty"]], 21))
		var note := _label("from %s, %s each" % [offer["seller"], _coins_text(int(offer["price"]))], 16)
		note.add_theme_color_override("font_color", Ui.ACCENT)
		words.add_child(note)
		card.add_child(words)
		var buy := _button("BuyOffer_%d" % id, _coins_text(cost), func() -> void: action_requested.emit("buy_offer", {"offer": id}), GREEN)
		buy.custom_minimum_size.x = 150
		buy.disabled = cost > int(_state["coins"]) or left <= 0 or not _state["bazaar"]["open"]
		card.add_child(buy)
	if view["offers"].is_empty():
		rows.add_child(_centered_line("Nothing is left of this."))
	var shop := VBoxContainer.new()
	columns.add_child(shop)
	_scrolled(shop, rows, "BazaarOffers", 400).custom_minimum_size = Vector2(610, 400)
	box.add_child(_centered_line("You have %s. You can buy %d more times today." % [_coins_text(int(_state["coins"])), left] if left > 0 else "That is enough shopping for today. Come back tomorrow!"))
	_closable(box)


func _coins_text(count: int) -> String:
	return "1 coin" if count == 1 else "%s coins" % _number(count)


## What this player sells, one card for each place on the stall.
func open_stall() -> void:
	var box := _open_bazaar_page("stall")
	_redraw_modal = open_stall
	var rules: Dictionary = _catalog["bazaar"]
	var stall: Array = _state["bazaar"]["stall"]
	var earned := 0
	for offer: Dictionary in _sold_offers():
		earned += int(offer["qty"]) * int(offer["price"])
	if earned > 0:
		box.add_child(_button("TakeEarnings", "Take your %s!" % _coins_text(earned), func() -> void: action_requested.emit("take_earnings", {}), GREEN))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	for i in int(rules["offers"]):
		var card := _card(grid)
		card.custom_minimum_size = Vector2(440, 76)
		if i >= stall.size():
			var add := _button("Sell_%d" % i, "+ Sell something", func() -> void: open_sale.call_deferred(), BROWN)
			add.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			add.disabled = not _state["bazaar"]["open"]
			card.add_child(add)
			continue
		var offer: Dictionary = stall[i]
		var id := int(offer["id"])
		card.add_child(_picture(offer["item"], 64))
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.add_theme_constant_override("separation", 0)
		words.add_child(_label("%s x%d" % [_catalog["items"][offer["item"]]["name"], offer["qty"]], 20))
		var wait: float = float(offer["endsAt"]) - clock.call()
		var cost := _coins_text(int(offer["qty"]) * int(offer["price"]))
		var note := _label("Sold for %s!" % cost if offer["sold"] else "%s, %s left" % [cost, duration(wait)] if wait > 0.0 else "Nobody bought it", 16)
		note.add_theme_color_override("font_color", Ui.GOOD if offer["sold"] else Ui.ACCENT)
		words.add_child(note)
		card.add_child(words)
		if not offer["sold"]:
			card.add_child(_button("TakeBack_%d" % id, "Take back", func() -> void: action_requested.emit("take_back", {"offer": id}), BROWN))
	box.add_child(grid)
	box.add_child(_centered_line("Your stall sells for you, also while you are away."))
	_closable(box)


## Picks what to sell, how many and for how much.
func open_sale() -> void:
	var goods: Array = _catalog["items"].keys().filter(func(item: String) -> bool: return _catalog["items"][item].has("sellPrice") and owned(item) > 0)
	if goods.is_empty():
		toast("Your bag has nothing to sell yet. Harvest, cook or catch something first.")
		return
	var box := _open_panel("Sell something")
	_bazaar_page = "sale"
	var rules: Dictionary = _catalog["bazaar"]
	if not _sale.get("item", "") in goods:
		_sale = {"item": goods[0]}
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	box.add_child(columns)
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 430
	side.add_theme_constant_override("separation", 12)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	var picture := _picture(_sale["item"], 96)
	top.add_child(picture)
	var title := _label("", 22)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(title)
	side.add_child(top)
	side.add_child(_label("How many?", 19))
	var amounts := HBoxContainer.new()
	amounts.add_theme_constant_override("separation", 8)
	side.add_child(amounts)
	side.add_child(_label("Price for each", 19))
	var pricing := HBoxContainer.new()
	pricing.alignment = BoxContainer.ALIGNMENT_CENTER
	pricing.add_theme_constant_override("separation", 14)
	side.add_child(pricing)
	var sell := _button("PutUp", "", func() -> void: action_requested.emit("offer", _sale.duplicate()), GREEN)
	var price := _label("", 24)
	price.custom_minimum_size.x = 150
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hint := _centered_line("")
	var steps: Array[Button] = []
	var update := func() -> void:
		var item: String = _sale["item"]
		var worth := int(_catalog["items"][item]["sellPrice"])
		var top_price := worth * int(rules["priceUp"])
		var most := mini(owned(item), int(rules["most"]))
		_sale["qty"] = clampi(_sale.get("qty", most), 1, most)
		_sale["price"] = clampi(_sale.get("price", roundi(worth * 1.5)), worth, top_price)
		picture.texture = load("res://art/%s.png" % item)
		title.text = "%s\nYou have %d" % [_catalog["items"][item]["name"], owned(item)]
		for button: Button in amounts.get_children():
			var count := most if button.name == "Qty_all" else int(button.text)
			button.disabled = count > most
			button.set_pressed_no_signal(count == _sale["qty"])
			if button.name == "Qty_all":
				button.text = "All" if most == owned(item) else str(most)
		price.text = _coins_text(_sale["price"])
		steps[0].disabled = _sale["price"] <= worth
		steps[1].disabled = _sale["price"] >= top_price
		hint.text = "The Market pays %s each." % _coins_text(worth)
		sell.text = "Sell %d for %s" % [_sale["qty"], _coins_text(_sale["qty"] * _sale["price"])]
	var many := ButtonGroup.new()
	for count: String in ["1", "5", "10", "all"]:
		var button := _choice("Qty_" + count, count, many, func() -> void:
			_sale["qty"] = mini(owned(_sale["item"]), int(rules["most"])) if count == "all" else int(count)
			update.call())
		amounts.add_child(button)
	for step: Array in [["Cheaper", "-", -1], ["Dearer", "+", 1]]:
		var button := _button(step[0], step[1], func() -> void:
			# Dear goods change in bigger steps.
			_sale["price"] += step[2] * maxi(1, roundi(int(_catalog["items"][_sale["item"]]["sellPrice"]) / 20.0))
			update.call(), BROWN)
		button.custom_minimum_size = Vector2(80, 56)
		steps.append(button)
	pricing.add_child(steps[0])
	pricing.add_child(price)
	pricing.add_child(steps[1])
	side.add_child(hint)
	var shelf := _shelf("Sale_", goods, _sale["item"], func(item: String) -> void:
		_sale = {"item": item}
		update.call())
	var bag := VBoxContainer.new()
	bag.add_theme_constant_override("separation", 6)
	bag.add_child(_label("From your bag", 19))
	columns.add_child(bag)
	_scrolled(bag, shelf, "BazaarSale", 340).custom_minimum_size = Vector2(430, 340)
	columns.add_child(side)
	var last := HBoxContainer.new()
	last.alignment = BoxContainer.ALIGNMENT_CENTER
	last.add_theme_constant_override("separation", 12)
	sell.custom_minimum_size.x = 420
	last.add_child(sell)
	_go_back(box, func() -> void: open_stall.call_deferred())
	box.add_child(last)
	box.add_child(_centered_line("What nobody buys in %d hours, you can take back." % int(rules["hours"])))
	update.call()


func _friend_row(rows: VBoxContainer, title: String, note: String, color: Color, buttons: Array) -> void:
	var row := _card(rows, 6)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 0)
	words.add_child(_label(title, 20))
	var line := _label(note, 16)
	line.add_theme_color_override("font_color", color)
	words.add_child(line)
	row.add_child(words)
	for button: Button in buttons:
		row.add_child(button)


func _ask_unfriend(id: int, friend_name: String, list: Dictionary) -> void:
	var box := _open_panel("Remove %s?" % friend_name)
	box.add_child(_label("You will no longer be friends. Nobody is told.", 19))
	box.add_child(_button("UnfriendYes", "Remove friend", func() -> void: friend_action.emit("/remove", {"id": id}), RED))
	box.add_child(_button("Back", "Keep friend", func() -> void: open_friends.call_deferred(list), GREEN))


## While the line is out, the button pulls it in.
func show_fishing(line_is_out: bool) -> void:
	_fish_label.text = "Pull!" if line_is_out else "Fish"
	if line_is_out:
		toast("Wait... Tap when the float dips!", 1.6)


const TRICKS := {"sit": "Sit", "spin": "Spin", "roll": "Roll over"}


## Where to get a pet, one page for each kind. The finest ones come first.
func open_adoption(kind := "") -> void:
	var rules: Dictionary = _catalog["pets"]
	if kind.is_empty():
		kind = _pet_page
	_pet_page = kind
	var box := _open_panel("A home for everyone")
	_redraw_modal = open_adoption
	var full: bool = _state["pets"].size() >= int(rules["max"])
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 10)
	for page: String in ["llama", "dog", "cat", "bird"]:
		tabs.add_child(_button("Pets_" + page, {"llama": "Llamas", "dog": "Dogs", "cat": "Cats", "bird": "Birds"}[page], open_adoption.bind(page), GREEN if page == kind else BROWN))
	tabs.add_child(_cash_button("PetCash"))
	box.add_child(tabs)
	if full:
		box.add_child(_centered_line("Lea: You have all the pets a farm can hold. Thank you!"))
	var about: Dictionary = rules["kinds"][kind]
	var coats: Array = about["coats"].keys()
	var grid := GridContainer.new()
	grid.columns = mini(3, coats.size() if coats.size() < 4 else 3)
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	var fine: Array = coats.filter(func(coat: String) -> bool: return about["premium"].has(coat))
	for coat: String in fine + coats.filter(func(each: String) -> bool: return not each in fine):
		var card := _card(grid)
		if coat in fine:
			(card.get_parent() as PanelContainer).add_theme_stylebox_override("panel", Ui.card(8, Ui.FINE))
		card.add_child(_picture("%s_%s" % [kind, coat], 104 if coats.size() > 3 else 150))
		var side := VBoxContainer.new()
		side.custom_minimum_size.x = 164
		side.alignment = BoxContainer.ALIGNMENT_CENTER
		side.add_child(_label(about["coats"][coat], 19))
		if coat in fine:
			var tag := _label("Premium", 15)
			tag.add_theme_color_override("font_color", Ui.ACCENT)
			side.add_child(tag)
		var given := _is_given(kind, coat)
		var take := _button("Adopt_%s_%s" % [kind, coat], "Take it home" if given else _number(_pet_price(kind, coat)), open_adopt.bind(kind, coat, about["names"][coats.find(coat)]), GREEN)
		if not given:
			Ui.icon(take, load("res://art/cash.png"), 32.0)
		take.disabled = full
		side.add_child(take)
		card.add_child(side)
	var middle := CenterContainer.new()
	middle.add_child(grid)
	_scrolled(box, middle, "adoption_" + kind, 400.0)
	box.add_child(_centered_line({
		"llama": "Fine llamas live on your farm and walk with you there.",
		"dog": "Dogs walk with you on your farm. With a town license one may come to town too.",
		"cat": "Cats walk with you on your farm and in your house.",
		"bird": "Tame birds fly freely over your farm, and never leave it.",
	}[kind] + " Pets need no food and never fall ill."))
	var last := HBoxContainer.new()
	last.alignment = BoxContainer.ALIGNMENT_CENTER
	last.add_theme_constant_override("separation", 12)
	if kind == "dog" and not _state["petRules"]["licensed"]:
		last.add_child(_button("License", "Town license for dogs", open_license.bind(open_adoption), BLUE))
	_closable(box)
	box.add_child(last)


func _pet_price(kind: String, coat: String) -> int:
	var about: Dictionary = _catalog["pets"]["kinds"][kind]
	return int(about["premium"].get(coat, about["cash"]))


## One that was paid before there was LlamaCash. Only ordinary ones.
func _is_given(kind: String, coat: String) -> bool:
	return int(_state["petRules"]["paid"][kind]) > 0 and not _catalog["pets"]["kinds"][kind]["premium"].has(coat)


## Its name and its price. Nothing is paid before the last button.
func open_adopt(kind: String, coat: String, idea: String) -> void:
	var about: Dictionary = _catalog["pets"]["kinds"][kind]
	var cost := 0 if _is_given(kind, coat) else _pet_price(kind, coat)
	var box := _open_panel(about["coats"][coat])
	_redraw_modal = open_adopt.bind(kind, coat, idea)
	var picture := _picture("%s_%s" % [kind, coat], 190)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(picture)
	if int(_state["cash"]) < cost:
		_too_little(box, cost)
	else:
		box.add_child(_centered_line("What is its name?"))
		var edit := LineEdit.new()
		edit.name = "NewPetName"
		edit.text = idea
		edit.max_length = 16
		edit.custom_minimum_size.x = 420
		box.add_child(edit)
		if cost > 0:
			box.add_child(_centered_line("Paid once. You have %s LlamaCash." % _number(int(_state["cash"]))))
		box.add_child(_button("AdoptNow", "Take it home" if cost == 0 else "Take it home for %d LlamaCash" % cost, func() -> void:
			var called := edit.text.strip_edges()
			close_modal()
			action_requested.emit("adopt_pet", {"kind": kind, "coat": coat, "name": called}), GREEN))
	_go_back(box, open_adoption)


## Says how much is missing, and where to get it.
func _too_little(box: Container, cost: int) -> void:
	box.add_child(_centered_line("This costs %d LlamaCash. You have %s, so you need %s more." % [cost, _number(int(_state["cash"])), _number(cost - int(_state["cash"]))]))
	box.add_child(_button("GetCash", "Get LlamaCash", func() -> void: cash_pressed.emit(), GREEN))


# --- LlamaCash: real money. The server gives it once the payment has arrived; these panels cannot. ---

func _cash_button(id: String) -> Button:
	var button := _button(id, _number(int(_state["cash"])) if _state else "0", func() -> void: cash_pressed.emit(), Ui.PURPLE)
	button.tooltip_text = "LlamaCash"
	if id != "Cash":  # that one has it over its end
		Ui.icon(button, load("res://art/cash.png"), 32.0)
	return button


func open_cash(wallet: Dictionary) -> void:
	var box := _open_panel("LlamaCash")
	_redraw_modal = func() -> void:
		wallet["cash"] = _state["cash"]
		open_cash(wallet)
	var have := HBoxContainer.new()
	have.alignment = BoxContainer.ALIGNMENT_CENTER
	have.add_theme_constant_override("separation", 12)
	have.add_child(_picture("cash", 64))
	have.add_child(_label("You have %s" % _number(int(wallet["cash"])), 28))
	box.add_child(have)
	box.add_child(_centered_line("PHP 1 is 1 LlamaCash. It gets you premium pets\nand the license that lets a dog come to town."))
	if not wallet["open"]:
		box.add_child(_centered_line("Buying LlamaCash is not open yet. Please come back soon!"))
	elif _state["account"].is_empty():
		box.add_child(_centered_line("Save your farm first, so that what you buy is never lost."))
		_sign_in_buttons(box, _state["account"], func() -> void: cash_pressed.emit())
	else:
		if wallet["test"]:
			box.add_child(_centered_line("TEST MODE: no real money is taken."))
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 12)
		for pesos: int in _catalog["cash"]["packs"]:
			var card := _card(grid)
			card.add_child(_picture("cash", 60))
			var side := VBoxContainer.new()
			side.custom_minimum_size.x = 150
			side.add_child(_label(_number(pesos), 24))
			side.add_child(_button("TopUp_%d" % pesos, "PHP %s" % _number(pesos), func() -> void: topup_chosen.emit(pesos), GREEN))
			card.add_child(side)
		box.add_child(grid)
		box.add_child(_centered_line("Pay with GCash, Maya, QR Ph or a card on the safe page of PayMongo.\nIf you are under 18, ask a parent first."))
	var last := HBoxContainer.new()
	last.alignment = BoxContainer.ALIGNMENT_CENTER
	last.add_theme_constant_override("separation", 12)
	last.add_child(_button("SeePets", "Premium pets", open_adoption.bind("llama"), BLUE))
	if not wallet["history"].is_empty():
		last.add_child(_button("CashHistory", "History", open_cash_history.bind(wallet), BROWN))
	_closable(box)
	box.add_child(last)


func open_cash_history(wallet: Dictionary) -> void:
	var box := _open_panel("LlamaCash history")
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 560
	for entry: Dictionary in wallet["history"]:
		var what: String = entry["what"]
		var parts := what.split("_")
		if parts.size() == 2 and _catalog["pets"]["kinds"].has(parts[0]):
			what = _catalog["pets"]["kinds"][parts[0]]["coats"].get(parts[1], what)
		else:
			what = {"topup": "Bought", "admin": "Changed by the game team", "license": "Town license for dogs"}.get(what, what)
		var line := HBoxContainer.new()
		var words := _label("%s   %s" % [Time.get_date_string_from_unix_time(int(entry["at"] / 1000.0)), what], 19)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(words)
		line.add_child(_label("%+d" % int(entry["amount"]), 20))
		list.add_child(line)
	_scrolled(box, list, "cash_history", 360.0)
	_go_back(box, open_cash.bind(wallet))


## While the player pays in the browser. The game keeps asking the server until it arrives.
func open_paying(pesos: int, url: String) -> void:
	var box := _open_panel("Paying PHP %s" % _number(pesos))
	paying = true
	_toast.hide()
	var picture := _picture("cash", 110)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(picture)
	box.add_child(_centered_line("Pay on the page that opened in your browser, then come back here.\nYour LlamaCash arrives by itself, usually within a minute."))
	box.add_child(_button("OpenPayment", "Open the payment page", func() -> void: payment_page_pressed.emit(url), GREEN))
	box.add_child(_button("CheckPayment", "I have paid", func() -> void: payment_checked.emit(), BLUE))
	_closable(box)


## One button with a face for each pet.
func _my_pets(box: Container, shown := -1) -> void:
	if _state["pets"].size() < (1 if shown < 0 else 2):
		return
	var line := GridContainer.new()
	line.columns = 4
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	line.add_theme_constant_override("h_separation", 12)
	line.add_theme_constant_override("v_separation", 8)
	for pet: Dictionary in _state["pets"]:
		var face := _button("Pet_%d" % pet["id"], pet["name"], open_pet.bind(int(pet["id"])), Ui.ORANGE if pet["along"] else BROWN)
		Ui.icon(face, load("res://art/%s_%s.png" % [pet["kind"], pet["coat"]]), 42.0)
		face.disabled = int(pet["id"]) == shown
		line.add_child(face)
	box.add_child(line)


func open_pet(id: int) -> void:
	var found: Array = _state["pets"].filter(func(p: Dictionary) -> bool: return int(p["id"]) == id)
	if found.is_empty():
		return
	var pet: Dictionary = found[0]
	var rules: Dictionary = _catalog["pets"]
	var about: Dictionary = rules["kinds"][pet["kind"]]
	var box := _open_panel(pet["name"])
	_redraw_modal = open_pet.bind(id)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 20)
	top.add_child(_picture("%s_%s" % [pet["kind"], pet["coat"]], 130))
	var side := VBoxContainer.new()
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.custom_minimum_size.x = 470
	var days := int((clock.call() - pet["bornAt"]) / 86400000.0)
	side.add_child(_label("%s, with you %s" % [about["name"] if clock.call() >= pet["grownAt"] else about["baby"], "since today" if days == 0 else "for %d day%s" % [days, "" if days == 1 else "s"]], 20))
	var most := 0
	for trick: String in rules["tricks"]:
		most = maxi(most, int(rules["tricks"][trick]))
	var hearts := HBoxContainer.new()
	hearts.name = "Bond"
	for i in most:
		var heart := _picture("heart", 34)
		heart.modulate = Color.WHITE if i < int(pet["bond"]) else Color(0.36, 0.24, 0.13, 0.3)
		hearts.add_child(heart)
	side.add_child(hearts)
	var ready: bool = clock.call() >= pet["cuddleAt"]
	side.add_child(_label("It would love a cuddle!" if ready else "It had its cuddle today. It still likes more!", 17))
	top.add_child(side)
	box.add_child(top)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	# The first cuddle of the day counts. More are just for fun.
	row.add_child(_button("Cuddle", "Cuddle", func() -> void:
		close_modal()
		if ready:
			action_requested.emit("cuddle", {"pet": id})
		else:
			trick_pressed.emit(id, "rub" if pet["kind"] == "cat" else "wag"), GREEN))
	for trick: String in rules["tricks"]:
		var after := int(rules["tricks"][trick])
		var known := int(pet["bond"]) >= after
		var button := _button("Trick_" + trick, TRICKS[trick] if known else "%s: %d hearts" % [TRICKS[trick], after] if after > 1 else "%s: 1 heart" % TRICKS[trick], func() -> void:
			close_modal()
			trick_pressed.emit(id, trick), BLUE)
		button.disabled = not known
		row.add_child(button)
	for button: Button in row.get_children():
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(row)
	var naming := HBoxContainer.new()
	naming.add_theme_constant_override("separation", 12)
	var edit := LineEdit.new()
	edit.name = "PetNewName"
	edit.placeholder_text = "Another name"
	edit.max_length = 16
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	naming.add_child(edit)
	naming.add_child(_button("NamePet", "Save name", func() -> void: action_requested.emit("name_pet", {"pet": id, "name": edit.text.strip_edges()}), BLUE))
	box.add_child(naming)
	var ways := HBoxContainer.new()
	ways.add_theme_constant_override("separation", 12)
	box.add_child(ways)
	ways.add_child(_button("WalkPet", "Stay at home" if pet["along"] else "Follow me", func() -> void: action_requested.emit("walk_pet", {"pet": null if pet["along"] else id}), BLUE))
	if pet["kind"] == "dog":
		_license_row(ways, open_pet.bind(id))
	for button: Button in ways.get_children():
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_my_pets(box, id)
	_closable(box)


func _license_row(box: Container, back: Callable) -> void:
	if not _state["petRules"]["licensed"]:
		box.add_child(_button("License", "Take your dog to town", open_license.bind(back), Ui.PURPLE))


func open_license(back: Callable) -> void:
	if _state["petRules"]["licensed"]:
		back.call()
		return
	var cost := int(_catalog["pets"]["license"]["cash"])
	var box := _open_panel("Town license for dogs")
	_redraw_modal = open_license.bind(back)
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 14)
	for face: String in ["dog_golden", "dog_husky", "dog_corgi"]:
		line.add_child(_picture(face, 110))
	box.add_child(line)
	box.add_child(_centered_line("With a license the dog that follows you also comes along to town,\nthe forest, the community farm and the farms of friends.\nPaid once, for all your dogs. Other pets stay on your farm."))
	if int(_state["cash"]) < cost:
		_too_little(box, cost)
	else:
		box.add_child(_button("BuyLicense", "Get the license for %d LlamaCash" % cost, func() -> void: action_requested.emit("buy_license", {}), GREEN))
	_go_back(box, back)


func open_vet() -> void:
	var box := _open_panel("Vet Clinic")
	_redraw_modal = open_vet
	var each := int(_catalog["vet"]["visitPrice"])
	var patients: Array = _state["animals"].filter(is_sick)
	var hello := _card(box)
	hello.add_child(_picture("sick" if patients.size() > 0 else "medicine", 84))
	var words := _label("", 20)
	words.custom_minimum_size.x = 560
	words.text = "Dr. Ana: All your animals are healthy. Good job!" if patients.is_empty() else "Dr. Ana: Poor little ones! Shall I look after them?"
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hello.add_child(words)
	if not patients.is_empty():
		var beds := HFlowContainer.new()
		beds.add_theme_constant_override("h_separation", 12)
		beds.add_theme_constant_override("v_separation", 10)
		beds.custom_minimum_size.x = 660
		for kind: String in _catalog["animals"]:
			var ill := patients.filter(func(a: Dictionary) -> bool: return a["kind"] == kind).size()
			if ill == 0:
				continue
			var bed := _card(beds)
			bed.add_child(_picture(kind, 56))
			bed.add_child(_label("%s\n%d ill" % [_catalog["animals"][kind]["name" if ill == 1 else "plural"], ill], 18))
		box.add_child(beds)
	var visit := _button("VetVisit", "Heal all for %d coins" % (each * patients.size()) if patients.size() > 0 else "Nobody is ill", func() -> void: action_requested.emit("vet_visit", {}), GREEN)
	visit.disabled = patients.is_empty() or int(_state["coins"]) < each * patients.size()
	box.add_child(visit)
	var medicine: String = _catalog["vet"]["medicine"]
	var price := int(_catalog["items"][medicine]["buyPrice"])
	_trade_buttons(_row(box, medicine, "Animal medicine\nHeals one animal at home", 230), "%d coins\nYou have %d" % [price, owned(medicine)], "buy", medicine, [["1", 1], ["5", 5]], int(_state["coins"]) / price, 120)
	box.add_child(_label("An animal that feels ill gives nothing until it is well.\nIt also gets better by itself after %d hours." % _catalog["vet"]["restHours"], 18))
	_closable(box)


func open_store() -> void:
	var box := _open_panel("General Store")
	_redraw_modal = open_store
	var rules: Dictionary = _catalog["supplies"]
	var goods := [
		[rules["fertilizer"]["item"], "A growing crop needs only half\nof the time that is left", [["1", 1], ["10", 10]]],
		[rules["sprinkler"]["decor"], "Crops you plant around it\ngrow %d%% faster" % roundi((rules["sprinkler"]["growth"] - 1.0) * 100.0), [["1", 1], ["2", 2]]],
		[rules["basket"]["item"], "One tap also harvests the same\nripe crop on the tiles around", [["1", 1]]],
		[_catalog["pests"]["spray"], "One spray chases away all the bugs\non your field", [["1", 1], ["5", 5]]],
	]
	for good: Array in goods:
		var item: String = good[0]
		var price := int(_catalog["items"][item]["buyPrice"])
		var card := _card(box)
		card.add_child(_picture(item, 84))
		var words := VBoxContainer.new()
		words.custom_minimum_size.x = 330
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.add_child(_label(_catalog["items"][item]["name"], 21))
		words.add_child(_label(good[1], 16))
		card.add_child(words)
		var once: bool = _catalog["items"][item].get("once", false)
		var mine := once and owned(item) > 0
		_trade_buttons(card, "Yours" if mine else "%d coins\nYou have %d" % [price, owned(item)], "buy", item, good[2], 0 if mine else int(_state["coins"]) / price, 120)
	box.add_child(_centered_line("Nita: Place the sprinkler with Edit. The rest is next to your seeds."))
	_closable(box)


## Everything the player can get on: vehicles, and horses that are grown.
func _rides() -> Array:
	var rides := []
	for vehicle: Dictionary in _state["vehicles"]:
		rides.append({"id": vehicle["kind"], "name": _catalog["vehicles"]["kinds"][vehicle["kind"]]["name"], "art": _vehicle_art(vehicle["kind"], vehicle["color"]), "cargo": int(_catalog["vehicles"]["kinds"][vehicle["kind"]]["cargo"]), "on": {"kind": vehicle["kind"]}})
	for horse: Dictionary in _animals("horse"):
		if clock.call() >= horse["grownAt"] and not is_sick(horse):
			rides.append({"id": "horse_%d" % int(horse["id"]), "name": horse["name"], "art": "horse_" + horse["coat"], "cargo": int(_catalog["horses"]["cargo"]), "on": {"kind": "horse", "animalId": int(horse["id"])}})
	return rides


## The button shows the vehicle, or a way to get off it.
func _draw_ride() -> void:
	_show_buttons()
	var rides := _rides()
	if rides.is_empty():
		return
	var shown: Dictionary = rides[-1]
	for one: Dictionary in rides:
		if _state["ride"] != null and one["on"]["kind"] == _state["ride"]["kind"] and one["on"].get("animalId") == (null if _state["horse"] == null else int(_state["horse"])):
			shown = one
	(_ride_button.get_child(0) as TextureRect).texture = load("res://art/%s.png" % shown["art"])
	(_ride_button.get_child(1) as Label).text = "Ride" if _state["ride"] == null else "Get off"


func _vehicle_art(kind: String, color: String) -> String:
	return "%s_%d" % [kind, maxi(0, _catalog["vehicles"]["colors"].find(color))]


func _toggle_ride() -> void:
	var rides := _rides()
	if _state["ride"] != null:
		ride_pressed.emit({"kind": null})
	elif rides.size() == 1:
		ride_pressed.emit(rides[0]["on"])
	else:
		var box := _open_panel("What will you ride?")
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		for one: Dictionary in rides:
			var button := _button("Ride_" + one["id"], "", func() -> void:
				close_modal()
				ride_pressed.emit(one["on"]), Ui.CREAM)
			button.custom_minimum_size = Vector2(150, 150)
			var picture := _picture(one["art"], 104)
			picture.position = Vector2(23, 6)
			button.add_child(picture)
			var text := _label(one["name"], 17)
			text.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
			text.grow_vertical = Control.GROW_DIRECTION_BEGIN
			text.offset_bottom = -8
			text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			button.add_child(text)
			row.add_child(button)
		box.add_child(row)
		_closable(box)


## Every horse with its name, its coat and its cloth.
func open_stable() -> void:
	var box := _open_panel("My horses")
	_redraw_modal = open_stable
	var rules: Dictionary = _catalog["horses"]
	var dyes: Array = _catalog["vehicles"]["colors"]
	var coins := int(_state["coins"])
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	for horse: Dictionary in _animals("horse"):
		var id := int(horse["id"])
		var pick: Dictionary = _groom_pick.get(id, {"coat": horse["coat"], "cloth": int(horse["cloth"])})
		var card := VBoxContainer.new()
		card.custom_minimum_size.x = 316
		card.add_theme_constant_override("separation", 8)
		_card(row).add_child(card)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 12)
		top.add_child(_picture("horse_" + pick["coat"], 104))
		var side := VBoxContainer.new()
		side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var edit := LineEdit.new()
		edit.name = "HorseName_%d" % id
		edit.text = horse["name"]
		edit.max_length = 16
		side.add_child(edit)
		side.add_child(_button("HorseRename_%d" % id, "Save name", func() -> void:
			action_requested.emit("rename", {"animalId": id, "name": edit.text.strip_edges()}), BLUE))
		top.add_child(side)
		card.add_child(top)
		card.add_child(_label("Coat: %s" % rules["coats"].filter(func(c: Dictionary) -> bool: return c["id"] == pick["coat"])[0]["name"], 17))
		var coats := HBoxContainer.new()
		var coat_group := ButtonGroup.new()
		for coat: Dictionary in rules["coats"]:
			var swatch := _swatch(coat["color"], coat_group, func() -> void:
				_groom_pick[id] = {"coat": coat["id"], "cloth": pick["cloth"]}
				open_stable())
			swatch.name = "coat_%d_%s" % [id, coat["id"]]
			swatch.custom_minimum_size = Vector2(56, 38)
			swatch.set_pressed_no_signal(coat["id"] == pick["coat"])
			coats.add_child(swatch)
		card.add_child(coats)
		card.add_child(_label("Saddle cloth", 17))
		var cloths := HBoxContainer.new()
		var cloth_group := ButtonGroup.new()
		for i in dyes.size():
			var swatch := _swatch(dyes[i], cloth_group, func() -> void:
				_groom_pick[id] = {"coat": pick["coat"], "cloth": i}
				open_stable())
			swatch.name = "cloth_%d_%d" % [id, i]
			swatch.custom_minimum_size = Vector2(56, 38)
			swatch.set_pressed_no_signal(i == pick["cloth"])
			cloths.add_child(swatch)
		card.add_child(cloths)
		var price := (0 if pick["coat"] == horse["coat"] else int(rules["coatPrice"])) + (0 if pick["cloth"] == int(horse["cloth"]) else int(rules["clothPrice"]))
		var change := _button("Groom_%d" % id, "Change for %d coins" % price if price > 0 else "Pick a new look", func() -> void:
			_groom_pick.erase(id)
			action_requested.emit("groom", {"animalId": id, "coat": pick["coat"], "cloth": pick["cloth"]}), BLUE)
		change.disabled = price == 0 or coins < price
		card.add_child(change)
		var on: bool = _state["horse"] != null and int(_state["horse"]) == id
		var left: float = horse["grownAt"] - clock.call()
		var ride := _button("RideHorse_%d" % id, "Get off" if on else "Feels ill" if is_sick(horse) else "Ride" if left <= 0.0 else "Grown up in %s" % duration(left), func() -> void:
			close_modal()
			ride_pressed.emit({"kind": null} if on else {"kind": "horse", "animalId": id}), GREEN)
		ride.disabled = not on and (left > 0.0 or is_sick(horse))
		card.add_child(ride)
	box.add_child(_centered_line("A horse is the fastest way to get around: %d%% faster than walking." % roundi((float(rules["speed"]) - 1.0) * 100.0)))
	_closable(box)


func open_vehicles() -> void:
	var box := _open_panel("Vehicle Shop")
	_redraw_modal = open_vehicles
	var rules: Dictionary = _catalog["vehicles"]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	for kind: String in rules["kinds"]:
		var vehicle: Dictionary = rules["kinds"][kind]
		var mine: Array = _state["vehicles"].filter(func(v: Dictionary) -> bool: return v["kind"] == kind)
		var now: String = mine[0]["color"] if mine.size() > 0 else ""
		var color: String = _paint_pick.get(kind, now if now else rules["colors"][rules["kinds"].keys().find(kind)])
		var card := _card(grid)
		card.add_child(_picture(_vehicle_art(kind, color), 150))
		var side := VBoxContainer.new()
		side.custom_minimum_size.x = 290
		side.add_theme_constant_override("separation", 6)
		side.add_child(_label(vehicle["name"], 21))
		side.add_child(_label("%d%% faster than walking, carries %d" % [roundi((vehicle["speed"] - 1.0) * 100.0), int(vehicle["cargo"])], 16))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 7)
		var group := ButtonGroup.new()
		for hex: String in rules["colors"]:
			var swatch := _swatch(hex, group, func() -> void:
				_paint_pick[kind] = hex
				open_vehicles())
			swatch.name = "paint_%s_%d" % [kind, rules["colors"].find(hex)]
			swatch.custom_minimum_size = Vector2(50, 40)
			swatch.set_pressed_no_signal(hex == color)
			row.add_child(swatch)
		side.add_child(row)
		var price := int(vehicle["price"] if now.is_empty() else rules["paintPrice"])
		var action := "buy_vehicle" if now.is_empty() else "paint_vehicle"
		var button := _button("%s_%s" % [action, kind], "%s coins" % _number(price) if now.is_empty() else "Yours" if now == color else "Paint it for %d coins" % price,
				func() -> void: action_requested.emit(action, {"kind": kind, "color": color}), BLUE)
		button.custom_minimum_size.y = 46
		button.disabled = now == color or int(_state["coins"]) < price
		side.add_child(button)
		card.add_child(side)
	box.add_child(grid)
	box.add_child(_centered_line("Joy: You buy it once and keep it. No fuel needed!"))
	_closable(box)


func open_bank() -> void:
	var box := _open_panel("Bank")
	_redraw_modal = open_bank
	var bank: Dictionary = _state["bank"]
	var rules: Dictionary = _catalog["bank"]
	var saved := int(bank["saved"])
	var hello := _card(box)
	hello.add_child(_picture("piggy", 150))
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 470
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_child(_label("Your savings", 19))
	var total := _label("%s coins" % _number(saved), 38)
	total.name = "Saved"
	total.add_theme_color_override("font_color", Ui.ACCENT)
	side.add_child(total)
	var promise := "Put some coins in, and they grow a little every night."
	if int(bank["next"]) > 0:
		promise = "+%d coins at midnight, in %s" % [bank["next"], duration(maxf(0.0, bank["nextAt"] - clock.call()))]
	elif saved > 0:
		var enough := ceili(100.0 / rules["percent"])
		promise = "Coins that stay here a whole day start to grow." if saved >= enough else "Save %d coins or more, and they start to grow." % enough
	side.add_child(_label(promise, 18))
	if int(bank["earned"]) > 0:
		side.add_child(_label("Earned so far: %s coins" % _number(int(bank["earned"])), 18))
	hello.add_child(side)
	for way: Array in [["save", "Put in", int(_state["coins"]), "You have %s", GREEN], ["take", "Take out", saved, "In the bank: %s", BLUE]]:
		var row := _card(box)
		var words := _label("%s\n%s" % [way[1], way[3] % _number(way[2])], 18)
		words.custom_minimum_size.x = 200
		row.add_child(words)
		for part: Array in [["10", 10], ["50", 50], ["100", 100], ["all", way[2]]]:
			var button := _button("%s_%s" % [way[0], part[0]], str(part[0]).capitalize(), action_requested.emit.bind(way[0] + "_coins", {"amount": part[1]}), way[4])
			button.custom_minimum_size.x = 96
			button.disabled = part[1] < 1 or part[1] > way[2]
			row.add_child(button)
	box.add_child(_centered_line("Ramon: You earn %d%% every night, up to %d coins.\nYou can take your coins out any time." % [rules["percent"], rules["mostPerDay"]]))
	_closable(box)


func open_fishing_shop() -> void:
	var box := _open_panel("Fishing Shop")
	_redraw_modal = open_fishing_shop
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	box.add_child(rows)
	var bait: String = _catalog["fishing"]["bait"]
	var price := int(_catalog["items"][bait]["buyPrice"])
	_trade_buttons(_row(rows, bait, "Bait\nOne for each try", 170), "%d coins\nYou have %d" % [price, owned(bait)], "buy", bait, [["1", 1], ["10", 10]], int(_state["coins"]) / price, 120)
	for fish: String in _catalog["fishing"]["fish"]:
		_sell_row(rows, fish, "%s\n%s" % [_catalog["items"][fish]["name"], _catalog["fishing"]["fish"][fish]["hint"]], 170)
	box.add_child(_label("Press Fish to go to the dock. Tap when the float dips.", 18))
	_closable(box)


func _sell_row(parent: Container, item: String, title: String, width := 150) -> void:
	var stock := owned(item)
	_trade_buttons(_row(parent, item, title, width), "%d coins\nYou have %d" % [_catalog["items"][item]["sellPrice"], stock], "sell", item, [["1", 1], ["all", clampi(stock, 1, 999)]], stock, 120)


## Counts the rest since the server last said how much there was.
func energy() -> int:
	var rules: Dictionary = _catalog["energy"]
	var rested := maxi(0, floori((clock.call() - _state["energy"]["at"]) / (rules["restSeconds"] * 1000.0)))
	return mini(int(_state["energy"]["amount"]) + rested, int(rules["max"]))


func is_tired() -> bool:
	return energy() < int(_catalog["energy"]["low"])


func _draw_energy() -> void:
	_energy_bar.max_value = _catalog["energy"]["max"]
	_energy_bar.value = energy()
	_energy_bar.add_theme_stylebox_override("fill", Ui.juice(GREEN if boost_left() > 0.0 else RED if is_tired() else Ui.GOLD))
	_energy_text.text = "%d / %d" % [energy(), _catalog["energy"]["max"]]


## How long the vitamins still work, in milliseconds.
func boost_left() -> float:
	return maxf(0.0, _state["health"]["boostUntil"] - clock.call())


## The vitamins in the bag, to take now.
func _vitamins_row(box: Container) -> void:
	var item: String = _catalog["health"]["vitamins"]
	var row := _card(box)
	row.add_child(_picture(item, 72))
	var words := _label("", 18)
	words.custom_minimum_size.x = 400
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.text = "Vitamins work for %s more.\nFarm work uses no energy now!" % duration(boost_left()) if boost_left() > 0.0 else "Vitamins  x%d\nFarm work uses no energy for %d minutes." % [owned(item), _catalog["health"]["boostMinutes"]]
	row.add_child(words)
	var take := _button("TakeVitamins", "Take one", func() -> void: action_requested.emit("take_vitamins", {}), GREEN)
	take.disabled = owned(item) == 0 or boost_left() > 0.0
	take.custom_minimum_size.x = 130
	row.add_child(take)


func open_hospital() -> void:
	var box := _open_panel("Hospital")
	_redraw_modal = open_hospital
	var rules: Dictionary = _catalog["health"]
	var hello := _card(box)
	hello.add_child(_picture("stethoscope", 96))
	var words := _label("Doc Ben: Hello! Here is today's tip.\n%s" % rules["tips"][int(clock.call() / 86400000.0) % rules["tips"].size()], 19)
	words.custom_minimum_size.x = 540
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hello.add_child(words)
	var visit := _button("Checkup", "", func() -> void: action_requested.emit("checkup", {}), GREEN)
	box.add_child(visit)
	_update_modal = func() -> void:
		var wait: float = _state["health"]["checkupAt"] - clock.call()
		visit.disabled = wait > 0.0 or energy() >= int(_catalog["energy"]["max"])
		visit.text = "Next free check-up in %s" % duration(wait) if wait > 0.0 else "You are full of energy. Come back when you are tired!" if visit.disabled else "Free check-up: +%d energy" % rules["checkup"]
	_update_modal.call()
	var item: String = rules["vitamins"]
	var price := int(_catalog["items"][item]["buyPrice"])
	_trade_buttons(_row(box, item, "Vitamins\nWork without using energy", 230), "%d coins\nYou have %d" % [price, owned(item)], "buy", item, [["1", 1], ["5", 5]], int(_state["coins"]) / price, 120)
	if owned(item) > 0 or boost_left() > 0.0:
		_vitamins_row(box)
	_closable(box)


## What is in the bag to eat.
func open_energy() -> void:
	var box := _open_panel("Energy")
	_redraw_modal = open_energy
	var rules: Dictionary = _catalog["energy"]
	box.add_child(_label("Farm work uses energy. When it is low, you walk slower.\nYou rest all the time, even while the game is closed: +1 every %d minutes." % (int(rules["restSeconds"]) / 60), 18))
	if owned(_catalog["health"]["vitamins"]) > 0 or boost_left() > 0.0:
		_vitamins_row(box)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 10)
	for item: String in rules["food"]:
		if owned(item) > 0:
			_food(grid, item, "%s  x%d" % [_catalog["items"][item]["name"], owned(item)], int(rules["food"][item]), "Eat", "eat", true)
	if grid.get_child_count() > 0:
		_scrolled(box, grid, "Energy", 320)
	else:
		grid.free()
		box.add_child(_label("Nothing to eat in your bag. Grow tomatoes or carrots, make food\nunder Craft, or visit the Cafe or the Restaurant in town.", 18))
	_closable(box)


## The Cafe or the Restaurant.
func open_menu(building: String) -> void:
	var box := _open_panel(TownScenery.BUILDINGS[building]["name"])
	_redraw_modal = open_menu.bind(building)
	var menu: Dictionary = _catalog["energy"]["menus"][building]
	for dish: String in menu:
		_food(box, dish, menu[dish]["name"], int(menu[dish]["energy"]), "%d coins" % menu[dish]["price"], "eat_out", int(_state["coins"]) >= int(menu[dish]["price"]))
	var note := _label("", 18)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(note)
	_update_modal = func() -> void:
		note.text = "You are full of energy. Come back when you are hungry!" if energy() >= int(_catalog["energy"]["max"]) else "Your energy: %d of %d" % [energy(), _catalog["energy"]["max"]]
	_update_modal.call()
	_closable(box)


func _food(parent: Container, item: String, title: String, gives: int, text: String, action: String, affordable: bool) -> void:
	var row := _card(parent)
	row.add_child(_picture(item, 72))
	var words := VBoxContainer.new()
	words.custom_minimum_size.x = 220
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_child(_label(title, 20))
	var note := _label("+%d energy" % gives, 16)
	note.add_theme_color_override("font_color", Ui.ACCENT)
	words.add_child(note)
	row.add_child(words)
	var button := _button("%s_%s" % [action, item], text, func() -> void: action_requested.emit(action, {"item": item}), GREEN)
	button.custom_minimum_size.x = 130
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.disabled = not affordable or energy() >= int(_catalog["energy"]["max"])
	row.add_child(button)


func _finished_crafts() -> int:
	return _state["crafts"].filter(func(c: Dictionary) -> bool: return clock.call() >= c["readyAt"]).size()


func open_craft() -> void:
	var box := _open_panel("Craft")
	_redraw_modal = open_craft
	var crafts: Array = _state["crafts"]
	var spots := HBoxContainer.new()
	spots.add_theme_constant_override("separation", 14)
	box.add_child(spots)
	var times: Array[Label] = []
	var room := int(_state["workshop"]["spots"])
	for i in room:
		var row := _card(spots)
		row.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.custom_minimum_size.y = 56
		if i < crafts.size():
			row.add_child(_picture(crafts[i]["item"], 52))
		var text := _label("Empty spot", 17)
		row.add_child(text)
		times.append(text)
	var take := _button("TakeCrafts", "Collect", func() -> void: action_requested.emit("take_crafts", {}), GREEN)
	take.custom_minimum_size.x = 150
	spots.add_child(take)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	var locked := 0
	for item: String in _state["workshop"]["recipes"]:  # what was paid for comes first
		_recipe(grid, item, crafts.size() < times.size())
	for item: String in _catalog["craft"]["recipes"]:
		if item in _state["workshop"]["recipes"]:
			continue
		if _knows(item):
			_recipe(grid, item, crafts.size() < times.size())
		else:
			locked += 1
	_scrolled(box, grid, "Craft", 418 if locked == 0 else 384)
	if locked > 0:
		box.add_child(_centered_line("The Craft Shop in town has %d more recipe%s." % [locked, "" if locked == 1 else "s"]))
	_closable(box)
	_update_modal = func() -> void:
		for i in crafts.size():
			var left: float = crafts[i]["readyAt"] - clock.call()
			var what := "x%d" % crafts[i]["qty"] if room > 3 else "%d %s" % [crafts[i]["qty"], _catalog["items"][crafts[i]["item"]]["name"]]
			times[i].text = "%s\n%s" % [what, duration(left) if left > 0.0 else "Ready!"]
			times[i].add_theme_color_override("font_color", Ui.INK if left > 0.0 else Ui.GOOD)
		take.disabled = _finished_crafts() == 0
	_update_modal.call()


func _knows(item: String) -> bool:
	return not _catalog["craft"]["recipes"][item].has("price") or item in _state["workshop"]["recipes"]


func open_craft_shop() -> void:
	var box := _open_panel("Craft Shop")
	_redraw_modal = open_craft_shop
	var rules: Dictionary = _catalog["craft"]
	var spots := int(_state["workshop"]["spots"])
	var extra := spots - int(rules["spots"])
	var table := _card(box)
	for i in int(rules["spots"]) + rules["spotPrices"].size():
		var pot := _picture("cooking_pot", 62)
		pot.modulate = Color.WHITE if i < spots else Color(0.36, 0.24, 0.13, 0.3)
		table.add_child(pot)
	var words := _label("You can make %d things at once." % spots, 19)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	table.add_child(words)
	var full: bool = extra >= rules["spotPrices"].size()
	var price := 0 if full else int(rules["spotPrices"][extra])
	var more := _button("BuySpot", "All yours" if full else "One more: %d coins" % price, func() -> void: action_requested.emit("buy_spot", {"spots": spots + 1}), BLUE)
	more.disabled = full or int(_state["coins"]) < price
	table.add_child(more)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	for item: String in rules["recipes"]:
		var recipe: Dictionary = rules["recipes"][item]
		if not recipe.has("price"):
			continue
		var card := _card(grid)
		card.add_child(_picture(item, 84))
		var side := VBoxContainer.new()
		side.custom_minimum_size.x = 236
		side.add_theme_constant_override("separation", 2)
		side.add_child(_label(_catalog["items"][item]["name"], 20))
		side.add_child(_label("Sells for %d. Takes %d min" % [_catalog["items"][item]["sellPrice"], int(recipe["seconds"]) / 60], 15))
		var needs := HBoxContainer.new()
		for need: String in recipe["needs"]:
			needs.add_child(_picture(need, 28))
			needs.add_child(_label("x%d " % recipe["needs"][need], 16))
		side.add_child(needs)
		card.add_child(side)
		var cost := int(recipe["price"])
		var buy := _button("Recipe_" + item, "Yours" if _knows(item) else "%d coins" % cost, func() -> void: action_requested.emit("buy_recipe", {"item": item}), BLUE)
		buy.custom_minimum_size.x = 122
		buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		buy.disabled = _knows(item) or int(_state["coins"]) < cost
		card.add_child(buy)
	_scrolled(box, grid, "CraftShop", 336.0)
	box.add_child(_centered_line("Tonyo: Learn a recipe once, then make it at home as often as you like."))
	_closable(box)


func _recipe(grid: GridContainer, item: String, has_spot: bool) -> void:
	var recipe: Dictionary = _catalog["craft"]["recipes"][item]
	var row := _card(grid)
	row.add_child(_picture(item, 72))
	var words := VBoxContainer.new()
	words.custom_minimum_size.x = 230
	words.add_theme_constant_override("separation", 1)
	row.add_child(words)
	words.add_child(_label(_catalog["items"][item]["name"], 20))
	words.add_child(_label("Sells for %d. Takes %d min" % [_catalog["items"][item]["sellPrice"], int(recipe["seconds"]) / 60], 15))
	var needs := HBoxContainer.new()
	needs.add_theme_constant_override("separation", 5)
	words.add_child(needs)
	var most := int(_catalog["craft"]["batch"])
	for need: String in recipe["needs"]:
		var each := int(recipe["needs"][need])
		most = mini(most, owned(need) / each)
		needs.add_child(_picture(need, 28))
		var count := _label("%d/%d " % [owned(need), each], 17)
		count.add_theme_color_override("font_color", Ui.GOOD if owned(need) >= each else Ui.BAD)
		needs.add_child(count)
	for qty: int in [1, int(_catalog["craft"]["batch"])]:
		var button := _button("Make_%d_%s" % [qty, item], "Make %d" % qty, func() -> void: action_requested.emit("craft", {"item": item, "qty": qty}), BLUE)
		button.custom_minimum_size.x = 92
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.disabled = not has_spot or qty > most
		row.add_child(button)


func _card(parent: Container, padding := 8) -> HBoxContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Ui.card(padding))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	parent.add_child(card)
	return row


func open_inventory() -> void:
	var box := _open_panel("Inventory")
	_redraw_modal = open_inventory
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	for item: String in _catalog["items"]:
		if owned(item) == 0:
			continue
		var cell := PanelContainer.new()
		cell.add_theme_stylebox_override("panel", Ui.card(10))
		var stack := VBoxContainer.new()
		stack.custom_minimum_size.x = 120
		var picture := _picture(item.trim_suffix("_seed"), 64)
		picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		stack.add_child(picture)
		var text := _label("%s\nx%d" % [_catalog["items"][item]["name"], owned(item)], 17)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stack.add_child(text)
		cell.add_child(stack)
		grid.add_child(cell)
	if grid.get_child_count() == 0:
		box.add_child(_label("Your bag is empty."))
		grid.free()
	else:
		_scrolled(box, grid, "Inventory", 460)
	_closable(box)


func _trade_buttons(row: HBoxContainer, text: String, action: String, item: String, choices: Array, limit: int, width := 160) -> void:
	var info := _label(text, 18)
	info.custom_minimum_size.x = width
	row.add_child(info)
	for choice: Array in choices:
		var qty: int = choice[1]
		var button := _button("%s_%s_%s" % [action, choice[0], item], "%s %s" % [action.capitalize(), choice[0]],
				func() -> void: action_requested.emit(action, {"item": item, "qty": qty}), Ui.ORANGE if action == "buy" else GREEN)
		button.custom_minimum_size = Vector2(104, 54)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.disabled = qty > limit
		row.add_child(button)


# --- Always-visible parts ---


func _build_profile() -> void:
	var middle := Vector2.ONE * PORTRAIT / 2.0
	var row := HBoxContainer.new()
	row.position = Vector2(12, 8)
	row.add_theme_constant_override("separation", -34)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait = SubViewport.new()
	_portrait.size = Vector2i(256, 256)
	_portrait.own_world_3d = true
	_portrait.transparent_bg = true
	_portrait.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var holder := Control.new()
	holder.custom_minimum_size = Vector2.ONE * PORTRAIT
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.z_index = 1
	holder.add_child(_portrait)
	_face = TextureRect.new()
	_face.name = "Face"
	_face.texture = _portrait.get_texture()
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_face.position = Vector2(10, 10)
	_face.size = Vector2.ONE * (PORTRAIT - 20.0)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Ui.round_picture(_face, _face.size, _face.size.x / 2.0, Color("#7fd0f7"), Color("#d8f3ff"))
	holder.add_child(_face)
	# How far it is to the next level, on the wood around the picture, and the level below it.
	_level_ring = Control.new()
	_level_ring.size = Vector2.ONE * PORTRAIT
	_level_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_level_ring.draw.connect(func() -> void:
		_level_ring.draw_texture_rect(load("res://art/ui/ring.png"), Rect2(Vector2.ZERO, _level_ring.size), false)
		if _state.has("level") and _state["level"]["to"] != null:
			var now: Dictionary = _state["level"]
			var part := float(now["points"] - now["from"]) / float(now["to"] - now["from"])
			var far := PORTRAIT * 0.45
			_level_ring.draw_arc(middle, far, 0.0, TAU, 72, Color("#2b1508"), 7.0, true)
			if part > 0.0:
				_level_ring.draw_arc(middle, far, PI / 2.0, PI / 2.0 + TAU * part, 72, Color("#8fe043"), 5.0, true))
	holder.add_child(_level_ring)
	_level = _label("", 22)
	_level.name = "Level"
	_level.add_theme_font_override("font", Ui.font(700))
	_level.add_theme_color_override("font_color", Color("#5a2c05"))
	_level.add_theme_constant_override("outline_size", 0)
	_level.add_theme_stylebox_override("normal", Ui.flat(Ui.GOLD, 13, 1, Color("#7a430d"), 3))
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_level.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_level.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_level.offset_bottom = 5
	_level.custom_minimum_size.x = 44
	_level.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_level)
	row.add_child(holder)
	var plates := VBoxContainer.new()
	plates.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plates.add_theme_constant_override("separation", 4)
	var above := Control.new()
	above.custom_minimum_size.y = 6
	above.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plates.add_child(above)
	_name = _label("", 23)
	_name.custom_minimum_size = Vector2(236, 48)
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var plate := Ui.plate(24.0, 0.0)
	plate.content_margin_left = 46
	_name.add_theme_stylebox_override("normal", plate)
	plates.add_child(_name)
	var energy_button := Button.new()
	energy_button.name = "Energy"
	energy_button.focus_mode = Control.FOCUS_NONE
	energy_button.custom_minimum_size = Vector2(236, 44)
	for style: String in ["normal", "hover", "pressed"]:
		energy_button.add_theme_stylebox_override(style, Ui.plate())
	Ui.springy(energy_button)
	_energy_bar = ProgressBar.new()
	_energy_bar.show_percentage = false
	_energy_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_energy_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_energy_bar.offset_left = 74
	_energy_bar.offset_right = -15
	_energy_bar.offset_top = 11
	_energy_bar.offset_bottom = -11
	_energy_bar.add_theme_stylebox_override("background", Ui.bar(Color("#120903"), Color("#2b170a")))
	_energy_text = _centered("")
	_energy_text.add_theme_font_size_override("font_size", 17)
	_energy_bar.add_child(_energy_text)
	energy_button.add_child(_energy_bar)
	var bolt := _picture("energy", 46)
	bolt.position = Vector2(34, -1)
	energy_button.add_child(bolt)
	energy_button.pressed.connect(open_energy)
	plates.add_child(energy_button)
	row.add_child(plates)
	_play.add_child(row)
	_guest_note = _label("Guest: tap to save", 15)
	_guest_note.position = Vector2(162, 107)
	_guest_note.add_theme_color_override("font_color", Ui.SUN)
	_play.add_child(_guest_note)
	# The picture and the name open the account.
	for spot: Rect2 in [Rect2(8, 6, 146, 146), Rect2(154, 12, 220, 52)]:
		var touch := Button.new()
		touch.name = "Account" if spot.position.x < 100.0 else "AccountName"
		touch.flat = true
		touch.focus_mode = Control.FOCUS_NONE
		touch.position = spot.position
		touch.size = spot.size
		for style: String in ["normal", "hover", "pressed"]:
			touch.add_theme_stylebox_override(style, StyleBoxEmpty.new())
		touch.pressed.connect(open_account)
		_play.add_child(touch)


## Their picture from Facebook, or the farmer again when there is none.
func show_face(picture: Texture2D) -> void:
	_face.texture = picture if picture else _portrait.get_texture()


func _draw_portrait(look: Dictionary) -> void:
	_clear(_portrait)
	var model := Avatar.new()
	model.chin_up = 0.0
	model.dress(look)
	model.rotation.y = 0.35
	_portrait.add_child(model)
	if Hero.is_one(look):
		Hero.light_up(_portrait)
	else:
		_light_up(_portrait)
	var lens := Camera3D.new()
	lens.fov = 26.0
	lens.position = Vector3(0, 1.56, 1.5)
	_portrait.add_child(lens)
	lens.make_current()
	_take_picture(_portrait)


## Draws a small picture for a few frames, then stops: in a single frame
## the model may still be missing.
func _take_picture(scene: SubViewport) -> void:
	scene.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var turn := int(scene.get_meta("turn", 0)) + 1
	scene.set_meta("turn", turn)
	for i in 4:
		await RenderingServer.frame_post_draw
	if is_instance_valid(scene) and int(scene.get_meta("turn")) == turn:
		scene.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _light_up(scene: SubViewport) -> void:
	scene.transparent_bg = true
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, -30, 0)
	scene.add_child(light)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.5
	scene.add_child(world)


func _build_top_right() -> void:
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	column.offset_top = 6
	column.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	column.add_theme_constant_override("separation", 5)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap.size_flags_horizontal = Control.SIZE_SHRINK_END  # also over a long name
	column.add_child(minimap)
	var over := Button.new()  # a tap on the small map opens the big one
	over.name = "Map"
	over.flat = true
	over.focus_mode = Control.FOCUS_NONE
	over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for style: String in ["normal", "hover", "pressed"]:
		over.add_theme_stylebox_override(style, StyleBoxEmpty.new())
	over.pressed.connect(open_map)
	minimap.add_child(over)
	var hang := MarginContainer.new()  # the sign hangs over the lower edge of the map
	hang.add_theme_constant_override("margin_top", -32)
	hang.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hang.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_place = _label("My Farm", 19)
	_place.add_theme_font_override("font", Ui.font(700))
	_place.custom_minimum_size = Vector2(150, 40)
	_place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place.add_theme_stylebox_override("normal", Ui.sign(22.0))
	hang.add_child(_place)
	column.add_child(hang)
	_weather = Button.new()
	_weather.name = "Weather"
	_weather.focus_mode = Control.FOCUS_NONE
	_weather.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_weather.custom_minimum_size = Vector2(156, 44)
	for style: String in ["normal", "hover", "pressed"]:
		_weather.add_theme_stylebox_override(style, Ui.plate(14.0, 2.0))
	Ui.springy(_weather)
	_weather.pressed.connect(open_weather)
	var under := MarginContainer.new()
	under.size_flags_horizontal = Control.SIZE_SHRINK_END
	under.add_theme_constant_override("margin_right", 13)
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	under.add_child(_weather)
	column.add_child(under)
	_festival = Button.new()
	_festival.name = "Festival"
	_festival.focus_mode = Control.FOCUS_NONE
	_festival.visible = false
	_festival.custom_minimum_size.y = 48
	_festival.size_flags_horizontal = Control.SIZE_SHRINK_END
	Ui.paint(_festival, Ui.ORANGE, 16.0, 4.0)
	Ui.springy(_festival)
	_festival.pressed.connect(open_festival)
	column.add_child(_festival)
	for button: Button in [_weather, _festival]:
		button.add_theme_font_override("font", Ui.font())
		button.add_theme_font_size_override("font_size", 18)
		button.add_theme_constant_override("icon_max_width", 32)
	_play.add_child(column)
	var ticker := Timer.new()
	ticker.wait_time = 1.0
	ticker.autostart = true
	ticker.timeout.connect(_tick)
	add_child(ticker)
	_tick()

	_coins = _label("", 23)
	_cash = _cash_button("Cash")
	_cash.text = "0"
	var purse := PanelContainer.new()
	var plate := Ui.plate(18.0, 0.0)
	plate.content_margin_left = 48
	plate.content_margin_right = 20
	purse.add_theme_stylebox_override("panel", plate)
	purse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coins.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_coins.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	purse.add_child(_coins)
	for style: String in ["normal", "hover", "pressed"]:
		var room := Ui.plate(18.0, 0.0)
		room.content_margin_left = 48
		room.content_margin_right = 36
		_cash.add_theme_stylebox_override(style, room)
	_cash.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_cash.remove_meta("edge")
	_cash.add_theme_font_override("font", Ui.font())
	_cash.add_theme_font_size_override("font_size", 23)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		_cash.add_theme_color_override(state, Ui.BRIGHT)
	_cash.set_meta("ink", Ui.DARK)
	for each: Array in [[purse, 14, "coin"], [_cash, 66, "cash"]]:
		var control: Control = each[0]
		control.custom_minimum_size = Vector2(176, 48)
		control.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		control.offset_right = -206
		control.offset_left = -206
		control.offset_top = each[1]
		control.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_play.add_child(control)
		var held := Control.new()  # the coin leans over the left end of the plate, also in a container
		held.mouse_filter = Control.MOUSE_FILTER_IGNORE
		control.add_child(held)
		var picture := _picture(each[2], 50)
		picture.position = Vector2(-54 if control is Container else -6, -1)
		held.add_child(picture)
	var more := Button.new()
	more.name = "CashPlus"
	more.focus_mode = Control.FOCUS_NONE
	more.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Ui.disc(more, "green")
	Ui.glyph(more, "plus", 7.0)
	more.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	more.offset_left = -31
	more.offset_right = 7
	more.offset_top = -19
	more.offset_bottom = 19
	_cash.add_child(more)


func _tick() -> void:
	if _fps:
		_fps.text = "%d FPS" % Engine.get_frames_per_second()
	if _update_modal.is_valid():
		_update_modal.call()
	if _state.is_empty():
		return
	_show_badge("craft", _finished_crafts())
	_draw_sky()
	_draw_energy()
	_draw_festival()


func _draw_sky() -> void:
	var hour := Daylight.hour_at(clock.call(), _catalog)
	var kind := Daylight.weather_at(clock.call(), _state["weather"])
	_weather.text = _hour_text(hour)
	_weather.tooltip_text = _weather_name(kind, hour)
	_weather.icon = load("res://art/%s.png" % _weather_icon(kind, hour))


## In steps of ten minutes, because a day in the game passes quickly.
func _hour_text(hour: float) -> String:
	var whole := int(hour)
	return "%d:%d0 %s" % [12 if whole % 12 == 0 else whole % 12, int((hour - whole) * 6.0), "AM" if whole < 12 else "PM"]


func _weather_name(kind: String, hour: float) -> String:
	return "Clear" if kind == "sunny" and Daylight.is_night(hour) else _catalog["weather"]["kinds"][kind]["name"]


func _weather_icon(kind: String, hour: float) -> String:
	return "moon" if kind == "sunny" and Daylight.is_night(hour) else kind


func open_weather() -> void:
	var box := _open_panel("Weather")
	_redraw_modal = open_weather
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var forecast: Array = _state["weather"]
	var times: Array[Label] = []
	for slot: Dictionary in forecast:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", Ui.card(10))
		var stack := VBoxContainer.new()
		stack.custom_minimum_size.x = 120
		card.add_child(stack)
		row.add_child(card)
		var hour := Daylight.hour_at(maxf(slot["from"], clock.call()), _catalog)
		var time := _label("", 17)
		times.append(time)
		var picture := _picture(_weather_icon(slot["kind"], hour), 84)
		picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		stack.add_child(time)
		stack.add_child(picture)
		for text: String in [_weather_name(slot["kind"], hour), _hour_text(hour)]:
			stack.add_child(_label(text, 20 if stack.get_child_count() == 2 else 15))
		for line in stack.get_children():
			if line is Label:
				(line as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_label("Rain and storms water your field: crops grow %s times as fast.\nStorms never harm your farm. Everyone has the same weather." % _catalog["weather"]["kinds"]["rain"]["growth"], 18))
	_closable(box)
	_update_modal = func() -> void:
		var passed: bool = forecast.size() > 1 and clock.call() >= forecast[1]["from"]
		if passed and _state["weather"] != forecast:
			open_weather.call_deferred()
			return
		for i in times.size():
			times[i].text = "Now" if i == 0 else "In %d min" % maxi(0, ceili((forecast[i]["from"] - clock.call()) / 60000.0))
	_update_modal.call()


## Every place the player can go to.
func open_map() -> void:
	stop_building()
	var box := _open_panel("Where to?")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	for spot: Array in [["forest", "Forest", "Wood, mushrooms,\nflowers and berries"], ["barangay", "Community farm", "Grow food together\nfor the festival"], ["town", "Town", "Shops, food, fishing\nand other players"], ["farm", "My farm", "Your field, animals\nand house"]]:
		var card := PanelContainer.new()
		var here: bool = _where == spot[0]
		card.add_theme_stylebox_override("panel", Ui.card(14, Ui.PICKED if here else Ui.CARD, GREEN if here else Ui.CARD_EDGE))
		var stack := VBoxContainer.new()
		stack.custom_minimum_size.x = 212
		stack.add_theme_constant_override("separation", 8)
		card.add_child(stack)
		var picture := _picture(spot[0], 130)
		picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		stack.add_child(picture)
		stack.add_child(_centered_line(spot[1]))
		stack.add_child(_centered_line("Your reward\nwaits there!" if spot[0] == "barangay" and int(_state["barangay"]["waiting"]) > 0 else spot[2]))
		var go := _button("Go_" + spot[0], "You are here" if here else "Go", func() -> void:
			close_modal()
			map_chosen.emit(spot[0]), GREEN)
		go.disabled = here
		stack.add_child(go)
		row.add_child(card)
	box.add_child(row)
	_closable(box)


## One press to plow, and one more to stop. It costs nothing.
func _toggle_plowing() -> void:
	if is_laying():
		stop_building()
	elif _state["layout"]["settled"]:
		_start_building("soil")


func _build_sidebar() -> void:
	var column := VBoxContainer.new()
	column.position = Vector2(20, 166)
	column.add_theme_constant_override("separation", 5)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for id: String in ["quests", "build", "inventory", "craft", "social", "plow"]:
		var press: Callable = {"quests": open_quests, "build": func() -> void: (open_furniture if _where == "room" else open_build).call(), "inventory": open_inventory, "craft": open_craft, "social": func() -> void: social_pressed.emit(), "plow": _toggle_plowing}[id]
		var item := _icon_button(id, {"inventory": "Bag", "social": "Friends", "build": "Edit"}.get(id, id.capitalize()), press, 76)
		if id == "plow":
			item.name = "PlowNow"
			_plow_button = item
		column.add_child(item)
		if id in ["craft", "social"]:
			_badges[id] = _badge(id.capitalize() + "Badge")
			item.add_child(_badges[id])
	_play.add_child(column)


## A number at the corner of a button.
func _badge(id: String) -> Label:
	var badge := _label("", 15)
	badge.name = id
	badge.position = Vector2(54, -5)
	badge.add_theme_stylebox_override("normal", Ui.flat(Color("#e23a2c"), 13, 2, Color.WHITE, 2))
	badge.add_theme_constant_override("outline_size", 0)
	badge.visible = false
	return badge


## The seeds and the chat lie side by side. What the player folds away becomes a button, and the other one takes its room.
func _build_shelf() -> void:
	_bottom.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 10)
	_bottom.offset_left = -32
	_bottom.offset_right = -32
	_bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom.add_theme_constant_override("separation", 8)
	_play.add_child(_bottom)
	_seeds_button = _icon_button("plant", "Seeds", _fold.bind("seeds", false), int(FOLDED))
	_seeds_button.name = "SeedsOpen"
	_chat_button = _icon_button("chat", "Chat", _fold.bind("chat", false), int(FOLDED))
	_chat_button.name = "ChatOpen"
	_badges["chat"] = _badge("ChatBadge")
	_chat_button.add_child(_badges["chat"])
	_hotbar = _bar()
	_tray(_hotbar).reparent(_bottom)
	# An arrow at the left end of the seeds.
	var slider: Control = _hotbar.get_parent()
	var inside := HBoxContainer.new()
	inside.add_theme_constant_override("separation", 6)
	_tray(_hotbar).add_child(inside)
	inside.add_child(ChatBox._round("SeedsFold", "left", _fold.bind("seeds", true), "", 34))
	slider.reparent(inside)
	for part: Control in [_seeds_button, _chat_button]:
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bottom.add_child(chat.board)
	_bottom.add_child(_seeds_button)
	_bottom.move_child(_seeds_button, 0)
	_bottom.add_child(_chat_button)
	chat.folded.connect(_fold.bind("chat", true))
	chat.refreshed.connect(func(missed: int) -> void: _show_badge("chat", missed))
	var file := ConfigFile.new()
	file.load(shelf_file)
	for what: String in _folded:
		_folded[what] = file.get_value("folded", what, false)


func _fold(what: String, away: bool) -> void:
	_folded[what] = away
	var file := ConfigFile.new()
	for each: String in _folded:
		file.set_value("folded", each, _folded[each])
	file.save(shelf_file)
	_arrange_shelf()


func _arrange_shelf() -> void:
	var free := not _where.is_empty() and not is_building() and not arranging
	var seeds := _where == "farm"
	_tray(_hotbar).visible = free and seeds and not _folded["seeds"]
	_seeds_button.visible = free and seeds and _folded["seeds"]
	chat.board.visible = free and not _folded["chat"]
	_chat_button.visible = free and _folded["chat"]
	if chat.is_open and (not free or _folded["chat"]):
		chat.open(false)
	var both: bool = not _folded["seeds"] and not _folded["chat"]
	chat.board.custom_minimum_size.x = ChatBox.WIDE if not seeds else CHAT_BESIDE if both else HOTBAR_ROOM - FOLDED - 8.0
	_seeds_wide = HOTBAR_ROOM - 8.0 - (CHAT_BESIDE if both else FOLDED)
	if not _catalog.is_empty():
		_fit_bar(_hotbar)
	_bottom.reset_size.call_deferred()
	chat._refresh.call_deferred()


func _build_controls() -> void:
	_build_shelf()

	var actions := {
		"shop": [Vector2(-116, -254), func() -> void: shop_pressed.emit()],
		"harvest": [Vector2(-242, -124), func() -> void: harvest_pressed.emit()],
		"plant": [Vector2(-142, -146), func() -> void: plant_pressed.emit()],
		"town": [Vector2(-218, -228), func() -> void: travel_pressed.emit()],
		"gather": [Vector2(-142, -146), func() -> void: gather_pressed.emit()],
		"work": [Vector2(-142, -146), func() -> void: work_pressed.emit()],
		"goal": [Vector2(-116, -254), func() -> void: goal_pressed.emit()],
		"help": [Vector2(-242, -124), func() -> void: help_pressed.emit()],
		"greet": [Vector2(-242, -124), func() -> void: greet_pressed.emit()],
		"farm": [Vector2(-142, -146), func() -> void: travel_pressed.emit()],
		"fish": [Vector2(-218, -228), func() -> void: fish_pressed.emit()],
		"ride": [Vector2(-116, -358), _toggle_ride],
		"outside": [Vector2(-142, -146), func() -> void: outside_pressed.emit()],
		"arrange": [Vector2(-242, -124), open_furniture],
		"heart": [Vector2(-142, -146), func() -> void: heart_pressed.emit()],
		"photo": [Vector2(-206, -318), func() -> void: photo_pressed.emit()],
		"party": [Vector2(-322, -226), open_party],
	}
	for id: String in actions:
		var first: bool = actions[id][0] == Vector2(-142, -146)  # what is done most in a place
		var button := _icon_button(id, {"arrange": "Edit home", "party": "Play"}.get(id, id.capitalize()), actions[id][1], 126 if first else 80 if id == "photo" else 94, "green" if first else "")
		if id == "ride":
			_ride_button = button
		if id == "gather":
			(button.get_child(0) as TextureRect).texture = load("res://art/basket.png")
		if id == "help":
			_help_button = button
			(button.get_child(0) as TextureRect).texture = load("res://art/watering_can.png")
		if id == "goal":
			(button.get_child(0) as TextureRect).texture = load("res://art/basket.png")
		if id == "photo":
			(button.get_child(0) as TextureRect).texture = load("res://art/camera.png")
		if id == "arrange":
			(button.get_child(0) as TextureRect).texture = load("res://art/armchair.png")
		button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		var corner: Vector2 = actions[id][0]
		button.offset_left = corner.x
		button.offset_top = corner.y
		button.offset_right = corner.x + button.custom_minimum_size.x
		button.offset_bottom = corner.y + button.custom_minimum_size.y
		_play.add_child(button)
		if id == "heart":
			_heart_button = button
		if id == "party":
			_party_button = button
			(button.get_child(0) as TextureRect).texture = load("res://art/balloons.png")
		if id == "fish":
			_fish_label = button.get_child(1)
		_shown_in[button] = {"shop": ["farm", "town", "room"], "gather": ["forest"], "work": ["barangay"], "goal": ["barangay"], "help": ["visit"], "ride": ["farm", "town", "visit", "forest", "barangay"], "outside": ["room", "guest", "glass"], "arrange": ["room"], "town": ["farm", "visit", "forest", "barangay"], "greet": ["town", "barangay"], "farm": ["town"], "fish": ["town"], "heart": ["visit"], "party": ["farm", "visit"], "photo": ["farm", "town", "visit", "forest", "barangay", "room", "guest", "glass"]}.get(id, ["farm"])
	_show_buttons()
	_arrange_bar = HBoxContainer.new()
	_arrange_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 24)
	_arrange_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_arrange_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_arrange_bar.add_theme_constant_override("separation", 10)
	_arrange_bar.visible = false
	for choice: Array in [["ArrangeThings", "My things", open_furniture, BLUE], ["ArrangeTurn", "Turn", arrange_pressed.emit.bind("turn"), BLUE], ["ArrangePlace", "Place here", arrange_pressed.emit.bind("place"), GREEN],
			["ArrangeAway", "Put away", arrange_pressed.emit.bind("away"), BROWN], ["ArrangeDone", "Done", arrange_pressed.emit.bind("done"), BROWN]]:
		_arrange_bar.add_child(_button(choice[0], choice[1], choice[2], choice[3]))
	_play.add_child(_arrange_bar)
	_wall_bar = _bar()
	_tray(_wall_bar).visible = false
	_tray(_wall_bar).offset_left = 0
	_tray(_wall_bar).offset_right = 0
	_build_bar = _bar()
	_tray(_build_bar).visible = false
	_tray(_build_bar).offset_left = 0
	_tray(_build_bar).offset_right = 0
	# "Done" stays in sight, however long the bar is.
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_tray(_build_bar).add_child(row)
	_build_bar.get_parent().reparent(row, false)
	var done := _bar_tile("Build_done", "", false, "")
	done.add_child(_centered("Done"))
	done.pressed.connect(func() -> void: stop_building.call_deferred())
	row.add_child(done)


## A row of tiles at the bottom. The finger slides it when there are more than fit.
func _bar() -> HBoxContainer:
	var slider := ScrollContainer.new()
	slider.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	slider.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	slider.scroll_deadzone = 12
	slider.mouse_filter = Control.MOUSE_FILTER_PASS
	var tray := PanelContainer.new()
	tray.mouse_filter = Control.MOUSE_FILTER_STOP  # a tap on a tile is not also a tap on the field behind it
	tray.add_theme_stylebox_override("panel", Ui.piece("tray", 40.0, 17.0, 11.0, 12.0))
	tray.add_child(slider)
	tray.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 10)
	tray.offset_left = -32
	tray.offset_right = -32
	tray.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tray.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_play.add_child(tray)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 2)
	slider.add_child(bar)
	return bar


func _draw_hotbar() -> void:
	if _held(_hotbar, _draw_hotbar):
		return
	_clear(_hotbar)
	# What the player has seeds of comes first, or it would hide behind the end of the bar.
	var crops: Array = _catalog["crops"].keys()
	var had := crops.filter(func(crop: String) -> bool: return owned(_catalog["crops"][crop]["seed"]) > 0)
	for crop: String in had + crops.filter(func(crop: String) -> bool: return not crop in had):
		var picked := crop == seed_crop
		var count := owned(_catalog["crops"][crop]["seed"])
		var tile := _bar_tile("Seed_" + crop, crop, picked, str(count))
		tile.get_child(0).modulate.a = 1.0 if count > 0 else 0.35
		tile.pressed.connect(func() -> void:
			seed_crop = "" if picked else crop
			sapling = ""
			fertilizing = false
			seed_changed.emit()
			toast("Tap a tile to plant %s, or drag over many." % crop if not picked else "Seed put away.")
			_draw_hotbar.call_deferred())
		_hotbar.add_child(tile)
	_draw_saplings()
	_draw_fertilizer()
	_draw_spray()
	_fit_bar(_hotbar)


## The board that a bar lies on.
func _tray(bar: HBoxContainer) -> Control:
	var board := bar.get_parent()
	while not board is PanelContainer:
		board = board.get_parent()
	return board


## Beside the round buttons. A bar full of kinds gets smaller tiles,
## and at the smallest size half a tile at the end shows that there is more.
func _fit_bar(bar: HBoxContainer) -> void:
	var count := bar.get_child_count()
	var room := (_seeds_wide - 40.0 if bar == _hotbar else 950.0 if bar == _build_bar else 1040.0) - 34.0  # inside the ends of the tray. The round buttons are gone while building
	var wide := clampf((room + 2.0) / count - 2.0, 74.0, 84.0)
	(bar.get_parent() as Control).custom_minimum_size = Vector2(minf((wide + 2.0) * count - 2.0, room), 84)
	_tray(bar).reset_size.call_deferred()
	for tile: Button in bar.get_children():
		tile.mouse_filter = Control.MOUSE_FILTER_PASS
		tile.custom_minimum_size = Vector2(wide, 84)
		(tile.get_child(0) as Control).position.x = (wide - 58.0) / 2.0


func _draw_fertilizer() -> void:
	var item: String = _catalog["supplies"]["fertilizer"]["item"]
	if owned(item) == 0:
		if fertilizing:
			fertilizing = false
			seed_changed.emit()
		return
	var tile := _bar_tile("Fertilizer", item, fertilizing, str(owned(item)))
	tile.pressed.connect(func() -> void:
		fertilizing = not fertilizing
		seed_crop = ""
		sapling = ""
		seed_changed.emit()
		toast("Tap a growing crop to give it fertilizer." if fertilizing else "Fertilizer put away.")
		_draw_hotbar.call_deferred())
	_hotbar.add_child(tile)


## Only while there are bugs to chase away.
func _draw_spray() -> void:
	var item: String = _catalog["pests"]["spray"]
	if bugs > 0 and owned(item) > 0:
		var tile := _bar_tile("Spray", item, false, str(owned(item)))
		tile.pressed.connect(func() -> void: action_requested.emit("spray", {}))
		_hotbar.add_child(tile)


## Saplings join the seeds while the player has any.
func _draw_saplings() -> void:
	if not sapling.is_empty() and owned(_catalog["trees"][sapling]["sapling"]) == 0:
		sapling = ""
		seed_changed.emit()
	for kind: String in _catalog["trees"]:
		var count := owned(_catalog["trees"][kind]["sapling"])
		if count == 0:
			continue
		var picked := kind == sapling
		var tile := _bar_tile("Sapling_" + kind, kind + "_sapling", picked, str(count))
		tile.pressed.connect(func() -> void:
			sapling = "" if picked else kind
			seed_crop = ""
			fertilizing = false
			seed_changed.emit()
			toast("Tap your field where the tree should stand." if not picked else "Sapling put away.")
			_draw_hotbar.call_deferred())
		_hotbar.add_child(tile)


func _bar_tile(id: String, icon: String, picked: bool, note: String) -> Button:
	var tile := Button.new()
	tile.name = id
	tile.focus_mode = Control.FOCUS_NONE
	tile.custom_minimum_size = Vector2(84, 84)
	Ui.slot(tile, picked)
	Ui.springy(tile)
	var picture := _picture(icon, 58)
	picture.position = Vector2(13, 12)
	tile.add_child(picture)
	var number := _label(note, 20)
	number.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	number.offset_right = -11
	number.offset_bottom = -8
	number.add_theme_constant_override("outline_size", 8)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	number.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	tile.add_child(number)
	return tile


# --- Building blocks ---

func _layer() -> Control:
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return layer


## Paper in a wooden frame, with the title on a sign above it, for what is put into the returned box.
func _open_panel(title: String) -> VBoxContainer:
	var fresh := not is_modal_open()
	if fresh:
		_scrolled_to.clear()
		_toast.hide()  # it was about the world, and would cover the panel
	close_modal()
	_modal = ColorRect.new()
	_modal.z_index = 2  # over the portrait
	(_modal as ColorRect).color = Color(0.1, 0.05, 0.015, 0.5)
	_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal.theme = Ui.panel_theme()
	_root.add_child(_modal)
	var middle := CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal.add_child(middle)
	var panel := PanelContainer.new()
	var sheet := Ui.Sheet.new()
	sheet.titled = not title.is_empty()
	panel.add_theme_stylebox_override("panel", sheet)
	middle.add_child(panel)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 0)
	panel.add_child(all)
	var head := Control.new()
	head.name = "Head"
	head.custom_minimum_size.y = Ui.SIGN if sheet.titled else 16.0
	all.add_child(head)
	var inside := MarginContainer.new()
	for side: Array in [["left", 54 if sheet.titled else 46], ["right", 54 if sheet.titled else 46], ["top", 8 if sheet.titled else 24], ["bottom", 40]]:
		inside.add_theme_constant_override("margin_" + side[0], side[1])
	all.add_child(inside)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.set_meta("head", head)
	inside.add_child(box)
	if sheet.titled:
		var heading := _label(title, 38)
		heading.add_theme_font_override("font", Ui.font(700))
		heading.add_theme_color_override("font_color", Color("#fff1c9"))
		heading.add_theme_color_override("font_outline_color", Color("#4a2408"))
		heading.add_theme_constant_override("outline_size", 14)
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		heading.add_theme_stylebox_override("normal", Ui.sign())
		heading.custom_minimum_size = Vector2(300, Ui.SIGN)
		var place := CenterContainer.new()
		place.set_anchors_preset(Control.PRESET_FULL_RECT)
		place.mouse_filter = Control.MOUSE_FILTER_IGNORE
		place.add_child(heading)
		head.add_child(place)
		head.custom_minimum_size.x = heading.get_combined_minimum_size().x + 130.0
	if fresh:
		# Comes up with a small bounce.
		(func() -> void:
			if is_instance_valid(panel):
				panel.pivot_offset = panel.size / 2.0
				var tween := panel.create_tween().set_parallel()
				tween.tween_property(panel, "scale", Vector2.ONE, 0.2).from(Vector2.ONE * 0.93).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tween.tween_property(panel, "modulate:a", 1.0, 0.1).from(0.3)).call_deferred()
	return box


## A cross at the top right corner of the panel.
func _closable(box: VBoxContainer) -> void:
	_corner(box, "Close", "close", close_modal, "red", Control.PRESET_TOP_RIGHT)


## An arrow at the top left corner, to the panel before this one.
func _go_back(box: VBoxContainer, on_press: Callable) -> void:
	_corner(box, "Back", "back", on_press, "orange", Control.PRESET_TOP_LEFT)


func _corner(box: VBoxContainer, id: String, sign: String, on_press: Callable, color: String, where: Control.LayoutPreset) -> void:
	var button := Button.new()
	button.name = id
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(64, 64)
	Ui.disc(button, color)
	Ui.springy(button)
	Ui.glyph(button, sign, 11.0)
	button.pressed.connect(on_press)
	(box.get_meta("head") as Control).add_child(button)
	button.set_anchors_and_offsets_preset(where, Control.PRESET_MODE_MINSIZE)
	button.offset_top += 8
	button.offset_bottom += 8


## A part of a panel that moves under the finger when it is taller than `most`. Redrawing keeps its place.
func _scrolled(box: VBoxContainer, content: Control, id: String, most: float) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 12
	scroll.add_child(content)
	box.add_child(scroll)
	scroll.custom_minimum_size.y = minf(content.get_combined_minimum_size().y, most)
	# Cards and buttons would otherwise keep the finger's movement to themselves.
	for part: Control in [content] + content.find_children("*", "Control", true, false):
		if part.mouse_filter == Control.MOUSE_FILTER_STOP:
			part.mouse_filter = Control.MOUSE_FILTER_PASS
	var back_to: int = _scrolled_to.get(id, 0)
	if back_to > 0:
		(func() -> void:
			await get_tree().process_frame
			if is_instance_valid(scroll):
				scroll.scroll_vertical = back_to).call()
	scroll.get_v_scroll_bar().value_changed.connect(func(value: float) -> void: _scrolled_to[id] = int(value))
	return scroll


func _logo_row(box: VBoxContainer) -> VBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 34)
	box.add_child(row)
	var emblem := _picture("app_icon", 350)
	Ui.round_picture(emblem, Vector2(350, 350), 70.0)
	row.add_child(emblem)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(column)
	return column


func _picture(id: String, side: int) -> TextureRect:
	var picture := TextureRect.new()
	var file := "res://art/%s.png" % id
	if ResourceLoader.exists(file):
		picture.texture = load(file)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(side, side)
	picture.size = picture.custom_minimum_size
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture


## A round button in a brass rim with an icon, and its name over the lower edge. wide: how wide it is.
func _icon_button(id: String, text: String, on_press: Callable, wide: int, color := "") -> Button:
	var button := Button.new()
	button.name = id.capitalize()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(wide, wide)
	button.size = button.custom_minimum_size
	Ui.disc(button, color)
	Ui.springy(button)
	var side := roundi(wide * (0.64 if text else 0.66))
	var picture := _picture(id, side)
	picture.position = Vector2((wide - side) / 2.0, (wide - side) / 2.0 - (wide * 0.045 if text else 0.0))
	button.add_child(picture)
	var label := _label(text, 25 if wide > 110 else 19 if wide > 90 else 17)
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	label.offset_bottom = 5
	label.offset_left = -14
	label.offset_right = 14
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_constant_override("outline_size", 9)
	button.add_child(label)
	button.pressed.connect(on_press)
	return button


func _label(text: String, font_size := 21) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## What stands before the words of a button. Prices get a coin.
const BUTTON_ICONS := {"Retry": "", "Email": "mail", "EditLook": "dress", "Settings": "settings", "SignOut": "logout", "Orders": "crate", "Collection": "star", "Mailbox": "mail", "Music": "music", "Effects": "sound",
	"AddFriend": "friends_add", "AddCode": "friends_add", "Visit": "farm", "SayHello": "greet", "WriteTo": "mail", "Album": "camera", "ToAlbum": "camera", "Surprise": "dice", "MyTrophies": "trophy", "ShowRanks": "trophy", "SeePets": "dog_corgi", "CashHistory": "clock",
	"MorePots": "plant", "RoomLook": "paint", "FurnitureShop": "shop", "MoveThings": "move", "Stairs": "stairs_wood", "Family": "heart", "Stable": "horseshoe", "Heal": "medicine", "Feed": "feed", "License": "town", "GetCash": "cash",
	"Tab_crops": "tomato", "Tab_animals": "chicken", "Tab_trees": "mango_tree", "Tab_crafts": "bread", "Pets_llama": "llama_brown", "Pets_dog": "dog_corgi", "Pets_cat": "cat_calico", "Pets_bird": "bird_parrot",
	"Group_chicken": "chicken", "Group_barn": "farm", "Group_sunflowers": "sunflower", "TakeCrafts": "basket", "TakeReward": "gift", "TakeEarnings": "bag_money", "SendGift": "gift", "Breed": "heart", "Cuddle": "heart", "Checkup": "stethoscope",
	"VetVisit": "vet", "PaintRoom": "paint", "Paint": "paint", "Install": "", "Visits": "town", "SetHelp": "watering_can", "DigUp": "", "Board_farming": "trophy_farming_1", "Board_pretty": "trophy_pretty_1", "Board_show": "trophy_show_1"}


func _button(id: String, text: String, on_press: Callable, color: Color) -> Button:
	var button := Button.new()
	button.name = id
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(110, 60)
	button.add_theme_font_size_override("font_size", 22)
	var paid := text.contains(" coins") and not text.contains("\n")
	Ui.paint(button, Ui.ORANGE if paid and color == BLUE else color)  # what costs coins is orange everywhere
	Ui.springy(button)
	var icon: String = BUTTON_ICONS.get(id, "coin" if paid and not id.begins_with("Pick_") else "")
	if not icon.is_empty() and ResourceLoader.exists("res://art/%s.png" % icon):
		Ui.icon(button, load("res://art/%s.png" % icon))
	button.pressed.connect(on_press)
	return button


## A big button with a picture above its name.
func _picture_button(id: String, icon: String, text: String, on_press: Callable, color := Ui.CREAM, side := 78) -> Button:
	var button := _button("Picture", "", on_press, Ui.CREAM if color == Ui.GOLD else color)
	button.name = id
	if color == Ui.GOLD:  # this one first
		button.add_theme_stylebox_override("normal", Ui.piece("card_on", 30.0))
	button.custom_minimum_size = Vector2(side + 76, side + 64)
	var picture := _picture(icon, side)
	picture.position = Vector2(38, 9)
	button.add_child(picture)
	var words := _label(text, 18)
	words.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	words.offset_top = -60
	words.offset_bottom = -10
	words.offset_left = 8
	words.offset_right = -8
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.add_child(words)
	return button


func _swatch(hex: String, group: ButtonGroup, on_press: Callable) -> Button:
	var button := Button.new()
	button.toggle_mode = true
	button.button_group = group
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(60, 52)
	Ui.swatch(button, Color(hex))
	Ui.springy(button)
	button.pressed.connect(on_press)
	return button


## A button that stays green while its choice is the one in use. Without words it is a card for a picture.
func _choice(id: String, text: String, group: ButtonGroup, on_press: Callable) -> Button:
	var button := _button(id, text, on_press, Ui.CREAM if text.is_empty() else BROWN)
	button.toggle_mode = true
	button.button_group = group
	button.custom_minimum_size = Vector2(98, 52)
	button.add_theme_font_size_override("font_size", 19)
	if not text.is_empty():
		var on := Ui.board("green").duplicate()
		on.content_margin_left = button.get_theme_stylebox("normal").content_margin_left
		for style: String in ["pressed", "hover_pressed"]:
			button.add_theme_stylebox_override(style, on)
	return button


func _number(value: int) -> String:
	var text := str(value)
	for at in range(text.length() - 3, 0, -3):
		text = text.insert(at, ",")
	return text


## True while a finger is on a tile of this bar. Drawing it again now would lose the tap, so that waits for the finger.
func _held(bar: Control, draw: Callable) -> bool:
	for tile: Button in bar.get_children():
		if tile.is_pressed():
			if not tile.button_up.is_connected(draw):
				tile.button_up.connect(draw, CONNECT_DEFERRED | CONNECT_ONE_SHOT)
			return true
	return false


func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()
