class_name FurnitureManager
extends Node

var selected_furniture: Furniture


func _process(_delta: float) -> void:
	if is_instance_valid(selected_furniture):
		var mouse_position = selected_furniture.get_global_mouse_position()
		selected_furniture.move_to(mouse_position)


func rotate_selected() -> void:
	if is_instance_valid(selected_furniture):
		selected_furniture.flip_horizontally()


func enlarge_selected() -> void:
	if is_instance_valid(selected_furniture):
		selected_furniture.increase_scale()
