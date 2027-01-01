# Selection, placement and removal. The room remains the owner of its furniture.
class_name FurnitureManager
extends Node

enum PlacementState { NONE, PLACING_NEW, SELECTED, MOVING_EXISTING }

@export var furniture_scene: PackedScene
@export var prevent_overlaps: bool = true
@export_flags_2d_physics var placement_collision_mask: int = 1
const FURNITURE_SCENE = preload("res://Entities/Furniture.tscn")

var furniture_book: FurnitureBook
var furniture_container: Node2D
var selected_furniture: Furniture
var keyboard_preview := false
var editing_enabled: bool = false
var placement_state: PlacementState = PlacementState.NONE

var _original_transform: Transform2D
var _original_flip_h: bool
var _original_flip_v: bool
var _original_color: Color
var _original_z: int
var _original_collision_disabled: bool
var _original_pickable: bool
var _confirm_requested: bool = false
var _confirm_position: Vector2
var _last_pick_frame: int = -1
signal furniture_changed
var _saved_rooms: Dictionary = {}
var _room_key: String = ""


func _is_placing() -> bool:
	return placement_state in [PlacementState.PLACING_NEW, PlacementState.MOVING_EXISTING]


# The physics space is queried here, not from GUI callbacks.
func _physics_process(_delta: float) -> void:
	if not editing_enabled or not _is_placing() or not is_instance_valid(selected_furniture):
		return

	if _confirm_requested:
		selected_furniture.move_to(_confirm_position)
	elif not keyboard_preview and get_viewport().gui_get_hovered_control() == null:
		selected_furniture.move_to(selected_furniture.get_global_mouse_position())

	var valid := _can_place(selected_furniture)
	_update_preview_color(valid)

	if _confirm_requested:
		_confirm_requested = false
		if valid:
			_finish_selection()


