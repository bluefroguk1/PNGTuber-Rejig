extends Node

## Turns Twitch events (channel points, bits, subs, follows, raids) into
## remote control commands. Signs in with Twitch's device code flow, which needs
## only a Client ID, then listens on an EventSub WebSocket.

signal changed

const SCOPES := "channel:read:redemptions bits:read channel:read:subscriptions moderator:read:followers"
const TOKEN_FILE := "user://twitch.dat"
## The remote control never gives this id to a client, so replies go nowhere.
const NO_PEER := 1

# Variables so that the tests can point them at a stand-in.
var auth_url := "https://id.twitch.tv/oauth2"
var api_url := "https://api.twitch.tv/helix"
var events_url := "wss://eventsub.wss.twitch.tv/ws"

var status := "TR_TWITCH_OFF"
var user_code := ""

var _socket: WebSocketPeer
var _old_socket: WebSocketPeer
var _tokens := {}
var _user := {}
var _seen: Array[String] = []
var _silence := 0.0
var _keepalive := 30.0
## Raised by every connect and disconnect, so that stale waits give up.
var _attempt := 0
## Set when Twitch could not be reached, as opposed to saying no.
var _unreachable := false


func _ready() -> void:
	set_process(false)
	if Settings.theme_settings.twitch_auto_connect and FileAccess.file_exists(TOKEN_FILE):
		connect_to_twitch(false)


func is_active() -> bool:
	return _socket != null or status == "TR_TWITCH_SIGN_IN" or status == "TR_TWITCH_CONNECTING"


func _set_status(text: String) -> void:
	status = text
	changed.emit()


## Only a press of the Connect button may open the browser to sign in.
func connect_to_twitch(interactive: bool = true) -> void:
	disconnect_from_twitch()
	var attempt := _attempt
	var client_id: String = Settings.theme_settings.twitch_client_id
	if client_id.is_empty():
		_set_status("TR_TWITCH_NEEDS_ID")
		return
	_set_status("TR_TWITCH_CONNECTING")
	_unreachable = false
	_tokens = _load_tokens()
	var signed_in := await _validate()
	if attempt != _attempt:
		return
	if not signed_in:
		signed_in = await _refresh() and await _validate()
	if attempt != _attempt:
		return
	if not signed_in and interactive:
		signed_in = await _sign_in(attempt) and await _validate()
	if attempt != _attempt:
		return
	if not signed_in:
		if _unreachable and not interactive:
			_reconnect()
		else:
			_set_status("TR_TWITCH_FAILED")
		return
	_open_events(events_url)


func disconnect_from_twitch() -> void:
	_attempt += 1
	for socket in [_socket, _old_socket]:
		if socket:
			socket.close()
	_socket = null
	_old_socket = null
	user_code = ""
	set_process(false)
	_set_status("TR_TWITCH_OFF")


## Forgets the sign-in as well.
func sign_out() -> void:
	disconnect_from_twitch()
	_tokens = {}
	DirAccess.remove_absolute(TOKEN_FILE)


# --- signing in ------------------------------------------------------------

func _http(url: String, headers: PackedStringArray, method: int = HTTPClient.METHOD_GET, body: String = "") -> Array:
	var request := HTTPRequest.new()
	request.timeout = 15.0
	add_child(request)
	if request.request(url, headers, method, body) != OK:
		request.queue_free()
		_unreachable = true
		return [0, {}]
	var result: Array = await request.request_completed
	request.queue_free()
	if result[1] == 0 or result[1] >= 500:
		_unreachable = true
	var data = JSON.parse_string(result[3].get_string_from_utf8())
	return [result[1], data if data is Dictionary else {}]


func _post_form(url: String, fields: Dictionary) -> Array:
	var pairs := PackedStringArray()
	for key in fields:
		pairs.append("%s=%s" % [key, str(fields[key]).uri_encode()])
	return await _http(url, ["Content-Type: application/x-www-form-urlencoded"], HTTPClient.METHOD_POST, "&".join(pairs))


