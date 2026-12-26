class_name Game
extends Node3D
## Connects input, world, UI and server. The server owns coins, items and timers.

const PING_SECONDS := 60.0
const PAYMENT_SECONDS := 5.0  # between two looks at whether a payment arrived
const DRAG_LIMIT := 18.0
const PLAN_ZOOM := 0.73  # much of the farm at once
const PLAN_REACH := Vector2(8, 3.5)  # so far from the middle of the screen a building goes before the view follows
const HOLD_SECONDS := 0.2  # a finger that stays down longer brings up the stick
const TAP_SECONDS := 0.5  # one that stayed down shorter, and did not move, was a tap
const STICK_DEAD := 10.0  # so far the stick does nothing
const MOST_WORK := 200  # tiles in one request, as on the server
const MOST_LAID := 400
const PICK_COLORS := {"plant": Color("#a8ff6a"), "harvest": Color("#ffd84a"), "fertilize": Color("#8fd8ff"), "soil": Color("#c98a55"), "grass": Color("#8fe06a")}
const SERVER_FILE := "user://test_server.txt"
const SOUNDS := {
	"plant": "plant", "plant_tree": "plant", "lay_ground": "plant", "remove_tree": "plant", "cut_tree": "craft", "move_thing": "plant", "set_dividers": "craft", "pick": "harvest", "harvest": "harvest", "buy": "coin", "sell": "coin", "buy_animal": "coin", "buy_building": "coin", "place_building": "craft", "settle": "craft", "feed": "munch", "collect": "pop", "place_furniture": "plant", "remove_furniture": "pop", "festival_gift": "fanfare", "swap_stars": "coin", "gather": "harvest", "adopt_pet": "fanfare", "buy_license": "fanfare", "cuddle": "chime", "walk_pet": "pop", "name_pet": "pop", "buy_spot": "craft", "buy_recipe": "coin", "fertilize": "plant", "shoo": "pop", "spray": "splash", "deliver": "coin", "skip_order": "pop", "buy_vehicle": "coin", "paint_vehicle": "craft", "groom": "chime", "ride": "pop", "checkup": "chime", "take_vitamins": "chime", "save_coins": "coin", "take_coins": "coin", "paint_room": "craft", "sleep": "chime", "give_heart": "chime", "send_gift": "pop", "open_gift": "chime", "offer": "pop", "buy_offer": "coin", "take_back": "pop", "take_earnings": "coin", "barangay_reward": "fanfare", "heal": "chime", "vet_visit": "chime",
	"craft": "craft", "take_crafts": "pop", "eat": "munch", "eat_out": "munch", "place_decor": "plant", "remove_decor": "pop",
	"wear_title": "pop", "improve": "craft", "breed": "chime", "rehome": "coin", "grow_greenhouse": "craft", "fill_pots": "plant", "cut_pots": "harvest", "enter_show": "fanfare", "vote_show": "chime", "paint_house": "craft", "grow_house": "craft", "dress": "pop", "cast": "splash", "reel": "splash",
}
## How the farmer moves while doing it.
const WORK := {"plant": "sow", "plant_tree": "sow", "harvest": "pull", "pick": "pull"}
const MESSAGES := {
	"party_alone": "Invite a friend first. You need two players or more.",
	"party_playing": "There is a game already. Join in!",
	"party_wait": "One moment. Then you can start the next one.",
	"party_no_room": "There is no room for this game here.",
	"invite_offline": "They are not playing right now.",
	"invite_closed": "Your farm is closed for visits. Open it under Account, Settings.",
	"invite_not_friends": "You are no longer friends.",
	"invite_wait": "One moment. Then you can invite the next friend.",
	"offline": "No connection. Please try again.",
	"not_ready": "Not ready yet.",
	"not_enough_items": "You don't have enough of that.",
	"price_changed": "The deals just changed. Please look at the new prices.",
	"not_enough_coins": "Not enough coins.",
	"not_enough_feed": "Not enough animal feed. Buy more at the market.",
	"nobody_hungry": "Nobody is hungry right now.",
	"too_young": "This one is still too young to carry you.",
	"too_sick_to_ride": "It feels too ill to go out. Give it medicine first.",
	"too_sick_to_eat": "It feels too ill to eat. Give it medicine first.",
	"nobody_sick": "Everyone is healthy!",
	"not_hungry": "You are full of energy already!",
	"early": "Too soon! Wait until the float dips.",
	"late": "Too slow! It got away.",
	"got_away": "It got away! Try again.",
	"too_many_trees": "Your farm has all the trees it can hold.",
	"no_more_land": "All the land here is already yours.",
	"spots_full": "All your work spots are busy.",
	"nothing_to_collect": "Nothing to collect yet.",
	"pen_full": "This pen is full.",
	"no_pen": "They need a home first.",
	"not_field": "Crops grow on plowed earth. Press Plow to plow here.",
	"soil_full": "You plowed all you can on this land. Turn some back into grass, or get more land.",
	"paths_full": "That is all the path this land can have. Turn some back into grass, or get more land.",
	"too_close": "Too close to something else. Leave a little room.",
	"things_in_way": "Something grows or stands there. Clear that spot first.",
	"gate_in_way": "The way in from the gate stays free.",
	"outside_field": "Build on your land, inside the grid.",
	"closes_off": "Leave a way in, or you cannot get there any more.",
	"you_are_here": "You are standing there. Move away first.",
	"nothing_here": "Nothing to remove here.",
	"blocks_stairs": "Leave the way to the stairs free, please.",
	"stairs_space": "The first step needs free floor in front of it.",
	"upstairs_taken": "Something upstairs is in the way there.",
	"no_upstairs": "Your house has no upper floor yet.",
	"tile_occupied": "There is already something here.",
	"wall_here": "A wall runs through here.",
	"bad_name": "Use 2 to 16 letters or numbers for the name.",
	"bad_email": "That email does not look right.",
	"code_just_sent": "A code was just sent. Check your email or wait a minute.",
	"too_many_codes": "Too many codes. Please try again in an hour.",
	"mail_off": "Email is not ready yet. Play as guest for now, and save your farm later.",
	"mail_failed": "The email could not be sent. Please try again later.",
	"wrong_code": "Wrong code. Check it and try again.",
	"code_expired": "This code no longer works. Please ask for a new one.",
	"already_linked": "This farm already has an account of that kind.",
	"guest_farm": "Save your farm first, or it will be lost.",
	"suspended": "That account is suspended.",
	"sent": "Friend request sent!",
	"friends": "You are friends now!",
	"removed": "Done.",
	"no_such_code": "No farmer has that code. Check it and try again.",
	"own_code": "That is your own code. Give it to a friend!",
	"too_many_requests": "That is a lot of requests. Try again in an hour.",
	"too_many_friends": "Your friend list is full.",
	"friend_list_full": "Their friend list is full.",
	"request_gone": "That request is gone.",
	"not_friends": "You are not friends any more.",
	"chat_not_friends": "You are not friends any more.",
	"chat_offline": "They cannot read it now. Try again later.",
	"chat_gone": "That player is not here any more.",
	"chat_alone": "Nobody else is here. Pick a friend, or go to town.",
	"chat_slow": "Not so fast! Wait a moment, then send it again.",
	"chat_same": "You just said that.",
	"already_given": "This friend got a gift from you today. Try again tomorrow.",
	"no_gifts_left": "You sent all your gifts for today.",
	"mailbox_full": "Their mailbox is full. They need to open some gifts first.",
	"not_enough_saved": "There is not that much in the bank.",
	"checked_today": "You had your check-up today. Come back tomorrow!",
	"still_strong": "Your vitamins still work. One at a time!",
	"not_grown_back": "Nothing here yet. It grows back.",
	"make_it_first": "You have none left in your bag.",
	"no_festival": "The festival is over. See you at the next one!",
	"gift_opened": "You opened today's gift already. Come back tomorrow!",
	"not_enough_stars": "You need more stars. Do the festival tasks.",
	"not_enough_cash": "You do not have enough LlamaCash.",
	"topup_closed": "Buying LlamaCash is not open yet. Please come back soon!",
	"payment_unavailable": "The payment page does not answer right now. Please try again in a moment.",
	"save_farm_first": "Save your farm first, so that what you buy is never lost.",
	"too_many_pets": "Your farm is full of pets already!",
	"cuddled_today": "It had its cuddle today. Come back tomorrow!",
	"already_owned": "You have one already.",
	"not_owned": "You do not have this one yet.",
	"already_fertilized": "This one got fertilizer already.",
	"no_pests": "There are no bugs here.",
	"order_gone": "This order is gone. Look at the board for others.",
	"too_much_to_carry": "That is too much to carry. Get on something bigger.",
	"already_watered": "This one has water already.",
	"cannot_help": "The owner takes care of this farm alone right now.",
	"worked_enough": "You worked so hard today! Rest now, and come back tomorrow.",
	"already_planted": "Somebody planted here just now.",
	"nothing_planted": "Somebody was here just before you.",
	"no_reward": "No reward is waiting for you.",
	"helped_enough": "You helped so much today! Rest now, and help again tomorrow.",
	"already_ripe": "This one is ripe. Harvest it!",
	"blocks_door": "Leave the door free, please.",
	"not_sleepy": "You are not sleepy yet.",
	"parents_too_young": "They are still too young.",
	"parents_ill": "They must be well first.",
	"parents_resting": "The parents are still resting.",
	"too_young_for_show": "It is still too young for the show.",
	"too_ill_for_show": "It must be well first.",
	"already_in_show": "It is in the show already.",
	"left_show": "That animal left the show.",
	"own_animal": "You cannot vote for your own animal.",
	"already_voted": "You voted for it already.",
	"no_votes_left": "No votes left today. Come back tomorrow!",
	"pot_taken": "Something grows there already.",
	"repair_greenhouse": "Build a greenhouse first.",
	"not_built": "The Construction Company in town builds that.",
	"bad_pair": "Pick two animals of the same kind.",
	"stays_with_you": "This one stays with you.",
	"best_already": "It is already the best there is!",
	"still_building": "The builders are still working on your house.",
	"biggest_house": "Your house is already the biggest in town!",
	"no_bed": "You need a bed to sleep in.",
	"visit_again": "Please visit this farm again first.",
	"finish_guide_first": "Finish your First steps quests first.",
	"photo_failed": "The photo could not be saved. Check free storage.",
	"offer_gone": "Too late! That one is gone.",
	"bought_enough": "That is enough shopping for today. Come back tomorrow!",
	"stall_full": "Your stall is full.",
	"heart_given": "You gave this farm a heart this week. Come back next week!",
	"no_hearts_left": "You gave all your hearts for today.",
	"gift_gone": "That gift is gone.",
	"not_in_town": "Still connecting to the other players. Try again in a moment.",
	"cannot_save": "Your phone could not save the login. Check free storage.",
}

const LONG_WALK := 45  # tiles

var api := Api.new()
var hud := Hud.new()
var farm := Farm.new()
var town: Town  # built on the first visit
var forest: Forest  # built on the first visit
var barangay: Barangay  # built on the first visit
var _barangay_field := {}  # what the server said last, for the panel
var angler := Angler.new()  # the fishing line, inside the town
var crowd := Crowd.new()  # other players, inside the town or the barangay farm
var place: Place = farm
var room: HouseRoom  # the inside of a house, while the player is there
var _room_of: Farm  # the farm it stands on
var _outside_zoom := 1.0
var _zoom_before_photo := 1.0
var _shooting := false
var _may_help := false  # on the visited farm
var visited: Farm  # someone else's farm, while looking around there
var _visited_herd: Herd
var _visited_room := {}
var _visited_house := {}
var avatar := Avatar.new()
var herd := Herd.new()
var camera := CameraRig.new()
var daylight := Daylight.new()
var sounds := Sounds.new()
var catalog: Dictionary
var state: Dictionary

var _clock_offset_ms := 0.0
var _face_taken: Variant  # when the picture from Facebook that is shown was taken over
var _busy := false
var _last_result := {}  # what the server said about the latest action
var _travelling := false
var _party: PartyField  # a game with friends on this farm, or null
var _party_info := {}  # its kind and total, and when it ends in _party_info["ends"], in milliseconds of this device
var _payment_left := 0.0
var _asking_payment := false
var _told_pets := false  # why they stayed at home, once each time the game is opened
var _goal := Callable()
var _editing := false  # the plan began while the farm was edited, and that goes on after it
var _press_at := Vector2.INF
var steering := Vector2.ZERO  # where the finger or the keys lead the farmer right now
var _finger := Vector2.INF  # on the world, not on a button
var _held_for := 0.0
var _leading := false  # the stick is under the finger
var _stick_at := Vector2.INF  # its middle
var _stick_used := false  # so this was not a tap
var _sweep := {}  # what: what happens to the tiles the finger picks, from: the first one, tiles: all of them
var _used_door := Place.NONE  # opens again after the player stepped away from it
var _plan := {}  # kind: what the player finds a place for, at: where it is now, first: on a new farm, house: where that goes then
var _plan_finger := Vector2.INF
var _plan_middle: Node3D  # what the camera looks at then
var _zoom_before_plan := 1.0
var _touches := {}
var _pinched := false
var _refresh_left := 0.0
var _ping_left := PING_SECONDS
var open_url := OS.shell_open  # tests replace this


## What Facebook's answer brought along in the address of the page: a code, or "failed". Used once.
static var _web_login := ""
static var _login_seen := false


