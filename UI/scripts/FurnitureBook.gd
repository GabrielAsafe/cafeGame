class_name FurnitureBook
extends Control

signal item_selected(item: Texture2D)

@export_category("Items")
@export var items: Array[Texture2D] = []

@onready var lista: ItemList = %ItemList


func _ready() -> void:
	lista.icon_scale = 0.3
	lista.max_columns = 4

	for item in items:
		lista.add_icon_item(item)


func _on_item_list_item_clicked(index: int,	_at_position: Vector2,	mouse_button_index: int) -> void:
	if mouse_button_index == MOUSE_BUTTON_LEFT:
		item_selected.emit(items[index -1])
