extends Node
class_name OpenSeeFaceProcess

## Starts and stops the bundled OpenSeeFace tracker (facetracker.exe), hidden.

const EXE := "facetracker.exe"
const PID_FILE := "user://openseeface.pid"

var pid: int = -1
var auto_started := false


func _ready() -> void:
	_kill_leftover()
	Global.load_model.connect(_on_model_loaded)


## The tracker chosen by the user, else the copy shipped next to the app. Empty if neither exists.
static func find_exe() -> String:
	var app_dir := OS.get_executable_path().get_base_dir()
	for path in [
		str(Settings.theme_settings.osf_path),
		app_dir.path_join("OpenSeeFace/Binary").path_join(EXE),
		app_dir.path_join("OpenSeeFace").path_join(EXE),
	]:
		if path.get_file() == EXE and FileAccess.file_exists(path):
			return path
	return ""


## Camera id -> name, as the tracker numbers them.
static func list_cameras() -> Dictionary:
	var cameras := {}
	var exe := find_exe()
	if exe.is_empty():
		return cameras
	var output := []
	OS.execute(exe, ["-l", "1"], output)
	var line_format := RegEx.create_from_string("^(\\d+): (.+)$")
	for line in "".join(output).split("\n"):
		var found := line_format.search(line.strip_edges())
		if found:
			cameras[int(found.get_string(1))] = found.get_string(2)
	return cameras


## Camera ids move when devices are plugged in, so the saved name wins over the saved id.
static func camera_id() -> int:
	var saved: String = Settings.theme_settings.osf_camera_name
	if not saved.is_empty():
		var cameras := list_cameras()
		for id in cameras:
			if cameras[id] == saved:
				return id
	return Settings.theme_settings.osf_camera


func is_running() -> bool:
	return pid > 0 and OS.is_process_running(pid)


func start(automatic: bool = false) -> bool:
	stop()
	var exe := find_exe()
	if exe.is_empty():
		push_warning("OpenSeeFace: %s not found" % EXE)
		return false
	if not Tracker.working:
		Tracker.start_backend()
	if not Tracker.working:
		return false
	var args := PackedStringArray([
		"-c", str(camera_id()),
		"-F", str(int(Settings.theme_settings.osf_fps)),
		"--model", str(int(Settings.theme_settings.osf_model)),
		"-v", "1" if Settings.theme_settings.osf_preview else "0",
		"-s", "1",
		"-i", Tracker.listen_host,
		"-p", str(Tracker.listen_port),
	])
	pid = OS.create_process(exe, args)
	if pid <= 0:
		Tracker.stop_backend()
		return false
	auto_started = automatic
	var file := FileAccess.open(PID_FILE, FileAccess.WRITE)
	if file:
		file.store_string(str(pid))
	return true


## Ends only the process this app started, which releases the camera.
func stop() -> void:
	if pid <= 0:
		return
	if OS.is_process_running(pid):
		OS.kill(pid)
	pid = -1
	auto_started = false
	DirAccess.remove_absolute(PID_FILE)
	Tracker.stop_backend()


func restart_if_running() -> void:
	if is_running():
		start(auto_started)


static func model_uses_tracking(sprites: Array) -> bool:
	for sprite in sprites:
		for state in sprite.states:
			if state.get("follow_eye", 0) != 0 or state.get("follow_mouth", 0) != 0:
				return true
			for pair in [["follow_type", "udp_pos"], ["follow_type2", "udp_rot"], ["follow_type3", "udp_scale"]]:
				if state.get(pair[0], 15) == 17 and state.get(pair[1], 0) != 0:
					return true
	return false


func _on_model_loaded() -> void:
	var wanted: bool = Settings.theme_settings.osf_auto_start \
			and model_uses_tracking(get_tree().get_nodes_in_group("Sprites"))
	if wanted and not is_running():
		start(true)
	elif not wanted and auto_started:
		stop()


## If the app crashed last time, its tracker is still holding the camera.
func _kill_leftover() -> void:
	if not FileAccess.file_exists(PID_FILE):
		return
	var old_pid := FileAccess.get_file_as_string(PID_FILE).to_int()
	DirAccess.remove_absolute(PID_FILE)
	if old_pid <= 0 or not OS.has_feature("windows"):
		return
	# The id may belong to another program by now, so check the name too.
	var output := []
	# Full path, so a tasklist.exe planted in the current folder is never run instead.
	var tasklist := OS.get_environment("SystemRoot").path_join("System32/tasklist.exe")
	OS.execute(tasklist, ["/FI", "PID eq %d" % old_pid, "/FI", "IMAGENAME eq " + EXE, "/NH"], output)
	if EXE in "".join(output):
		OS.kill(old_pid)


func _exit_tree() -> void:
	stop()
