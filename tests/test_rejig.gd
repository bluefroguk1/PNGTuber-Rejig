extends Node

## What Rejig 1.5 adds: the remote control gate and commands, the face tracking
## tab and preview, and keeping settings from the old app name.
##
## Writes settings, so run it like test_app.gd:
##   HOME=<empty folder> godot --headless --path <copy> res://tests/test_rejig.tscn
## The process exits with code 1 when any check fails.

const PORT := 19322

var failures := 0


func _ready() -> void:
	await get_tree().create_timer(1.0).timeout
	test_gate_filter()
	await test_remote_control()
	test_face_tracking_tab()
	test_tracker_packet()
	test_startup_options()
	test_update_message()
	test_recent_files()
	test_no_save_before_load()
	test_update_download()
	test_preview_transparency()
	test_old_settings_are_kept()
	await test_unsaved_changes()
	test_remote_asset_switch()
	print("%d check(s) failed" % failures if failures else "All checks passed")
	get_tree().quit(1 if failures else 0)


func check(condition: bool, description: String, detail: Variant = "") -> void:
	if condition:
		print("  ok   ", description)
	else:
		failures += 1
		printerr("  FAIL ", description, " ", detail)


func test_update_message() -> void:
	var update := preload("res://Scripts/UI/TopPanel/update_check.gd")
	var sha := "c4c8b7db11223344"
	check(update.message("v1.4-12-gc4c8b7d\n", sha) == "You have the latest build.", "same commit is up to date")
	check(update.message("c4c8b7d", sha) == "You have the latest build.", "a bare hash works too")
	check(update.message("v1.4-11-g18ef7a7", sha) == "A different build is available.", "another commit is offered")
	check(update.message("", sha).begins_with("This copy has no version"), "no version file is said so")
	check(update.message("c4c8b7d", "") == "Could not check for updates.", "no answer is said so")


func test_preview_transparency() -> void:
	var before: int = Global.mode
	Global.mode = 0
	CommandLine.transparent = true
	Global.mode = 1
	check(get_viewport().transparent_bg, "a preview launch has a transparent background")
	Global.mode = 0
	check(not get_viewport().transparent_bg, "the editor stays opaque")
	CommandLine.transparent = false
	Global.mode = before


func test_update_download() -> void:
	var update := preload("res://Scripts/UI/TopPanel/update_check.gd")
	var url := "https://github.com/bluefroguk1/PNGTuber-Rejig/releases/download/nightly/PNGTuber-Rejig-setup.exe"
	var item := {name = "PNGTuber-Rejig-setup.exe", browser_download_url = url, digest = "sha256:ab12"}
	check(update.setup_asset({assets = [item]}) == {url = url, sha256 = "ab12"}, "the installer and its checksum are found")
	item.digest = null
	check(update.setup_asset({assets = [item]}).is_empty(), "no checksum, no automatic update")
	item.digest = "sha256:ab12"
	item.browser_download_url = "https://example.test/PNGTuber-Rejig-setup.exe"
	check(update.setup_asset({assets = [item]}).is_empty(), "nor from anywhere else")
	var path := OS.get_user_data_dir().path_join("checksum_test")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("abc")
	file.close()
	check(update.matches(path, "BA7816BF8F01CFEA414140DE5DAE2223B00361A396177A9CB410FF61F20015AD"), "a good download matches")
	check(not update.matches(path, "ab12"), "a changed one does not")
	DirAccess.remove_absolute(path)
	check(not update.is_installed(OS.get_user_data_dir()), "a copy with no uninstaller is not updated in place")