func _sign_in(attempt: int) -> bool:
	var client_id: String = Settings.theme_settings.twitch_client_id
	var device := await _post_form(auth_url + "/device", {client_id = client_id, scopes = SCOPES})
	if device[0] != 200 or attempt != _attempt:
		return false
	user_code = str(device[1].user_code)
	_set_status("TR_TWITCH_SIGN_IN")
	var address := str(device[1].verification_uri)
	# Only ever hand Twitch's own page to the browser.
	if address.begins_with("https://www.twitch.tv/"):
		OS.shell_open(address)
	var waited := 0.0
	var interval := maxf(float(device[1].get("interval", 5)), 0.1)
	while waited < float(device[1].get("expires_in", 600)):
		await get_tree().create_timer(interval).timeout
		waited += interval
		if attempt != _attempt:
			return false
		var token := await _post_form(auth_url + "/token", {client_id = client_id, scopes = SCOPES,
				device_code = device[1].device_code, grant_type = "urn:ietf:params:oauth:grant-type:device_code"})
		if token[0] == 200:
			_save_tokens(token[1])
			user_code = ""
			return true
		if str(token[1].get("message", "")) != "authorization_pending":
			return false
	return false


func _validate() -> bool:
	if not _tokens.has("access_token"):
		return false
	var result := await _http(auth_url + "/validate", ["Authorization: OAuth " + str(_tokens.access_token)])
	if result[0] != 200:
		return false
	_user = result[1]
	return true


func _refresh() -> bool:
	if not _tokens.has("refresh_token"):
		return false
	var result := await _post_form(auth_url + "/token", {client_id = Settings.theme_settings.twitch_client_id,
			grant_type = "refresh_token", refresh_token = _tokens.refresh_token})
	if result[0] != 200:
		return false
	# Each refresh token works once, so the new one is saved at once.
	_save_tokens(result[1])
	return true


# Kept out of the preferences file, which people share when reporting bugs.
func _load_tokens() -> Dictionary:
	var file := FileAccess.open(TOKEN_FILE, FileAccess.READ)
	if file == null:
		return {}
	var data = file.get_var()
	return data if data is Dictionary else {}


func _save_tokens(data: Dictionary) -> void:
	_tokens = {access_token = data.get("access_token", ""), refresh_token = data.get("refresh_token", "")}
	var file := FileAccess.open(TOKEN_FILE, FileAccess.WRITE)
	if file:
		file.store_var(_tokens)


# --- events ----------------------------------------------------------------

func _open_events(url: String) -> void:
	_socket = WebSocketPeer.new()
	_silence = 0.0
	_keepalive = 30.0
	if _socket.connect_to_url(url) != OK:
		_socket = null
		_set_status("TR_TWITCH_FAILED")
		return
	set_process(true)


func _process(delta: float) -> void:
	if _socket == null:
		return
	_silence += delta
	for socket in [_old_socket, _socket]:
		if socket == null:
			continue
		socket.poll()
		while socket.get_available_packet_count() > 0:
			_silence = 0.0
			var message = JSON.parse_string(socket.get_packet().get_string_from_utf8())
			if message is Dictionary:
				handle_message(message)
	if _socket and (_socket.get_ready_state() == WebSocketPeer.STATE_CLOSED or _silence > _keepalive + 5.0):
		_reconnect()


func _reconnect() -> void:
	disconnect_from_twitch()
	var attempt := _attempt
	_set_status("TR_TWITCH_CONNECTING")
	await get_tree().create_timer(5.0).timeout
	if attempt == _attempt:
		connect_to_twitch(false)