func _ready() -> void:
	var url: String = ProjectSettings.get_setting_with_override("llama_town/server_url")
	if OS.is_debug_build() and FileAccess.file_exists(SERVER_FILE):
		url = FileAccess.get_file_as_string(SERVER_FILE).strip_edges()
	var session := "player"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--server="):
			url = arg.trim_prefix("--server=")
		elif arg.begins_with("--session="):
			session = arg.trim_prefix("--session=").validate_filename()
		elif arg.begins_with("--login=") and not _login_seen:
			_web_login = arg.trim_prefix("--login=")
			_login_seen = true
	api.setup(url, session)
	add_child(sounds)
	add_child(api)
	add_child(hud)
	hud.coach.game = self
	Graphics.load_choice()
	Graphics.apply(get_window())
	add_child(daylight)
	daylight.thunder.connect(func() -> void:
		await get_tree().create_timer(randf_range(0.6, 1.8)).timeout
		Sounds.play("thunder", -6.0, 0.15))
	hud.create_requested.connect(_create_player)
	hud.retry_requested.connect(_connect)
	hud.guest_chosen.connect(func() -> void: hud.show_creator(catalog))
	hud.back_to_start.connect(hud.show_title)
	hud.email_entered.connect(_send_email_code)
	hud.facebook_chosen.connect(_start_facebook)
	hud.cash_pressed.connect(_open_cash)
	hud.topup_chosen.connect(_top_up)
	hud.payment_page_pressed.connect(func(url: String) -> void: open_url.call(url))
	hud.payment_checked.connect(_check_payment.bind(true))
	hud.code_entered.connect(_verify_code)
	hud.sign_out_pressed.connect(_sign_out)
	hud.delete_confirmed.connect(_delete_account)
	hud.server_changed.connect(_change_server)
	api.retrying.connect(func() -> void: hud.toast("Weak connection. Trying again..."))
	hud.action_requested.connect(perform)
	hud.clock = now_ms
	hud.plan_pressed.connect(_on_plan)
	hud.harvest_pressed.connect(_harvest_nearest)
	hud.plant_pressed.connect(_plant_nearest)
	hud.shop_pressed.connect(_visit_market)
	hud.travel_pressed.connect(_walk_out)
	hud.greet_pressed.connect(func() -> void: hud.open_greetings(catalog["greetings"], crowd.hidden))
	hud.greeting_chosen.connect(func(what: String) -> void:
		if crowd.is_out():
			crowd.say(what)
		else:
			_explain("not_in_town"))
	hud.hide_chosen.connect(func(id: int, report: bool) -> void:
		crowd.hide_player(id, report)
		hud.toast("Thank you. We will check that name." if report else "You will not see each other in town."))
	hud.unhide_chosen.connect(crowd.unhide_all)
	hud.visit_chosen.connect(crowd.visit)
	crowd.farm_received.connect(_visit)
	hud.friend_chosen.connect(crowd.ask_friend)
	crowd.friend_answered.connect(_explain)
	hud.chat_written.connect(func(text: String, to: Dictionary) -> void:
		if not crowd.chat(text, to):
			hud.chat.refused()
			_explain("chat_offline"))
	crowd.wrote.connect(_hear)
	crowd.chat_refused.connect(func(why: String) -> void:
		hud.chat.refused()
		_explain("chat_" + why))
	crowd.requests_changed.connect(func(count: int) -> void:
		hud.show_requests(count)
		Sounds.play("chime", -5.0, 0.0)
		hud.toast("Someone wants to be your friend! Look under Friends."))
	crowd.gift_arrived.connect(_show_gifts)
	hud.post_pressed.connect(_open_post)
	hud.bazaar_pressed.connect(_open_bazaar)
	hud.ranks_pressed.connect(_open_ranks)
	hud.show_pressed.connect(_open_show)
	hud.inside_pressed.connect(func() -> void: _go_inside())
	hud.edit_home_pressed.connect(_edit_home)
	hud.ride_pressed.connect(func(on: Dictionary) -> void: perform("ride", on))
	hud.deliver_pressed.connect(_start_delivery)
	hud.carry_on_pressed.connect(_carry_on)
	hud.trick_pressed.connect(func(id: int, trick: String) -> void:
		if herd.pet(id):
			herd.pet(id).perform(trick))
	hud.help_pressed.connect(_help_nearest)
	hud.gather_pressed.connect(_gather_nearest)
	hud.work_pressed.connect(_tend_next)
	hud.goal_pressed.connect(_open_goal)
	crowd.field_changed.connect(func(news: Dictionary) -> void:
		if place == barangay and barangay:
			barangay.change(news, now_ms()))
	hud.photo_pressed.connect(_photograph.bind(true))
	hud.photo_closed.connect(_photograph.bind(false))
	hud.shutter_pressed.connect(_take_photo)
	hud.move_chosen.connect(_show_move)
	hud.map_chosen.connect(_go_to)
	hud.outside_pressed.connect(_go_outside)
	hud.stairs_picked.connect(_pick_stairs)
	hud.furniture_picked.connect(func(kind: String) -> void: _hold(room.spot_for(kind, room.tile_at(avatar.position))))
	hud.arrange_pressed.connect(_arrange)
	hud.heart_pressed.connect(func() -> void:
		if await perform("give_heart", {}):
			hud.show_heart(true))
	hud.ranked_visit.connect(func(key: String) -> void:
		var reply := await api.ranked_farm(key)
		if reply["ok"]:
			_visit(reply["data"]["farm"])
		else:
			_explain(reply["error"]))
	hud.social_pressed.connect(_open_friends)
	hud.friend_action.connect(_friend_action)
	hud.fish_pressed.connect(_fish)
	angler.finished.connect(func(result: String) -> void:
		hud.show_fishing(false)
		_mount()
		if result == "caught":
			perform("reel", {})
		else:
			Sounds.play("oops", -4.0)
			_explain(result))
	crowd.changed.connect(_show_crowd)
	crowd.came.connect(func(who: String, owner: bool) -> void:
		Sounds.play("chime", -7.0, 0.0)
		hud.toast("%s is here too!" % who if place != farm else "%s came to your farm!" % who))
	crowd.farm_changed.connect(_refresh_visited)
	crowd.helped_here.connect(_connect_again)
	hud.invite_pressed.connect(crowd.invite)
	crowd.invite_answered.connect(func(status: String, who: String) -> void:
		if status == "sent":
			hud.toast("Invitation sent! Wait for %s on your farm." % who, 3.5)
		else:
			_explain("invite_" + status))
	crowd.invited.connect(func(who: String, friend: int) -> void:
		Sounds.play("chime", -4.0, 0.0)
		if is_playing() and not hud.is_modal_open() and not hud.planning and not hud.is_building() and not _travelling and not hud.photographing and not angler.active and _party == null:
			hud.open_invitation(who, friend)
		else:
			hud.toast("%s invites you to their farm! Look under Friends." % who, 4.0))
	hud.party_pressed.connect(crowd.start_party)
	crowd.party_began.connect(_begin_party)
	crowd.party_hopped.connect(func(things: Array) -> void:
		if _party:
			_party.hop(things))
	crowd.party_caught.connect(_party_catch)
	crowd.party_ended.connect(_end_party)
	crowd.party_refused.connect(func(why: String) -> void: _explain("party_" + why))
	crowd.taken_over.connect(func() -> void: hud.toast("Your farmer is in town on another device."))
	crowd.signed_out.connect(_ping)
	crowd.quests_changed.connect(func(finished: Array) -> void:
		_celebrate("", finished)
		_connect_again())
	hud.seed_changed.connect(func() -> void: farm.show_grid(hud.is_building() or not (hud.seed_crop + hud.sapling).is_empty() or hud.fertilizing, hud.is_building() or not hud.sapling.is_empty()))
	avatar.arrived.connect(func() -> void:
		place.unmark()
		if _goal.is_valid():
			var goal := _goal
			_goal = Callable()
			goal.call()
			if _door_here() != Place.NONE:
				_used_door = _door_here()
		elif _door_here() == place.tile_at(avatar.position):
			_use_door())
	_connect()


func now_ms() -> float:
	return Time.get_unix_time_from_system() * 1000.0 + _clock_offset_ms


func is_playing() -> bool:
	return not state.is_empty()


func _connect() -> void:
	hud.show_loading()
	var reply := await api.fetch_catalog()
	if not reply["ok"]:
		hud.show_offline(api.base_url)
		return
	catalog = reply["data"]
	Fur.colors = catalog["nursery"]["colors"]
	reply = await api.fetch_auth_config()
	if not reply["ok"]:
		hud.show_offline(api.base_url)
		return
	hud.auth_config = reply["data"]
	if not api.token.is_empty():
		reply = await api.fetch_state()
		if reply["ok"]:
			_enter(reply["data"])
			_finish_web_login()
			return
		if reply["error"] == "suspended":
			hud.show_suspended(reply["reason"])
			return
		if reply["error"] != "unauthorized":
			hud.show_offline(api.base_url)
			return
	hud.show_title()
	_finish_web_login()


## Back from Facebook in the same browser: nothing to type.
func _finish_web_login() -> void:
	var code := _web_login
	_web_login = ""
	if code == "failed":
		hud.toast("Facebook login did not finish. Please try again.")
	elif not code.is_empty():
		_verify_code(code, false)


func _auth(path: String, body := {}) -> Dictionary:
	if _busy:
		return {"ok": false, "error": "busy"}
	_busy = true
	var reply := await api.auth(path, body)
	_busy = false
	if not reply["ok"]:
		_explain(reply["error"])
	return reply


func _auth_back() -> Callable:
	return hud.open_account if is_playing() else hud.show_title


func _send_email_code(email: String) -> void:
	var reply := await _auth("email", {"email": email})
	if reply["ok"]:
		var hint := "We sent it to %s.\nCheck the spam folder too." % email
		if hud.auth_config["email"] == "test":
			hint = "Test mode: no email was sent.\nThe code is in the server window on the PC."
		hud.show_code(hint, _auth_back())


func _start_facebook() -> void:
	var web := OS.has_feature("web")
	var reply := await _auth("facebook", {"web": web})
	if reply["ok"] and web:
		JavaScriptBridge.force_fs_sync()  # the login key must be saved before this page closes
		await get_tree().create_timer(0.7).timeout
		JavaScriptBridge.get_interface("window").leaveTo(reply["data"]["url"])
	elif reply["ok"]:
		hud.show_code("Log in to Facebook in your browser.\nIt will show a code. Type it here.", _auth_back())
		open_url.call(reply["data"]["url"])


func _open_cash() -> void:
	var reply := await api.cash()
	if reply["ok"]:
		hud.open_cash(reply["data"])
	else:
		_explain(reply["error"])


func _top_up(pesos: int) -> void:
	if _asking_payment:
		return
	_asking_payment = true
	hud.toast("Opening the payment page...", 8.0)
	var reply := await api.top_up(pesos)
	_asking_payment = false
	if not reply["ok"]:
		_explain(reply["error"])
		return
	hud.open_paying(pesos, reply["data"]["url"])
	_payment_left = PAYMENT_SECONDS
	open_url.call(reply["data"]["url"])


## Asks whether the money arrived. The server asks the payment company, and gives the LlamaCash only once.
func _check_payment(asked := false) -> void:
	if _asking_payment:
		return
	_asking_payment = true
	var reply := await api.check_cash()
	_asking_payment = false
	_payment_left = PAYMENT_SECONDS
	if reply["ok"] and int(reply["data"]["cash"]) > int(state["cash"]):
		await _connect_again()
	elif asked:
		if reply["ok"]:
			hud.toast("Nothing arrived yet. It can take a minute after you paid.", 4.0)
		else:
			_explain(reply["error"])


func _verify_code(code: String, switch_farm: bool) -> void:
	var reply := await _auth("verify", {"code": code, "switch": switch_farm})
	if not reply["ok"]:
		return
	var result: Dictionary = reply["data"]
	match result["status"]:
		"new":
			hud.show_creator(catalog)
		"in_use":
			hud.ask_switch(result["name"], code)
		"signed_in", "linked":
			if not is_playing():
				_enter(result["state"])
			elif switch_farm:
				_restart()
			else:
				_apply(result["state"])
				hud.open_account()
				hud.toast("Your farm is saved!")


func _sign_out() -> void:
	var reply := await _auth("signout")
	if reply["ok"]:
		api.forget_login()
		_restart()


func _delete_account() -> void:
	if _busy:
		return
	_busy = true
	var reply := await api.auth("delete", {"confirm": "DELETE"})
	_busy = false
	# "unauthorized" means an earlier try worked and only its reply was lost.
	if reply["ok"] or reply["error"] == "unauthorized":
		api.forget_login()
		_restart()
	else:
		_explain(reply["error"])


## Starts over with a clean scene, for another farm or the first screen.
func _restart() -> void:
	var fresh: Node = load("res://main.tscn").instantiate()
	var tree := get_tree()
	var was_current := tree.current_scene == self
	get_parent().add_child(fresh)
	if was_current:
		tree.current_scene = fresh
	queue_free()


## Tells the server the game is open. Another device may also have signed this one out.
func _ping() -> void:
	var reply := await api.ping()
	if reply.get("error") in ["unauthorized", "suspended"]:
		_restart()
	elif reply["ok"]:
		hud.show_requests(int(reply["data"]["friendRequests"]))
		if is_playing():
			state["weather"] = reply["data"]["weather"]
			_show_gifts(int(reply["data"]["gifts"]))
			if int(reply["data"]["cash"]) != int(state["cash"]) or int(reply["data"]["helped"]) > _help_count(state) or int(reply["data"]["sold"]) > _sold_count(state) or int(reply["data"]["rewards"]) > int(state["barangay"]["waiting"]):
				await _connect_again()
			if place == barangay and barangay:
				await _load_field()


func _help_count(of: Dictionary) -> int:
	var count := 0
	for entry: Dictionary in of["helpers"]["log"]:
		count += int(entry["watered"]) + int(entry["harvested"])
	return count


func _sold_count(of: Dictionary) -> int:
	return of["bazaar"]["stall"].filter(func(o: Dictionary) -> bool: return o["sold"]).size() if of else 0


## Tells who helped while the player was away. Only at home, and never over another panel.
func _show_helpers() -> void:
	if place == farm and not hud.is_modal_open() and not state["helpers"]["log"].is_empty():
		hud.open_helpers()


func _show_gifts(waiting: int) -> void:
	if waiting > int(state["gifts"]):
		Sounds.play("chime", -5.0, 0.0)
		hud.toast("You got a gift! Look in your mailbox.")
	state["gifts"] = waiting
	farm.mail = waiting > 0
	hud.show_gifts(waiting)


func _open_ranks(board := "farming", who := "everyone") -> void:
	var reply := await api.ranks(board, who)
	if reply["ok"]:
		hud.open_ranks(reply["data"])
	else:
		_explain(reply["error"])


func _open_show(page := 0, again := false) -> void:
	var reply := await api.animal_show(page)
	if again and not hud.is_show_open():
		return
	if reply["ok"]:
		hud.open_show(reply["data"])
	else:
		_explain(reply["error"])


## Who won last week. Nobody is there when the server does not answer.
func _load_champions() -> void:
	var reply := await api.animal_show(0)
	if reply["ok"] and town:
		town.show_champions(reply["data"]["champions"], avatar)


## page is "mail" or "send".
func _open_post(page: String, again := false) -> void:
	var reply := await api.post_office()
	if again and not hud.is_post_open():
		return
	if reply["ok"]:
		hud.open_post(reply["data"], page, place == town)
	else:
		_explain(reply["error"])


## What others sell at the Players' Market. With `again`, only if it is still open.
func _open_bazaar(item := "", again := false) -> void:
	var reply := await api.bazaar(item)
	if again and not hud.is_bazaar_open():
		return
	if reply["ok"]:
		hud.open_bazaar(reply["data"])
	else:
		_explain(reply["error"])


func _open_friends() -> void:
	var reply := await api.friends()
	if reply["ok"]:
		hud.open_friends(reply["data"])
		if not reply["data"]["finished"].is_empty():
			_celebrate("", reply["data"]["finished"])
			_connect_again()
	else:
		_explain(reply["error"])


## path is /add, /accept, /remove or /farm.
func _friend_action(path: String, body: Dictionary) -> void:
	if _busy:
		return
	_busy = true
	var reply := await api.friends(path, body)
	_busy = false
	if not reply["ok"]:
		_explain(reply["error"])
	elif path == "/farm":
		_visit(reply["data"]["farm"])
	else:
		hud.open_friends(reply["data"])
		_explain(reply["data"]["status"])


func _visit(their_farm: Variant) -> void:
	if their_farm == null:
		hud.toast("That farm is not open for visits right now.")
	elif not _travelling:
		hud.close_modal()
		_travel(their_farm)


## Reloads the farm from the server, for example after the phone wakes up.
func _connect_again() -> void:
	var reply := await api.fetch_state()
	if reply["ok"]:
		_apply(reply["data"])


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and is_playing():
		_connect_again()
	elif what == NOTIFICATION_PREDELETE:
		if is_instance_valid(crowd) and crowd.get_parent() == null:
			crowd.free()
		if is_instance_valid(angler) and angler.get_parent() == null:
			angler.free()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if is_playing() and hud.is_modal_open():
			hud.close_modal()
		elif hud.chat.is_open:
			hud.chat.open(false)
		elif hud.photographing:
			_photograph(false)
		else:
			get_tree().quit()


