extends Node

## Duplicating nested layers, undo/redo, the model optimiser's trim pass and
## which models count as using face tracking.
##
## Writes settings and a model, so run it like test_app.gd:
##   HOME=<empty folder> godot --headless --path <copy> res://tests/test_fork_fixes.tscn
## The process exits with code 1 when any check fails.

var failures := 0


func _ready() -> void:
	await wait(1.5)
	await test_duplicate_nested()
	await test_redo_after_new_edit()
	await test_trim_leaves_layers_alone()
	test_model_uses_tracking()
	print("%d check(s) failed" % failures if failures else "All checks passed")
	get_tree().quit(1 if failures else 0)


func check(condition: bool, description: String, detail: Variant = "") -> void:
	if condition:
		print("  ok   ", description)
	else:
		failures += 1
		printerr("  FAIL ", description, " ", detail)


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func sprites() -> Array:
	return get_tree().get_nodes_in_group("Sprites")


func by_id(id) -> Node:
	for sprite in sprites():
		if sprite.sprite_id == id:
			return sprite
	return null


func load_demo() -> void:
	SaveAndLoad.load_file("res://DemoModels/PickleModel.pngRemix")
	await wait(2.5)


func nest(child, parent) -> void:
	child.parent_id = parent.sprite_id
	Global.reparent_objects.emit([child])
	Global.reparent_layers.emit(sprites())
	await wait(0.3)
	child.save_state(0)
	child.get_state(0)
	await wait(0.3)


## Duplicates the selection and returns only the new sprites.
func duplicate_layers(selection: Array) -> Array:
	var before := sprites()
	Global.held_sprites.assign(selection)
	for node in get_tree().root.find_children("*", "", true, false):
		if node.has_method("_on_duplicate_button_pressed"):
			node._on_duplicate_button_pressed()
			break
	await wait(1.0)
	return sprites().filter(func(s): return s not in before)


func test_duplicate_nested() -> void:
	await load_demo()
	var list := sprites()
	list[0].position += Vector2(100, 50)
	list[0].save_state(0)
	await nest(list[1], list[0])
	await nest(list[2], list[1])

	var copies: Array = await duplicate_layers([list[1]])
	check(copies.size() == 2, "a layer and its child are copied once each", copies.size())
	for copy in copies:
		var original = list[1] if copy.sprite_name == "Duplicate" + list[1].sprite_name else list[2]
		check(copy.global_position.distance_to(original.global_position) < 1.0,
				"%s sits on its original" % copy.sprite_name, copy.global_position - original.global_position)
		check(copy.treeitem.get_parent() == by_id(copy.parent_id).treeitem,
				"%s is listed under its parent" % copy.sprite_name)

	copies = await duplicate_layers([list[1], list[2]])
	check(copies.size() == 2, "selecting parent and child does not copy the child twice", copies.size())


func test_redo_after_new_edit() -> void:
	await load_demo()
	var sprite = sprites()[0]
	var edit := func(from: int, to: int):
		sprite.sprite_data.z_index = to
		sprite.save_state(0)
		UndoRedoManager.push_data([{node = sprite, action = "z_index", value = from, new_val = to, state = 0}])
	UndoRedoManager.undo_data.clear()
	UndoRedoManager.redo_data.clear()
	edit.call(0, 5)
	UndoRedoManager.undo()
	edit.call(0, 9)
	UndoRedoManager.redo()
	check(sprite.sprite_data.z_index == 9, "redo after a new edit keeps the new value", sprite.sprite_data.z_index)


func test_trim_leaves_layers_alone() -> void:
	await load_demo()
	var list := sprites()
	await nest(list[1], list[0])
	# An image trimmed when it was imported already carries its shift.
	list[1].referenced_data.offset = Vector2(41, -11)
	list[1].states[0].offset = Vector2(41, -11)
	list[1].get_state(0)
	Global.settings_dict.trimmed = false
	var before := {}
	for s in sprites():
		before[s.sprite_id] = [s.states[0].offset, s.states[0].position]
	var path := OS.get_user_data_dir().path_join("trim_test.pngRemix")
	SaveAndLoad.save_model(path)
	SaveAndLoad.import_trimmed = true
	SaveAndLoad.load_file(path)
	await wait(2.0)
	SaveAndLoad.import_trimmed = false
	var moved := 0
	for s in sprites():
		var old: Array = before[s.sprite_id]
		if not s.states[0].offset.is_equal_approx(old[0]) or s.states[0].position.distance_to(old[1]) > 1.5:
			moved += 1
	check(moved == 0, "trimming an already trimmed model moves nothing", moved)
	DirAccess.remove_absolute(path)


func test_model_uses_tracking() -> void:
	var uses := func(state: Dictionary) -> bool:
		return OpenSeeFaceProcess.model_uses_tracking([{states = [state]}])
	check(not uses.call({}), "a plain model does not start the tracker")
	check(uses.call({follow_eye = 1}), "eye following starts the tracker")
	check(uses.call({follow_type = 17, udp_pos = 1}), "head position following starts the tracker")
	check(not uses.call({follow_type = 17, udp_pos = 0}), "a switched-off UDP follow does not")
