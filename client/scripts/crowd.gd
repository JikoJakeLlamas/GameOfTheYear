class_name Crowd
extends Node3D
## The other players in town, on the barangay farm or on somebody's farm, over a WebSocket: where they are, their greetings and what they write.
## In the house or in the forest the connection only brings private messages and news.

signal changed(count: int)  # how many players are here, or 0 while not connected
signal said(what: String)  # the server accepted this player's own greeting
signal taken_over  # the same account entered town on another device
signal signed_out
signal quests_changed(finished: Array)
signal friend_answered(status: String)
signal requests_changed(count: int)
signal gift_arrived(waiting: int)
signal field_changed(news: Dictionary)  # somebody worked on the barangay farm
signal wrote(line: Dictionary, speaker: Avatar)  # speaker is null for someone who is not here
signal chat_refused(why: String)
signal farm_received(farm: Variant)  # someone's farm to visit, or null when they do not allow it
signal came(player_name: String, owner: bool)  # to the farm where this player is. owner: it is theirs
signal farm_changed(farm: Variant)  # the visited farm as it is now, or null when it is closed
signal helped_here  # a friend did something on this player's own farm
signal invited(player_name: String, friend: int)
signal invite_answered(status: String, player_name: String)
signal party_began(party: Dictionary)
signal party_hopped(things: Array)
signal party_caught(n: int, player_name: String, mine: bool)
signal party_ended(result: Dictionary)
signal party_refused(why: String)

const ELSEWHERE := 4001
const SIGNED_OUT := 4003
const SEND_SECONDS := 0.2
const QUIET_SECONDS := 15.0

var player: Avatar
var greetings: Dictionary
var names_shown := true  # not on photos
var hidden := 0  # how many players this one has hidden
var _url := ""
var _token := ""
var _socket: WebSocketPeer
var _people := {}  # id for this visit -> Avatar
var _pets := {}  # the same id -> Critter, for those who brought one
var _me := 0
var _at := ""  # town, barangay, home or visit
var _out := false  # where others can see this player. In town that is always so
var _wants_out := false
var _wanted := false
var _retry_in := 0.0
var _retry_wait := 1.0
var _connecting := 0.0
var _send_in := 0.0
var _sent := Vector3.INF


func enter(url: String, token: String, at := "") -> void:
	leave()
	_url = url.replace("http", "ws") + "/v1/town" + ("?at=" + at if at else "") if url.begins_with("http") else ""
	_token = token
	_at = at if at else "town"
	_out = _at != "home"
	_wanted = true
	_retry_wait = 1.0
	_retry_in = 0.0


func leave() -> void:
	_wanted = false
	if _socket:
		_socket.close()
	_drop()


func is_connected_to_town() -> bool:
	return _me != 0 and _at in ["town", "barangay"]


## Where others can see and hear this player, also on a farm.
func is_out() -> bool:
	return _me != 0 and _out


func is_home() -> bool:
	return _wanted and _at == "home"


## On a farm: whether the player is outside, where others there can see them.
func be_out(on: bool) -> void:
	_wants_out = on
	if _me != 0 and _at in ["home", "visit"] and _out != on:
		_out = on
		_send({"t": "out", "on": on, "x": snappedf(player.position.x, 0.01), "z": snappedf(player.position.z, 0.01)})


func work(what: String) -> void:
	if _at in ["home", "visit"] and _people.size() > 0:
		_send({"t": "work", "what": what})


func invite(friend: int) -> void:
	_send({"t": "invite", "friend": friend})


func start_party(kind: String) -> void:
	_send_place()
	_send({"t": "game", "kind": kind})


func catch_thing(n: int) -> void:
	_send_place()
	_send({"t": "catch", "n": n})


func say(what: String) -> void:
	_send({"t": "say", "what": what})


## to: empty for everyone here, or {"to": id} or {"friend": friendship}. False while there is no connection.
func chat(text: String, to: Dictionary) -> bool:
	if _me == 0:
		return false
	_send({"t": "chat", "text": text}.merged(to))
	return true


## Shows the others a move. The player's own farmer does it at once, without waiting for the server.
func emote(what: String) -> void:
	_send_place()
	_send({"t": "emote", "what": what})