func test_recent_files() -> void:
	var before: Array = Settings.theme_settings.recent_files
	Settings.theme_settings.recent_files = []
	for i in 12:
		Settings.add_recent("C:\\puppets\\%d.pngRemix" % i)
	Settings.add_recent("C:/puppets/5.pngRemix")
	Settings.add_recent("res://demo.pngRemix")
	Settings.add_recent(Settings.autosave_location + "/auto.pngRemix")
	var recent: Array = Settings.theme_settings.recent_files
	check(recent.size() == 10 and recent[0] == "C:/puppets/5.pngRemix" and recent[1] == "C:/puppets/11.pngRemix",
			"ten recent files, newest first", recent)
	check(recent.count("C:/puppets/5.pngRemix") == 1, "reopening a file moves it up instead of listing it twice")
	var files: PopupMenu = get_tree().root.find_children("FilesButton", "MenuButton", true, false)[0].get_popup()
	check(files.get_item_text(2) == "Open Recent" and files.get_item_text(1) == "TR_OPEN", "the menu sits under Open")
	check(files.get_item_submenu_node(files.get_item_index(14)) != null, "Import still has its submenu")
	Settings.theme_settings.recent_files = before


func test_remote_asset_switch() -> void:
	var sprite = get_tree().get_nodes_in_group("Sprites")[0]
	var id: String = str(int(sprite.sprite_id))
	var switch: Node = sprite.get_node("%Sprite2D")
	sprite.is_asset = true
	sprite.sprite_data.visible = true
	sprite.save_state(Global.current_state)
	switch.visible = false
	sprite.was_active_before = false
	var reply: Dictionary = WebsocketHandler.toggle_sprite_by_identifier(id)
	check(reply.visible and switch.visible and sprite.was_active_before, "one toggle shows a hidden asset")
	WebsocketHandler.toggle_sprite_by_identifier(id)
	check(not switch.visible and sprite.get_value("visible"), "the next hides it, without touching the state")
	WebsocketHandler.show_sprite_by_identifier(id)
	check(switch.visible, "show works too")
	WebsocketHandler.hide_sprite_by_identifier(id)
	check(not switch.visible and sprite.get_value("visible"), "and hide")
	sprite.is_asset = false
	switch.visible = true
	WebsocketHandler.toggle_sprite_by_identifier(id)
	check(not sprite.get_value("visible"), "an ordinary layer still toggles its state")
	WebsocketHandler.toggle_sprite_by_identifier(id)


func test_no_save_before_load() -> void:
	Settings.save()
	var saved: PackedByteArray = FileAccess.get_file_as_bytes(Settings.save_location)
	var before: float = Settings.theme_settings.osf_mouth_strength
	Settings.loaded = false
	Settings.theme_settings.osf_mouth_strength = before + 1.0
	Settings.save()
	check(FileAccess.get_file_as_bytes(Settings.save_location) == saved, "nothing is saved before the settings are read")
	Settings.theme_settings.osf_mouth_strength = before
	Settings.loaded = true


func test_gate_filter() -> void:
	var gate := preload("res://Main/Scripts/websocket_gate.gd")
	var plain := "GET / HTTP/1.1\r\nHost: 127.0.0.1\r\n\r\n"
	var web := "GET / HTTP/1.1\r\nHost: 127.0.0.1\r\noRiGiN: https://example.test\r\n\r\n"
	check(gate.filter_request(plain, "key", false).begins_with("GET /key HTTP/1.1\r\n"), "a program is let through")
	check(gate.filter_request(web, "key", false).is_empty(), "a web page is refused")
	check(not gate.filter_request(web, "key", true).is_empty(), "a web page is let through when allowed")
	check(gate.filter_request("POST / HTTP/1.1\r\n\r\n", "key", false).is_empty(), "anything but GET is refused")


func client(url: String, headers := PackedStringArray()) -> WebSocketPeer:
	var peer := WebSocketPeer.new()
	peer.handshake_headers = headers
	peer.connect_to_url(url)
	for i in 120:
		peer.poll()
		if peer.get_ready_state() != WebSocketPeer.STATE_CONNECTING:
			break
		await get_tree().process_frame
	return peer


## The next reply, or an empty dictionary when none arrives.
func reply(peer: WebSocketPeer) -> Dictionary:
	for i in 120:
		peer.poll()
		if peer.get_available_packet_count() > 0:
			return JSON.parse_string(peer.get_packet().get_string_from_utf8())
		await get_tree().process_frame
	return {}


