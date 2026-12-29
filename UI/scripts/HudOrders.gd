class_name HudOrders
extends Control

@onready var ui_order: VBoxContainer = %Steps
@onready var ui_steps: ItemList = %ItemList

var orders: Array[Order] = []
var trackedOrders: Array[Order] = []
var order_buttons: Dictionary = {}
var displayed_order: Order

func create_order_buttons() -> void:
	for old_order in trackedOrders.duplicate():
		if orders.has(old_order):
			continue
		var button = order_buttons.get(old_order) as Button
		if is_instance_valid(button):
			button.hide()
			button.queue_free()
		order_buttons.erase(old_order)
		trackedOrders.erase(old_order)

	for order in orders:
		if not is_instance_valid(order) or trackedOrders.has(order):
			continue
		var button = Button.new()
		button.text = order.element.recipe_name
		button.pressed.connect(show_order.bind(order))
		ui_order.add_child(button)
		order_buttons[order] = button
		trackedOrders.append(order)

func show_order(order: Order) -> void:
	ui_steps.clear()
	displayed_order = null
	if not is_instance_valid(order) or not orders.has(order):
		return

	displayed_order = order
	for i in range(order.element.steps.size()):
		var step_name = order.element.get_step_label(i)
		var completed = i < order.completed_steps.size()
		var prefix = "✓ " if completed else "○ "
		ui_steps.add_item(prefix + step_name)

func refresh_order(order: Order) -> void:
	if displayed_order == order:
		show_order(order)

func _setOrders(new_orders: Array[Order]) -> void:
	orders.assign(new_orders)
	create_order_buttons()
	if is_instance_valid(displayed_order) and orders.has(displayed_order):
		show_order(displayed_order)
	elif not orders.is_empty():
		show_order(orders[0])
	else:
		show_order(null)