## Test builds only: lets a phone on Wi-Fi point at the PC.
func _change_server(url: String) -> void:
	api.base_url = url if url.begins_with("http") else "http://" + url
	var file := FileAccess.open(SERVER_FILE, FileAccess.WRITE)
	if file:
		file.store_string(api.base_url)


func _create_player(profile: Dictionary) -> void:
	if _busy:
		return
	_busy = true
	var reply := await api.register(profile)
	_busy = false
	if reply["ok"]:
		_enter(reply["data"])
		hud.open_welcome()
	else:
		_explain(reply["error"])


func _enter(new_state: Dictionary) -> void:
	hud.close_modal()
	farm.for_sale = true
	farm.build(catalog, int(new_state["land"]), new_state["layout"])
	add_child(farm)
	avatar.dress(new_state["avatar"])
	avatar.position = farm.center(farm.doorstep() + farm.out("house"))
	if not farm.can_stand(avatar.position):
		avatar.position = farm.nearest_open(farm.center(farm.doorstep()))
	add_child(avatar)
	avatar.heard = true
	herd.setup(catalog, farm, avatar)
	add_child(herd)
	hud.minimap.place = farm
	hud.minimap.avatar = avatar
	crowd.player = avatar
	crowd.greetings = catalog["greetings"]
	_listen_at_home()
	camera.target = avatar
	daylight.follow = avatar
	add_child(camera)
	camera.make_current()
	camera.snap()
	_apply(new_state)
	_look_up()
	daylight.snap()
	if not farm.settled:
		_start_plan()
	_show_helpers()
	if farm.settled and not farm.waiting.is_empty():
		hud.toast("Your %s still needs a place. Press Edit." % catalog["buildings"][farm.waiting[0]]["name"].to_lower(), 4.0)
	if int(state["barangay"]["waiting"]) > 0:
		hud.toast("A reward waits for you at the community farm!", 4.0)
	_ping()


## Lets the player choose a place for something, seen from high above. On a new farm that is the house.
func _start_plan(kind := "house") -> void:
	if place != farm or _travelling or not _plan.is_empty():
		return
	_stop_fishing()
	hud.stop_building()
	_goal = Callable()
	avatar.walk(PackedVector3Array())
	place.unmark()
	var at := farm.spot_of(kind)
	if kind in farm.waiting:
		at = farm.free_spot(kind, farm.tile_at(avatar.position) - farm.size_of(kind) / 2)
	_plan = {"kind": kind, "at": at, "first": not farm.settled}
	_zoom_before_plan = camera.zoom
	_plan_middle = Node3D.new()
	add_child(_plan_middle)
	_plan_middle.position = _plan_center()
	camera.target = _plan_middle
	camera.zoom = PLAN_ZOOM
	avatar.visible = false
	herd.visible = false
	_show_plan()
	camera.snap()


func _show_plan() -> void:
	hud.show_planning(_plan["kind"], _plan["first"], _plan["kind"] in farm.waiting)
	_draw_plan()


func _draw_plan() -> void:
	farm.show_plan(_plan["kind"], _plan["at"], _plan_problem().is_empty())


## A quarter turn to the left, around its middle.
func _turn_plan() -> void:
	var kind: String = _plan["kind"]
	var turn := farm.turn_of(kind)
	var wide := farm.size_of(kind)
	farm.turns[kind] = (turn + 1) % 4
	_plan["at"] = farm.inside(kind, _plan["at"] + Vector2i((wide.x - wide.y) / 2, (wide.y - wide.x) / 2))
	Sounds.play("tap", -10.0)
	_draw_plan()


## Why it cannot stay where it is now, or empty.
func _plan_problem() -> String:
	return farm.why_not_place(_plan["kind"], _plan["at"])


func _plan_center() -> Vector3:
	var middle := Vector2(_plan["at"]) + Vector2(farm.size_of(_plan["kind"])) / 2.0
	return Vector3(middle.x, 0, middle.y)


## Puts the middle of what is moved under the finger.
func _move_plan(screen: Vector2) -> void:
	var ground: Variant = Plane(Vector3.UP, 0.0).intersects_ray(camera.project_ray_origin(screen), camera.project_ray_normal(screen))
	if ground == null:
		return
	var half := Vector2(farm.size_of(_plan["kind"])) / 2.0
	var corner := farm.inside(_plan["kind"], Vector2i(roundi(ground.x - half.x), roundi(ground.z - half.y)))
	if corner != _plan["at"]:
		_plan["at"] = corner
		Sounds.play("tap", -14.0)
		_draw_plan()


## The view follows what is moved, so it can go anywhere on the farm.
func _follow_plan(delta: float) -> void:
	if _plan_finger != Vector2.INF:
		_move_plan(_plan_finger)
	var away := _plan_center() - _plan_middle.position
	var wish := Vector3(away.x - clampf(away.x, -PLAN_REACH.x, PLAN_REACH.x), 0, away.z - clampf(away.z, -PLAN_REACH.y, PLAN_REACH.y))
	_plan_middle.position += wish * minf(1.0, delta * 3.0)


## what is a kind of building to find a place for, "builder" for the way to the Construction Company, or next, turn or cancel while planning.
func _on_plan(what: String) -> void:
	if what == "builder":
		_visit_builder()
		return
	if not what in ["next", "cancel", "turn"]:
		if place != farm:
			await _travel({}, "farm")
		_start_plan(what)
		return
	if _plan.is_empty() or _busy:
		return
	if what == "turn":
		_turn_plan()
		return
	if what == "cancel":
		var kind: String = _plan["kind"]
		_end_plan()
		farm.hide_plan(kind)
		return
	var problem := _plan_problem()
	if not problem.is_empty():
		Sounds.play("oops", -6.0)
		_explain(problem)
		return
	var at := {"x": _plan["at"].x, "y": _plan["at"].y, "turn": farm.turn_of(_plan["kind"])}
	if not _plan["first"]:
		await perform("place_building", at.merged({"kind": _plan["kind"]}))
	elif await perform("settle", {"house": at}):
		while hud._cover.visible:
			await get_tree().process_frame
		Sounds.play("fanfare", -8.0, 0.0)
		hud.toast("Your house is ready! Next: press Plow and make your first field.", 5.0)


func _end_plan() -> void:
	if _editing:
		_editing = false
		hud._start_building.call_deferred("move")
	_plan = {}
	_plan_finger = Vector2.INF
	hud.show_planning("", false, false)
	camera.target = avatar
	camera.zoom = _zoom_before_plan
	_plan_middle.queue_free()
	avatar.visible = true
	herd.visible = true
	camera.snap()


## To the Construction Company, from anywhere.
func _visit_builder() -> void:
	if place != town:
		await _travel({}, "town")
	_go(town.door("builder"), hud.open_builder)


## Goes through the gate: home and town lead to each other, and a visited farm leads back to town.
## Only the current place is drawn and animated.
## Walks to the way out, or skips the walk when it would take long.
func _walk_out() -> void:
	var way_out := place.exit.position + place.exit.size / 2
	if place != room and not _travelling and place.path(avatar.position, way_out).size() > LONG_WALK:
		_travel()
	else:
		_go(way_out, Callable())


func _travel(their_farm := {}, wanted := "") -> void:
	_travelling = true
	_photograph(false)
	_stop_fishing()
	hud.stop_building()
	_goal = Callable()
	avatar.walk(PackedVector3Array())
	place.unmark()
	var visiting := not their_farm.is_empty()
	if wanted.is_empty():
		wanted = "farm" if place == town else "town"
	var came_from := place
	await hud.cover("Visiting %s..." % their_farm["name"] if visiting else {"farm": "Going home...", "town": "Going to town...", "forest": "Going to the forest...", "barangay": "Going to the community farm..."}[wanted])
	if town == null:
		town = Town.new()
		town.build(catalog)
		town.show_deals(state["deals"])
		_hold_festival()
		town.add_child(angler)
		add_child(town)
		town.fill_pet_pen(avatar)
	if wanted == "forest" and forest == null:
		forest = Forest.new()
		forest.build(catalog)
		add_child(forest)
		forest.fill(avatar)
		forest.show_spots(state["forest"], now_ms())
	if wanted == "barangay":
		if barangay == null:
			barangay = Barangay.new()
			barangay.build(catalog)
			add_child(barangay)
			barangay.fill(avatar)
		await _load_field()
	if wanted == "town":
		_load_champions()
	place = {"farm": farm, "town": town, "forest": forest, "barangay": barangay}[wanted]
	_leave_room()
	if visited:
		visited.queue_free()
		_visited_herd.queue_free()
		visited = null
		_visited_herd = null
	if visiting:
		place = _build_visited(their_farm)
	_show_only_here()
	_mount()
	avatar.position = place.center(place.arrival)
	avatar.rotation.y = PI
	if place == forest:
		avatar.rotation.y = -PI / 2.0
	elif place == barangay and barangay:
		avatar.rotation.y = PI / 2.0
	elif place == town and barangay and came_from == barangay:
		avatar.position = town.center(Vector2i(51, 9))
		avatar.rotation.y = -PI / 2.0
	elif place == town and forest and came_from == forest:
		avatar.position = town.center(Vector2i(2, 9))
		avatar.rotation.y = PI / 2.0
	elif place == town:
		avatar.position.x += randi_range(-1, 1)  # so arrivals do not stand inside each other
	herd.move_to(place, place != farm)
	camera.snap()
	hud.minimap.place = place
	_pick_song()
	hud.show_place(place.title, "farm" if place == farm else "town" if place == town else "forest" if place == forest else "barangay" if place == barangay else "visit")
	if place == town or place == barangay:
		if crowd.get_parent():
			crowd.get_parent().remove_child(crowd)
		place.add_child(crowd)
		crowd.enter(api.base_url, api.token, "barangay" if place == barangay else "")
	elif visiting:
		_bring_crowd("visit")
	else:
		_listen_at_home()
	_travelling = false
	hud.uncover()
	if herd.is_waiting() and not _told_pets:
		_told_pets = true
		hud.toast("Your dog waits at home. It needs a town license to leave the farm.", 3.5)
	_show_helpers()
	if place == town and not hud.carrying.is_empty():
		_carry_on()


## Private messages also reach players who are not in town.
func _listen_at_home() -> void:
	if not crowd.is_home():
		_bring_crowd("home")
	_step_out()


## To the other players on a farm: this one, or the one that is visited.
func _bring_crowd(at: String) -> void:
	crowd.leave()
	if crowd.get_parent():
		crowd.get_parent().remove_child(crowd)
	add_child(crowd)
	crowd.enter(api.base_url, api.token, at)
	_step_out()


## Others on a farm see each other outside, and not in the house or in the forest.
func _step_out() -> void:
	crowd.be_out(visited != null and place == visited or place == farm and farm.settled)


# --- Games with friends on a farm ---

func _begin_party(info: Dictionary) -> void:
	_drop_party()
	if not place is Farm:
		return
	_party_info = {"kind": info["kind"], "total": int(info["total"]), "ends": Time.get_ticks_msec() + float(info["left"]), "mine": 0}
	_party = PartyField.new()
	place.add_child(_party)
	_party.begin(info["kind"], info["things"], avatar)
	hud.close_modal()
	hud.stop_building()
	Sounds.play("fanfare", -6.0, 0.0)
	hud.toast({"chicks": "The chicks ran away! Catch them together: walk up to them.", "eggs": "Painted eggs lie all over the farm! Find them together: walk over them."}[info["kind"]], 4.0)
	_show_party()


func _show_party() -> void:
	if _party:
		hud.show_party(_party_info["kind"], _party_info["total"] - _party.left(), _party_info["total"], maxf(0.0, _party_info["ends"] - Time.get_ticks_msec()))
	else:
		hud.show_party("", 0, 0, 0.0)


func _drop_party() -> void:
	if _party and is_instance_valid(_party):
		_party.queue_free()
	_party = null
	hud.show_party("", 0, 0, 0.0)


func _party_catch(n: int, who: String, mine: bool) -> void:
	if _party == null:
		return
	var at := _party.take(n)
	if at != Vector3.INF:
		Sounds.play("pop", -4.0 if mine else -12.0)
		_party_info["mine"] += 1 if mine else 0
		FieldFx.tell(place, at, "+1" if mine else who)
	_show_party()


func _end_party(result: Dictionary) -> void:
	if _party == null:
		return
	var kind: String = _party_info["kind"]
	_drop_party()
	Sounds.play("fanfare" if result["all"] else "chime", -4.0, 0.0)
	avatar.emote("cheer" if result["all"] else "clap")
	if int(result["coins"]) > 0:
		_connect_again()
	if hud.is_modal_open() or hud.is_building() or hud.photographing:
		hud.toast("The game is over. %s" % ("+%d coins!" % result["coins"] if int(result["coins"]) > 0 else "Well done!"), 3.0)
	else:
		hud.open_party_result(kind, result)


func _hear(line: Dictionary, speaker: Avatar) -> void:
	hud.chat.add(line)
	if speaker:
		hud.bubbles.show_line(speaker, line["text"], line["secret"])
	if line["secret"] and not line["mine"]:
		Sounds.play("chime", -8.0)


## The plaza looks like the festival that is held now.
func _hold_festival() -> void:
	var now: Variant = state["festival"]["now"]
	town.show_festival("" if now == null else now["id"], "" if now == null else hud.festival(now["id"])["hello"])


func _pick_song() -> void:
	var now: Variant = state["festival"]["now"]
	sounds.set_song("farm" if place != town else "christmas" if now != null and now["id"] == "christmas" else "town")


func _show_only_here() -> void:
	for each: Place in [farm, town, forest, barangay, visited, room]:
		if each:
			each.visible = each == place
			each.process_mode = PROCESS_MODE_INHERIT if each == place else PROCESS_MODE_DISABLED
	if _party and (not is_instance_valid(_party) or _party.get_parent() != place):
		_drop_party()
	_step_out()


## From the map. where is farm, town, forest or barangay.
func _go_to(where: String) -> void:
	if not _travelling and place != {"farm": farm, "town": town, "forest": forest, "barangay": barangay}[where]:
		_travel({}, where)


## Into the house of the farm where the player is, or into the own greenhouse.
func _go_inside(glass := false) -> void:
	if _travelling or not place is Farm:
		return
	var mine := place == farm
	_travelling = true
	_goal = Callable()
	avatar.walk(PackedVector3Array())
	place.unmark()
	await hud.cover("Going inside...")
	_room_of = place as Farm
	room = GlassRoom.new() if glass else HouseRoom.new()
	room.title = "Greenhouse" if glass else "My house" if mine else _room_of.title.replace("farm", "house")
	room.build(catalog, int(state["greenhouse"]["step"]) if glass else int((state["house"] if mine else _visited_house)["tier"]))
	room.furnish(state["room"] if mine else _visited_room, _room_of.trophies)
	add_child(room)
	_tend_pots()
	place = room
	_outside_zoom = camera.zoom
	camera.zoom = maxf(camera.zoom, room.fitting_zoom())
	camera.room_middle = room.middle()
	_arrive(place.center(place.arrival) + Vector3(0.5, 0, 0), PI, "glass" if glass else "room" if mine else "guest")


## Straight into the house, with everything ready to arrange it.
func _edit_home() -> void:
	if place != room or _room_of != farm:
		if place != farm:
			await _travel({}, "farm")
		await _go_inside()
	if room and _room_of == farm:
		hud.open_furniture()


