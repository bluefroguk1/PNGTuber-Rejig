extends VBoxContainer

## Camera, frame rate, quality and preview for the built-in OpenSeeFace tracker.

signal listening_changed(listening: bool)

const FRAME_RATES := [15, 24, 30, 60]
const QUALITIES := {"TR_OSF_QUALITY_LOW": 0, "TR_OSF_QUALITY_MEDIUM": 2, "TR_OSF_QUALITY_HIGH": 3}

var camera := OptionButton.new()
var status := Label.new()
var start_button := Button.new()
var stop_button := Button.new()


func _ready() -> void:
	add_child(HSeparator.new())
	var title := Label.new()
	title.text = "TR_OPEN_SEE_FACE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(status)
	_check("TR_OSF_AUTO_START", "osf_auto_start", func(): pass)
	var preview := preload("res://Scripts/UI/StreamUI/face_preview.gd").new()
	preview.visible = Settings.theme_settings.osf_preview
	_check("TR_OSF_PREVIEW", "osf_preview", func(): preview.visible = Settings.theme_settings.osf_preview)
	add_child(preview)

	var grid := GridContainer.new()
	grid.columns = 2
	add_child(grid)

	_row(grid, "TR_OSF_CAMERA", camera)
	camera.fit_to_longest_item = false
	camera.clip_text = true
	camera.item_selected.connect(_on_camera_selected)
	_row(grid, "", _button("TR_OSF_REFRESH", _fill_cameras))

	var fps := OptionButton.new()
	for rate in FRAME_RATES:
		fps.add_item(str(rate), rate)
	_row(grid, "TR_OSF_FPS", fps)
	fps.select(fps.get_item_index(int(Settings.theme_settings.osf_fps)))
	fps.item_selected.connect(func(i): _change("osf_fps", fps.get_item_id(i)))

	var quality := OptionButton.new()
	for key in QUALITIES:
		quality.add_item(key, QUALITIES[key])
	_row(grid, "TR_OSF_QUALITY", quality)
	quality.select(quality.get_item_index(int(Settings.theme_settings.osf_model)))
	quality.item_selected.connect(func(i): _change("osf_model", quality.get_item_id(i)))

	_row(grid, "", _button("TR_OSF_LOCATE", _locate))
	start_button = _button("TR_OSF_START", func(): Tracker.process.start())
	stop_button = _button("TR_OSF_STOP", Tracker.process.stop)
	_row(grid, "", start_button)
	_row(grid, "", stop_button)
	_row(grid, "", _button("TR_OSF_RECENTRE", Tracker.recentre))

	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(_refresh_status)
	add_child(timer)

	# Listing cameras starts the tracker program briefly, so wait until the panel is looked at.
	visibility_changed.connect(_fill_cameras_once)
	_fill_cameras_once()
	_refresh_status()


func _row(grid: GridContainer, text: String, control: Control) -> void:
	var label := Label.new()
	label.text = text
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	control.size_flags_horizontal = SIZE_EXPAND_FILL
	grid.add_child(label)
	grid.add_child(control)


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	return button


func _check(text: String, key: String, after: Callable) -> void:
	var box := CheckBox.new()
	box.text = text
	box.button_pressed = Settings.theme_settings[key]
	box.toggled.connect(func(on):
		Settings.theme_settings[key] = on
		Settings.save()
		after.call())
	add_child(box)


func _change(key: String, value: Variant) -> void:
	Settings.theme_settings[key] = value
	Settings.save()
	Tracker.process.restart_if_running()


func _fill_cameras_once() -> void:
	if camera.item_count == 0 and is_visible_in_tree():
		_fill_cameras()


func _fill_cameras() -> void:
	camera.clear()
	var cameras := OpenSeeFaceProcess.list_cameras()
	for id in cameras:
		camera.add_item(cameras[id], id)
	var selected := OpenSeeFaceProcess.camera_id()
	if cameras.has(selected):
		camera.select(camera.get_item_index(selected))


func _on_camera_selected(index: int) -> void:
	Settings.theme_settings.osf_camera_name = camera.get_item_text(index)
	_change("osf_camera", camera.get_item_id(index))


func _locate() -> void:
	var dialog := FileDialog.new()
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialog.filters = PackedStringArray([OpenSeeFaceProcess.EXE])
	dialog.use_native_dialog = true
	dialog.file_selected.connect(func(path):
		Settings.theme_settings.osf_path = path
		Settings.save()
		_fill_cameras()
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered(Vector2i(700, 500))


func _refresh_status() -> void:
	var running: bool = Tracker.process.is_running()
	listening_changed.emit(Tracker.working)
	var missing := OpenSeeFaceProcess.find_exe().is_empty()
	start_button.disabled = running or missing
	stop_button.disabled = not running
	if missing:
		status.text = "TR_OSF_NOT_FOUND"
	elif running:
		status.text = "TR_OSF_RUNNING" if Tracker.has_recent_data() else "TR_OSF_WAITING"
	elif Tracker.process.pid > 0:
		# It exited by itself, so free the port and put the sprites back to mouse and microphone.
		Tracker.process.stop()
		status.text = "TR_OSF_EXITED"
	elif status.text != "TR_OSF_EXITED":
		status.text = "TR_OSF_STOPPED"