func show_names(on: bool) -> void:
	names_shown = on
	for person: Avatar in _people.values():
		person.show_tag(on)


## Both players stop seeing each other. Reporting also tells the owner of the game.
func hide_player(id: int, report: bool) -> void:
	_send({"t": "report" if report else "hide", "id": id})


func ask_friend(id: int) -> void:
	_send({"t": "friend", "id": id})


func visit(id: int) -> void:
	_send({"t": "visit", "id": id})


func unhide_all() -> void:
	_send({"t": "unhide"})


## The id of the player under a tap, or 0.
func person_at(from: Vector3, direction: Vector3) -> int:
	for id: int in _people:
		var middle: Vector3 = _people[id].position + Vector3(0, 0.9, 0)
		if Geometry3D.get_closest_point_to_segment(middle, from, from + direction * 80.0).distance_to(middle) < 0.6:
			return id
	return 0


func title_of(id: int) -> String:
	return _people[id].get_meta("title") if _people.has(id) else ""


func name_of(id: int) -> String:
	return _people[id].get_meta("player_name") if _people.has(id) else ""


func _process(delta: float) -> void:
	if not _wanted:
		return
	if _socket == null:
		_retry_in -= delta
		if _retry_in <= 0.0:
			_connect_socket()
		return
	_socket.poll()
	match _socket.get_ready_state():
		WebSocketPeer.STATE_CONNECTING:
			_connecting += delta
			if _connecting > QUIET_SECONDS:
				_drop()
		WebSocketPeer.STATE_OPEN:
			while _socket and _socket.get_available_packet_count() > 0:
				var message: Variant = JSON.parse_string(_socket.get_packet().get_string_from_utf8())
				if message is Dictionary:
					_receive(message)
			_send_in -= delta
			if _me != 0 and _out and (_people.size() > 0 or not _at in ["home", "visit"]) and _send_in <= 0.0 and _sent.distance_to(player.position) > 0.02:
				_send_place()
		WebSocketPeer.STATE_CLOSED:
			var code := _socket.get_close_code()
			_drop()
			if code == ELSEWHERE and _at != "home":  # at home it asks again later
				_wanted = false
				taken_over.emit()
			elif code == SIGNED_OUT:
				_wanted = false
				signed_out.emit()


func _send_place() -> void:
	if _me != 0 and _sent.distance_to(player.position) > 0.02:
		_send_in = SEND_SECONDS
		_sent = player.position
		_send({"t": "move", "x": snappedf(_sent.x, 0.01), "z": snappedf(_sent.z, 0.01)})


func _connect_socket() -> void:
	_socket = WebSocketPeer.new()
	if OS.has_feature("web"):
		_socket.supported_protocols = PackedStringArray(["llama", _token])  # browsers allow no headers here
	else:
		_socket.handshake_headers = PackedStringArray(["Authorization: Bearer " + _token])
	_socket.inbound_buffer_size = 256 * 1024  # a full farm must fit in one message
	_connecting = 0.0
	if _socket.connect_to_url(_url) != OK:
		_drop()


## Forgets the connection and everyone in it. Tries again later while still in town.
func _drop() -> void:
	_socket = null
	_me = 0
	_out = _at != "home"  # as the server begins a new connection
	_clear()
	_retry_in = _retry_wait
	_retry_wait = minf(_retry_wait * 2.0, 15.0)
	changed.emit(0)


func _clear() -> void:
	for id: int in _people.keys():
		_remove(id)


func _send(message: Dictionary) -> void:
	if _socket and _socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_socket.send_text(JSON.stringify(message))


