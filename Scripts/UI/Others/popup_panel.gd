extends PopupPanel


func _on_button_pressed() -> void:
	if Settings.save_before_closing():
		get_tree().quit()
