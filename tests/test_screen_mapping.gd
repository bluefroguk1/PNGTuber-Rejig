extends SceneTree

## Checks which screen area the mouse-follow sprites use.
##
## Run from the project folder:
##   godot --headless --path . --script res://tests/test_screen_mapping.gd
## The process exits with code 1 when any check fails.

const Mapping = preload("res://Main/Scripts/screen_mapping.gd")

var failures := 0


func _initialize() -> void:
	# A small screen left of the primary one, and slightly lower.
	var screens: Array[Rect2] = [Rect2(0, 0, 1920, 1080), Rect2(-1280, 100, 1280, 1024)]
	var all := Mapping.ALL_SCREENS

	check(Mapping.reference_screen(1, 0, 2) == 1, "a picked screen is used wherever the window is")
	check(Mapping.reference_screen(3, 0, 2) == 1, "a picked screen that is gone falls back to the last one")
	check(Mapping.reference_screen(all, 1, 2) == 1, "with all screens, the window's screen is used")
	check(Mapping.reference_screen(all, -1, 2) == 0, "an unknown window screen falls back to the first")
	check(Mapping.tracked_area(all, screens) == Rect2(-1280, 0, 3200, 1124), "all screens cover both monitors")
	check(Mapping.tracked_area(1, screens) == screens[1], "a picked screen covers only itself")
	check(Mapping.tracked_area(5, screens) == screens[1], "a picked screen that is gone is still a valid area")
	quit(1 if failures > 0 else 0)


func check(condition: bool, description: String) -> void:
	if condition:
		print("  ok   ", description)
	else:
		failures += 1
		printerr("  FAIL ", description)
