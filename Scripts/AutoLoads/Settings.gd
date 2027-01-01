extends Node

const WindowPolicy := preload("res://Main/Scripts/mac_window_policy.gd")

signal theme_changed
signal file_error

var top_bar = null
var ui_theme
var save_timer : Timer = Timer.new()
var current_theme : Theme = preload("res://Themes/PurpleTheme/GUITheme.tres")
const SAVED_LAYOUT_PATH := "user://layout.tres"

@warning_ignore("integer_division")
@onready var theme_settings : Dictionary = {
	theme_id = 0,
	auto_load = false,
	path = "",
	save_on_exit = false,
	fps = 24,
	as_apng = false,
	screen_size = Vector2(1152, 648),
	screen_pos = Vector2i(DisplayServer.screen_get_size(0).x/2- get_window().size.x/2,DisplayServer.screen_get_size(0).y/2- get_window().size.y/2),
	screen_window = 0,
	mode = 0,
	borders = true,
	
	right = 2500,
	left = -2000,
	properties = 0,
	layers = -100,
	file_manager = 0,
	lipsync_file_path = path_helper(get_writable_base_dir(), "/DefaultTraining.tres"),
	microphone = null,
	enable_trimmer = true,
	save_raw_sprite = false, #save the original sprite even when trimmed
	always_on_top = false,
	menu_popup = true,
	software_mode = 0,
	ui_scaling = 1.0,
	session = 0,
	auto_activate_websocket = false,
	websocket_id = 9322,
	custom_cursor_editor = true,
	custom_cursor_preview = true,
	custom_cursor_path = "",
	floaty_panning = true,
	hide_mini_view = false,
	hide_sprite_view = true,
	hide_bottom_bar = true,
	use_threading = false,
	language = "auto",
	save_unused_files = false,
	backend_type = "default",
	audio_capturer = 2,
	osf_pos_stren = 10,
	osf_pos_stren_y = 10,
	osf_mouth_strength = 0.25,
	osf_eye = 0.5,
	osf_eye2 =  0.5,
	udp_port = 11573,
	websocket_allow_web = false,
	spout_output = false,
	recent_files = [],
	twitch_client_id = "",
	twitch_auto_connect = false,
	twitch_rules = [],
	osf_auto_start = false,
	osf_path = "",
	osf_camera = 0,
	osf_camera_name = "",
	osf_fps = 30,
	osf_model = 3,
	osf_preview = false,
	osf_centre = Quaternion.IDENTITY,
	phys_tick_per_frame = 60,
	phys_steps = 10,
	phys_jitter = 0.5,
	dev_mode = false,
	use_glob_input = false,
	native_file_dialogs = true,
}
var save_location = ""
var autosave_location = ""
var websocket_api = ""
var exit_save_failed : bool = false
var window_position : Vector2 = Vector2(-1, -1)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_POSITION_CHANGED or what == NOTIFICATION_WM_SIZE_CHANGED:
		window_position = DisplayServer.window_get_position()

# Before 1.5 the app was called this, and kept its settings in a folder of that name.
const OLD_APP_NAME := "PNGTuber-Remix Dev"

## Copies settings from the old folder the first time the renamed app runs.
static func adopt_old_settings(new_dir: String, old_dir: String) -> void:
	if FileAccess.file_exists(new_dir.path_join("Preferences.pRDat")):
		return
	for file in ["Preferences.pRDat", "layout.tres"]:
		var from := old_dir.path_join(file)
		if FileAccess.file_exists(from):
			DirAccess.copy_absolute(from, new_dir.path_join(file))

func _enter_tree() -> void:
	var user_dir := OS.get_user_data_dir()
	adopt_old_settings(user_dir, user_dir.get_base_dir().path_join(OLD_APP_NAME))
	save_location = path_helper(get_writable_base_dir(), "/Preferences.pRDat")
	autosave_location = path_helper(get_writable_base_dir(), "/autosaves")
	websocket_api = path_helper(get_writable_base_dir(), "/WebsocketDocumentation.txt")

# The open project's own file, or a new autosave when there is none (new project or demo).
func get_project_save_path() -> String:
	if FileAccess.file_exists(Global.save_path) and !Global.save_path.begins_with("res://"):
		return Global.save_path
	DirAccess.make_dir_absolute(autosave_location)
	var stamp := Time.get_datetime_string_from_system().replace("T", "_").replace(":", "-")
	return autosave_location.path_join("Autosave_" + stamp + ".pngRemix")

