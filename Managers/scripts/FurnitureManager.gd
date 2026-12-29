#seleção, colocação, remoção e validação	Construção dos menus
class_name FurnitureManager
extends Node

# Exports
@export var furniture_scene: PackedScene
const FURNITURE_SCENE = preload("res://Entities/Furniture.tscn")

# References
var furniture_book: FurnitureBook
var furniture_container: Node2D # local na cena principal onde ancoramos as furnitures
var selected_furniture: Furniture
var editing_enabled: bool = false
var new_preview: bool = false


# Lifecycle methods
#move o item pelo mapa para o placement
func _process(_delta: float) -> void:
	if not editing_enabled or not new_preview or not is_instance_valid(selected_furniture):
		return
	if get_viewport().gui_get_hovered_control() != null:
		return
	selected_furniture.move_to(selected_furniture.get_global_mouse_position())

func _unhandled_input(event: InputEvent) -> void:
	if not editing_enabled or not is_instance_valid(selected_furniture):
		return

	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				selected_furniture.move_to(selected_furniture.get_global_mouse_position())
				place_selected()
				get_viewport().set_input_as_handled()

			MOUSE_BUTTON_RIGHT:
				remove_selected()
				get_viewport().set_input_as_handled()

# Public methods
func setup(book: FurnitureBook) -> void:
	furniture_book = book
	furniture_book.item_selected.connect(on_furniture_selected)


func suspend_room() -> void:
	_end_selection()
	furniture_container = null

func register_room(room: Room) -> void:
	selected_furniture = null

	furniture_container = room.get_node_or_null("MovableFurniture")

	if furniture_container == null:
		return

	for child in furniture_container.get_children():
		if child is Furniture:
			register_furniture(child)

func on_furniture_selected(img: Texture2D) -> void:
	if not editing_enabled or not is_instance_valid(furniture_container):
		return

	# Catalog clicks replace only an unplaced preview, not existing decor.
	if is_instance_valid(selected_furniture) and not new_preview:
		place_selected()
	if not is_instance_valid(selected_furniture):
		selected_furniture = FURNITURE_SCENE.instantiate() as Furniture
		furniture_container.add_child(selected_furniture)
		register_furniture(selected_furniture)
		new_preview = true
		selected_furniture.modulate.a = 0.5
		selected_furniture.collisionShapeHurbox.set_deferred("disabled", true)
		selected_furniture.hitbox.input_pickable = false
		selected_furniture.move_to(selected_furniture.get_global_mouse_position())

	selected_furniture.set_sprite(img)

func rotate_selected() -> void:
	if is_instance_valid(selected_furniture):
		selected_furniture.flip_horizontally()

func enlarge_selected(val: float) -> void:
	if is_instance_valid(selected_furniture):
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

func select_furniture(furniture: Furniture) -> void:
	if not editing_enabled:
		return
	selected_furniture = furniture
	new_preview = false
	selected_furniture.modulate.a = 0.5
	selected_furniture.control.show()

func remove_selected() -> void:
	if is_instance_valid(selected_furniture):
		removeFurniture(selected_furniture)

func place_selected() -> void:
	if not is_instance_valid(selected_furniture):
		return
	selected_furniture.modulate.a = 1.0
	selected_furniture.control.hide()
	if new_preview:
		selected_furniture.collisionShapeHurbox.set_deferred("disabled", false)
		selected_furniture.hitbox.input_pickable = true
	selected_furniture = null
	new_preview = false

func _end_selection() -> void:
	if new_preview and is_instance_valid(selected_furniture):
		selected_furniture.queue_free()
		selected_furniture = null
		new_preview = false
	else:
		place_selected()

func set_editing_enabled(enabled: bool) -> void:
	if not enabled:
		_end_selection()
	editing_enabled = enabled

func removeFurniture(furniture: Furniture) -> void:
	if not editing_enabled or not is_instance_valid(furniture):
		return
	if selected_furniture == furniture:
		selected_furniture = null
		new_preview = false
	furniture.queue_free()

func _on_placement_confirmed(furniture: Furniture) -> void:
	if editing_enabled and selected_furniture == furniture:
		place_selected()

func _on_furniture_clicked(	_viewport: Node,event: InputEvent,	_shape_idx: int,	furniture: Furniture) -> void:
	if not editing_enabled or is_instance_valid(selected_furniture):
		return

	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				select_furniture(furniture)

			MOUSE_BUTTON_RIGHT:
				removeFurniture(furniture)
