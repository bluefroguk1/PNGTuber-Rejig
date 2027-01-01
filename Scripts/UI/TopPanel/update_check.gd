extends Node
## About > Check for Updates: compares this build's version.txt with the nightly tag.
## An installed Windows copy downloads the new installer, checks it and runs it.

const API: String = "https://api.github.com/repos/bluefroguk1/PNGTuber-Rejig/"
const DOWNLOADS: String = "https://github.com/bluefroguk1/PNGTuber-Rejig/releases/tag/nightly"
const SETUP: String = "PNGTuber-Rejig-setup.exe"

var request: HTTPRequest = HTTPRequest.new()
var dialog: ConfirmationDialog = ConfirmationDialog.new()
var asset: Dictionary = {}
var downloading: bool = false


func _ready() -> void:
	# The installer from the last update, no longer needed.
	if FileAccess.file_exists(_installer_path()):
		DirAccess.remove_absolute(_installer_path())
	request.request_completed.connect(_on_completed)
	add_child(request)
	dialog.title = "Check for Updates"
	dialog.cancel_button_text = "Close"
	dialog.dialog_hide_on_ok = false
	dialog.confirmed.connect(_on_confirmed)
	dialog.canceled.connect(_on_canceled)
	add_child(dialog)
	set_process(false)


func check() -> void:
	if downloading:
		dialog.popup_centered()
	elif request.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED:
		asset = {}
		_ask("git/ref/tags/nightly")


func _ask(path: String) -> void:
	request.timeout = 15.0
	request.download_file = ""
	if request.request(API + path) != OK:
		_show("Could not check for updates.")


func _on_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var ok: bool = result == HTTPRequest.RESULT_SUCCESS and code == 200
	if downloading:
		_on_downloaded(ok)
		return
	var data: Variant = JSON.parse_string(body.get_string_from_utf8()) if ok else null
	if data is Dictionary and data.has("assets"):
		asset = setup_asset(data)
		if asset.is_empty():
			_show("A different build is available.", "Open download page")
		else:
			_show("A different build is available. Rejig will close, install it and reopen.", "Update now")
		return
	var latest: String = ""
	if data is Dictionary and data.get("object") is Dictionary:
		latest = str(data["object"].get("sha", ""))
	var file: String = _app_dir().path_join("version.txt")
	var local: String = FileAccess.get_file_as_string(file) if FileAccess.file_exists(file) else ""
	var text: String = message(local, latest)
	if text != "A different build is available.":
		_show(text)
	elif is_installed(_app_dir()):
		_ask("releases/tags/nightly")
	else:
		_show(text, "Open download page")


static func message(local_version: String, latest_sha: String) -> String:
	if latest_sha.is_empty():
		return "Could not check for updates."
	# git describe gives "tag-count-gHASH", or just the hash when there is no tag.
	var version: String = local_version.strip_edges()
	var built: String = version.get_slice("-g", version.get_slice_count("-g") - 1)
	if built.is_empty():
		return "This copy has no version number, so it can't be compared."
	if latest_sha.begins_with(built):
		return "You have the latest build."
	return "A different build is available."


## Only the installer leaves an uninstaller behind, so zip copies are left alone.
static func is_installed(app_dir: String) -> bool:
	return OS.has_feature("windows") and FileAccess.file_exists(app_dir.path_join("unins000.exe"))


## The installer's link and checksum, or nothing if either is missing.
static func setup_asset(release: Dictionary) -> Dictionary:
	for item in release.get("assets", []):
		if item is Dictionary and item.get("name") == SETUP:
			var url: String = str(item.get("browser_download_url", ""))
			var digest: String = str(item.get("digest", ""))
			if url.begins_with("https://github.com/bluefroguk1/PNGTuber-Rejig/") and digest.begins_with("sha256:"):
				return {url = url, sha256 = digest.trim_prefix("sha256:")}
	return {}


static func matches(path: String, sha256: String) -> bool:
	return not sha256.is_empty() and FileAccess.get_sha256(path) == sha256.to_lower()


func _app_dir() -> String:
	return OS.get_executable_path().get_base_dir()


func _installer_path() -> String:
	return OS.get_user_data_dir().path_join(SETUP)


func _on_confirmed() -> void:
	if asset.is_empty():
		dialog.hide()
		if dialog.ok_button_text == "Open download page":
			OS.shell_open(DOWNLOADS)
		return
	request.timeout = 0.0
	request.download_file = _installer_path()
	if request.request(asset.url) != OK:
		_show("The download could not start.")
		return
	downloading = true
	dialog.get_ok_button().disabled = true
	set_process(true)


func _on_canceled() -> void:
	if downloading:
		request.cancel_request()
		_stop_downloading()


func _process(_delta: float) -> void:
	dialog.dialog_text = "Downloading: %d of %d MB" % [request.get_downloaded_bytes() >> 20, maxi(request.get_body_size(), 0) >> 20]


func _stop_downloading() -> void:
	downloading = false
	set_process(false)


func _on_downloaded(ok: bool) -> void:
	_stop_downloading()
	var expected: String = asset.get("sha256", "")
	asset = {}
	if not ok or not matches(_installer_path(), expected):
		DirAccess.remove_absolute(_installer_path())
		_show("The download failed or didn't match its checksum, so nothing was installed.")
		return
	dialog.hide()
	# As on closing the window: Save on Exit keeps the work without asking.
	if Settings.theme_settings.save_on_exit:
		_install()
	else:
		SaveAndLoad.unless_unsaved(_install)


func _install() -> void:
	if not Settings.save_before_closing():
		return
	if OS.create_process(_installer_path(), ["/SILENT", "/NORESTART", "/CLOSEAPPLICATIONS", "/relaunch=1"]) <= 0:
		_show("The installer could not be started.")
		return
	GlobInput.global_input.stop_hook()
	get_tree().quit()
	OS.kill(OS.get_process_id())


func _show(text: String, action: String = "") -> void:
	dialog.dialog_text = text
	dialog.ok_button_text = action if action else "OK"
	dialog.get_ok_button().disabled = false
	dialog.popup_centered()
