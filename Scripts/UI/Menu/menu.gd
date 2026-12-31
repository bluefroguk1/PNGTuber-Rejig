extends Control

func _ready() -> void:
	get_tree().auto_accept_quit = false
	Global.swtich_session_popup = %MenuScreenPopup
	await get_tree().create_timer(0.1).timeout
	#init_switch_session()
	auto_load_model()
	GlobInput.global_input.start_hook('')
	Settings.update_tracking_backend()

func init_switch_session():
	if Settings.theme_settings.session == 1:
		Global.new_file.emit()
		for i in %Scene.get_children():
			i.queue_free()
		%Scene.add_child(%MenuScreenPopup.streamer_mode.instantiate())

func auto_load_model():
	# A model named on the command line wins over the last one used.
	var path: String = CommandLine.options.model
	if path.is_empty() and Settings.theme_settings.auto_load:
		path = Settings.theme_settings.path
	if not path.is_empty():
		if FileAccess.file_exists(path):
			await get_tree().create_timer(0.1).timeout
			SaveAndLoad.load_file(path)
		else:
			var warning := AcceptDialog.new()
			warning.theme = Settings.current_theme
			warning.title = tr("TR_AUTO_LOAD_MODEL")
			warning.dialog_text = tr("TR_AUTO_LOAD_MODEL_MISSING") % path
			warning.dialog_autowrap = true
			warning.confirmed.connect(warning.queue_free)
			warning.canceled.connect(warning.queue_free)
			add_child(warning)
			warning.popup_centered(Vector2i(540, 180))

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		# Save on Exit keeps the work without asking.
		if Settings.theme_settings.save_on_exit:
			_quit()
		else:
			SaveAndLoad.unless_unsaved(_quit)

func _quit() -> void:
	if Settings.save_before_closing():
		GlobInput.global_input.stop_hook()
		get_tree().quit()
		OS.kill(OS.get_process_id())

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("save"):
		if Global.save_path:
			SaveAndLoad.save_file(Global.save_path)
		else:
			Global.main.save_as_file()
	if event.is_action_pressed("desel"):
		Global.deselect.emit()
