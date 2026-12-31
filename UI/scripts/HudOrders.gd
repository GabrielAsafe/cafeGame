class_name HudOrders
extends Control

# Node references
@onready var ui_order: VBoxContainer = $Panel/Steps/orders

# Orders panel
@onready var order_name_orders: Label = %OrderNameOrders
@onready var steps_completed: Label = %StepsCompleted
@onready var status_order: Label = %StatusOrder

# Details panel
@onready var order_name_details: Label = %OrderNameDetails
@onready var status_details: Label = %StatusDetails
@onready var progress: ProgressBar = %ProgressBar
@onready var ui_steps: ItemList = %ItemList

# Next step
@onready var next_step_title: Label = %NexStepTitle
@onready var next_step_description: Label = %NexStepDescription

# Variables
var orders: Array[Order] = []
var trackedOrders: Array[Order] = []
var order_buttons: Dictionary = {}
var displayed_order: Order


# Lifecycle methods
func _ready() -> void:
	clear_order()


# Public methods
func create_order_buttons() -> void:
	for old_order in trackedOrders.duplicate():
		if is_instance_valid(old_order) and orders.has(old_order):
			continue

		var button = order_buttons.get(old_order) as Button

		if is_instance_valid(button):
			button.hide()
			button.queue_free()

		order_buttons.erase(old_order)
		trackedOrders.erase(old_order)

	for order in orders:
		if not is_instance_valid(order) or order.element == null:
			continue

		if trackedOrders.has(order):
			update_order_button(order)
			continue

		var button = Button.new()
		button.text = get_order_button_text(order)
		button.pressed.connect(show_order.bind(order))

		ui_order.add_child(button)

		order_buttons[order] = button
		trackedOrders.append(order)


func show_order(order: Order) -> void:
	ui_steps.clear()
	displayed_order = null

	if not is_instance_valid(order):
		clear_order()
		return

	if not orders.has(order) or order.element == null:
		clear_order()
		return

	displayed_order = order

	updateOrderDetails(order)
	update_steps(order)
	update_next_step(order)


func refresh_order(order: Order) -> void:
	if not is_instance_valid(order):
		return

	update_order_button(order)

	if displayed_order == order:
		show_order(order)


func _setOrders(new_orders: Array[Order]) -> void:
	orders.assign(new_orders)
	create_order_buttons()

	if is_instance_valid(displayed_order) and orders.has(displayed_order):
		show_order(displayed_order)
		return

	for order in orders:
		if is_instance_valid(order) and order.element != null:
			show_order(order)
			return

	show_order(null)


# Order details
func updateOrderDetails(order: Order) -> void:
	var total: int = order.element.steps.size()
	var completed: int = mini(order.completed_steps.size(), total)

	order_name_orders.text = order.element.recipe_name
	steps_completed.text = "%d / %d steps" % [completed, total]

	order_name_details.text = order.element.recipe_name

	progress.max_value = maxi(1, total)
	progress.value = completed

	var state_text: String
	var state_color: Color

	match order.current_state:
		Order.OrderState.PENDING:
			state_text = "In preparation"
			state_color = Color.ORANGE

		Order.OrderState.COMPLETE:
			state_text = "Completed"
			state_color = Color.LIGHT_GREEN

		Order.OrderState.CANCELD:
			state_text = "Cancelled"
			state_color = Color.INDIAN_RED

		_:
			state_text = "Unknown"
			state_color = Color.WHITE

	status_order.text = state_text
	status_order.modulate = state_color

	status_details.text = state_text
	status_details.modulate = state_color


func update_steps(order: Order) -> void:
	ui_steps.clear()

	for i in range(order.element.steps.size()):
		var step_name: String = order.element.get_step_label(i)
		var completed: bool = i < order.completed_steps.size()
		var index: int

		if completed:
			index = ui_steps.add_item("✓ " + step_name)
			ui_steps.set_item_custom_fg_color(index, Color.LIGHT_GREEN)

		elif i == order.completed_steps.size():
			index = ui_steps.add_item("→ " + step_name)
			ui_steps.set_item_custom_fg_color(index, Color.ORANGE)

		else:
			ui_steps.add_item("○ " + step_name)


func update_next_step(order: Order) -> void:
	var next_index: int = order.completed_steps.size()

	if order.current_state == Order.OrderState.CANCELD:
		next_step_title.text = "Cancelled"
		next_step_description.text = "This order has been cancelled."
		return

	if order.current_state == Order.OrderState.COMPLETE:
		next_step_title.text = "Completed!"
		next_step_description.text = "The order is complete."
		return

	if next_index >= order.element.steps.size():
		next_step_title.text = "Preparation finished"
		next_step_description.text = "All preparation steps are complete."
		return

	var step_name: String = order.element.get_step_label(next_index)

	next_step_title.text = step_name
	next_step_description.text = get_step_description(step_name)


# Helper methods
func get_order_button_text(order: Order) -> String:
	return "%s (%d/%d)" % [
		order.element.recipe_name,
		order.completed_steps.size(),
		order.element.steps.size()
	]


func update_order_button(order: Order) -> void:
	var button = order_buttons.get(order) as Button

	if is_instance_valid(button):
		button.text = get_order_button_text(order)


func clear_order() -> void:
	displayed_order = null

	order_name_orders.text = "No orders"
	steps_completed.text = ""
	status_order.text = ""

	order_name_details.text = "No order selected"
	status_details.text = ""

	progress.value = 0
	ui_steps.clear()

	next_step_title.text = "No next step"
	next_step_description.text = ""


func get_step_description(step_name: String) -> String:
	match step_name.to_lower():
		"select beans":
			return "Choose the correct coffee beans."

		"grind":
			return "Grind the selected coffee beans."

		"dose":
			return "Measure the correct amount of coffee."

		"tamp":
			return "Press the ground coffee evenly."

		"extract":
			return "Extract the coffee using the espresso machine."

		"steam milk":
			return "Steam the milk to the correct consistency."

		"add ingredients":
			return "Add the ingredients required by the recipe."

		"toppings":
			return "Add the finishing touches."

		"serve":
			return "Deliver the order to the customer."

		"clean":
			return "Clean the equipment."

		_:
			return "Complete the required preparation step."
