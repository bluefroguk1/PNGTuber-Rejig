extends Node


## Signal emitted when the file state changes (update main window)
signal file_state_changed()

## Signal emitted when the file data changes (update controls
signal file_data_changed(cause)


## Training file name
var file_name := ""

## Training file modified
var file_modified := false

## Training file data
var file_data : LipSyncTraining = LipSyncTraining.new()


func _ready() -> void:
	pass

## Report the training data has been modified
func set_modified(cause):
	# Report the data changed
	emit_signal("file_data_changed", cause)

	# Report the state changed (to modified)
	if not file_modified:
		file_modified = true
		emit_signal("file_state_changed")

## Switch to a new training file
func new_file():
	# Clear the data
	file_name = ""
	file_data = LipSyncTraining.new()
	file_modified = false

	# Report changes
	emit_signal("file_state_changed")
	emit_signal("file_data_changed", "new")


## Read the training values out of a .tres file as plain data.
## ResourceLoader would run any script inside the file, and people share these files.
## Returns null when the file is damaged or holds anything but plain values.
static func read_training(path: String) -> LipSyncTraining:
	var text := FileAccess.get_file_as_string(path)
	var result := LipSyncTraining.new()
	for property in ["training", "weights"]:
		var start := text.find("\n%s = " % property)
		if start == -1:
			if property == "training": return null
			continue
		var value := text.substr(start + property.length() + 4)
		var bare := RegEx.create_from_string('"(?:[^"\\\\]|\\\\.)*"').sub(value, "", true)
		for word in RegEx.create_from_string("[A-Za-z_]\\w*").search_all(bare):
			if word.get_string() not in ["Array", "Dictionary", "PackedFloat32Array", "PackedFloat64Array", "float", "int", "e", "inf", "inf_neg", "nan", "weights"]:
				return null
		var parsed = str_to_var(value)
		if parsed is not Dictionary:
			return null
		result.set(property, parsed)
	return result


## Load a training data file
func load_file(path: String) -> bool:
	var fake_file_data := read_training(path)
	if fake_file_data == null:
		push_error("Lipsync: '%s' is not a valid training file" % path)
		return false
	file_name = path
	Settings.theme_settings.lipsync_file_path = file_name
	for viseme in Visemes.VISEME.COUNT:
		for phoneme in Visemes.VISEME_PHONEME_MAP[viseme]:
			var indx = 0
			if phoneme in range(fake_file_data.training.size()):
				if !fake_file_data.training.has(phoneme) : continue
				for i in fake_file_data.training[phoneme]:
					if i is Array:
						var place_holder = i.duplicate(true)
						fake_file_data.training[phoneme][indx] = {description = "unnamed", values = place_holder}
					indx += 1
			else:
				break
	
	file_data = fake_file_data
	
	file_modified = false
	# Report file changed
	emit_signal("file_state_changed")
	emit_signal("file_data_changed", "load")
	return true


## Save the training data file to the current file-name
func save_file():
	# Save the resource
	ResourceSaver.save(file_data.duplicate(true), file_name)
	Settings.theme_settings.lipsync_file_path = file_name
	file_modified = false

	# Report file changed
	emit_signal("file_state_changed")


## Save the training data file to a new file-name
func save_file_as(path: String):
	# Set the file name and save
	file_name = path
	save_file()


## Get the user display name for the training data
func file_display_name() -> String:
		# Pick a display name
	var display_name := "unnamed" if file_name == "" else file_name

	# Add modified flag
	if file_modified:
		display_name = "*" + display_name

	# Return the display name
	return display_name
