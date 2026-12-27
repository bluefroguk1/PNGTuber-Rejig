extends Node

var global_input : GlobalInput = GlobalInput.new()
## Mouse position on the desktop, kept inside the tracked screen or screens.
var mouse_coords : Vector2 = Vector2.ZERO

func _ready() -> void:
	# It only polls the keyboard and mouse while it is in the tree.
	# It goes first, or nodes that run before it would see the same press twice.
	global_input.process_priority = -1
	add_child(global_input)

func _process(_delta: float) -> void:
	if !is_instance_valid(Global.main):
		return
	var marker : Monitor = Global.main.get_node("%Marker")
	if marker.screens.is_empty():
		return
	var area := marker.get_tracked_area()
	mouse_coords = global_input.get_virtual_mouse_position().clamp(area.position, area.end)
	global_input.update_virtual_mouse(1.0, area.position, area.size, true)
