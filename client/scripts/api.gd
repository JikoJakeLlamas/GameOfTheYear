class_name Api
extends Node
## Talks to the game server. Actions carry a requestId, so resending one after a lost reply is safe.

signal retrying

const ATTEMPTS := 3
const TIMEOUT := 5.0

var base_url: String
var token := ""
var _session_path: String


func setup(url: String, session_name: String) -> void:
	base_url = url
	_session_path = "user://%s.token" % session_name
	if FileAccess.file_exists(_session_path):
		token = FileAccess.get_file_as_string(_session_path).strip_edges()


func fetch_catalog() -> Dictionary:
	return await _send(HTTPClient.METHOD_GET, "/v1/catalog")


func fetch_state() -> Dictionary:
	return await _send(HTTPClient.METHOD_GET, "/v1/state")


func fetch_auth_config() -> Dictionary:
	return await _send(HTTPClient.METHOD_GET, "/v1/auth/config")


func ping() -> Dictionary:
	return await _send(HTTPClient.METHOD_POST, "/v1/ping", {}, 1)


## path is empty for the list, or /add, /accept, /remove or /farm with a body.
func friends(path := "", body := {}) -> Dictionary:
	return await _send(HTTPClient.METHOD_GET if path.is_empty() else HTTPClient.METHOD_POST, "/v1/friends" + path, body)


func bazaar(item: String) -> Dictionary:
	return await _send(HTTPClient.METHOD_GET, "/v1/bazaar?item=" + item.uri_encode())


func barangay() -> Dictionary:
	return await _send(HTTPClient.METHOD_GET, "/v1/barangay")


## The Animal Show of this week, and the winners of the last one.
func animal_show(page: int) -> Dictionary:
	return await _send(HTTPClient.METHOD_GET, "/v1/show?page=%d" % page)


## board is "farming", "pretty" or "show", who is "friends" or "everyone".
func ranks(board: String, who: String) -> Dictionary:
	return await _send(HTTPClient.METHOD_GET, "/v1/ranks?board=%s&who=%s" % [board, who])


func ranked_farm(key: String) -> Dictionary:
	return await _send(HTTPClient.METHOD_POST, "/v1/ranks/farm", {"key": key})


## The mailbox, the latest gifts sent, and which friends can get one today.
func post_office() -> Dictionary:
	return await _send(HTTPClient.METHOD_GET, "/v1/post")


## The profile picture from Facebook, or null when there is none.
func picture() -> Texture2D:
	var reply := await _send(HTTPClient.METHOD_GET, "/v1/picture")
	if not reply["ok"] or reply["data"]["picture"] == null:
		return null
	var bytes := Marshalls.base64_to_raw(reply["data"]["picture"])
	var image := Image.new()
	if bytes.size() < 4 or (image.load_png_from_buffer(bytes) if bytes[0] == 0x89 else image.load_jpg_from_buffer(bytes)) != OK:
		return null
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## LlamaCash: how much there is, and whether more can be bought.
func cash() -> Dictionary:
	return await _send(HTTPClient.METHOD_GET, "/v1/cash")


## Starts a payment and gets the address of the page for it. The payment company can take a moment, so this waits longer and is sent once.
func top_up(pesos: int) -> Dictionary:
	return await _send(HTTPClient.METHOD_POST, "/v1/cash/topup", {"pesos": pesos}, 1, 15.0)


## Whether a payment arrived.
func check_cash() -> Dictionary:
	return await _send(HTTPClient.METHOD_POST, "/v1/cash/check", {}, 1, 30.0)


## path is email, facebook, verify, signout or delete.
func auth(path: String, body := {}) -> Dictionary:
	if not _ensure_token():
		return {"ok": false, "error": "cannot_save"}
	return await _send(HTTPClient.METHOD_POST, "/v1/auth/" + path, body)


func forget_login() -> void:
	token = ""
	DirAccess.remove_absolute(_session_path)


func register(profile: Dictionary) -> Dictionary:
	if not _ensure_token():
		return {"ok": false, "error": "cannot_save"}
	return await _send(HTTPClient.METHOD_POST, "/v1/register", profile)


## Saved before sending: if the reply is lost, the same token finds the same player.
func _ensure_token() -> bool:
	if token.is_empty():
		token = Crypto.new().generate_random_bytes(32).hex_encode()
		var file := FileAccess.open(_session_path, FileAccess.WRITE)
		if file == null:
			token = ""
			return false
		file.store_string(token)
		file.close()
	return true


func act(action: String, params: Dictionary) -> Dictionary:
	var body := params.duplicate()
	body["requestId"] = Crypto.new().generate_random_bytes(16).hex_encode()
	return await _send(HTTPClient.METHOD_POST, "/v1/actions/" + action, body)


## Returns {ok = true, data} or {ok = false, error}.
func _send(method: HTTPClient.Method, path: String, body: Dictionary = {}, attempts := ATTEMPTS, patience := TIMEOUT) -> Dictionary:
	var headers := PackedStringArray(["Content-Type: application/json"])
	if not token.is_empty():
		headers.append("Authorization: Bearer " + token)
	var payload := JSON.stringify(body) if method == HTTPClient.METHOD_POST else ""
	# Reads are tried once: the offline screen has its own retry button.
	for attempt in (attempts if method == HTTPClient.METHOD_POST else 1):
		if attempt > 0:
			retrying.emit()
			await get_tree().create_timer(0.5 * attempt).timeout
		var http := HTTPRequest.new()
		http.timeout = maxf(patience, TIMEOUT * (3.0 if OS.has_feature("web") else 1.0))  # a browser can be busy for a while
		add_child(http)
		var reply: Array = [HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray()]
		if http.request(base_url + path, headers, method, payload) == OK:
			reply = await http.request_completed
		http.queue_free()
		if reply[0] != HTTPRequest.RESULT_SUCCESS or reply[1] >= 500 or reply[1] == 429:
			continue
		var data: Variant = JSON.parse_string((reply[3] as PackedByteArray).get_string_from_utf8())
		if not data is Dictionary:
			return {"ok": false, "error": "bad_reply"}
		if reply[1] == 200:
			return {"ok": true, "data": data}
		return {"ok": false, "error": data.get("error", "unknown"), "reason": str(data.get("reason", ""))}
	return {"ok": false, "error": "offline"}
