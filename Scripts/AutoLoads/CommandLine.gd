extends Node

## Startup options, e.g. --model="C:/puppets/me.pngRemix" --preview --minimized
var options := {model = "", preview = false, minimized = false}
## --preview shows a transparent background until another one is picked.
var transparent := false


static func parse(arguments: PackedStringArray) -> Dictionary:
	var found := {model = "", preview = false, minimized = false}
	for argument in arguments:
		match argument:
			"--preview":
				found.preview = true
			"--minimized", "--minimised":
				found.minimized = true
			_:
				# --model=path, --model path, or the path alone.
				var path := argument.trim_prefix("--model=")
				if path.to_lower().ends_with(".pngremix"):
					found.model = path.replace("\\", "/")
	return found


func _ready():
	# Both lists, so that no "--" is needed in front of the options.
	options = parse(OS.get_cmdline_args() + OS.get_cmdline_user_args())
	transparent = options.preview
	for argument in OS.get_cmdline_user_args():
		if argument.contains("="):
			var key_value = argument.split("=");
			if key_value[0].trim_prefix("--") == "save-data-path":
				print("Custom save data path provided: ", key_value[1]);
				Settings.save_location = key_value[1];
				print("Settings path set to: ", Settings.save_location);
				print("DefaultTraining.tres path set to: ", Settings.theme_settings.lipsync_file_path);
				Settings.autosave_location = key_value[1] + "/autosaves";
				print("Autosave location set to: ", Settings.autosave_location);