## Returns false when nothing could be saved. An empty new project counts as saved.
func save_current() -> bool:
	if Global.save_path == "" and get_tree().get_nodes_in_group("Sprites").is_empty():
		return true
	return SaveAndLoad.save_file(get_project_save_path())

## Returns false when the app should stay open because the work could not be saved.
## That only happens once, so a second close always works.
## For Files > Open Recent: newest first, without demo files and autosaves.
func add_recent(path: String) -> void:
	path = path.replace("\\", "/")
	if path.begins_with("res://") or path.get_extension().to_lower() != "pngremix":
		return
	if path.begins_with(autosave_location.replace("\\", "/") + "/"):
		return
	var recent: Array = theme_settings.recent_files.duplicate()
	recent.erase(path)
	recent.push_front(path)
	theme_settings.recent_files = recent.slice(0, 10)
	save()


func save_before_closing() -> bool:
	if theme_settings.save_on_exit:
		if !save_current() and !exit_save_failed:
			exit_save_failed = true
			return false
		window_size_changed()
	save()
	# Closing from the menu kills this process outright, so the tracker must be stopped here.
	Tracker.process.stop()
	return true

func save() -> void:
	# Until the file has been read, theme_settings holds only defaults.
	if not loaded:
		return
	var error := Util.store_var_atomic(save_location, theme_settings)
	if error != OK:
		push_error("Settings: failed to save: %s" % error_string(error))
		file_error.emit("SAVE_FAILED", error)

func auto_save():
	save_current()
	window_size_changed()
	save()
	if Global.settings_dict.auto_save:
		save_timer.start()

func setup_auto_save():
	save_timer.wait_time = Global.settings_dict.auto_save_timer * 60
	if Global.settings_dict.auto_save:
		save_timer.start()
	else:
		save_timer.stop()

signal settings_loaded
var loaded := false

func _ready():
	get_tree().node_added.connect(_on_node_added)
	save_timer.timeout.connect(auto_save)
	save_timer.one_shot = true
	add_child(save_timer)
	await  get_tree().create_timer(0.1).timeout
	if get_tree().get_root().has_node("Main/%TopUI"):
		top_bar = get_tree().get_root().get_node("Main/%TopUI")
		
	if !FileAccess.file_exists(websocket_api):
		var save_data = FileAccess.open(websocket_api, FileAccess.WRITE)
		if save_data != null:
			save_data.store_string(WebsocketDoc.doc)
			save_data.close()

	if FileAccess.file_exists(save_location):
		var load_file = FileAccess.open(save_location, FileAccess.READ)
		var info = load_file.get_var()
		# Closed before anything below saves: Windows cannot replace a file that is open.
		load_file.close()
		if info is Dictionary:
			theme_settings.merge(info, true)
			# The old default suited the misread tracker data, and would now hold the mouth open.
			if is_equal_approx(theme_settings.osf_mouth_strength, -0.05):
				theme_settings.osf_mouth_strength = 0.25
			theme_settings.theme_id = info.theme_id
			loaded_UI(theme_settings.theme_id)
			apply_native_file_dialogs()
			
			if theme_settings.screen_window == 2:
				# Older versions saved the size and position of the minimized window, which are no use.
				center_window()
			# Move first: a window is maximized on the screen it is on.
			get_window().position = theme_settings.screen_pos
			if theme_settings.screen_window == 1:
				get_window().mode = get_window().MODE_MAXIMIZED
			else:
				get_window().mode = get_window().MODE_WINDOWED
			
			if theme_settings.borders:
				get_window().borderless = false
			elif !theme_settings.borders:
				get_window().borderless = true
			get_window().always_on_top = theme_settings.always_on_top
			window_position = theme_settings.screen_pos
			
			Tracker.listen_port = theme_settings.udp_port
			update_tracking_backend()
		
	else:
		var create_file = FileAccess.open(save_location, FileAccess.WRITE)
		theme_settings.theme_id = 0
		if (create_file):
			create_file.store_var(theme_settings)
			create_file.close()
		else:
			push_error(FileAccess.get_open_error())
			file_error.emit("INITIAL_SAVE_ERROR", FileAccess.get_open_error())
		loaded_UI(theme_settings.theme_id)
		set_backed_default()

	loaded = true
	settings_loaded.emit()

	get_window().size_changed.connect(window_size_changed)
	
	await get_tree().create_timer(0.05).timeout
	get_window().size = Settings.theme_settings.screen_size
	if OS.has_feature("macos"):
		restore_window_if_offscreen()
	# After the saved size has been restored, which would undo it. Maximised first, so
	# the picture sent to OBS is full size and restoring from the taskbar fills the screen.
	if CommandLine.options.minimized:
		get_window().mode = Window.MODE_MAXIMIZED
		await get_tree().create_timer(0.3).timeout
		get_window().mode = Window.MODE_MINIMIZED
	check_ui()