func ask(peer: WebSocketPeer, message: Dictionary) -> Dictionary:
	peer.send_text(JSON.stringify(message))
	return await reply(peer)


func test_remote_control() -> void:
	Settings.theme_settings.websocket_allow_web = false
	WebsocketHandler.port = PORT
	WebsocketHandler.start_websocket_server()
	var url := "ws://127.0.0.1:%d" % PORT

	var app: WebSocketPeer = await client(url)
	check(app.get_ready_state() == WebSocketPeer.STATE_OPEN, "a program connects")
	check((await ask(app, {event = "ping"})).get("event") == "pong", "and is answered")

	var page: WebSocketPeer = await client(url, ["Origin: https://example.test"])
	check(page.get_ready_state() != WebSocketPeer.STATE_OPEN, "a web page cannot connect", page.get_ready_state())

	var sneak: WebSocketPeer = await client("ws://127.0.0.1:%d" % WebsocketHandler.tcp_server.get_local_port())
	if sneak.get_ready_state() == WebSocketPeer.STATE_OPEN:
		check((await ask(sneak, {event = "ping"})).is_empty(), "the private port ignores callers that skip the gate")
	else:
		check(true, "the private port ignores callers that skip the gate")

	var status: Dictionary = await ask(app, {event = "subscribe_status"})
	check(status.get("event") == "status" and status.get("mic_muted") == false, "status can be followed", status)
	await reply(app)  # the first published copy
	app.send_text(JSON.stringify({event = "mute_mic", muted = true}))
	var seen := {}
	for i in 2:
		var message: Dictionary = await reply(app)
		seen[message.get("event")] = message.get("mic_muted")
	check(seen.get("mute_mic") == true and seen.get("status") == true, "muting is reported to followers", seen)
	await ask(app, {event = "mute_mic", muted = false})
	check(not GlobalMicAudio.muted, "the microphone can be turned back on")

	Settings.theme_settings.osf_path = ""
	var tracking: Dictionary = {}
	app.send_text(JSON.stringify({event = "tracking", action = "start"}))
	for i in 3:
		var message: Dictionary = await reply(app)
		if message.get("event") == "tracking":
			tracking = message
			break
	check(tracking.get("result") == "failed", "starting tracking without a tracker says so", tracking)
	for event in ["toggle_sprite", "toggle_group"]:
		app.send_text(JSON.stringify({event = event, sprite_name = "no such layer", group_name = "no such layer"}))
		var answer: Dictionary = {}
		for i in 3:
			var message: Dictionary = await reply(app)
			if message.get("event") == event:
				answer = message
				break
		check(answer.get("result") == "failed", "%s on a missing name says so" % event, answer)
	app.close()
	WebsocketHandler.stop()


## A packet laid out as facetracker.py writes it.
func test_tracker_packet() -> void:
	var spb := StreamPeerBuffer.new()
	spb.put_double(1.0)
	spb.put_32(0)
	for value in [640.0, 480.0, 0.9, 0.8]:
		spb.put_float(value)
	spb.put_u8(1)
	# Fit error, quaternion, Euler angles, translation.
	for value in [0.1, 0.0, 0.0, 0.0, 1.0, 11.0, 12.0, 13.0, 1.0, 2.0, 3.0]:
		spb.put_float(value)
	for i in 68:
		spb.put_float(1.0)
	for i in 68:
		spb.put_float(100.0 + i)
		spb.put_float(200.0 + i)
	for i in 70 * 3:
		spb.put_float(0.5)
	for i in 14:
		spb.put_float(float(i))
	var pkg := OpenSeeFaceBackend.new().parse_packet(spb.data_array, null)
	check(pkg.points[0] == Vector2(100, 200) and pkg.points[67] == Vector2(167, 267), "face points are read in step", pkg.points[0])
	check(pkg.features.MouthOpen == 12.0 and pkg.features.MouthWide == 13.0, "the mouth reads the mouth values", pkg.features)


