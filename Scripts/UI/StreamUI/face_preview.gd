extends Control

## Draws the face the tracker sees, from the points it sends over UDP.
## The tracker holds the camera and sends no video, so this is not a camera picture.

const BACKGROUND := Color(0, 0, 0, 0.6)
const POINT := Color(0.4, 1.0, 0.6)


func _init() -> void:
	custom_minimum_size = Vector2(0, 180)
	# A face partly out of the camera's view has points outside the picture.
	clip_contents = true


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


## Where the camera picture would sit: its shape, as large as fits, centred.
static func frame_rect(camera: Vector2, space: Vector2) -> Rect2:
	var scaled := camera * minf(space.x / camera.x, space.y / camera.y)
	return Rect2((space - scaled) / 2.0, scaled)


## Camera pixel to preview position, mirrored so that it behaves like a mirror.
static func to_preview(point: Vector2, camera: Vector2, frame: Rect2) -> Vector2:
	return frame.position + Vector2(camera.x - point.x, point.y) * (frame.size.x / camera.x)


func _draw() -> void:
	var camera: Vector2 = Tracker.track_frame_size
	if camera.x <= 0 or camera.y <= 0:
		camera = Vector2(640, 360)
	var frame := frame_rect(camera, size)
	draw_rect(frame, BACKGROUND)
	if not Tracker.has_recent_data():
		var font := get_theme_default_font()
		draw_string(font, Vector2(0, size.y / 2.0), tr("TR_OSF_NO_FACE"), HORIZONTAL_ALIGNMENT_CENTER, size.x, 14)
		return
	for point in Tracker.track_points:
		draw_circle(to_preview(point, camera, frame), 2.0, POINT)