#	top_bar.check_data()
	if top_bar != null && is_instance_valid(top_bar):
		top_bar.sliders_revalue(Global.settings_dict)
	scale_window()
	lipsync_set_up()
	if theme_settings.microphone != null:
		
		if GlobalMicAudio.mic_input.get_device_names().has(theme_settings.microphone):
			var index_mic = GlobalMicAudio.mic_input.get_device_names().find(theme_settings.microphone)
			GlobalMicAudio.mic_input.set_microphone(index_mic)
			GlobalMicAudio.mic_input.start_audio()
		else:
			GlobalMicAudio.mic_input.set_microphone(0)
			GlobalMicAudio.mic_input.start_audio()

	change_cursor()
	Engine.physics_jitter_fix = theme_settings.phys_jitter
	Engine.physics_ticks_per_second = theme_settings.phys_tick_per_frame
	Engine.max_physics_steps_per_frame = theme_settings.phys_steps
	Global.dev_mode.emit(theme_settings.dev_mode)
	
	LanguageManager.language_changed.connect(_on_language_changed)
	LanguageManager.initialize(theme_settings.language)

func _on_language_changed(locale_code: String) -> void:
	theme_settings.language = locale_code
	save()

func update_tracking_backend():
	match theme_settings.backend_type:
		"windows":
			if OS.has_feature("windows"):
				GlobInput.global_input.backend = "windows"
			else:
				set_backed_default()
		"x11":
			if OS.has_feature("linux"):
				GlobInput.global_input.backend = "x11"
			else:
				set_backed_default()
		"macos":
			if OS.has_feature("macos"):
				GlobInput.global_input.backend = "macos"
			else:
				set_backed_default()
		"dummy":
			GlobInput.global_input.backend = "dummy"
		_:
			set_backed_default()

func set_backed_default():
	if OS.has_feature("windows"):
		GlobInput.global_input.backend = "windows"
	elif OS.has_feature("linux"):
		GlobInput.global_input.backend = "x11"
	elif OS.has_feature("macos"):
		GlobInput.global_input.backend = "macos"
	else:
		GlobInput.global_input.backend = "dummy"

func lipsync_set_up():
	var parent_path = Util.get_parent_path(save_location);
	if parent_path != save_location:
		theme_settings.lipsync_file_path = parent_path + "/DefaultTraining.tres"
	else:
		file_error.emit("INVALID_LIP_SYNC_PATH")
	if !FileAccess.file_exists(theme_settings.lipsync_file_path):
		LipSyncGlobals.file_data = preload("res://UI/Lipsync stuff/DefaultTraining.tres")
		LipSyncGlobals.save_file_as(theme_settings.lipsync_file_path)
		save()
	elif !LipSyncGlobals.load_file(theme_settings.lipsync_file_path):
		LipSyncGlobals.file_data = preload("res://UI/Lipsync stuff/DefaultTraining.tres")

func scale_window():
	get_tree().get_root().get_window().content_scale_factor = theme_settings.ui_scaling

func window_size_changed():
	if get_window().mode == get_window().MODE_MINIMIZED:
		return

	Settings.theme_settings.screen_size = get_window().size
	Settings.theme_settings.screen_pos = get_window().position
	window_position = get_window().position
	if get_window().mode == get_window().MODE_MAXIMIZED:
		Settings.theme_settings.screen_window = 1
	else:
		Settings.theme_settings.screen_window = 0
		
	if Global.main != null && is_instance_valid(Global.main):
		if Global.main.has_node("%WindowSize"):
			Global.main.get_node("%WindowSize").text = tr("TR_WINDOW_SIZE") + " " + str(Settings.theme_settings.screen_size)
	save()

func restore_window_if_offscreen() -> void:
	var window_rect := Rect2i(get_window().position, get_window().size)
	var usable_rects: Array[Rect2i] = []
	for screen in DisplayServer.get_screen_count():
		usable_rects.append(DisplayServer.screen_get_usable_rect(screen))
	var primary_rect := DisplayServer.screen_get_usable_rect(DisplayServer.get_primary_screen())
	var restored_position: Variant = WindowPolicy.restored_position(window_rect, usable_rects, primary_rect)
	if restored_position == null:
		return

	# Keep the title bar reachable when a display was disconnected or the saved
	# geometry no longer intersects any usable screen area.
	get_window().position = restored_position

