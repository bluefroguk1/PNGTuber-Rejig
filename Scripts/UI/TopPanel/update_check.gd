extends Node
## About > Check for Updates: compares this build's version.txt with the nightly tag.

const LATEST: String = "https://api.github.com/repos/bluefroguk1/PNGTuber-Rejig/git/ref/tags/nightly"
const DOWNLOADS: String = "https://github.com/bluefroguk1/PNGTuber-Rejig/releases/tag/nightly"

var request: HTTPRequest = HTTPRequest.new()
var dialog: ConfirmationDialog = ConfirmationDialog.new()


func _ready() -> void:
	request.timeout = 10.0
	request.request_completed.connect(_on_completed)
	add_child(request)
	dialog.title = "Check for Updates"
	dialog.ok_button_text = "Open download page"
	dialog.cancel_button_text = "Close"
	dialog.confirmed.connect(func() -> void: OS.shell_open(DOWNLOADS))
	add_child(dialog)


func check() -> void:
	if request.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	if request.request(LATEST) != OK:
		_show("Could not check for updates.")


func _on_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var latest: String = ""
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		var data: Variant = JSON.parse_string(body.get_string_from_utf8())
		if data is Dictionary and data.get("object") is Dictionary:
			latest = str(data["object"].get("sha", ""))
	var file: String = OS.get_executable_path().get_base_dir().path_join("version.txt")
	var local: String = FileAccess.get_file_as_string(file) if FileAccess.file_exists(file) else ""
	_show(message(local, latest))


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


func _show(text: String) -> void:
	dialog.dialog_text = text
	dialog.popup_centered()