## Up or down the stairs. Each floor is a room of its own.
func _climb() -> void:
	if _travelling or not room or room.stairs.is_empty():
		return
	_travelling = true
	_goal = Callable()
	avatar.walk(PackedVector3Array())
	place.unmark()
	var up := room.storey == 1
	await hud.cover("Going upstairs..." if up else "Going downstairs...")
	hud.show_arranging(false)
	var mine := _room_of == farm
	var next := HouseRoom.new()
	next.storey = 2 if up else 1
	next.title = room.title.trim_suffix(", upstairs") + (", upstairs" if up else "")
	next.build(catalog, room._tier)
	next.furnish(state["room"] if mine else _visited_room, _room_of.trophies)
	room.queue_free()
	room = next
	add_child(room)
	place = room
	_arrive(place.center(room.at_stairs()), 0.0, "room" if mine else "guest")


## A new design goes where the stairs are. When it does not fit there, or the stairs have it already, the player picks a place.
func _pick_stairs(design: String) -> void:
	if not room or _room_of != farm or _busy:
		return
	var now := room.stairs.duplicate()
	var changed := now.duplicate()
	changed["design"] = design
	if not now.is_empty() and now["design"] != design and room.area(changed) == room.area(now):
		await perform("set_stairs", {"x": now["x"], "y": now["y"], "turn": now["turn"], "design": design})
	elif room.storey == 2:
		hud.toast("Go downstairs first. The stairs can be moved there.")
	elif not now.is_empty() and now["design"] == design:
		_hold(now)
	else:
		_hold(room.spot_for("stairs", room.tile_at(avatar.position), design))


func _go_outside() -> void:
	if _travelling or not room:
		return
	_travelling = true
	_photograph(false)
	_goal = Callable()
	avatar.walk(PackedVector3Array())
	await hud.cover("Going outside...")
	var door := farm.front("greenhouse") if room is GlassRoom else _doorstep(_room_of)
	var out := _room_of.out("greenhouse" if room is GlassRoom else "house")
	place = _room_of
	_leave_room()
	_used_door = door
	_arrive((place as Farm).way_out(place.center(door)), atan2(out.x, out.y), "farm" if place == farm else "visit")


## Shows how the plants in the greenhouse grow, while the player is there.
func _tend_pots() -> void:
	if room is GlassRoom:
		(room as GlassRoom).show_pots(state["greenhouse"]["pots"], now_ms())


## A bigger greenhouse is another room, so the player steps in again.
func _greenhouse_grew() -> void:
	if not room is GlassRoom:
		return
	await _go_outside()
	await _go_inside(true)


func _tap_pot(piece: Dictionary) -> void:
	var glass := room as GlassRoom
	var tile := glass.beside(piece, avatar.position)
	if tile == Place.NONE:
		return
	var plant: Dictionary = glass.pots.get(piece["pot"], {})
	if plant.is_empty():
		_go(tile, func() -> void: hud.open_pot(int(piece["pot"]), glass.empty_pots()))
	elif now_ms() >= plant["readyAt"]:
		_go(tile, func() -> void: perform("cut_pots", {}))
	else:
		hud.toast("%s: ripe in %s" % [catalog["greenhouse"]["plants"][plant["plant"]]["name"], hud.duration(plant["readyAt"] - now_ms())])


func _doorstep(of: Farm) -> Vector2i:
	return of.doorstep()


## The doors of this place: where to stand, and what happens there.
func _doors() -> Dictionary:
	if place == farm:
		var doors := {farm.doorstep(): _go_inside, farm.front("market"): hud.open_market}
		if farm.places.has("greenhouse"):
			doors[farm.front("greenhouse")] = _go_inside.bind(true)
		return doors
	if place == visited and visited:
		return {visited.doorstep(): _go_inside}
	if place == town:
		var doors := {}
		for id: String in TownScenery.BUILDINGS:
			doors[town.door(id)] = _enter_building.bind(id)
		return doors
	return {}


## From a door to the outside. In town they all open to the south.
func _out_of(door: Vector2i) -> Vector2i:
	if place is Farm:
		for kind: String in ["house", "market", "greenhouse"]:
			if (place as Farm).places.has(kind) and (place as Farm).front(kind) == door:
				return (place as Farm).out(kind)
	return Vector2i.DOWN


## The door the player stands in front of, or NONE. One that was just used does not count.
func _door_here() -> Vector2i:
	var at := avatar.position
	for door: Vector2i in _doors():
		var away := Vector2(at.x - door.x - 0.5, at.z - door.y - 0.5).abs()
		if _out_of(door).x != 0:
			away = Vector2(away.y, away.x)
		if door != _used_door and away.x < 0.95 and away.y <= 0.5:
			return door
	return Place.NONE


## Goes in without a tap.
func _use_door() -> void:
	var door := _door_here()
	if door == Place.NONE or _busy or hud.is_building() or angler.active or hud.photographing:
		return
	_used_door = door
	_let_go()
	(_doors()[door] as Callable).call()


func _leave_room() -> void:
	if room:
		hud.show_arranging(false)
		room.queue_free()
		room = null
		camera.room_middle = null
		_room_of = null
		camera.zoom = _outside_zoom


## The last steps of going in or out.
func _arrive(at: Vector3, facing: float, where: String) -> void:
	_show_only_here()
	_mount()
	avatar.position = at
	avatar.rotation.y = facing
	herd.move_to(place, place != farm and _room_of != farm)
	if _visited_herd:
		_visited_herd.move_to(place)
	camera.snap()
	hud.minimap.place = place
	hud.show_place(place.title, where)
	_look_up()
	daylight.snap()
	_travelling = false
	hud.uncover()


func _hold(piece: Dictionary) -> void:
	if not room or _room_of != farm:
		return
	room.hold(piece, room.tile_at(avatar.position))
	hud.show_arranging(true, not piece.is_empty())
	if not piece.is_empty():
		hud.toast("Tap the floor to move it. Then press Place here.")


## what is turn, place, away or done.
func _arrange(what: String) -> void:
	if not room or _busy:
		return
	var piece := room.held.duplicate()
	if what == "done":
		_hold({})
		hud.show_arranging(false)
	elif piece.is_empty():
		return
	elif what == "away":
		_hold({})
		hud.toast("The stairs stay as they were." if piece["kind"] == "stairs" else "It is in your bag.")
	elif what == "turn":
		piece["turn"] = (int(piece["turn"]) + 1) % 4
		room.hold(piece, room.tile_at(avatar.position))
	else:
		var problem := room.why_not(piece, room.tile_at(avatar.position))
		if not problem.is_empty():
			_explain(problem)
		elif piece["kind"] == "stairs":
			if await perform("set_stairs", {"x": piece["x"], "y": piece["y"], "turn": piece["turn"], "design": piece["design"]}) and room:
				_hold({})
		elif await perform("place_furniture", piece.merged({"storey": room.storey})) and room:
			_hold({})


func _tap_room(from: Vector3, direction: Vector3) -> void:
	var ground: Variant = Plane(Vector3.UP, 0.0).intersects_ray(from, direction)
	var piece := room.piece_at(from, direction)
	if room is GlassRoom:
		if not piece.is_empty():
			_tap_pot(piece)
		elif ground != null and room.tile_at(ground).y == 0 and room.tile_at(ground).x in range(0, 8):
			hud.open_greenhouse()
		elif ground != null and room.is_open(room.tile_at(ground)):
			_go(room.tile_at(ground), Callable())
		return
	if hud.wall_tool:
		var low: Variant = Plane(Vector3.UP, HouseRoom.LOW / 2.0).intersects_ray(from, direction)
		var edge := HouseRoom.NO_EDGE if low == null else room.edge_at(low)
		if edge == HouseRoom.NO_EDGE or room.dividers.get(edge, "remove") == hud.wall_tool:
			return
		if hud.wall_tool != "remove" and room.edge_blocked(edge):
			_explain("tile_occupied")
		else:
			_build_walls([edge] as Array[Vector3i])
		return
	if hud.arranging:
		if not room.held.is_empty():
			if ground != null:
				room.move_held(room.tile_at(ground), room.tile_at(avatar.position))
		elif piece.get("kind", "") == "stairs":
			_pick_stairs(piece["design"])
		elif not piece.is_empty() and not _busy:
			var where := room.area(piece).position
			if await perform("remove_furniture", {"x": where.x, "y": where.y, "storey": room.storey}) and room:
				_hold({"kind": _last_result["kind"], "x": int(_last_result["x"]), "y": int(_last_result["y"]), "turn": int(_last_result["turn"])})
		return
	var kind: String = piece.get("kind", "")
	if kind == "trophy_case" and _room_of == farm:
		hud.open_trophies()
	elif kind == "bed" and _room_of == farm:
		var tile := room.beside(piece, avatar.position)
		if tile != Place.NONE:
			_go(tile, _sleep)
	elif kind == "stairs":
		if room.path(avatar.position, room.at_stairs()).is_empty():
			hud.toast("Something is in the way to the stairs.")
		else:
			_go(room.at_stairs(), _climb)
	elif kind == "piano":
		Sounds.play("chime", -6.0, 0.3)
	elif kind in ["toilet", "shower", "bathtub", "washbasin"]:
		var tile := room.beside(piece, avatar.position)
		if tile != Place.NONE:
			_go(tile, Sounds.play.bind("splash", -8.0))
	elif ground != null and room.is_open(room.tile_at(ground)):
		_go(room.tile_at(ground), Callable())


func _sleep() -> void:
	var wait: float = state["room"]["sleepAt"] - now_ms()
	if hud.energy() >= int(catalog["energy"]["max"]):
		_explain("not_hungry")
	elif wait > 0.0:
		hud.toast("You are not sleepy yet. You can sleep again in %s." % hud.duration(wait))
	elif not _travelling:
		_travelling = true
		await hud.cover("Good night...")
		await perform("sleep", {})
		await get_tree().create_timer(0.9).timeout
		_travelling = false
		hud.uncover()


## The owner or a friend changed something while this player is there.
func _refresh_visited(their_farm: Variant) -> void:
	if visited == null or place != visited or _travelling:
		return
	if their_farm == null:
		hud.toast("This farm is closed for visits now.")
		_travel({}, "town")
		return
	var moved := visited.set_land(int(their_farm["land"]), their_farm["layout"])
	_fill_visited(their_farm)
	_visited_herd.set_animals(their_farm["animals"])
	_visited_herd.set_pets(their_farm["pets"])
	if moved:
		_visited_herd.find_homes()
	visited.refresh(now_ms())
	_visited_herd.refresh(now_ms())
	if not visited.can_stand(avatar.position) or moved:
		avatar.position = visited.way_out(avatar.position)


func _build_visited(their_farm: Dictionary) -> Farm:
	visited = Farm.new()
	visited.build(catalog, int(their_farm["land"]), their_farm["layout"])
	visited.title = "%s's farm" % their_farm["name"]
	_fill_visited(their_farm)
	add_child(visited)
	_visited_herd = Herd.new()
	_visited_herd.setup(catalog, visited, avatar, true)
	add_child(_visited_herd)
	_visited_herd.set_animals(their_farm["animals"])
	_visited_herd.set_pets(their_farm["pets"])
	visited.refresh(now_ms())
	_visited_herd.refresh(now_ms())
	return visited


func _fill_visited(their_farm: Dictionary) -> void:
	visited.set_ground(their_farm["ground"]["kinds"], their_farm["ground"].get("felled", []))
	visited.plantings = their_farm["plantings"]
	visited.set_decor(their_farm["decor"])
	visited.set_trees(their_farm["trees"])
	visited.paint_house(their_farm["house"])
	visited.show_ranch(their_farm["ranch"])
	visited.trophies = their_farm["trophies"]
	_may_help = their_farm["mayHelp"]
	hud.show_help(_may_help)
	_visited_room = their_farm["room"]
	_visited_house = their_farm["house"]
	hud.show_heart(their_farm["hearted"])


## Matches the sky to the time and weather that all players share.
func _look_up() -> void:
	daylight.hour = Daylight.hour_at(now_ms(), catalog)
	daylight.weather = Daylight.weather_at(now_ms(), state["weather"])
	daylight.inside = place == room
	daylight.shelter = 0.5 if place == forest else 1.0
	if place == room:
		# Lamps are on, and the weather is only heard.
		sounds.outside = true
		sounds.rain = 0.25 if daylight.weather in ["rain", "storm"] else 0.0
		sounds.wind = 0.0
		sounds.water = 0.0
		sounds.night = 0.0
		daylight.hour = 10.0
		daylight.weather = "sunny"
		return
	var nearest := 99.0
	for spot in place.waters:
		nearest = minf(nearest, avatar.position.distance_to(spot))
	sounds.outside = true
	sounds.water = clampf(1.0 - (nearest - 3.0) / 9.0, 0.0, 1.0)
	sounds.rain = daylight.rain()
	sounds.wind = daylight.wind()
	sounds.night = 1.0 if Daylight.is_night(daylight.hour) else 0.0
	if town:
		town.sky_talk = "night" if daylight.weather in ["sunny", "cloudy"] and Daylight.is_night(daylight.hour) else daylight.weather


func _show_crowd(count: int) -> void:
	hud.show_company(count - 1 if place is Farm else 0)
	if place is Farm:
		hud.set_place_title(place.title + (": %d players" % count if count > 1 else ""))
	if place == town or place == barangay:
		hud.set_place_title(place.title + (": only you" if count == 1 else ": %d players" % count if count > 1 else ": connecting"))
	if place == barangay and count > 0 and not _travelling:
		_load_field()  # something may have changed while the connection was away


## Their picture from Facebook for the corner of the screen, when it is another one than before.
func _get_face() -> void:
	var taken: Variant = state["face"]
	if taken == _face_taken:
		return
	_face_taken = taken
	var picture: Texture2D = await api.picture() if taken != null else null
	if _face_taken == taken:
		hud.show_face(picture)


