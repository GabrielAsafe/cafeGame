class_name HudOrders
extends Control


@onready var ui_order:VBoxContainer =%Steps
@onready var ui_steps:ItemList =%ItemList

var orders:Array[Order]
var trackedOrders:Array[Order]

func _ready() -> void:	
	
	if not orders.is_empty():
		show_order(trackedOrders[0])


func create_order_buttons() -> void:
	for order in orders:
		if trackedOrders.has(order) :
			continue
			
		var button = Button.new()
		button.text = order.element.recipe_name
		button.pressed.connect(show_order.bind(order))
		ui_order.add_child(button)
		trackedOrders.append(order)


func show_order(order: Order) -> void:
	ui_steps.clear()

	for i in range(order.element.steps.size()):
		var step = order.element.steps[i]
		var step_name = Recipe.Step.find_key(step)
		var completed = i < order.completed_steps.size()

		var prefix = "✓ " if completed else "○ "

		ui_steps.add_item(
			prefix + str(step_name).capitalize()
		)

func _setOrders(_ord:Array[Order]):
	orders= _ord
	create_order_buttons()
