class_name HudOrders
extends Control


@onready var ui_order =%Orders
@onready var ui_steps =%ItemList

var orders:Array[Order]


func _ready() -> void:	
	create_order_buttons()

	if not ui_steps.is_empty():
		show_order(orders[0])


func create_order_buttons() -> void:
	for order in orders:
		var button = Button.new()
		button.text = order.recipe_name
		button.pressed.connect(show_order.bind(order))
		ui_order.add_child(button)


func show_order(order: Order) -> void:
	for step in order.completed_steps:
		ui_steps.add_item(
			str(step).capitalize()
		)
		
func _setOrders(ord:Array[Order]):
	orders=ord