func _apply(new_state: Dictionary) -> void:
	# A late reply must not roll the screen back to older numbers.
	if is_playing() and new_state["rev"] < state["rev"]:
		return
	if is_playing() and new_state["avatar"] != state["avatar"]:
		avatar.dress(new_state["avatar"])
	var helped := _help_count(new_state) if is_playing() else 0
	if helped > 0 and helped > _help_count(state):
		Sounds.play("chime", -5.0, 0.0)
		hud.toast("%s is helping on your farm!" % new_state["helpers"]["log"][0]["name"], 3.0)
	if is_playing() and int(new_state["barangay"]["waiting"]) > int(state["barangay"]["waiting"]):
		Sounds.play("fanfare", -6.0, 0.0)
		hud.toast("The community reached its goal!\nYour reward waits at the community farm.", 4.0)
	if is_playing() and int(new_state["cash"]) > int(state["cash"]):
		if hud.paying:
			hud.close_modal()
		Sounds.play("fanfare", -5.0, 0.0)
		hud.toast("+%d LlamaCash! Thank you!" % (int(new_state["cash"]) - int(state["cash"])), 4.0)
	if _sold_count(new_state) > _sold_count(state):
		Sounds.play("coin", -5.0, 0.0)
		hud.toast("Sold! Your coins wait at the Players' Market.", 3.5)
	var bigger: bool = not state.is_empty() and state["name"] == new_state["name"] and int(new_state["house"]["tier"]) > int(state["house"]["tier"])
	state = new_state
	_clock_offset_ms = state["serverTime"] - Time.get_unix_time_from_system() * 1000.0
	farm.plantings = state["plantings"]
	var same_farm := not farm.set_land(int(state["land"]), state["layout"])
	farm.set_ground(state["ground"]["kinds"], state["ground"].get("felled", []))
	farm.set_decor(state["decor"])
	farm.set_trees(state["trees"])
	farm.paint_house(state["house"])
	farm.show_ranch(state["ranch"].merged({"greenhouse": state["greenhouse"]["step"]}))
	if place == farm and avatar.is_inside_tree() and not (farm.can_stand(avatar.position) and (same_farm or farm.leads_out(avatar.position))):
		avatar.position = farm.way_out(avatar.position)  # something was built right there, or all around
	_tend_pots()
	farm.mail = int(state["gifts"]) > 0
	farm.trophies = state["trophies"]
	if room and _room_of == farm:
		room.furnish(state["room"], state["trophies"])
		if place == room and not room.can_stand(avatar.position) and room.is_open(room.tile_at(avatar.position)):
			avatar.position = room.center(room.tile_at(avatar.position))  # a wall was built right there
	farm.refresh(now_ms())
	herd.set_animals(state["animals"])
	herd.ridden = -1 if state["horse"] == null else int(state["horse"])
	herd.set_pets(state["pets"])
	herd.set_rules(state["petRules"])
	herd.find_homes()
	if forest:
		forest.show_spots(state["forest"], now_ms())
	herd.refresh(now_ms())
	if not hud.carrying.is_empty() and int(state["orders"][int(hud.carrying["job"])]["n"]) != int(hud.carrying["n"]):
		hud.carrying = {}
	hud.show_state(state, catalog)
	_get_face()
	if bigger:
		Sounds.play("fanfare", -5.0, 0.0)
		hud.toast("Your %s is ready!%s" % [catalog["house"]["tiers"][int(state["house"]["tier"]) - 1]["name"].to_lower(), " Step outside and come back in to see it." if room and _room_of == farm else ""], 4.0)
	_mount()
	if town:
		town.show_deals(state["deals"])
		_hold_festival()
		_pick_song()


## Sends one action, after any action still in flight. Returns true if the server accepted it.
func perform(action: String, params: Dictionary) -> bool:
	while _busy:
		await get_tree().process_frame
	_busy = true
	if WORK.has(params.get("what", action) if action == "work_field" else action):
		var move: String = WORK[params.get("what", action)] if action == "work_field" else WORK[action]
		avatar.emote.call_deferred(move)  # at once, also when the answer takes a while
		crowd.work(move)
	var reply := await api.act(action, params)
	_busy = false
	if not reply["ok"]:
		if reply["error"] in ["unauthorized", "suspended"]:
			_restart()
		else:
			Sounds.play("oops", -4.0)
			_explain(reply["error"])
			if reply["error"] == "offer_gone" and hud.is_bazaar_open():
				_connect_again()
				if action == "buy_offer":
					_open_bazaar(hud._bazaar_item, true)
		return false
	var sound: String = params["what"] if action == "work_field" else action
	if SOUNDS.has(sound):
		Sounds.play(SOUNDS[sound], -4.0)
	var was_tired := hud.is_tired()
	if action == "expand_land":
		await hud.cover("Moving the fence...")
	var dragged := action == "place_building" and _plan.is_empty()  # stays where it was let go, without a break
	if action == "settle" or action == "place_building" and not dragged:
		await hud.cover("Building your house..." if action == "settle" else "Building...")
		if not _plan.is_empty():
			var planned: String = _plan["kind"]
			_end_plan()
			farm.hide_plan(planned)
	var grew: Array = farm.plantings
	_apply(reply["data"]["state"])
	if action == "expand_land":
		_goal = Callable()
		avatar.walk(PackedVector3Array())
		avatar.position = farm.center(farm.arrival)
		herd.move_to(farm)
		camera.snap()
		hud.uncover()
	elif action == "settle":
		avatar.position = farm.way_out(farm.center(farm.doorstep()))
		avatar.rotation.y = atan2(farm.out("house").x, farm.out("house").y)
		_used_door = farm.doorstep()
		herd.move_to(farm)
		camera.snap()
		hud.uncover()
		_step_out()
	elif dragged:
		if place == farm:
			avatar.walk(PackedVector3Array())  # the way there may lead through the building now
			place.unmark()
			_goal = Callable()
			_used_door = Place.NONE
			_used_door = _door_here()  # a door that came to the player waits until they step away
			herd.move_to(farm)
	elif action == "place_building":
		if place == farm:  # beside it, to see how it looks
			var kind: String = params["kind"]
			_used_door = farm.front(kind)
			avatar.position = farm.way_out(farm.center(_used_door) if _used_door != Place.NONE else avatar.position)
			herd.move_to(farm)
			camera.snap()
		hud.uncover()
	avatar.speed = _pace()
	if action in ["set_help", "set_helper"] and hud.is_modal_open():
		_open_friends()
	if action in ["send_gift", "open_gift"] and hud.is_post_open():
		_open_post("mail")  # shows what is left, and what was sent
	if action in ["enter_show", "vote_show"] and hud.is_show_open():
		_open_show(hud.show_page, true)
	if action == "buy_offer" and hud.is_bazaar_open():
		_open_bazaar(hud._bazaar_item, true)
	if action == "offer" and hud.is_bazaar_open():
		hud.open_stall()
	var result: Dictionary = reply["data"]["result"]
	_last_result = result
	var news := ""
	match action:
		"plant":
			var tile := Vector2i(int(params["x"]), int(params["y"]))
			FieldFx.plant(farm, farm.center(tile), avatar.position)
			farm.crops.pop(tile)
		"harvest":
			_show_harvest(farm, grew.filter(func(p: Dictionary) -> bool: return farm.planting_at(Vector2i(int(p["x"]), int(p["y"]))).is_empty()), result["item"], int(result["qty"]))
		"work_field":
			news = _show_work(params, result, grew)
		"lay_ground":
			if result.has("problem"):
				news = MESSAGES[result["problem"]]
		"pick":
			FieldFx.harvest(farm, farm.center(Vector2i(int(params["x"]), int(params["y"]))) + Vector3(0, 0.6, 0), null, result["item"], int(result["qty"]), avatar, "+%d" % result["qty"])
		"buy_building":
			news = "The %s is yours! Now find a place for it on your farm." % catalog["buildings"][result["kind"]]["name"].to_lower()
			avatar.emote("cheer")
		"place_building":
			var called: String = catalog["buildings"][result["kind"]]["name"].to_lower()
			news = "Your %s has a new place." % called if result["moved"] else "Your %s is ready!" % called
			if not result["moved"]:
				Sounds.play("fanfare", -6.0, 0.0)
				avatar.emote("cheer")
				if catalog["animals"].has(result["kind"]):
					news += " Now get a baby %s at the market." % catalog["animals"][result["kind"]]["name"].to_lower()
				elif result["kind"] == "greenhouse":
					news += " Walk in and plant something."
		"settle":
			news = "Everything is in its place!"
	match action:
		"help":
			news = _helped(result)
		"tend":
			news = _tended(result)
		"barangay_reward":
			news = "Thank you for your help! " + hud.reward_text({"coins": result["coins"], "items": result["got"]})
			avatar.emote("cheer")
		"festival_gift":
			news = "Your gift: +%d stars and +%d coins!" % [result["stars"], result["coins"]]
			avatar.emote("jump")
		"swap_stars":
			news = "%s is in your bag. Place it with Edit." % catalog["items"][result["prize"]]["name"]
			avatar.emote("jump")
		"harvest", "collect", "pick", "gather":
			news = ("+%d %s" % [result["qty"], catalog["items"][result["item"]]["name"]])
			if result.get("sick", false):
				news += "\nOh no, your %s does not feel well." % catalog["animals"][params["kind"]]["name"].to_lower()
			if int(result.get("eaten", 0)) > 0:
				news += "\nBugs ate %d. Tap them first next time!" % result["eaten"]
		"shoo":
			news = "Shoo! The %s is gone." % result["pest"]
		"spray":
			news = "All the bugs are gone!"
		"deliver":
			news = "The %s says thank you! +%d coins" % [hud.place_name(result["place"]), result["coins"]]
			avatar.emote("cheer")
		"sleep":
			news = "Good morning! +%d energy" % result["energy"]
			avatar.emote("jump")
		"adopt_pet":
			news = "Welcome to the family, %s!%s" % [result["name"], " It waits for you at home." if place != farm and (params["kind"] != "dog" or not state["petRules"]["licensed"]) else ""]
			avatar.emote("jump")
		"buy_license":
			news = "Now your dog may come to town with you!"
		"walk_llama":
			news = "Your llama follows you now." if result["follow"] else "Your llama stays near the house."
		"walk_pet":
			news = "It stays near the house." if params["pet"] == null else "It follows you now."
		"cuddle":
			news = "%s loves you! It found something: +%d %s" % [result["name"], result["qty"], catalog["items"][result["item"]]["name"]]
			if result["learned"] != null:
				news += "\n%s learned a new trick: %s!" % [result["name"], hud.TRICKS[result["learned"]].to_lower()]
			herd.pet(int(params["pet"])).perform("rub" if herd.pet(int(params["pet"])).kind == "cat" else "wag")
		"name_pet":
			news = "Hello, %s!" % result["name"]
		"buy_spot":
			news = "Now you can make %d things at once!" % result["spots"]
		"buy_recipe":
			news = "You can make %s now. Look under Craft!" % catalog["items"][result["recipe"]]["name"].to_lower()
		"fertilize":
			news = "%s will be ready %s sooner!" % [catalog["crops"][result["crop"]]["name"], hud.duration(result["savedMs"])]
		"buy_vehicle":
			news = "Your new %s is ready to go!" % catalog["vehicles"]["kinds"][params["kind"]]["name"].to_lower()
			avatar.emote("wave")
		"ride":
			if params["kind"] == "horse":
				Sounds.animal("horse", 1.0, 2.0, true)
		"groom":
			news = "What a beautiful horse!"
		"paint_vehicle":
			news = "Fresh paint! It looks new."
		"checkup":
			news = "You are healthy! +%d energy" % result["energy"]
			avatar.emote("jump")
		"take_vitamins":
			news = "Farm work uses no energy for %d minutes!" % catalog["health"]["boostMinutes"]
			avatar.emote("jump")
		"save_coins":
			news = "%d coins are safe in the bank." % params["amount"]
		"take_coins":
			news = "Here are your %d coins." % params["amount"]
		"set_stairs":
			news = "Your new stairs are ready!" if int(result["coins"]) < 0 else "The stairs look good there!"
		"paint_room":
			news = "Your room looks new!"
		"give_heart":
			news = "You gave this farm a heart!"
			avatar.emote("jump")
		"send_gift":
			news = "Your gift is on its way to %s!" % result["to"]
			avatar.emote("wave")
		"open_gift":
			news = "A gift! +%d %s" % [result["qty"], catalog["items"][result["item"]]["name"]]
			avatar.emote("jump")
		"offer":
			news = "On your stall: %d %s!" % [result["qty"], catalog["items"][result["item"]]["name"]]
		"buy_offer":
			news = "+%d %s" % [result["qty"], catalog["items"][result["item"]]["name"]]
		"take_back":
			news = "%s is back in your bag." % catalog["items"][result["item"]]["name"]
		"take_earnings":
			news = "+%d coins" % result["coins"]
			avatar.emote("jump")
		"heal":
			news = "All better! Thank you."
		"vet_visit":
			news = "The vet healed %d. All better!" % result["healed"]
		"craft":
			news = "Making %d %s." % [result["qty"], catalog["items"][result["item"]]["name"]]
		"take_crafts":
			var made := PackedStringArray()
			for item: String in result["items"]:
				made.append("+%d %s" % [result["items"][item], catalog["items"][item]["name"]])
			news = ", ".join(made)
		"reel":
			news = "You caught a %s!" % catalog["items"][result["item"]]["name"].to_lower()
			avatar.emote("jump")
		"eat", "eat_out":
			news = "Yum! +%d energy" % result["energy"]
			avatar.emote("jump")
		"sell":
			news = "+%d coins" % result["coins"]
		"feed":
			news = "Fed %d. Thank you!" % result["fed"]
		"buy_animal":
			news = "Welcome to the farm, little one!"
		"plant_tree":
			news = "%s planted! First fruit in %s." % [catalog["trees"][result["kind"]]["name"], hud.duration(farm.trees[Vector2i(int(params["x"]), int(params["y"]))]["readyAt"] - now_ms())]
		"cut_tree":
			news = "+%d wood" % int(result["qty"])
		"remove_tree":
			news = "%s is back in your bag." % catalog["items"][result["item"]]["name"]
		"remove_decor":
			news = "%s is back in your bag." % catalog["items"][result["kind"]]["name"]
		"expand_land":
			news = "Your farm is bigger! %d more tiles are yours, and you can plow up to %d." % [result["tiles"], state["ground"]["most"]["soil"]]
			avatar.emote("jump")
		"dress":
			news = "Looking good, %s!" % state["name"]
			if result["bought"] > 0:
				news += "\nIt is all in your wardrobe now."
				Sounds.play("coin", -4.0)
			avatar.emote("wave")
		"grow_greenhouse":
			news = "More room for flowers and grapes!"
			_greenhouse_grew()
		"fill_pots":
			var plant: Dictionary = catalog["greenhouse"]["plants"][result["planted"]]
			news = "%s: ripe in %s" % [plant["name"], hud.duration(float(plant["growSeconds"]) * 1000.0)]
		"cut_pots":
			var cut := PackedStringArray()
			for item: String in result["items"]:
				cut.append("+%d %s" % [result["items"][item], catalog["items"][item]["name"]])
			news = ", ".join(cut)
		"enter_show":
			news = "Your %s is in the show. Good luck!" % catalog["animals"][result["kind"]]["name"].to_lower()
		"vote_show":
			var left := int(result["votesLeft"])
			news = "Thank you! " + ("That was your last vote today." if left == 0 else "%d more %s today." % [left, "vote" if left == 1 else "votes"])
		"breed":
			news = "A baby %s is born! %s." % [catalog["animals"][result["kind"]]["name"].to_lower(), hud.fur_name(result)]
			avatar.emote("cheer")
		"rehome":
			news = "It has a new family in town now. +%d coins" % result["coins"]
		"improve":
			news = "Your new %s! %s" % [catalog["ranch"][result["what"]][int(result["step"]) - 1]["name"].to_lower() if result["what"] == "barn" else "fences are up", "There is room for more animals." if result["what"] == "barn" else "Your animals will feel ill less often."]
			avatar.emote("cheer")
		"wear_title":
			news = "%s, %s. Other players see it in town." % [state["name"], result["title"]] if result["title"] else "No title now."
		"grow_house":
			news = "The builders have started! Your %s will be ready in %s." % [catalog["house"]["tiers"][int(result["tier"]) - 1]["name"].to_lower(), hud.duration(state["house"]["doneAt"] - now_ms())]
		"paint_house":
			news = "Your house looks new!"
		"set_visits":
			news = {"everyone": "Everyone can visit your farm.", "friends": "Only friends can visit your farm.", "nobody": "Your farm is closed to visitors."}[result["who"]]
		"rename":
			news = "Hello, %s!" % result["name"]
	if result["help"] > 0:
		news = "Out of coins? A neighbor gave you %d tomato seeds!" % result["help"]
	if hud.is_tired() and not was_tired:
		news = (news + "\nYou are getting tired. Eat something, or rest a while.").strip_edges()
	if result.has("level"):
		news = ("%s\nLevel up! You are level %d now." % [news, result["level"]]).strip_edges()
		Sounds.play("fanfare", -5.0, 0.0)
		avatar.emote("jump")
	_celebrate(news, result.get("quests", []))
	if "llama" in result.get("came", []):
		hud.open_llama_came(int(result["level"]))
	hud.show_found(result.get("found", []))
	return true