func test_startup_options() -> void:
	var parse := CommandLine.parse
	var plain: Dictionary = parse.call(PackedStringArray(["--headless"]))
	check(plain.model == "" and not plain.preview and not plain.minimized, "no options by default", plain)
	var all: Dictionary = parse.call(PackedStringArray(["--model=C:\\My Puppets\\a.pngRemix", "--preview", "--minimised"]))
	check(all.model == "C:/My Puppets/a.pngRemix" and all.preview and all.minimized, "all three options", all)
	check(parse.call(PackedStringArray(["--model", "b.pngRemix"])).model == "b.pngRemix", "a separate path works too")


func test_face_tracking_tab() -> void:
	var tabs := get_tree().root.find_children("FaceTracking", "VBoxContainer", true, false)
	check(tabs.size() == 1, "there is a face tracking tab", tabs.size())
	var preview := preload("res://Scripts/UI/StreamUI/face_preview.gd")
	var frame: Rect2 = preview.frame_rect(Vector2(640, 360), Vector2(320, 400))
	check(frame == Rect2(0, 110, 320, 180), "the preview keeps the camera's shape", frame)
	var left: Vector2 = preview.to_preview(Vector2.ZERO, Vector2(640, 360), frame)
	check(left == Vector2(320, 110), "the preview is a mirror image", left)


func test_old_settings_are_kept() -> void:
	var root := OS.get_user_data_dir().path_join("adopt_test")
	var old_dir := root.path_join("old")
	var new_dir := root.path_join("new")
	DirAccess.make_dir_recursive_absolute(old_dir)
	DirAccess.make_dir_recursive_absolute(new_dir)
	var write := func(path: String, text: String): FileAccess.open(path, FileAccess.WRITE).store_string(text)
	write.call(old_dir.path_join("Preferences.pRDat"), "old")
	Settings.adopt_old_settings(new_dir, old_dir)
	check(FileAccess.get_file_as_string(new_dir.path_join("Preferences.pRDat")) == "old", "old settings are copied over")
	write.call(old_dir.path_join("Preferences.pRDat"), "changed")
	Settings.adopt_old_settings(new_dir, old_dir)
	check(FileAccess.get_file_as_string(new_dir.path_join("Preferences.pRDat")) == "old", "but only the first time")
	for dir in [old_dir, new_dir]:
		DirAccess.remove_absolute(dir.path_join("Preferences.pRDat"))
		DirAccess.remove_absolute(dir)
	DirAccess.remove_absolute(root)


func test_unsaved_changes() -> void:
	var demo := "res://tests/fixtures/model.pngRemix"
	SaveAndLoad.load_file(demo)
	await get_tree().create_timer(2.5).timeout
	check(not SaveAndLoad.is_dirty(), "a model just opened has nothing to save")
	for id in [1, 0]:
		Global.current_state = id
		Global.load_sprite_states(id)
		await get_tree().create_timer(0.3).timeout
	check(not SaveAndLoad.is_dirty(), "looking at another state is not a change")
	Global.settings_dict.zoom = Vector2(2, 2)
	check(not SaveAndLoad.is_dirty(), "nor is zooming")
	var sprite = get_tree().get_nodes_in_group("Sprites")[0]
	sprite.sprite_data.z_index = 7
	sprite.save_state(0)
	check(SaveAndLoad.is_dirty(), "editing a layer is")
	var path := OS.get_user_data_dir().path_join("unsaved_test.pngRemix")
	SaveAndLoad.save_file(path)
	check(not SaveAndLoad.is_dirty(), "saving clears it")
	var ran := [false]
	SaveAndLoad.unless_unsaved(func(): ran[0] = true)
	check(ran[0], "with nothing to save, the action just runs")
	sprite.sprite_data.z_index = 9
	sprite.save_state(0)
	ran[0] = false
	SaveAndLoad.unless_unsaved(func(): ran[0] = true)
	check(not ran[0], "with changes, it waits for an answer")
	check(not WebsocketHandler.load_model_by_path(path), "the remote control will not throw changes away")
	DirAccess.remove_absolute(path)
