class_name Util

## Returns the parent of the provided path. If an error occurs, then the provided
## path is returned.
static func get_parent_path(path: String) -> String:
	var parent_slash_index = path.rfind("/");
	if parent_slash_index < 0:
		return path;
	return path.substr(0, parent_slash_index);

## Stores [param value] in a temporary file beside [param path], then swaps it into
## place, so an interrupted or failed write never damages the existing file.
static func store_var_atomic(path: String, value: Variant, full_objects: bool = false) -> Error:
	var temp_path := path + ".tmp"
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	var stored := file.store_var(value, full_objects)
	file.flush()
	var error := file.get_error()
	file.close()
	if error == OK and not stored:
		error = ERR_FILE_CANT_WRITE
	if error != OK:
		DirAccess.remove_absolute(temp_path)
		return error
	# If the swap fails, the temporary file stays: it may be the only complete copy.
	return DirAccess.rename_absolute(temp_path, path)
