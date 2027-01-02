extends Node

## Drives the real main scene: layers, states, cycles, speech and hotkeys.
##
## The app writes its settings and saves while running, so use a copy of the
## project with its own HOME, imported once with --headless --import:
##   HOME=<empty folder> godot --headless --path <copy> res://tests/test_app.tscn
## The process exits with code 1 when any check fails.

var failures := 0


func _ready() -> void:
	await get_tree().create_timer(1.0).timeout
	await test_hotkeys()
	await test_shared_hotkey()
	await test_layers()
	await test_reparenting_in_every_state()
	await test_psd_states()
	await test_mouth_after_state_change()
	test_speech_delay()
	await test_cycles()
	await test_cycle_hotkeys()
	test_fps()
	await test_idle_animation()
	await test_jiggle()
	print("%d check(s) failed" % failures if failures else "All checks passed")
	get_tree().quit(1 if failures else 0)


func check(condition: bool, description: String, detail: Variant = "") -> void:
	if condition:
		print("  ok   ", description)
	else:
		failures += 1
		printerr("  FAIL ", description, " ", detail)


func press(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		for i in 3:
			await get_tree().process_frame


func key_event(key: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = key
	return event


func state_buttons() -> Array:
	return get_tree().get_nodes_in_group("StateButtons").filter(func(b): return !b.is_queued_for_deletion())


func states_ui() -> StateUI:
	return get_tree().root.find_children("*", "StateUI", true, false)[0]


func go_to_state(id: int) -> void:
	state_buttons()[id].select_state()
	Global.get_sprite_states(id)
	await get_tree().process_frame


func add_sprite(at: Vector2) -> SpriteObject:
	var sprite: SpriteObject = LoadMisc.add_object_to_scene(null, false, true, false, "S")
	sprite.position = at
	sprite.sprite_data.position = at
	for state in sprite.states:
		if !state.is_empty():
			state.position = at
	return sprite


func clear() -> void:
	Global.main.clear_sprites()
	await get_tree().process_frame
	while state_buttons().size() > 1:
		await go_to_state(state_buttons().size() - 1)
		states_ui()._on_delete_state_pressed()
		await get_tree().create_timer(0.12).timeout
	await go_to_state(0)


func remake_layers() -> Tree:
	Global.remake_layers.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	return Global.main.find_child("LayersTree", true, false)


func order(parent: Node) -> Array:
	return parent.get_children().filter(func(c): return c is SpriteObject)


func test_hotkeys() -> void:
	GlobInput.global_input.stop_hook()
	GlobInput.global_input.backend = "dummy"
	GlobInput.global_input.start_hook("")
	check(GlobInput.global_input.is_inside_tree(), "the input extension is in the tree")
	states_ui().add_state()
	var button: StateButton = state_buttons()[1]
	button.saved_event = key_event(KEY_F6)
	button.update_stuff()
	await go_to_state(0)
	await press(KEY_F6)
	check(Global.current_state == 1, "a hotkey switches state", Global.current_state)


func test_shared_hotkey() -> void:
	states_ui().add_state()
	for i in [0, 2]:
		state_buttons()[i].saved_event = key_event(KEY_F7)
		state_buttons()[i].update_stuff()
	await go_to_state(1)
	var visited := []
	for i in 3:
		await press(KEY_F7)
		visited.append(Global.current_state)
	check(visited == [0, 2, 0], "states sharing a hotkey take turns", visited)
	await clear()


func test_layers() -> void:
	var a := add_sprite(Vector2.ZERO)
	var b := add_sprite(Vector2(10, 0))
	var c := add_sprite(Vector2(20, 0))
	var d := add_sprite(Vector2(30, 0))
	var tree := await remake_layers()
	var holder: Node = Global.sprite_container

	tree.place_item(a.treeitem, tree.get_root(), 2)
	check(order(holder) == [b, c, a, d], "moving a layer down keeps scene and list the same")
	tree.place_item(d.treeitem, tree.get_root(), 0)
	check(order(holder) == [d, b, c, a], "moving a layer up keeps scene and list the same")

	var move := {tree = tree, item = b.treeitem, old_parent = tree.get_root(), old_index = 1, new_parent = c.treeitem, new_index = 0}
	tree.place_item(b.treeitem, c.treeitem, 0)
	check(order(c.sprite_object) == [b] and b.parent_id == c.sprite_id, "a layer can move into another")
	UndoRedoManager.undo_tree(move)
	check(order(holder) == [d, b, c, a] and b.parent_id == 0, "undo puts it back in the same place")
	check(b.position.is_equal_approx(Vector2(10, 0)), "undo puts back its position", b.position)
	UndoRedoManager.redo_tree(move)
	check(order(c.sprite_object) == [b], "redo moves it again")
	tree.move_stuff(c.treeitem, b.treeitem, Vector2.ZERO)
	check(c.is_inside_tree() and c.get_parent() == holder, "a group cannot be dropped into itself")
	await clear()


func test_reparenting_in_every_state() -> void:
	states_ui().add_state()
	var parent := add_sprite(Vector2(100, 50))
	var child := add_sprite(Vector2(300, 80))
	await go_to_state(1)
	parent.sprite_data.position = Vector2(-40, 200)
	parent.sprite_data.rotation = 0.5
	parent.sprite_data.offset = Vector2(7, 9)
	child.sprite_data.position = Vector2(12, -70)
	for sprite in [parent, child]:
		sprite.save_state(1)
		sprite.get_state(1)
	await go_to_state(0)
	var in_state_0 := child.global_position
	await go_to_state(1)
	var in_state_1 := child.global_position
	await go_to_state(0)
	child.move_to_parent(parent)
	check(child.global_position.distance_to(in_state_0) < 0.1, "reparenting keeps the current state in place", [child.global_position, in_state_0])
	await go_to_state(1)
	check(child.global_position.distance_to(in_state_1) < 0.1, "reparenting keeps other states in place", [child.global_position, in_state_1])
	child.move_to_parent(null)
	await go_to_state(0)
	check(child.global_position.distance_to(in_state_0) < 0.1, "unlinking keeps other states in place", [child.global_position, in_state_0])
	await clear()


func test_psd_states() -> void:
	var sprite := add_sprite(Vector2.ZERO)
	check(sprite.states.size() == 1, "an imported sprite has one entry per state", sprite.states.size())
	sprite.sprite_data.position = Vector2(77, 0)
	sprite.position = Vector2(77, 0)
	sprite.save_state(0)
	states_ui()._on_add_state_pressed()
	await get_tree().process_frame
	check(sprite.position == Vector2(77, 0), "a new state starts from the current rig", sprite.position)
	await clear()


func test_mouth_after_state_change() -> void:
	states_ui().add_state()
	var sprite := add_sprite(Vector2.ZERO)
	Global.set_mode(1)
	Global.not_speaking.emit()
	for i in 2:
		await go_to_state(i)
		sprite.sprite_data.should_blink = false
		sprite.sprite_data.should_talk = true
		sprite.sprite_data.open_mouth = i == 1
		sprite.save_state(i)
	await go_to_state(0)
	var modifier: Node2D = sprite.get_node("%Modifier")
	check(modifier.visible, "a closed mouth shows when silent")
	await go_to_state(1)
	check(!modifier.visible, "an open mouth hides as soon as its state is entered")
	Global.set_mode(0)
	await clear()


func test_speech_delay() -> void:
	var count := [0]
	var counter := func(): count[0] += 1
	Global.speaking.connect(counter)
	GlobalMicAudio.set_physics_process(false)
	GlobalMicAudio.has_spoken = false
	GlobalMicAudio.has_delayed = false
	for volume in [1000.0, -1.0, 1000.0]:
		GlobalMicAudio.speech_value = volume
	check(count[0] == 1, "a short pause does not start speaking again", count[0])
	GlobalMicAudio.speech_delay = -1.0
	GlobalMicAudio.speech_value = -1.0
	GlobalMicAudio.speech_value = 1000.0
	check(count[0] == 2, "speaking starts again after the delay", count[0])
	Global.speaking.disconnect(counter)
	GlobalMicAudio.set_physics_process(true)


func test_cycles() -> void:
	var sprite := add_sprite(Vector2.ZERO)
	var panel: Node = Global.main.find_child("CycleChoiceSprite", true, false).owner
	Global.settings_dict.cycles.clear()
	panel.update_cycle_choice()
	for i in 3:
		panel._on_add_cycle_pressed()
	var cycles: Array = Global.settings_dict.cycles
	Global.held_sprites.assign([sprite])
	panel._on_cycle_choice_sprite_item_selected(2)
	check(cycles.map(func(c): return c.sprites.size()) == [0, 1, 0], "a sprite joins the cycle that was picked")
	check(sprite.states[0].cycle == 2, "the choice is stored in its states")
	panel.get_node("%CycleChoice").select(1)
	panel._on_cycle_choice_sprite_item_selected(0)
	check(cycles.all(func(c): return c.sprites.is_empty()), "None takes the sprite out of every cycle")
	Global.deselect.emit()
	await clear()


func test_fps() -> void:
	var popup: Node = load("res://UI/EditorUI/TopUI/Components/Settings_popup.tscn").instantiate()
	add_child(popup)
	var option: OptionButton = popup.get_node("%MaxFPS")
	var script: Node = popup.get_node("SettingsScript")
	var wrong := []
	for i in option.item_count:
		script._on_max_fps_item_selected(i)
		script.match_fps(Global.settings_dict.max_fps)
		if str(Global.settings_dict.max_fps) != option.get_item_text(i) or option.selected != i:
			wrong.append(option.get_item_text(i))
	check(wrong.is_empty(), "every Max FPS choice is applied and shown again", wrong)
	script.match_fps(10)
	check(option.get_item_text(option.selected) == "12", "an old value of 10 shows as 12")
	popup.queue_free()


func test_idle_animation() -> void:
	var sprite := add_sprite(Vector2.ZERO)
	var reaction: Node = sprite.get_node("%ReactionConfig")
	var sheet: Sprite2D = sprite.get_node("%Sprite2D")
	var timer: Timer = sprite.get_node("Animation")
	sprite.sprite_data.merge({hframes = 3, idle_anim = true, idle_quiet = 2.0, idle_min = 5.0, idle_max = 5.0}, true)
	sprite.animation()
	# Step the timers by hand so the result does not depend on frame rate.
	reaction.set_process(false)
	timer.stop()
	reaction.currently_speaking = false
	reaction.idle_playing = false
	reaction.idle_wait = -1.0
	sprite.animation()
	timer.stop()
	check(sheet.frame == 0, "an idle layer rests on its first frame")
	reaction.tick_idle(1.9)
	check(!reaction.idle_playing, "nothing plays before the first wait is over")
	reaction.tick_idle(0.2)
	check(reaction.idle_playing and !timer.is_stopped(), "the idle animation starts after it")
	var seen := []
	for i in 4:
		sprite.animation()
		seen.append(sheet.frame)
	check(seen == [1, 2, 0, 0] and !reaction.idle_playing, "it plays once and rests again", seen)
	reaction.tick_idle(4.9)
	check(!reaction.idle_playing, "the gap is kept between plays")
	reaction.tick_idle(0.2)
	sprite.animation()
	reaction.currently_speaking = true
	reaction.tick_idle(0.1)
	check(!reaction.idle_playing and sheet.frame == 0 and reaction.idle_wait < 0.0, "talking cancels it and restarts the countdown")
	sprite.sprite_data.idle_cancel_on_talk = false
	reaction.tick_idle(0.1)
	reaction.tick_idle(2.0)
	check(reaction.idle_playing, "with cancel off it plays while talking")
	timer.stop()

	# The same layer with a GIF or APNG instead of a sheet.
	var data := ImageData.new()
	data.img_animated = true
	for i in 3:
		var frame := AnimatedFrame.new()
		frame.texture = ImageTexture.create_from_image(Image.create_empty(4 + i, 4, false, Image.FORMAT_RGBA8))
		frame.duration = 0.1
		data.animated_frames.append(frame)
	sprite.referenced_data = data
	var player: AnimatedSpriteTexture = sprite.get_node("%AnimatedSpriteTexture")
	player.set_physics_process(false)
	reaction.idle_playing = false
	player._physics_process(0.5)
	await get_tree().process_frame
	check(sheet.texture.diffuse_texture == data.animated_frames[0].texture, "an idle GIF rests on its first frame")
	reaction.idle_wait = 0.0
	reaction.tick_idle(0.1)
	var widths := []
	for i in 5:
		player._physics_process(0.1)
		await get_tree().process_frame
		widths.append(sheet.texture.diffuse_texture.get_width())
	check(widths == [4, 5, 6, 6, 4] and !reaction.idle_playing, "an idle GIF plays once and rests again", widths)

	Global.held_sprites.assign([sprite])
	Global.reinfo.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	var box: CheckBox = Global.main.find_child("IdleCancelOnTalk", true, false)
	box.button_pressed = true
	check(sprite.states[0].idle_cancel_on_talk == true, "the checkbox is stored in the layer's state")
	Global.deselect.emit()
	await clear()


func test_jiggle() -> void:
	var sprite := add_sprite(Vector2.ZERO)
	await get_tree().create_timer(0.1).timeout
	var movements: Node = sprite.get_node("%Movements")
	var dragger: Node2D = sprite.get_node("%Dragger")
	var home: Vector2 = sprite.get_node("%Rotation").global_position
	sprite.sprite_data.merge({jiggle_stiffness = 30.0, jiggle_damping = 20.0}, true)
	# Step the spring by hand so the result does not depend on frame rate.
	movements.set_physics_process(false)
	movements.last_wobble_pos = Vector2.ZERO
	dragger.global_position = home + Vector2(0, 50)
	var lowest := 0.0
	var highest := 0.0
	for i in 300:
		movements.drag(0.0)
		lowest = minf(lowest, dragger.global_position.y - home.y)
		if i > 200:
			highest = maxf(highest, absf(dragger.global_position.y - home.y))
	check(lowest < -5.0, "a jiggling layer overshoots its rest position", lowest)
	check(highest < 0.5, "and then settles", highest)
	sprite.sprite_data.jiggle_stiffness = 0.0
	movements.drag(0.0)
	check(movements.jiggle_velocity == Vector2.ZERO, "stiffness 0 turns the spring off")
	await clear()


func test_cycle_hotkeys() -> void:
	var sprites := [add_sprite(Vector2.ZERO), add_sprite(Vector2.ZERO), add_sprite(Vector2.ZERO)]
	var ids := []
	for i in 3:
		sprites[i].sprite_id = 9001 + i
		sprites[i].sprite_data.is_cycle = true
		sprites[i].save_state(0)
		ids.append(sprites[i].sprite_id)
	var cycle := {toggle = key_event(KEY_F10), forward = key_event(KEY_F8), backward = key_event(KEY_F9), sprites = ids, pos = 0, last_sprite = ids[0], active = false}
	Global.settings_dict.cycles.assign([cycle])
	var seen := []
	for key in [KEY_F8, KEY_F8, KEY_F8, KEY_F9]:
		await press(key)
		seen.append(cycle.pos)
	check(seen == [1, 2, 0, 2], "cycle hotkeys move one step per press", seen)
	check(sprites.map(func(sprite): return sprite.get_node("%Sprite2D").visible) == [false, false, true], "only the chosen sprite shows")
	await press(KEY_F10)
	check(!cycle.active, "the toggle hotkey switches the cycle off once")
	Global.settings_dict.cycles.clear()
	await clear()
