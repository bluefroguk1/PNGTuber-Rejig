extends RefCounted
class_name ScreenMapping

## Pure helpers used by the mouse-follow code to map the global mouse position
## to a screen. Kept free of autoloads and nodes so they can be tested headless.

## Value of Monitor.current_screen when every screen is tracked.
const ALL_SCREENS = 9999

## Screen the mouse-follow math is measured against: the one picked in Settings
## or, when tracking all screens, the screen the window is on.
static func reference_screen(selected: int, window_screen: int, count: int) -> int:
	if selected == ALL_SCREENS:
		return clampi(window_screen, 0, count - 1)
	return clampi(selected, 0, count - 1)

## Area the mouse may move in: the screen picked in Settings, or all of them.
static func tracked_area(selected: int, screens: Array[Rect2]) -> Rect2:
	if selected != ALL_SCREENS:
		return screens[clampi(selected, 0, screens.size() - 1)]
	var area := screens[0]
	for screen in screens:
		area = area.merge(screen)
	return area