func _receive(message: Dictionary) -> void:
	match message["t"]:
		"welcome":
			_me = int(message["you"])
			hidden = int(message["hidden"])
			_retry_wait = 1.0
			_sent = Vector3.INF
			_clear()
			for person: Dictionary in message["people"]:
				_add(person)
			be_out.call_deferred(_wants_out)
		"join":
			_add(message["person"])
			_sent = Vector3.INF  # they do not know yet where this player stands
			if _at in ["home", "visit"]:
				came.emit(message["person"]["name"], message["person"].get("home", false))
		"leave":
			_remove(int(message["id"]))
		"moves":
			for move: Array in message["list"]:
				_move(int(move[0]), Vector3(move[1], 0, move[2]))
			return
		"ride":
			if _people.has(int(message["id"])):
				_mount(_people[int(message["id"])], message["ride"])
			return
		"emote":
			if _people.has(int(message["id"])):
				var mover: Avatar = _people[int(message["id"])]
				if mover.is_walking():
					mover.arrived.connect(mover.emote.bind(message["what"]), CONNECT_ONE_SHOT)  # first the last steps
				else:
					mover.emote(message["what"])
			return
		"pet":
			if _people.has(int(message["id"])):
				_bring(int(message["id"]), message["pet"])
			return
		"friend":
			friend_answered.emit(message["status"])
			return
		"requests":
			requests_changed.emit(int(message["count"]))
			return
		"gifts":
			gift_arrived.emit(int(message["count"]))
			return
		"field":
			field_changed.emit(message)
			return
		"farm":
			farm_received.emit(message["farm"])
			return
		"farm_now":
			farm_changed.emit(message["farm"])
			return
		"changed":
			helped_here.emit()
			return
		"invited":
			invited.emit(message["name"], int(message["friend"]))
			return
		"invite":
			invite_answered.emit(message["status"], message.get("name", ""))
			return
		"party":
			party_began.emit(message)
			return
		"hop":
			party_hopped.emit(message["list"])
			return
		"caught":
			party_caught.emit(int(message["n"]), message["name"], int(message["id"]) == _me)
			return
		"party_over":
			party_ended.emit(message)
			return
		"party_no":
			party_refused.emit(message["why"])
			return
		"quests":
			quests_changed.emit(message["finished"])
			return
		"chat":
			var writer := int(message["id"])
			wrote.emit(message, null if not _out else player if message["mine"] else _people.get(writer))
			return
		"chat_no":
			chat_refused.emit(message["why"])
			return
		"say":
			var line: Dictionary = greetings.get(message["what"], {})
			var id := int(message["id"])
			var speaker: Avatar = player if id == _me else _people.get(id)
			if speaker and not line.is_empty():
				speaker.say(line["text"])
				speaker.emote(line["move"])
				if id == _me:
					said.emit(message["what"])
			return
	changed.emit(_people.size() + 1)


func _add(info: Dictionary) -> void:
	var id := int(info["id"])
	_remove(id)
	var person := Avatar.new()
	person.dress(info["avatar"])
	person.tag(info["name"], info["title"])
	person.set_meta("title", info["title"])
	person.show_tag(names_shown)
	person.set_meta("player_name", info["name"])
	person.position = Vector3(info["x"], 0, info["z"])
	_mount(person, info["ride"])
	add_child(person)
	if info["stays"]:
		person.emote(info["stays"])
	_people[id] = person
	_bring(id, info["pet"])


## The dog or cat that walks with someone, or null.
func _bring(id: int, info: Variant) -> void:
	if _pets.has(id):
		_pets[id].queue_free()
		_pets.erase(id)
	if info == null:
		return
	var pet := Critter.new()
	pet.kind = info["kind"]
	pet.coat = info["coat"]
	pet.info = info
	pet.quiet = true
	pet.player = player
	pet.follow = _people[id]
	pet.heel = Herd.HEEL
	pet.position = _people[id].position + Herd.HEEL
	add_child(pet)
	pet.refresh(Time.get_unix_time_from_system() * 1000.0, "")
	_pets[id] = pet


func _mount(person: Avatar, vehicle: Variant) -> void:
	if vehicle == null:
		person.ride("")
	else:
		person.ride(vehicle["kind"], vehicle["color"])


func _remove(id: int) -> void:
	if _people.has(id):
		_bring(id, null)
		_people[id].queue_free()
		_people.erase(id)


## Walks there in about the time until the next message, so steps join up smoothly.
func _move(id: int, to: Vector3) -> void:
	var person: Avatar = _people.get(id)
	if person == null:
		return
	var gap := Vector2(person.position.x, person.position.z).distance_to(Vector2(to.x, to.z))
	if gap > 8.0:
		person.walk(PackedVector3Array())
		person.position = to
	else:
		person.speed = clampf(gap / (SEND_SECONDS * 1.25), 2.0, 14.0)
		person.walk(PackedVector3Array([to]))
