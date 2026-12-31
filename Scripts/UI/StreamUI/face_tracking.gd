extends VBoxContainer

## The Face tracking tab: the UDP listener, tracking strengths and the built-in tracker.

var can_change : bool = false

func _ready() -> void:
	await get_tree().current_scene.ready
	await get_tree().create_timer(0.1).timeout
	%UDPPortValue.value = Tracker.listen_port
	%OSFPosStrength.value = Settings.theme_settings.osf_pos_stren
	%OSFPosStrength2.value = Settings.theme_settings.osf_pos_stren_y
	%OSFPosMouth.value = Settings.theme_settings.osf_mouth_strength
	%OSFEye.value = Settings.theme_settings.osf_eye
	%OSFEye2.value = Settings.theme_settings.osf_eye2
	can_change = true
	disable_udp_spinbox(Tracker.working)
	# The built-in tracker is a Windows program; elsewhere only the UDP listener applies.
	if OS.has_feature("windows"):
		var controls := preload("res://Scripts/UI/StreamUI/openseeface_controls.gd").new()
		# The tracker starts the UDP listener itself, so keep those buttons in step.
		controls.listening_changed.connect(disable_udp_spinbox)
		add_child(controls)

func _on_save_udp_default_pressed() -> void:
	Settings.theme_settings.udp_port = int(%UDPPortValue.value)
	Settings.save()

func _on_udp_port_value_value_changed(value: float) -> void:
	Tracker.listen_port = int(value)

func _on_udp_start_button_pressed() -> void:
	Tracker.start_backend()
	disable_udp_spinbox(true)

func _on_udp_stop_button_pressed() -> void:
	Tracker.stop_backend()
	disable_udp_spinbox(false)

func disable_udp_spinbox(toggle : bool):
	%UDPPortValue.editable = !toggle
	%UDPStartButton.disabled = toggle
	%UDPStopButton.disabled = !toggle

func _on_spin_box_value_changed(value: float) -> void:
	TrackingBackend.osf_pos_strength = value
	if can_change:
		Settings.theme_settings.osf_pos_stren = value
		Settings.save()

func _on_osf_pos_mouth_value_changed(value: float) -> void:
	TrackingBackend.osf_mouth_strength = value
	if can_change:
		Settings.theme_settings.osf_mouth_strength = value
		Settings.save()

func _on_osf_eye_value_changed(value: float) -> void:
	TrackingBackend.blink_close_threshold = value
	if can_change:
		Settings.theme_settings.osf_eye = value
		Settings.save()

func _on_osf_eye_2_value_changed(value: float) -> void:
	TrackingBackend.blink_open_threshold = value
	if can_change:
		Settings.theme_settings.osf_eye2 = value
		Settings.save()

func _on_osf_pos_strength_2_value_changed(value: float) -> void:
	TrackingBackend.osf_pos_strength_y = value
	if can_change:
		Settings.theme_settings.osf_pos_stren_y = value
		Settings.save()