func _pace() -> float:
	if avatar.is_riding() and state["ride"]["kind"] == "horse":
		return Avatar.WALK * float(catalog["horses"]["speed"])
	if avatar.is_riding():
		return Avatar.WALK * float(catalog["vehicles"]["kinds"][state["ride"]["kind"]]["speed"])
	return Avatar.WALK * (1.0 - float(catalog["energy"]["slowBy"]) if hud.is_tired() else 1.0)


## On or off the vehicle. Nobody rides indoors or while fishing.
func _mount() -> void:
	if state.is_empty():
		return
	var vehicle: Variant = state["ride"]
	if vehicle == null or place == room or angler.active:
		avatar.ride("")
	else:
		avatar.ride(vehicle["kind"], vehicle["color"])
	avatar.carry("" if hud.carrying.is_empty() or place == room or angler.active else hud.carrying["item"])
	avatar.speed = _pace()


## One message for what just happened and any quests it finished.
func _celebrate(news: String, finished: Array) -> void:
	var lines := PackedStringArray()
	if not news.is_empty():
		lines.append(news)
	for quest: Dictionary in finished:
		if quest.has("title"):
			lines.append("%s: done! %s\nYour new title: %s" % [quest["text"], hud.reward_text(quest["reward"]), quest["title"]])
		else:
			lines.append("Quest done: %s! %s" % [quest["text"], hud.reward_text(quest["reward"])])
	if not lines.is_empty():
		hud.toast("\n".join(lines), 2.2 if finished.is_empty() else 4.0)
	if not finished.is_empty():
		Sounds.play("fanfare", -5.0, 0.0)
	if not finished.is_empty() and avatar.is_inside_tree():
		avatar.emote("jump")


func _explain(error: String) -> void:
	hud.toast(MESSAGES.get(error, "Something went wrong. Please try again."))


func _process(delta: float) -> void:
	_refresh_left -= delta
	_ping_left -= delta
	if hud.paying:
		_payment_left -= delta
		if _payment_left <= 0.0:
			_check_payment()
	if is_playing() and _ping_left <= 0.0:
		_ping_left = PING_SECONDS
		_ping()
	if is_playing() and _refresh_left <= 0.0:
		_refresh_left = 0.5
		_look_up()
		if not hud.is_modal_open() and not _travelling and not _busy and not angler.active and not hud.is_building() and not hud.arranging and not hud.photographing and not hud.planning and state["trophies"].any(func(t: Dictionary) -> bool: return t["isNew"]):
			Sounds.play("fanfare", -5.0, 0.0)
			hud.open_won()
		avatar.speed = _pace()
		if visited:
			visited.refresh(now_ms())
			_visited_herd.refresh(now_ms())
		farm.refresh(now_ms())
		_tend_pots()
		_look_for_bugs()
		if state["house"]["doneAt"] != null and now_ms() > state["house"]["doneAt"] and not _busy and not _travelling:
			state["house"]["doneAt"] = null  # asks only once
			_connect_again()
		herd.refresh(now_ms())
		if place == forest and forest:
			forest.show_spots(state["forest"], now_ms())
		if place == barangay and barangay:
			barangay.refresh(now_ms())
	if angler.active and hud.is_modal_open():
		_stop_fishing()
	if _party:
		for n in _party.close_by():
			crowd.catch_thing(n)
		_show_party()
	if not _plan.is_empty() and not _busy:
		_follow_plan(delta)
	if room and place == room:
		room.look_around(delta, avatar.position, hud.arranging)
	steering = Vector2.ZERO
	if is_playing() and not hud.is_modal_open() and not _travelling and not hud.planning:
		var direction := _lead(delta)
		if direction == Vector2.ZERO:
			direction = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
			if get_viewport().gui_get_focus_owner() is LineEdit:
				direction = Vector2.ZERO  # the player writes a message
			elif direction == Vector2.ZERO:
				var held := func(key: Key) -> float: return float(Input.is_physical_key_pressed(key))
				direction = Vector2(held.call(KEY_D) - held.call(KEY_A), held.call(KEY_S) - held.call(KEY_W)).normalized()
		steering = direction
		if _used_door != Place.NONE and avatar.position.distance_to(place.center(_used_door)) > 1.6:
			_used_door = Place.NONE
		if direction != Vector2.ZERO:
			_stop_fishing()
			_goal = Callable()
			place.unmark()
			avatar.steer(direction, delta, place.can_stand)
			var door := _door_here()
			if door != Place.NONE and direction.dot(-Vector2(_out_of(door))) > 0.5 * direction.length():  # up to the wall
				_use_door()
		if place.exit.has_point(place.tile_at(avatar.position)):
			if place == room:
				_go_outside()
			else:
				_travel()
		elif place == town and town.to_forest.has_point(town.tile_at(avatar.position)):
			_travel({}, "forest")
		elif place == town and town.to_barangay.has_point(town.tile_at(avatar.position)):
			_travel({}, "barangay")


## Where the stick points. It appears wherever a finger stays down for a moment, or is dragged.
func _lead(delta: float) -> Vector2:
	if _finger == Vector2.INF or _pinched or hud.photographing:
		return Vector2.ZERO
	_held_for += minf(delta, 0.05)  # one slow picture does not turn a quick drag into a resting finger
	if not _sweep.is_empty() or (not _leading and _held_for < HOLD_SECONDS):
		return Vector2.ZERO
	if not _leading:
		if hud.build_tool == "move" and _start_sweep(true):
			return Vector2.ZERO
		_leading = true
		_stick_at = _press_at
	var way := _finger - _stick_at
	if way.length() > TouchHints.REACH * 1.5:  # the stick comes along with a finger that goes far
		_stick_at += way - way.limit_length(TouchHints.REACH * 1.5)
		way = _finger - _stick_at
	hud.hints.show_stick(_stick_at, _finger)
	if way.length() < STICK_DEAD:
		return Vector2.ZERO
	_stick_used = true
	return way.normalized() * remap(minf(way.length(), TouchHints.REACH), STICK_DEAD, TouchHints.REACH, 0.45, 1.0)


func _let_go() -> void:
	_finger = Vector2.INF
	_leading = false
	_stick_used = false
	_held_for = 0.0
	hud.hints.show_stick(Vector2.INF)
	_end_sweep()


# --- Many tiles at once ---

## A quick drag over the field works on all tiles it covers. False when there is nothing to do where it began.
## still: the finger rests. That picks up things, but not the ground, so that it can still lead the farmer there.
func _start_sweep(still := false) -> bool:
	if place == room and hud.wall_tool:
		var ground: Variant = _floor_under(_press_at)
		if ground == null:
			return false
		_sweep = {"from": ground, "edges": [] as Array[Vector3i]}
		_sweep_walls(_finger)
		return true
	if place != farm or hud.photographing or angler.active or not hud.sapling.is_empty():
		return false
	var from := _tile_under(_press_at)
	if from == Place.NONE:
		return false
	if hud.build_tool == "move":
		var thing := farm.thing_under(camera.project_ray_origin(_press_at), camera.project_ray_normal(_press_at))
		if thing.is_empty() or still and thing["what"] == "ground":
			return false
		_sweep = {"what": "move", "thing": thing, "from": from, "tiles": farm.plot_of(thing), "away": Vector2i.ZERO, "problem": ""}
		Sounds.play("pop", -10.0)
		_sweep_to(_finger)
		return true
	var what := ""
	if hud.is_building():
		if hud.is_laying():
			what = hud.build_tool
	else:
		var planting := farm.planting_at(from)
		if planting.is_empty():
			if not hud.seed_crop.is_empty() and farm.is_field(from) and hud.owned(catalog["crops"][hud.seed_crop]["seed"]) > 0:
				what = "plant"
		elif now_ms() >= planting["readyAt"]:
			what = "harvest"
		elif hud.fertilizing:
			what = "fertilize"
	if what.is_empty():
		return false
	_sweep = {"what": what, "from": from, "to": from, "tiles": [] as Array[Vector2i], "line": {}}
	_sweep_to(_finger)
	return true


func _floor_under(screen: Vector2) -> Variant:
	return Plane(Vector3.UP, HouseRoom.LOW / 2.0).intersects_ray(camera.project_ray_origin(screen), camera.project_ray_normal(screen))


## A straight line of walls or doors follows the finger, from corner to corner of the tiles.
func _sweep_walls(screen: Vector2) -> void:
	var ground: Variant = _floor_under(screen)
	if ground == null:
		return
	var good: Array[Vector3i] = []
	var bad: Array[Vector3i] = []
	for edge in room.edges_between(_sweep["from"], ground):
		if hud.wall_tool == "remove":
			if room.dividers.has(edge):
				good.append(edge)
		elif room.edge_blocked(edge):
			bad.append(edge)
		elif room.dividers.get(edge, "") != hud.wall_tool:
			good.append(edge)
	if good.size() != _sweep["edges"].size():
		Sounds.play("tap", -18.0)
	_sweep["edges"] = good
	if hud.wall_tool == "remove":
		room.show_edges(good, bad, Color(1.0, 0.75, 0.2, 0.8))
		hud.hints.show_words("Take down %d" % good.size() if good else "", screen)
		return
	room.show_edges(good, bad)
	var price: int = maxi(0, good.size() - hud.owned(hud.wall_tool)) * int(catalog["items"][hud.wall_tool]["buyPrice"])
	hud.hints.show_words("%s %d%s" % [catalog["items"][hud.wall_tool]["name"], good.size(), ": %d coins" % price if price > 0 else ""] if good else "Something is in the way" if bad else "", screen)


## Moves what the finger holds on the farm by so many tiles, for now only to look at.
func _carry(away: Vector2i, screen: Vector2) -> void:
	var thing: Dictionary = _sweep["thing"]
	if away == _sweep["away"] and _sweep.has("shown"):
		return
	_sweep["moved"] = _sweep.has("shown") or away != Vector2i.ZERO
	_sweep["away"] = away
	_sweep["shown"] = true
	Sounds.play("tap", -18.0)
	var problem := ""
	if thing["what"] == "building":
		problem = farm.why_not_place(thing["kind"], thing["at"] + away)
		farm.show_plan(thing["kind"], thing["at"] + away, problem.is_empty())
	else:
		var tiles: Array[Vector2i] = _sweep["tiles"]
		if away != Vector2i.ZERO:
			problem = farm.why_not_move(thing, tiles, away, farm.tile_at(avatar.position))
		var there: Array[Vector2i] = []
		there.assign(tiles.map(func(tile: Vector2i) -> Vector2i: return tile + away))
		farm.show_picked(there, Color("#7dff6a") if problem.is_empty() else Color("#ff5a4a"))
		farm.show_ghost(thing, thing["at"] + away, now_ms())
	_sweep["problem"] = problem
	hud.hints.show_words(_name_of(thing), screen)


func _name_of(thing: Dictionary) -> String:
	match thing["what"]:
		"building": return catalog["buildings"][thing["kind"]]["name"]
		"tree": return catalog["trees"][thing["kind"]]["name"]
		"ground": return Hud.LAID[thing["kind"]] if thing["kind"] != "soil" else "Plowed field"
		_: return catalog["items"][thing["kind"]]["name"]


## The finger lets go of what it moved.
func _drop() -> void:
	var held := _sweep
	var thing: Dictionary = held["thing"]
	var to: Vector2i = thing["at"] + held["away"]
	_let_go()
	if held["away"] == Vector2i.ZERO or _busy or not held["problem"].is_empty():
		if thing["what"] == "building":
			farm.hide_plan(thing["kind"])
		if held["away"] != Vector2i.ZERO and not held["problem"].is_empty():
			Sounds.play("oops", -6.0)
			_explain(held["problem"])
		elif not held.get("moved", false):
			_edit_thing(thing)  # only pressed for a moment
		return
	if thing["what"] == "building":
		var done := await perform("place_building", {"kind": thing["kind"], "x": to.x, "y": to.y, "turn": farm.turn_of(thing["kind"])})
		if not done:
			farm.hide_plan(thing["kind"])
		farm._plan.visible = false
		return
	var order := {"from": {"x": thing["at"].x, "y": thing["at"].y}, "to": {"x": to.x, "y": to.y}}
	if thing["what"] == "wild":
		order["wild"] = thing["kind"]
	perform("move_thing", order)


func _build_walls(edges: Array[Vector3i]) -> void:
	if edges.is_empty() or _busy or not room or _room_of != farm:
		return
	var numbers: Array[int] = []
	for edge in edges:
		numbers.append_array([edge.x, edge.y, edge.z])
	var tool := hud.wall_tool
	if await perform("set_dividers", {"kind": "" if tool == "remove" else tool, "edges": numbers, "storey": room.storey}) and room and tool == HouseRoom.WALL \
			and not room.has_way_out(room.tile_at(avatar.position)):
		hud.toast("There is no way out of here yet. Pick Door, then tap one of the walls.", 4.0)


func _tile_under(screen: Vector2) -> Vector2i:
	var ground: Variant = Plane(Vector3.UP, 0.0).intersects_ray(camera.project_ray_origin(screen), camera.project_ray_normal(screen))
	return Place.NONE if ground == null else farm.tile_at(ground)


## Paths follow the finger. Everything else fills the rectangle from the first tile to the finger.
func _sweep_to(screen: Vector2) -> void:
	if hud.wall_tool:
		_sweep_walls(screen)
		return
	var to := _tile_under(screen)
	if to == Place.NONE:
		return
	var what: String = _sweep["what"]
	if what == "move":
		_carry(to - _sweep["from"], screen)
		return
	var from: Vector2i = _sweep["from"]
	var tiles: Array[Vector2i] = []
	if what in catalog["farm"]["paths"]:
		var last: Vector2i = _sweep["to"]
		# Sideways first, so that the path has no gaps at its corners.
		_sweep["line"][last] = true
		while last != to:
			last += Vector2i(signi(to.x - last.x), 0) if absi(to.x - last.x) >= absi(to.y - last.y) else Vector2i(0, signi(to.y - last.y))
			_sweep["line"][last] = true
		tiles.assign(_sweep["line"].keys())
	else:
		var area := Rect2i(from, Vector2i.ZERO).expand(to)
		area.size += Vector2i.ONE
		tiles = Farm.tiles_in(area.intersection(farm.ground))
		tiles.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return absi(a.y - from.y) < absi(b.y - from.y) or (a.y == b.y and absi(a.x - from.x) < absi(b.x - from.x)))
	_sweep["to"] = to
	var most := MOST_WORK
	if hud.is_laying():
		tiles = farm.layable(tiles, what)
		most = MOST_LAID if what == "grass" else mini(MOST_LAID, hud.ground_left(what) + _same_group(tiles, what))
	else:
		var growing := {}
		for p: Dictionary in farm.plantings:
			growing[Vector2i(int(p["x"]), int(p["y"]))] = p
		match what:
			"plant":
				most = mini(MOST_WORK, hud.owned(catalog["crops"][hud.seed_crop]["seed"]))
				tiles = tiles.filter(func(tile: Vector2i) -> bool: return farm.is_field(tile) and not growing.has(tile))
			"harvest":
				tiles = tiles.filter(func(tile: Vector2i) -> bool: return growing.has(tile) and now_ms() >= growing[tile]["readyAt"])
			"fertilize":
				most = mini(MOST_WORK, hud.owned(catalog["supplies"]["fertilizer"]["item"]))
				tiles = tiles.filter(func(tile: Vector2i) -> bool: return growing.has(tile) and now_ms() < growing[tile]["readyAt"] and not growing[tile].get("fertilized", false))
	var full := tiles.size() > most
	tiles = tiles.slice(0, most)
	if tiles.size() != _sweep["tiles"].size():
		Sounds.play("tap", -18.0)
	_sweep["tiles"] = tiles
	farm.show_picked(tiles, PICK_COLORS.get(what, Color("#ffe2b0")))
	hud.hints.show_words("%s %d%s" % [{"plant": "Plant", "harvest": "Harvest", "fertilize": "Fertilize", "soil": "Plow", "grass": "Grass"}.get(what, "Path"), tiles.size(), " (all you have)" if full else ""], screen)


