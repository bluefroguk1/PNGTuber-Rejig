extends Node

## Shares the avatar with OBS over Spout2 (Windows only), without the window's
## background or panels. The picture is the model viewport with the same two
## shaders the window draws over it, composed off screen.

const SENDER_NAME := "PNGTuber Rejig"

var _source: SubViewportContainer
var _stage: SubViewport
var _model: TextureRect
var _effects: TextureRect


## False where the library is missing, as on Linux and macOS.
static func available() -> bool:
	return ClassDB.class_exists("SpoutOutput")


func _process(_delta: float) -> void:
	if not (Settings.theme_settings.spout_output and available() \
			and is_instance_valid(Global.viewport) and is_instance_valid(Global.viewer)):
		_stop()
		return
	# Editor and stream mode each have their own viewport.
	if _source != Global.viewport:
		_stop()
		_start()
	var size: Vector2i = _source.get_child(0).size
	if _stage.size != size:
		_stage.size = size
		_model.size = size
		_effects.size = size
	_effects.visible = Global.viewer.visible


func _start() -> void:
	_source = Global.viewport
	var picture: Texture2D = _source.get_child(0).get_texture()
	_stage = SubViewport.new()
	_stage.transparent_bg = true
	_stage.disable_3d = true
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_stage)
	_model = _layer(picture, _source.material)
	_effects = _layer(picture, Global.viewer.material)
	var sender: Node = ClassDB.instantiate("SpoutOutput")
	sender.set("channel_name", SENDER_NAME)
	sender.set("texture", _stage.get_texture())
	_stage.add_child(sender)
	# Godot stops drawing a minimised window unless something else wants the picture.
	DisplayServer.register_additional_output(self)


# The materials are shared, so a changed effect shows here too.
func _layer(picture: Texture2D, material: Material) -> TextureRect:
	var layer := TextureRect.new()
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.texture = picture
	layer.material = material
	_stage.add_child(layer)
	return layer


func _stop() -> void:
	if is_instance_valid(_stage):
		DisplayServer.unregister_additional_output(self)
		_stage.queue_free()
	_stage = null
	_source = null