func check_ui():
	if top_bar != null && is_instance_valid(top_bar):
		if Settings.theme_settings.mode == 0:
			top_bar.get_node("%TopBarInput").choosing_mode(0)
		else:
			top_bar.get_node("%TopBarInput").choosing_mode(1)

func loaded_UI(id):
	_on_ui_theme_button_item_selected(id)

func _on_ui_theme_button_item_selected(index):
	match index:
		0:
			current_theme = preload("res://Themes/PurpleTheme/GUITheme.tres")
		1:
			current_theme = preload("res://Themes/BlueTheme/BlueTheme.tres")
		2:
			current_theme = preload("res://Themes/OrangeTheme/OrangeTheme.tres")
		3:
			current_theme = preload("res://Themes/WhiteTheme/WhiteTheme.tres")
		4:
			current_theme = preload("res://Themes/DarkTheme/DarkTheme.tres")
		5:
			current_theme = preload("res://Themes/GreenTheme/Green_theme.tres")
		6:
			current_theme = preload("res://Themes/FunkyTheme/Funkytheme.tres")
		7:
			current_theme = preload("res://Themes/FrutigerAeroTheme/FrutigerAero.tres")
		8:
			current_theme = null
	
	Settings.theme_settings.theme_id = index
	Global.theme_update.emit(current_theme)
	save()

func _on_auto_load_check_toggled(toggled_on):
	Settings.theme_settings.auto_load = toggled_on
	save()

func _on_save_on_exit_check_toggled(toggled_on):
	Settings.theme_settings.save_on_exit = toggled_on
	save()

func toggle_borders():
	Settings.theme_settings.borders = !Settings.theme_settings.borders
	var s = Settings.theme_settings.screen_size
	if Settings.theme_settings.borders:
		get_window().borderless = false
		get_window().size = s
	else:
		get_window().borderless = true
		get_window().size = s
	save()

func _input(_event: InputEvent) -> void:
	if Input.is_action_just_pressed("toggle_borders"):
		toggle_borders()
	if Input.is_action_just_pressed("center_screen"):
		center_window()

@warning_ignore("integer_division")
func center_window():
	var i = DisplayServer.window_get_current_screen()
	var ds = DisplayServer.screen_get_size(i)
	get_window().position = DisplayServer.screen_get_position(i) + Vector2i(ds.x/2- get_window().size.x/2,ds.y/2- get_window().size.y/2)
	window_size_changed()

func apply_native_file_dialogs():
	for dialog in get_tree().root.find_children("*", "FileDialog", true, false):
		dialog.use_native_dialog = theme_settings.native_file_dialogs

func _on_node_added(node : Node):
	if node is FileDialog:
		node.use_native_dialog = theme_settings.native_file_dialogs

func set_always_on_top(toggle):
	Settings.theme_settings.always_on_top = toggle
	get_window().always_on_top = Settings.theme_settings.always_on_top
	save()

func get_custom_cursor() -> Image:
	var cursor := (preload("res://Misc/TestAssets/cursor.png") as Texture2D).get_image()
	if theme_settings.custom_cursor_path.is_empty(): return cursor
	if !FileAccess.file_exists(theme_settings.custom_cursor_path): return cursor
	var loaded := Image.load_from_file(theme_settings.custom_cursor_path)
	if loaded.get_height() > 256: return cursor
	if loaded.get_width() > 256: return cursor
	if !is_instance_valid(loaded): return cursor
	return loaded

func should_use_custom_cursor() -> bool:
	if Global.is_editor:
		return theme_settings.custom_cursor_editor
	else:
		return theme_settings.custom_cursor_preview

func change_cursor():
	if should_use_custom_cursor():
		Input.set_custom_mouse_cursor(get_custom_cursor())
	else:
		Input.set_custom_mouse_cursor(null)

func set_ui_pieces(val : int, id : int):
	if id == 5:
		theme_settings.hide_mini_view = val
	elif id == 6:
		theme_settings.hide_sprite_view = val
	elif id == 7:
		theme_settings.hide_bottom_bar = val
	save()

## Base folder for user-writable files. Never the executable's folder: the official
## release keeps its settings there, and this version must not share them.
func get_writable_base_dir() -> String:
	return OS.get_user_data_dir()

func path_helper(path: String, dir: String = "") -> String:
	var target = ""
	var current = DirAccess.open(path)
	if current == null:
		target = OS.get_user_data_dir() + dir
		
	else:
		target = path + dir
	return target
