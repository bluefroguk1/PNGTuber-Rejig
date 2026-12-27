extends Tree

var held_item: Array[TreeItem] = []

func _get_drag_data(_at_position: Vector2) -> Variant:
	drop_mode_flags = 3
	held_item.clear()
	for entry in Global.held_sprites:
		if entry.treeitem && is_instance_valid(entry.treeitem):
			held_item.append(entry.treeitem)
	if held_item.is_empty():
		return null
	return {"tree_items": held_item}

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if data is Dictionary && data.has("tree_items"):
		var items = data["tree_items"]
		return items is Array && items.size() > 0 && items[0] is TreeItem
	return false

func _drop_data(at_position: Vector2, data: Variant) -> void:
	if data is Dictionary && data.has("tree_items"):
		var items: Array = data["tree_items"]
		if !items.is_empty():
			var other: TreeItem = get_item_at_position(at_position)
			for item in items:
				if valid_items(item, other):
					move_stuff(item, other, at_position)
	
	held_item.clear()

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END:
		held_item.clear()

func move_stuff(item: TreeItem, other_item: TreeItem, at_position: Vector2) -> void:
	if item == other_item or other_item in get_all_layeritems(item, true): return

	var drop : int = get_drop_section_at_position(at_position)
	if other_item == get_root():
		drop = 0
	var old_parent : TreeItem = item.get_parent()
	var old_index : int = item.get_index()
	var new_parent : TreeItem = other_item if drop == 0 else other_item.get_parent()

	if drop == 0 or old_parent != new_parent:
		old_parent.remove_child(item)
		new_parent.add_child(item)
	if drop == 1:
		item.move_after(other_item)
	elif drop == -1:
		item.move_before(other_item)

	update_sprite_parent(item)
	UndoRedoManager.push_data(add_to_undo_history(item, old_parent, old_index))
	Global.reinfo.emit()
	await get_tree().physics_frame
	recolor_layer()

## Puts [param item] at [param index] under [param parent]. Used by undo and redo.
func place_item(item: TreeItem, parent: TreeItem, index: int) -> void:
	if item.get_parent():
		item.get_parent().remove_child(item)
	parent.add_child(item)
	if index < parent.get_child_count() - 1:
		item.move_before(parent.get_child(index))
	update_sprite_parent(item)

## Makes the scene match the list: same parent, and same order among the siblings.
func update_sprite_parent(item: TreeItem) -> void:
	var parent : TreeItem = item.get_parent()
	var parent_data = parent.get_metadata(0)
	item.get_metadata(0).sprite_object.move_to_parent(parent_data.sprite_object if parent_data else null)
	for child in parent.get_children():
		var sprite : SpriteObject = child.get_metadata(0).sprite_object
		sprite.get_parent().move_child(sprite, -1)

func valid_items(item: Variant, other: Variant) -> bool:
	return item != null and is_instance_valid(item) and other != null and is_instance_valid(other) and other is TreeItem

func add_to_undo_history(item, old_parent, old_index) -> Dictionary:
	return {
		tree = self,
		item = item,
		old_parent = old_parent,
		new_parent = item.get_parent(),
		old_index = old_index,
		new_index = item.get_index()
	}

func recolor_layer() -> void:
	%LayersScripts.correct_recolor()

func get_all_layeritems(layeritem: TreeItem, recursive: bool) -> Array:
	var children: Array = []
	for child in layeritem.get_children():
		children.append(child)
		if recursive and child.get_child_count() > 0:
			children.append_array(get_all_layeritems(child, true))
	return children

func get_all_layeritems_with_parent(layeritem, recursive) -> Array:
	var children := []
	for child in layeritem.get_children():
		children.append({child = child, parent = layeritem})
		
		if recursive and child.get_child_count():
			children.append_array(get_all_layeritems_with_parent(child, true))
		
	return children