func handle_message(message: Dictionary) -> void:
	var metadata: Dictionary = message.get("metadata", {})
	var payload: Dictionary = message.get("payload", {})
	match str(metadata.get("message_type", "")):
		"session_welcome":
			_keepalive = float(payload.session.get("keepalive_timeout_seconds", 10))
			if _old_socket:
				# Twitch moved us: the subscriptions came along.
				_old_socket.close()
				_old_socket = null
				_set_status("TR_TWITCH_ON")
			else:
				_subscribe(str(payload.session.id))
		"session_reconnect":
			_old_socket = _socket
			_open_events(str(payload.session.reconnect_url))
		"notification":
			# Twitch may send the same message twice.
			var id := str(metadata.get("message_id", ""))
			if id in _seen:
				return
			_seen.append(id)
			if _seen.size() > 100:
				_seen.pop_front()
			run_rules(str(metadata.get("subscription_type", "")), payload.get("event", {}))


func _subscribe(session: String) -> void:
	var attempt := _attempt
	var me := str(_user.get("user_id", ""))
	var headers := PackedStringArray(["Authorization: Bearer " + str(_tokens.access_token),
			"Client-Id: " + str(Settings.theme_settings.twitch_client_id), "Content-Type: application/json"])
	var wanted := [
		["channel.channel_points_custom_reward_redemption.add", "1", {broadcaster_user_id = me}],
		["channel.cheer", "1", {broadcaster_user_id = me}],
		["channel.subscribe", "1", {broadcaster_user_id = me}],
		["channel.subscription.message", "1", {broadcaster_user_id = me}],
		["channel.follow", "2", {broadcaster_user_id = me, moderator_user_id = me}],
		["channel.raid", "1", {to_broadcaster_user_id = me}],
	]
	var accepted := 0
	for item in wanted:
		var body := JSON.stringify({type = item[0], version = item[1], condition = item[2],
				transport = {method = "websocket", session_id = session}})
		var result := await _http(api_url + "/eventsub/subscriptions", headers, HTTPClient.METHOD_POST, body)
		if attempt != _attempt:
			return
		if result[0] == 202:
			accepted += 1
		else:
			# Channel points and bits need an Affiliate or Partner channel.
			push_warning("Twitch: %s refused: %s" % [item[0], result[1].get("message", result[0])])
	if accepted > 0:
		_set_status("TR_TWITCH_ON")
	else:
		# Twitch drops an unused connection, which would only start a retry loop.
		disconnect_from_twitch()
		_set_status("TR_TWITCH_FAILED")


# --- rules -----------------------------------------------------------------

## Whether a rule {event, match, ...} applies to this Twitch event.
static func matches(rule: Dictionary, type: String, event: Dictionary) -> bool:
	var want := str(rule.get("match", "")).strip_edges()
	match str(rule.get("event", "")):
		"redeem":
			return type == "channel.channel_points_custom_reward_redemption.add" \
					and (want.is_empty() or want.nocasecmp_to(str(event.get("reward", {}).get("title", ""))) == 0)
		"bits":
			return type == "channel.cheer" and int(event.get("bits", 0)) >= want.to_int()
		"sub":
			return type == "channel.subscribe" or type == "channel.subscription.message"
		"follow":
			return type == "channel.follow"
		"raid":
			return type == "channel.raid" and int(event.get("viewers", 0)) >= want.to_int()
	return false


## The remote control command a rule stands for.
static func command(rule: Dictionary) -> Dictionary:
	var target := str(rule.get("target", "")).strip_edges()
	match str(rule.get("action", "")):
		"state":
			return {event = "state", state_name = target}
		"toggle":
			return {event = "toggle_sprite", sprite_name = target}
		"show":
			return {event = "show_sprite", sprite_name = target}
		"hide":
			return {event = "hide_sprite", sprite_name = target}
		"throw":
			var amount := maxi(int(rule.get("amount", 1)), 1)
			if target.is_empty():
				return {event = "throw_random", amount = amount}
			return {event = "throw_item", item_name = target, amount = amount}
	return {}


func run_rules(type: String, event: Dictionary) -> void:
	for rule in Settings.theme_settings.twitch_rules:
		if matches(rule, type, event):
			run_rule(rule)


func run_rule(rule: Dictionary) -> void:
	var message := command(rule)
	if not message.is_empty():
		WebsocketHandler._on_message(NO_PEER, JSON.stringify(message))