## Tiles that count towards the same limit already, such as a dirt path that becomes a brick one.
func _same_group(tiles: Array[Vector2i], what: String) -> int:
	return 0 if what == "soil" else tiles.filter(func(tile: Vector2i) -> bool: return farm.paths.has(tile)).size()


func _end_sweep() -> void:
	if not _sweep.is_empty():
		_sweep = {}
		if room:
			room.show_edges([] as Array[Vector3i])
		farm.show_ghost({})
		farm.show_picked([] as Array[Vector2i])
		hud.hints.show_words("")


func _finish_sweep() -> void:
	var tiles: Array[Vector2i] = _sweep["tiles"]
	var what: String = _sweep["what"]
	_let_go()
	if tiles.is_empty():
		return
	if hud.is_laying():
		_lay(tiles)
		return
	var near := tiles[0]
	for tile in tiles:
		if farm.center(tile).distance_squared_to(avatar.position) < farm.center(near).distance_squared_to(avatar.position):
			near = tile
	var work := {"what": what, "tiles": tiles.map(func(tile: Vector2i) -> Array: return [tile.x, tile.y])}
	if what == "plant":
		work["crop"] = hud.seed_crop
	_go(near, perform.bind("work_field", work))


func _lay(tiles: Array[Vector2i]) -> void:
	perform("lay_ground", {"kind": hud.build_tool, "tiles": tiles.map(func(tile: Vector2i) -> Array: return [tile.x, tile.y])})


## Follows the finger also where it slides over a button.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and not event.pressed:
		_plan_finger = Vector2.INF  # also over a button
	if event is InputEventMouseMotion and _finger != Vector2.INF:
		_finger = event.position
		if not _sweep.is_empty():
			_sweep_to(_finger)
		elif not _leading and _finger.distance_to(_press_at) >= DRAG_LIMIT and not _start_sweep():
			_leading = true
			_stick_at = _press_at
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		if not _sweep.is_empty():
			if hud.wall_tool:
				_build_walls(_sweep["edges"])
				_let_go()
			elif _sweep["what"] == "move":
				_drop()
			else:
				_finish_sweep()
			_press_at = Vector2.INF  # this was no tap
		elif _leading:
			if _stick_used or _held_for > TAP_SECONDS:
				_press_at = Vector2.INF
			_let_go()


func _unhandled_input(event: InputEvent) -> void:
	if not is_playing() or hud.is_modal_open() or _travelling:
		_touches.clear()
		_press_at = Vector2.INF
		_let_go()
		return
	if hud.planning:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_plan_finger = event.position if event.pressed else Vector2.INF
			if event.pressed:
				_move_plan(event.position)
		elif event is InputEventMouseMotion and _plan_finger != Vector2.INF:
			_plan_finger = event.position
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
		if _touches.size() == 2:
			_pinched = true
			_let_go()
	elif event is InputEventScreenDrag and _touches.has(event.index):
		var before := _spread()
		_touches[event.index] = event.position
		if _touches.size() == 2 and before > 0.0:
			camera.zoom_by(_spread() / before)
	elif event is InputEventMouseMotion and hud.photographing and event.button_mask & MOUSE_BUTTON_MASK_LEFT and _touches.size() < 2 \
			and event.position.distance_to(_press_at) >= DRAG_LIMIT:
		avatar.rotation.y += event.relative.x * 0.012
	elif event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				camera.zoom_by(1.05)
			MOUSE_BUTTON_WHEEL_DOWN:
				camera.zoom_by(1.0 / 1.05)
			MOUSE_BUTTON_LEFT:
				if event.pressed:
					_press_at = event.position
					# Godot makes this click of the first finger, before it tells about the touch itself. So any finger
					# still known here was let go where nobody looked, such as over a panel or while planning.
					_touches.clear()
					_pinched = false
					_let_go()
					if not _pinched:
						_finger = event.position
				else:
					_let_go()
					if not _pinched and event.position.distance_to(_press_at) < DRAG_LIMIT:
						tap(event.position)


func _spread() -> float:
	if _touches.size() != 2:
		return 0.0
	var points := _touches.values()
	return (points[0] as Vector2).distance_to(points[1])


func tap(screen: Vector2) -> void:
	if angler.active:
		angler.pull()
		return
	var from := camera.project_ray_origin(screen)
	var direction := camera.project_ray_normal(screen)
	if hud.photographing:
		var floor_at: Variant = Plane(Vector3.UP, 0.0).intersects_ray(from, direction)
		if floor_at != null and place.is_open(place.tile_at(floor_at)) and not place.exit.has_point(place.tile_at(floor_at)):
			_go(place.tile_at(floor_at), Callable())
		return
	if hud.is_building():
		var spot: Variant = Plane(Vector3.UP, 0.0).intersects_ray(from, direction)
		if hud.build_tool in ["move", "cut", "remove"]:
			var thing := farm.thing_under(from, direction)
			if thing.get("what", "ground") == "ground" and spot != null and farm.is_open(farm.tile_at(spot)):
				_go(farm.tile_at(spot), Callable())  # nothing to edit there, so the farmer walks as usual
			else:
				_edit_thing(thing)
		elif spot != null:
			_build_on(farm.tile_at(spot))
		return
	var pet := herd.pet_at(from, direction)
	if place == room and (pet == null or hud.arranging or (room is GlassRoom and not room.piece_at(from, direction).is_empty())):
		_tap_room(from, direction)
		return
	if pet:
		if pet.coat.is_empty():
			hud.open_animals(pet.kind)
		else:
			hud.open_pet(int(pet.info["id"]))
		return
	if place is Farm and (hud.seed_crop + hud.sapling).is_empty():
		var friend := crowd.person_at(from, direction)
		if friend != 0:
			hud.open_player(friend, crowd.name_of(friend), crowd.title_of(friend))
			return
	if place == town:
		_tap_town(from, direction)
		return
	if place == barangay:
		_tap_barangay(from, direction)
		return
	if place == forest:
		var spot := forest.spot_at(from, direction)
		var land: Variant = Plane(Vector3.UP, 0.0).intersects_ray(from, direction)
		if spot >= 0:
			_go(forest.tile_of(spot), _gather.bind(spot))
		elif land != null and forest.is_open(forest.tile_at(land)):
			_go(forest.tile_at(land), Callable())
		return
	if place == visited:
		var fruit := visited.tree_under(from, direction)
		if _may_help and fruit != Place.NONE:
			_go_beside(fruit, _help.bind(fruit))
			return
		if visited.hits_building(visited.house, from, direction, visited.house_tall):
			_go(_doorstep(visited), _go_inside)
			return
		var ground: Variant = Plane(Vector3.UP, 0.0).intersects_ray(from, direction)
		if ground != null and place.is_open(place.tile_at(ground)):
			var spot := place.tile_at(ground)
			_go(spot, _help.bind(spot) if _may_help and not visited.planting_at(spot).is_empty() else Callable())
		return
	if farm.hits("market", from, direction):
		_visit_market()
		return
	if farm.hits("trophies", from, direction):
		hud.open_trophies()
		return
	if farm.hits("barn", from, direction, 3.6):
		hud.open_ranch()
		return
	if farm.hits("greenhouse", from, direction, 3.0):
		_go(farm.front("greenhouse"), _go_inside.bind(true))
		return
	if farm.hits("orders", from, direction):
		_go(farm.front("orders"), hud.open_orders)
		return
	if farm.hits("mailbox", from, direction):
		_go(farm.front("mailbox"), _open_post.bind("mail"))
		return
	if farm.hits_building(farm.house, from, direction, farm.house_tall):
		_go(_doorstep(farm), _go_inside)
		return
	if farm.hits_sale_sign(from, direction):
		hud.open_land()
		return
	var tree := farm.tree_under(from, direction)
	if tree != Place.NONE:
		_go_beside(tree, _use_tree.bind(tree))
		return
	var hit: Variant = Plane(Vector3.UP, 0.0).intersects_ray(from, direction)
	if hit != null and not hud.sapling.is_empty() and farm.pen_at(farm.tile_at(hit)).is_empty():
		_plant_sapling(farm.tile_at(hit))
		return
	if hit != null and not farm.pen_at(farm.tile_at(hit)).is_empty():
		var kind := farm.pen_at(farm.tile_at(hit))
		_go(farm.front(kind), hud.open_animals.bind(kind))
	elif hit != null and farm.is_open(farm.tile_at(hit)):
		var tile := farm.tile_at(hit)
		_go(tile, _use_tile.bind(tile))


## A tap on something while the farm is edited.
func _edit_thing(thing: Dictionary) -> void:
	var what: String = thing.get("what", "")
	var kind: String = thing.get("kind", "")
	if hud.build_tool == "move":
		if what == "building":
			_start_plan(kind)  # it can be turned there too
			_editing = true
		else:
			hud.toast("Hold it and drag it to another place." if what else "Drag anything to move it: lamps, trees, fields and buildings.")
	elif hud.build_tool == "cut":
		if catalog["cutting"]["wood"].has(kind) and what in ["tree", "decor", "wild"]:
			hud.ask_cut(thing, what != "tree" or now_ms() >= farm.trees[thing["at"]]["grownAt"])
		else:
			hud.toast("Tap a tree to cut it down.")
	elif what == "decor":
		perform("remove_decor", {"x": thing["at"].x, "y": thing["at"].y})
	elif what == "tree":
		hud.ask_dig_up(thing["at"], kind)
	elif what == "wild":
		hud.toast("This tree grew here by itself. Pick the axe to cut it down.")
	else:
		_explain("nothing_here")


func _build_on(tile: Vector2i) -> void:
	if hud.is_laying():
		var tiles := farm.layable([tile] as Array[Vector2i], hud.build_tool)
		if not tiles.is_empty():
			_lay(tiles)
		elif not farm.planting_at(tile).is_empty() or farm.trees.has(tile):
			_explain("tile_occupied")
		elif hud.build_tool == "grass" or not farm.ground.has_point(tile) or farm.gate_way.has_point(tile):
			_explain("nothing_here" if hud.build_tool == "grass" else "outside_field")
		return
	var where := {"x": tile.x, "y": tile.y}
	var problem := farm.why_not_build(hud.build_tool, tile, farm.tile_at(avatar.position))
	if not problem.is_empty():
		_explain(problem)
		return
	where["kind"] = hud.build_tool
	perform("place_decor", where)


func _tap_town(from: Vector3, direction: Vector3) -> void:
	var other := crowd.person_at(from, direction)
	if other != 0:
		hud.open_player(other, crowd.name_of(other), crowd.title_of(other))
		return
	var person := town.person_at(from, direction)
	if person:
		hud.toast(town.greet(person, avatar.position))
		return
	if town.at_festival(from, direction):
		_go(FestivalScenery.CENTER.position + Vector2i(1, 2), hud.open_festival)
		return
	if town.at_show(from, direction):
		_go(Vector2i(22, 38), _open_show)
		return
	if town.at_pet_pen(from, direction):
		_go(Vector2i(31, 42), hud.open_adoption)
		return
	var building := town.building_at(from, direction)
	if not building.is_empty():
		_go(town.door(building), _enter_building.bind(building))
		return
	var hit: Variant = Plane(Vector3.UP, 0.0).intersects_ray(from, direction)
	if hit != null and town.is_open(town.tile_at(hit)):
		_go(town.tile_at(hit), Callable())


func _enter_building(id: String) -> void:
	if not hud.carrying.is_empty() and hud.carrying["place"] == id:
		if not await perform("deliver", {"job": int(hud.carrying["job"]), "n": int(hud.carrying["n"])}):
			_connect_again()
		return
	if id == "market":
		hud.open_market()
	elif id == "fishing":
		hud.open_fishing_shop()
	elif id == "fashion":
		hud.open_look(true)
	elif id == "vet":
		hud.open_vet()
	elif id == "home":
		hud.open_home_shop()
	elif id == "builder":
		hud.open_builder()
	elif id == "craft":
		hud.open_craft_shop()
	elif id == "store":
		hud.open_store()
	elif id == "vehicle":
		hud.open_vehicles()
	elif id == "hospital":
		hud.open_hospital()
	elif id == "bank":
		hud.open_bank()
	elif id == "hall":
		_open_ranks()
	elif id == "bazaar":
		if _sold_count(state) > 0:
			hud.open_stall()
		else:
			_open_bazaar()
	elif id == "post":
		_open_post("mail" if int(state["gifts"]) > 0 else "send")
	else:
		hud.open_menu(id)  # the Cafe or the Restaurant


## Loads the goods of an order, on something big enough, and sets off.
func _start_delivery(order: Dictionary) -> void:
	if int(order["qty"]) > hud.cargo():
		var ride := hud.ride_for(int(order["qty"]))
		if ride.is_empty() or not await perform("ride", ride["on"]):
			return
	hud.carrying = order
	_mount()
	hud.toast("Bring it to the %s!" % hud.place_name(order["place"]))
	_carry_on()


## Towards the building that waits for the delivery. Out of the house and through the gate first.
func _carry_on() -> void:
	if _travelling or hud.carrying.is_empty():
		return
	hud.stop_building()
	if place == room:
		await _go_outside()
	if place == town:
		_go(town.door(hud.carrying["place"]), _enter_building.bind(hud.carrying["place"]))
	elif place == farm:
		_walk_out()
	elif place != room:
		_go_to("town")


## Tells when new bugs settle on the field.
func _look_for_bugs() -> void:
	var bitten := farm.bitten(now_ms())
	if bitten.size() > hud.bugs and place == farm and not hud.is_modal_open() and not _travelling:
		Sounds.play("oops", -8.0)
		hud.toast("Bugs are on your %s! Tap them to chase them away." % catalog["crops"][bitten[-1]["crop"]]["name"].to_lower(), 3.5)
	elif bitten.size() > hud.bugs:
		return  # told as soon as the player looks at the farm
	hud.bugs = bitten.size()


