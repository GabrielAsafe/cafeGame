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


# Lifecycle methods
#move o item pelo mapa para o placement
func _process(_delta: float) -> void:
	if is_instance_valid(selected_furniture):
		selected_furniture.move_to(selected_furniture.get_global_mouse_position())

func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(selected_furniture):
		return

	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				place_selected()
				get_viewport().set_input_as_handled()

			MOUSE_BUTTON_RIGHT:
				remove_selected()
				get_viewport().set_input_as_handled()

# Public methods
func setup(book: FurnitureBook) -> void:
	furniture_book = book
	furniture_book.item_selected.connect(on_furniture_selected)


func register_room(room: Room) -> void:
	selected_furniture = null

	furniture_container = room.get_node_or_null("MovableFurniture")

	if furniture_container == null:
		return

	for child in furniture_container.get_children():
		if child is Furniture:
			register_furniture(child)

func on_furniture_selected(img: Texture2D) -> void:
	if not is_instance_valid(furniture_container):
		return
	
	if not is_instance_valid(selected_furniture):
		selected_furniture = FURNITURE_SCENE.instantiate() as Furniture #instancia
		furniture_container.add_child(selected_furniture)# adiciona na node host
		register_furniture(selected_furniture)#
	selected_furniture.set_sprite(img) #define a imagem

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
	
	furniture.RequestRemoval.connect(removeFurniture.bind(furniture))

func select_furniture(furniture: Furniture) -> void:
	if not editing_enabled:
		return
	selected_furniture = furniture
	selected_furniture.modulate.a = 0.5

func remove_selected() -> void:
	if is_instance_valid(selected_furniture):
		selected_furniture.queue_free()
		selected_furniture = null

func place_selected() -> void:
	if is_instance_valid(selected_furniture):
		selected_furniture.modulate.a = 1.0
		selected_furniture = null

func set_editing_enabled(enabled: bool) -> void:
	editing_enabled = enabled
	
func removeFurniture(furniture: Furniture) ->void:
	furniture.queue_free()

func _on_furniture_clicked(	_viewport: Node,event: InputEvent,	_shape_idx: int,	furniture: Furniture) -> void:
	if is_instance_valid(selected_furniture):
		return

	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				furniture.control.show()
				select_furniture(furniture)

			MOUSE_BUTTON_RIGHT:
				removeFurniture(furniture)
