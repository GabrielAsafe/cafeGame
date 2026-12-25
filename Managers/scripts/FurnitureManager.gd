class_name FurnitureManager
extends Node

# Exports
@export var furniture_scene: PackedScene
const FURNITURE_SCENE = preload("res://Entities/Furniture.tscn")

# References
var furniture_book: FurnitureBook
var furniture_container: Node2D # local na cena principal onde ancoramos as furnitures
var selected_furniture: Furniture


# Lifecycle methods
func _process(_delta: float) -> void:
	if is_instance_valid(selected_furniture):
		selected_furniture.move_to(selected_furniture.get_global_mouse_position())

func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(selected_furniture):
		return

	#if event.is_action_pressed("rotate_furniture"):
		#rotate_selected()

	elif event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			place_selected()
			get_viewport().set_input_as_handled()

# Public methods
func setup(book: FurnitureBook, container: Node2D) -> void:
	furniture_book = book
	furniture_container = container
	furniture_book.item_selected.connect(on_furniture_selected)

func on_furniture_selected(img: Texture2D) -> void:
	if not is_instance_valid(selected_furniture):
		selected_furniture = FURNITURE_SCENE.instantiate() as Furniture
		furniture_container.add_child(selected_furniture)
	selected_furniture.set_sprite(img)


func rotate_selected() -> void:
	if is_instance_valid(selected_furniture):
		selected_furniture.flip_horizontally()


func enlarge_selected() -> void:
	if is_instance_valid(selected_furniture):
		selected_furniture.increase_scale()

func select_furniture(furniture: Furniture) -> void:
	selected_furniture = furniture

func place_selected() -> void:
	selected_furniture = null