## The button casts the line, and pulls it in once it is out.
func _fish() -> void:
	if angler.active:
		angler.pull()
	elif not _has_bait():
		hud.toast("You need bait. The Fishing Shop sells it.")
		_go(town.door("fishing"), hud.open_fishing_shop)
	elif TownScenery.DOCK.has_point(town.tile_at(avatar.position)) and not avatar.is_walking() and town.tile_at(avatar.position).x > TownScenery.DOCK.position.x:
		_cast()
	else:
		# Not always the same spot, so players do not stand inside each other.
		_go(TownScenery.DOCK.end - Vector2i(randi_range(1, 3), 2), _cast)


func _has_bait() -> bool:
	return hud.owned(catalog["fishing"]["bait"]) > 0


func _cast() -> void:
	if _busy or not _has_bait():
		return
	var spot := avatar.position
	if not await perform("cast", {}):
		return
	if place != town or _travelling or hud.is_modal_open() or avatar.position != spot:
		return
	avatar.rotation.y = atan2(Angler.FLOAT_AT.x, Angler.FLOAT_AT.z)
	avatar.ride("")
	angler.start(spot, _last_result["waitMs"] / 1000.0, _last_result["windowMs"] / 1000.0)
	hud.show_fishing(true)


func _stop_fishing() -> void:
	if angler.active:
		angler.stop()
		hud.show_fishing(false)
		_mount()


## The farmer looks at the camera, and everything that does not belong on a picture goes away.
func _photograph(on: bool) -> void:
	if on == hud.photographing:
		return
	if on:
		_stop_fishing()
		hud.stop_building()
		_goal = Callable()
		place.unmark()
		avatar.walk(PackedVector3Array())
		avatar.rotation.y = 0.0
		farm.show_grid(false)
		_zoom_before_photo = camera.zoom
		camera.zoom = maxf(camera.zoom, 2.0)
	else:
		camera.zoom = _zoom_before_photo
		hud.seed_changed.emit()
	camera.photo = on
	crowd.show_names(not on)
	hud.show_photo_tools(on)


func _take_photo() -> void:
	if _shooting:
		return
	if Photos.is_full():
		hud.toast("Your album is full. Delete a photo first.")
		return
	_shooting = true
	place.unmark()
	var today := Time.get_date_dict_from_system()
	var month: String = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][today["month"] - 1]
	hud.hold_still(true, "Llama Town   %s, %d %s %d" % [state["name"], today["day"], month, today["year"]])
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	hud.hold_still(false)
	Sounds.play("shutter", -3.0, 0.0)
	await get_tree().process_frame  # the flash shows before the phone is busy saving
	await get_tree().process_frame
	var saved := Photos.save(picture)
	_shooting = false
	if saved["name"].is_empty():
		_explain("photo_failed")
	elif hud.photographing:
		hud.open_photo(saved["name"], "Saved in your album%s." % ((" and in your downloads" if OS.has_feature("web") else " and in Pictures, Llama Town") if saved["in_gallery"] else ""))


func _show_move(what: String) -> void:
	if avatar.is_walking() or angler.active:
		return
	avatar.emote(what)
	if crowd.is_out():
		crowd.emote(what)


func _visit_market() -> void:
	if place == room:
		hud.open_home_shop()
		return
	if place == town:
		_go(town.door("market"), hud.open_market)
		return
	_go(farm.front("market"), hud.open_market)


func _gather_nearest() -> void:
	var spot := forest.nearest_ready(avatar.position, now_ms())
	if spot >= 0:
		_go(forest.tile_of(spot), _gather.bind(spot))
	else:
		hud.toast("You found everything! More grows back in %s." % hud.duration(state["forest"].min() - now_ms()))


func _gather(spot: int) -> void:
	var left: float = float(state["forest"][spot]) - now_ms()
	if left > 0.0:
		hud.toast("Nothing here yet. It grows back in %s." % hud.duration(left))
	else:
		perform("gather", {"spot": spot})


func _tap_barangay(from: Vector3, direction: Vector3) -> void:
	var other := crowd.person_at(from, direction)
	if other != 0:
		hud.open_player(other, crowd.name_of(other), crowd.title_of(other))
		return
	if barangay.at_hall(from, direction):
		_open_goal()
		return
	var hit: Variant = Plane(Vector3.UP, 0.0).intersects_ray(from, direction)
	if hit != null and barangay.is_open(barangay.tile_at(hit)):
		var tile := barangay.tile_at(hit)
		_go(tile, _tend.bind(tile) if barangay.is_bed(tile) else Callable())


func _load_field() -> void:
	var reply := await api.barangay()
	if not reply["ok"] and reply["error"] == "offline" and place == barangay:  # a slow phone is still busy with the new place
		reply = await api.barangay()
	if reply["ok"] and barangay:
		_barangay_field = reply["data"]
		barangay.show_field(_barangay_field, now_ms())
	elif not reply["ok"]:
		_explain(reply["error"])


func _open_goal() -> void:
	await _load_field()
	if place == barangay and not _travelling and not _barangay_field.is_empty():
		hud.open_goal(_barangay_field)


func _tend_next() -> void:
	var tile := barangay.next_job(avatar.position, now_ms())
	if tile == Place.NONE:
		hud.toast("Everything is planted and watered. Well done, everyone!")
	else:
		_go(tile, _tend.bind(tile))


## Does what this tile of the shared field needs.
func _tend(tile: Vector2i) -> void:
	var job := barangay.job_at(tile, now_ms())
	if job.is_empty():
		hud.toast("This one has water already. Ripe in %s." % hud.duration(barangay.plots[tile]["readyAt"] - now_ms()))
	elif not await perform("tend", {"what": job, "x": tile.x, "y": tile.y}):
		await _load_field()  # somebody else was faster


func _tended(result: Dictionary) -> String:
	_barangay_field["total"] = result["total"]
	barangay.change(result, now_ms(), avatar)
	if result["what"] != "water":
		avatar.emote("sow" if result["what"] == "plant" else "pull")
	var thanks := " +1 coin" if int(result["coins"]) > 0 else ""
	match result["what"]:
		"plant":
			Sounds.play("plant", -4.0)
			return "You planted %s for everyone.%s" % [catalog["crops"][result["crop"]]["name"].to_lower(), thanks]
		"water":
			Sounds.play("splash", -12.0)
			return "Watered! Ripe %s sooner.%s" % [hud.duration(result["savedMs"]), thanks]
	Sounds.play("harvest", -4.0)
	var news := "+%d %s for the festival!%s" % [result["amount"], catalog["items"][result["produce"]]["name"].to_lower(), thanks]
	if int(result["goal"]) > 0:
		Sounds.play("fanfare", -5.0, 0.0)
		avatar.emote("cheer")
		news += "\nThe community reached goal %d!" % result["goal"]
	return news


func _harvest_nearest() -> void:
	var tile := farm.nearest_ripe(avatar.position, now_ms())
	if tile == Place.NONE:
		hud.toast("Nothing is ready to harvest yet.")
	elif farm.trees.has(tile):
		_go_beside(tile, _use_tree.bind(tile))
	else:
		_go(tile, perform.bind("harvest", {"x": tile.x, "y": tile.y}))


func _plant_nearest() -> void:
	if not hud.sapling.is_empty():
		hud.toast("Tap your field where the tree should stand.")
		return
	if hud.fertilizing:
		hud.toast("Tap a growing crop to give it fertilizer.")
		return
	if hud.seed_crop.is_empty():
		hud.toast("Pick a seed from the bar first.")
		return
	var tile := farm.nearest_empty(avatar.position)
	if tile == Place.NONE:
		hud.toast("Your field is full.")
	else:
		_go(tile, _use_tile.bind(tile))


func _go(tile: Vector2i, goal: Callable) -> void:
	_stop_fishing()
	_goal = goal
	place.mark(tile)
	avatar.walk(place.path(avatar.position, tile))


## Trees cannot be walked through, so the player stops next to them.
func _go_beside(tile: Vector2i, goal: Callable) -> void:
	_stop_fishing()
	place.mark(tile)
	var way := (place as Farm if place is Farm else farm).path_beside(avatar.position, tile)
	if way.is_empty():
		avatar.walk(way)
		place.unmark()
		_goal = Callable()
		goal.call()
		return
	_goal = goal
	avatar.walk(way)


## Ripe things first, then whatever is still dry.
func _help_nearest() -> void:
	var tile := visited.nearest_ripe(avatar.position, now_ms())
	if tile == Place.NONE:
		tile = visited.nearest_dry(avatar.position, now_ms())
	if tile == Place.NONE:
		hud.toast("Everything is done here. What a good friend!")
	elif visited.trees.has(tile):
		_go_beside(tile, _help.bind(tile))
	else:
		_go(tile, _help.bind(tile))


## Does what the crop or tree on the visited farm needs.
func _help(tile: Vector2i) -> void:
	var where := visited
	var crop := where.planting_at(tile)
	var params := {"what": "harvest", "x": tile.x, "y": tile.y}
	if where.trees.has(tile):
		var tree: Dictionary = where.trees[tile]
		params["what"] = "pick"
		if now_ms() < tree["readyAt"]:
			hud.toast("%s: fruit in %s" % [catalog["trees"][tree["kind"]]["name"], hud.duration(tree["readyAt"] - now_ms())])
			return
	elif crop.is_empty():
		return
	elif now_ms() < crop["readyAt"]:
		params["what"] = "water"
		if crop["watered"]:
			hud.toast("This one has water already. Ripe in %s." % hud.duration(crop["readyAt"] - now_ms()))
			return
	if not await perform("help", params) and is_instance_valid(where) and not crop.is_empty():
		# The owner or another friend was faster. Do not walk here again.
		if params["what"] == "water":
			crop["watered"] = true
		else:
			where.plantings.erase(crop)
		where.refresh(now_ms())


## Changes the visited farm the way the server did, and says what happened.
func _helped(result: Dictionary) -> String:
	var tile := Vector2i(int(result["x"]), int(result["y"]))
	var thanks := " +1 coin" if int(result["coins"]) > 0 else ""
	if place != visited or visited == null:
		return ""
	var news := ""
	if result["what"] == "water":
		var crop := visited.planting_at(tile)
		if not crop.is_empty():
			crop["watered"] = true
			crop["readyAt"] = result["readyAt"]
		var can := Watering.new()
		can.position = visited.center(tile)
		visited.add_child(can)
		Sounds.play("splash", -12.0)
		news = "Watered! Ripe %s sooner.%s" % [hud.duration(result["savedMs"]), thanks]
	else:
		if visited.trees.has(tile):
			visited.trees[tile]["readyAt"] = result["readyAt"]
		_show_harvest(visited, result["gone"].map(func(gone: Dictionary) -> Dictionary: return visited.planting_at(Vector2i(int(gone["x"]), int(gone["y"])))).filter(func(p: Dictionary) -> bool: return not p.is_empty()), result["produce"], int(result["amount"]))
		avatar.emote("pull")
		crowd.work("pull")
		for gone: Dictionary in result["gone"]:
			visited.plantings.erase(visited.planting_at(Vector2i(int(gone["x"]), int(gone["y"]))))
		Sounds.play("harvest", -4.0)
		news = "%d %s for %s!%s" % [result["amount"], catalog["items"][result["produce"]]["name"], visited.title.trim_suffix("'s farm"), thanks]
	visited.refresh(now_ms())
	return news


## Each crop hops out of the ground, the nearest first, and flies to the farmer.
func _show_harvest(on: Farm, cut: Array, item: String, qty: int) -> void:
	cut.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return on.center(Vector2i(int(a["x"]), int(a["y"]))).distance_squared_to(avatar.position) < on.center(Vector2i(int(b["x"]), int(b["y"]))).distance_squared_to(avatar.position))
	for i in mini(cut.size(), FieldFx.MOST_AT_ONCE):
		var tile := Vector2i(int(cut[i]["x"]), int(cut[i]["y"]))
		FieldFx.harvest(on, on.center(tile), on.crops.ripe_mesh(cut[i]["crop"]), item, maxi(1, qty / cut.size()), avatar, "+%d" % qty if i == 0 else "", 0.12 + i * 0.09)


## Seeds or crops fly on every tile that changed. Returns what to tell the player.
func _show_work(params: Dictionary, result: Dictionary, grew: Array) -> String:
	var news := ""
	match params["what"]:
		"plant":
			var before := {}
			for p: Dictionary in grew:
				before[Vector2i(int(p["x"]), int(p["y"]))] = true
			var shown := 0
			for p: Dictionary in farm.plantings:
				var tile := Vector2i(int(p["x"]), int(p["y"]))
				if not before.has(tile):
					farm.crops.pop(tile)
					shown += 1
					if shown <= FieldFx.MOST_AT_ONCE:
						FieldFx.plant(farm, farm.center(tile), avatar.position)
			news = "%d planted.%s" % [result["done"], " No seeds left." if result.get("ranOut", false) else ""]
		"harvest":
			var gone := grew.filter(func(p: Dictionary) -> bool: return farm.planting_at(Vector2i(int(p["x"]), int(p["y"]))).is_empty())
			var got: Array[String] = []
			for item: String in result["items"]:
				var cut := gone.filter(func(p: Dictionary) -> bool: return catalog["crops"][p["crop"]]["produce"] == item)
				_show_harvest(farm, cut, item, int(result["items"][item]))
				got.append("+%d %s" % [result["items"][item], catalog["items"][item]["name"].to_lower()])
			news = ", ".join(got)
		"fertilize":
			news = "%d crops got fertilizer." % result["done"]
	return news


func _use_tree(tile: Vector2i) -> void:
	if not farm.trees.has(tile):
		return
	var to := farm.center(tile) - avatar.position
	avatar.rotation.y = atan2(to.x, to.z)
	var tree: Dictionary = farm.trees[tile]
	var left: float = tree["readyAt"] - now_ms()
	if left > 0.0:
		hud.toast("%s: %s in %s" % [catalog["trees"][tree["kind"]]["name"], "fruit" if now_ms() >= tree["grownAt"] else "first fruit", hud.duration(left)])
	else:
		perform("pick", {"x": tile.x, "y": tile.y})


func _plant_sapling(tile: Vector2i) -> void:
	var problem := farm.why_not_build("tree", tile, farm.tile_at(avatar.position))
	if not problem.is_empty():
		_explain(problem)
		return
	var kind := hud.sapling
	_go_beside(tile, func() -> void: perform("plant_tree", {"x": tile.x, "y": tile.y, "kind": kind}))


func _use_tile(tile: Vector2i) -> void:
	var where := {"x": tile.x, "y": tile.y}
	var planting := farm.planting_at(tile)
	if not planting.is_empty():
		var left := ceili((planting["readyAt"] - now_ms()) / 1000.0)
		if not CropField.pest_on(planting, now_ms()).is_empty():
			perform("shoo", where)
		elif left > 0 and hud.fertilizing:
			perform("fertilize", where)
		elif left > 0:
			hud.toast("%s ready in %s" % [catalog["crops"][planting["crop"]]["name"], hud.duration(left * 1000.0)])
		else:
			perform("harvest", where)
	elif not hud.seed_crop.is_empty() and farm.is_field(tile):
		if hud.owned(catalog["crops"][hud.seed_crop]["seed"]) == 0:
			hud.toast("No seeds left. Buy more at the market.")
			return
		where["crop"] = hud.seed_crop
		perform("plant", where)
	elif _door_here() == tile:
		_use_door()
	elif not hud.seed_crop.is_empty() and farm.is_land(tile):
		_explain("not_field")