# Editing shortcuts also work when the catalog has keyboard focus.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		keyboard_preview = false
	if editing_enabled and event is InputEventKey and event.pressed and _is_placing():
		var delta_pos := Vector2.ZERO
		match event.keycode:
			KEY_LEFT: delta_pos.x = -16
			KEY_RIGHT: delta_pos.x = 16
			KEY_UP: delta_pos.y = -16
			KEY_DOWN: delta_pos.y = 16
			KEY_R:
				if not event.echo:
					rotate_selected()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_confirm_position = selected_furniture.global_position
				_confirm_requested = true
		if not delta_pos.is_zero_approx() or event.keycode in [KEY_R, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			keyboard_preview = true
			selected_furniture.global_position += delta_pos
			get_viewport().set_input_as_handled()
			return
	if not editing_enabled or not is_instance_valid(selected_furniture) or not event is InputEventKey or event.is_echo():
		return

	if event.is_action_pressed("move_furniture") and placement_state == PlacementState.SELECTED:
		move_selected()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		_end_selection()
		get_viewport().set_input_as_handled()


# GUI controls get the first chance to consume pointer clicks.
func _unhandled_input(event: InputEvent) -> void:
	if not editing_enabled or not is_instance_valid(selected_furniture):
		return
	if get_viewport().gui_get_hovered_control() != null:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and _is_placing():
			_confirm_position = selected_furniture.get_global_mouse_position()
			_confirm_requested = true
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_end_selection()
			get_viewport().set_input_as_handled()


func setup(book: FurnitureBook) -> void:
	furniture_book = book
	if not furniture_book.item_selected.is_connected(on_furniture_selected):
		furniture_book.item_selected.connect(on_furniture_selected)


func suspend_room() -> void:
	_end_selection()
	_snapshot_room()
	_room_key = ""
	furniture_container = null


func register_room(room: Room) -> void:
	var marker := room.get_node_or_null("Markers/Station13")
	if room.customer_mode == Room.CustomerMode.CAFE and marker and not marker.has_node("Computer"):
		var pc := preload("res://Entities/Computer.tscn").instantiate()
		marker.add_child(pc)
		pc.get_node("InteractionArea").connect("interacted", func(): room.story_interaction_requested.emit("research_pc"))
	_end_selection()
	_room_key = room.scene_file_path
	furniture_container = room.get_node_or_null("MovableFurniture") as Node2D
	if furniture_container == null:
		return
	_restore_room(room)
	for child in furniture_container.get_children():
		if child is Furniture:
			register_furniture(child)


func on_furniture_selected(img: Texture2D) -> void:
	if not editing_enabled or img == null or not is_instance_valid(furniture_container):
		return

	# Reuse a new, unplaced preview; never change the sprite of existing decor.
	if placement_state == PlacementState.PLACING_NEW and is_instance_valid(selected_furniture):
		selected_furniture.set_sprite(img)
		_confirm_requested = false
		return

	_end_selection()
	var packed := furniture_scene if furniture_scene != null else FURNITURE_SCENE
	var instance := packed.instantiate()
	var furniture := instance as Furniture
	if furniture == null:
		instance.free()
		return
	furniture_container.add_child(furniture)
	register_furniture(furniture)
	furniture.set_sprite(img)
	furniture.move_to(furniture.get_global_mouse_position())
	_remember_selection(furniture)
	placement_state = PlacementState.PLACING_NEW
	_begin_preview()


func rotate_selected() -> void:
	if editing_enabled and is_instance_valid(selected_furniture):
		selected_furniture.flip_horizontally()


func enlarge_selected(val: float) -> void:
	if editing_enabled and is_instance_valid(selected_furniture):
		selected_furniture.scale_item(val)


func register_furniture(furniture: Furniture) -> void:
	furniture.hitbox.input_pickable = true
	var callback = _on_furniture_clicked.bind(furniture)
	if not furniture.hitbox.input_event.is_connected(callback):
		furniture.hitbox.input_event.connect(callback)
	var removal_callback = removeFurniture.bind(furniture)
	if not furniture.RequestRemoval.is_connected(removal_callback):
		furniture.RequestRemoval.connect(removal_callback)
	var placement_callback = _on_placement_confirmed.bind(furniture)
	if not furniture.PlacementConfirmed.is_connected(placement_callback):
		furniture.PlacementConfirmed.connect(placement_callback)


func _remember_selection(furniture: Furniture) -> void:
	selected_furniture = furniture
	_original_transform = furniture.global_transform
	_original_flip_h = furniture.sprite.flip_h
	_original_flip_v = furniture.sprite.flip_v
	_original_color = furniture.sprite.self_modulate
	_original_z = furniture.z_index
	_original_collision_disabled = furniture.collisionShapeHurbox.disabled
	_original_pickable = furniture.hitbox.input_pickable
	_confirm_requested = false


func select_furniture(furniture: Furniture) -> void:
	if is_instance_valid(furniture) and furniture.has_meta("occupied"):
		return
	if not editing_enabled or _is_placing() or not is_instance_valid(furniture):
		return
	if selected_furniture == furniture:
		return
	_end_selection()
	_remember_selection(furniture)
	placement_state = PlacementState.SELECTED
	furniture.sprite.self_modulate = _original_color * Color(1.0, 1.0, 1.0, 0.80)
	furniture.sync_editor_controls()
	furniture.control.show()


func move_selected() -> void:
	if placement_state != PlacementState.SELECTED or not is_instance_valid(selected_furniture):
		return
	placement_state = PlacementState.MOVING_EXISTING
	_begin_preview()


func _begin_preview() -> void:
	selected_furniture.control.hide()
	selected_furniture.collisionShapeHurbox.set_deferred("disabled", true)
	selected_furniture.hitbox.input_pickable = false
	selected_furniture.z_index = clampi(_original_z + 50, -4096, 4096)
	_update_preview_color(true)


func _update_preview_color(valid: bool) -> void:
	var tint := Color(0.82, 1.0, 0.84, 0.65) if valid else Color(1.0, 0.4, 0.4, 0.65)
	selected_furniture.sprite.self_modulate = _original_color * tint


func _can_place(furniture: Furniture) -> bool:
	if not prevent_overlaps or placement_collision_mask == 0 or _original_collision_disabled:
		return true

	var collision: CollisionShape2D = furniture.collisionShapeHurbox
	if collision.shape == null:
		return true

	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = collision.shape
	query.transform = collision.global_transform
	query.collision_mask = placement_collision_mask
	query.collide_with_bodies = true
	query.collide_with_areas = false
	query.exclude = [furniture.get_rid()]

	return furniture.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func remove_selected() -> void:
	if is_instance_valid(selected_furniture):
		removeFurniture(selected_furniture)


func place_selected() -> void:
	if not is_instance_valid(selected_furniture):
		return
	if _is_placing():
		# Confirm at the last preview position; physics validates before commit.
		_confirm_position = selected_furniture.global_position
		_confirm_requested = true
	else:
		_finish_selection()


func _restore_appearance() -> void:
	selected_furniture.sprite.self_modulate = _original_color
	selected_furniture.z_index = _original_z
	selected_furniture.control.hide()
	selected_furniture.collisionShapeHurbox.set_deferred("disabled", _original_collision_disabled)
	selected_furniture.hitbox.input_pickable = _original_pickable


func _finish_selection() -> void:
	if is_instance_valid(selected_furniture):
		_restore_appearance()
	selected_furniture = null
	placement_state = PlacementState.NONE
	_confirm_requested = false
	furniture_changed.emit()


# Cancel never deletes a previously placed piece. Restore all edits since selection.
func _end_selection() -> void:
	if is_instance_valid(selected_furniture):
		if placement_state == PlacementState.PLACING_NEW:
			selected_furniture.queue_free()
		elif placement_state in [PlacementState.SELECTED, PlacementState.MOVING_EXISTING]:
			selected_furniture.global_transform = _original_transform
			selected_furniture.sprite.flip_h = _original_flip_h
			selected_furniture.sprite.flip_v = _original_flip_v
			selected_furniture.sync_editor_controls()
			_restore_appearance()
	selected_furniture = null
	placement_state = PlacementState.NONE
	_confirm_requested = false


func set_editing_enabled(enabled: bool) -> void:
	if not enabled:
		_end_selection()
	editing_enabled = enabled
	if enabled:
		var list := furniture_book.tab_container.get_current_tab_control() as ItemList
		if list and list.item_count > 0:
			list.select(0)
			list.grab_focus.call_deferred()


# Existing furniture can only be deleted deliberately via its Remove button.
func removeFurniture(furniture: Furniture) -> void:
	if not editing_enabled or not is_instance_valid(furniture):
		return
	if selected_furniture == furniture:
		selected_furniture = null
		placement_state = PlacementState.NONE
		_confirm_requested = false
	furniture.queue_free()
	furniture_changed.emit()


func _on_placement_confirmed(furniture: Furniture) -> void:
	if editing_enabled and selected_furniture == furniture:
		place_selected()


func _on_furniture_clicked(_viewport: Node, event: InputEvent, _shape_idx: int, furniture: Furniture) -> void:
	if not editing_enabled or _is_placing():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# Multiple overlapping areas can receive the same picking event.
		var frame := Engine.get_physics_frames()
		if frame == _last_pick_frame:
			return
		_last_pick_frame = frame
		select_furniture(furniture)
		get_viewport().set_input_as_handled()

func _snapshot_room() -> void:
	if _room_key.is_empty() or not is_instance_valid(furniture_container):
		return
	if furniture_container.get_parent().has_meta("mel_furniture_restore_failed"):
		return
	var values: Array = []
	for child in furniture_container.get_children():
		if not child is Furniture or child.is_queued_for_deletion():
			continue
		var item := child as Furniture
		if item == selected_furniture and placement_state == PlacementState.PLACING_NEW:
			continue
		if item.sprite.texture == null or item.sprite.texture.resource_path.is_empty():
			continue
		var transform_value := item.transform
		var flip_h := item.sprite.flip_h
		var flip_v := item.sprite.flip_v
		var stored_z := item.z_index
		if item == selected_furniture and placement_state != PlacementState.NONE:
			transform_value = furniture_container.global_transform.affine_inverse() * _original_transform
			flip_h = _original_flip_h
			flip_v = _original_flip_v
			stored_z = _original_z
		values.append({"texture": item.sprite.texture.resource_path, "transform": transform_value,
			"flip_h": flip_h, "flip_v": flip_v, "z": stored_z})
	_saved_rooms[_room_key] = values

func _restore_room(room: Room) -> void:
	if room.has_meta("mel_furniture_restored"):
		return
	room.set_meta("mel_furniture_restored", true)
	if not _saved_rooms.has(_room_key):
		return
	var values = _saved_rooms[_room_key]
	if not values is Array:
		return
	# Check every texture before touching the author's room furniture.
	for value in values:
		if not value is Dictionary or not ResourceLoader.exists(str(value.get("texture", "")), "Texture2D"):
			room.set_meta("mel_furniture_restore_failed", true)
			push_warning("Saved furniture texture missing; keeping previous save and leaving room unchanged")
			return
	for child in furniture_container.get_children():
		if child is Furniture:
			furniture_container.remove_child(child)
			child.queue_free()
	for value in values:
		var packed := furniture_scene if furniture_scene != null else FURNITURE_SCENE
		var item := packed.instantiate() as Furniture
		if item == null:
			continue
		furniture_container.add_child(item)
		item.set_sprite(load(str(value["texture"])) as Texture2D)
		item.transform = value.get("transform", Transform2D.IDENTITY)
		item.sprite.flip_h = bool(value.get("flip_h", false))
		item.sprite.flip_v = bool(value.get("flip_v", false))
		item.z_index = int(value.get("z", 0))
		item.sync_editor_controls()
		item.control.hide()

func get_save_data() -> Dictionary:
	_snapshot_room()
	return {"rooms": _saved_rooms.duplicate(true)}

func restore_save_data(data: Dictionary) -> void:
	var values = data.get("rooms", {})
	_saved_rooms = values.duplicate(true) if values is Dictionary else {}

func seat_customer(customer: Customer, recipe: Recipe) -> bool:
	if not is_instance_valid(furniture_container) or not is_instance_valid(customer.leave_path):
		return false
	var chairs: Array[Furniture] = []
	var tables: Array[Furniture] = []
	for item in furniture_container.get_children():
		if not item is Furniture or item == selected_furniture or item.has_meta("occupied") or not item.sprite.texture:
			continue
		var path: String = item.sprite.texture.resource_path.to_lower()
		if "chair" in path:
			chairs.append(item)
		elif "table" in path:
			tables.append(item)
	for chair in chairs:
		for table in tables:
			var gap := (chair.global_position - table.global_position).abs()
			if gap.x < 20 or gap.x > 320 or gap.y > 110:
				continue
			var visit = preload("res://Entities/scripts/CafeVisit.gd").new()
			if visit.book(customer, chair, table, recipe):
				return true
			visit.free()
	return false
