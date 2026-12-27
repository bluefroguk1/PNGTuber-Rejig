# Special thanks for Guuvita for the help implementing this feature
extends Control
class_name Monitor

const ALL_SCREENS = ScreenMapping.ALL_SCREENS
var current_screen = ALL_SCREENS
var coords : Vector2 = Vector2(0,0)
var global_coords : Vector2 = Vector2(0,0)
var screen_count = 0

# Asking the system is slow, and every sprite needs these each tick, so they are refreshed once a second.
var screens : Array[Rect2] = []
var window_screen : int = 0

func update_screens() -> void:
	screen_count = DisplayServer.get_screen_count()
	window_screen = DisplayServer.window_get_current_screen()
	screens.clear()
	for i in screen_count:
		screens.append(Rect2(DisplayServer.screen_get_position(i), DisplayServer.screen_get_size(i)))
	if screens.is_empty():
		# No screen is reported when running headless.
		screens.append(Rect2(Vector2.ZERO, get_window().size))

## Screen the mouse is measured against, see ScreenMapping.reference_screen().
func get_reference_screen() -> Rect2:
	return screens[ScreenMapping.reference_screen(current_screen, window_screen, screens.size())]

func get_tracked_area() -> Rect2:
	return ScreenMapping.tracked_area(current_screen, screens)

func get_screen_size() -> Vector2:
	return get_reference_screen().size

var viewport_mouse_position: Vector2 = Vector2.ZERO

func _ready():
	update_screens()
	var timer := Timer.new()
	timer.timeout.connect(update_screens)
	add_child(timer)
	timer.start(1.0)
	viewport_mouse_position = get_viewport().get_mouse_position()

func _process(_delta: float) -> void:
	if GlobInput.global_input.is_action_just_pressed(GazeLock.ACTION):
		GazeLock.toggle()

func _physics_process(_delta: float) -> void:
	if current_screen == ALL_SCREENS:
		set_mouse_positions()
	else:
		if current_screen in range(screen_count):
			screen_based_position()
	viewport_mouse_position = get_viewport().get_mouse_position()

func mouse_in_current_screen():
	var screen_pos = Vector2(DisplayServer.screen_get_position(current_screen)) - Vector2(1,1)
	var screen_size = Vector2(DisplayServer.screen_get_size(current_screen))+ Vector2(1,1)
	var mouse_pos = Vector2(DisplayServer.mouse_get_position())

	return (mouse_pos.x >= screen_pos.x and mouse_pos.x < (screen_size.x + screen_pos.x) and 
			mouse_pos.y >= screen_pos.y and mouse_pos.y < (screen_size.y + screen_pos.y))

func set_mouse_positions():
	var global_mouse_pos = get_local_mouse_position()
	coords = global_mouse_pos
	global_coords = global_mouse_pos


func screen_based_position():
	if Global.settings_dict.snap_out_of_bounds:
		if !mouse_in_current_screen():
			coords = Vector2(0,0)
			global_coords = Vector2(0,0)
			return
	set_mouse_positions()
