extends VBoxContainer

var can_change : bool = false

func _ready() -> void:
	WebsocketHandler.port_state.connect(disable_spinbox)
	var allow_web := CheckBox.new()
	allow_web.text = "TR_WEBSOCKET_ALLOW_WEB"
	allow_web.button_pressed = Settings.theme_settings.websocket_allow_web
	allow_web.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	allow_web.toggled.connect(func(on):
		Settings.theme_settings.websocket_allow_web = on
		Settings.save())
	add_child(allow_web)
	if WebsocketHandler.spout.available():
		var spout := CheckBox.new()
		spout.text = "TR_SPOUT_OUTPUT"
		spout.button_pressed = Settings.theme_settings.spout_output
		spout.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		spout.toggled.connect(func(on):
			Settings.theme_settings.spout_output = on
			Settings.save())
		add_child(spout)
	await get_tree().current_scene.ready
	await get_tree().create_timer(0.1).timeout
	check_websocket()

func disable_spinbox(toggle : bool):
	%PortValue.editable = !toggle
	%StartButton.disabled = toggle
	%StopButton.disabled = !toggle

func _on_start_button_pressed() -> void:
	WebsocketHandler.start_websocket_server()
	disable_spinbox(true)

func _on_stop_button_pressed() -> void:
	WebsocketHandler.stop()
	disable_spinbox(false)

func _on_port_value_value_changed(value: float) -> void:
	WebsocketHandler.port = int(value)
	Settings.theme_settings.websocket_id = int(value)
	if can_change:
		Settings.save()

func check_websocket():
	%PortValue.value = int(Settings.theme_settings.websocket_id)
	WebsocketHandler.port = int(Settings.theme_settings.websocket_id)
	%AutoStartWebsocket.button_pressed = Settings.theme_settings.auto_activate_websocket
	
	if Settings.theme_settings.auto_activate_websocket:
		WebsocketHandler.start_websocket_server()
		disable_spinbox(true)
	else:
		disable_spinbox(false)
	can_change = true

func _on_auto_start_websocket_toggled(toggled_on: bool) -> void:
	Settings.theme_settings.auto_activate_websocket = toggled_on
	if can_change:
		Settings.save()
