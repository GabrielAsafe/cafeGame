#	Pedidos pendentes, entregues e cancelados	Etapas dos minijogos
class_name OrderManager
extends Node

@export_category("Recipes")
signal order_created(order: Order)
signal order_finished(order: Order)

const ESPRESSO = preload("res://Recipes/Espresso.tres")
const ORDER_SCENE = preload("res://Entities/Order.tscn")
@export var debug_espresso_only: bool = false


var minigameState:int
var order_book: RecipeBook
var ui_layer: HudOrders
var pedidos: Array[Order] = []



func setup(book: RecipeBook,canvas: Control) -> void:
	order_book = book 
	ui_layer = canvas as HudOrders
	



func createOrder(recipe: Recipe) -> Order:
	var new_order = ORDER_SCENE.instantiate() as Order

	new_order.setRecipe(recipe)
	new_order.current_state = Order.OrderState.PENDING

	add_child(new_order)
	pedidos.append(new_order)
	ui_layer._setOrders(pedidos)
	

	return new_order

func complete_step(order: Order, step: int) -> void:
	if not is_instance_valid(order) or not pedidos.has(order):
		return
	if order.current_state != Order.OrderState.PENDING:
		return
	var index = order.completed_steps.size()
	if index >= order.element.steps.size() or order.element.steps[index] != step:
		return

	order.addStep(step)
	ui_layer.refresh_order(order)
	
func cancel_order(order: Order) -> void:
	if not is_instance_valid(order) or not pedidos.has(order):
		return
	order.current_state = Order.OrderState.CANCELD
	_remove_order(order)

	
#func append_order_on_customer(customer: Customer) -> void:
	#var order = createOrder(
		#order_book.recipes.pick_random()
	#)
#
	#order.customer = customer
	#customer._setOrder(order)
	
	#order_created.emit(order)
func append_order_on_customer(customer: Customer) -> void:
	if not is_instance_valid(customer) or is_instance_valid(customer.order):
		return
	var recipe = ESPRESSO as Recipe
	if customer.story_customer:
		recipe = RecipeBook.STORY_SANDWICH as Recipe
	elif not debug_espresso_only:
		var available = order_book.get_available_recipes()
		if not available.is_empty():
			recipe = available.pick_random() as Recipe
	var order = createOrder(recipe)

	order.customer = customer
	customer._setOrder(order)

	order_created.emit(order)

func finish_order(order: Order) -> void:
	if not pedidos.has(order):
		return

	if order.current_state != Order.OrderState.PENDING:
		return

	if order.completed_steps.size() != order.element.steps.size():
		return

	order.current_state = Order.OrderState.COMPLETE
	pedidos.erase(order)
	ui_layer._setOrders(pedidos)
	# Receivers still need the customer and price while this signal is emitted.
	order_finished.emit(order)
	_release_order(order)

func _remove_order(order: Order) -> void:
	pedidos.erase(order)
	ui_layer._setOrders(pedidos)
	_release_order(order)

func _release_order(order: Order) -> void:
	if is_instance_valid(order.customer) and order.customer.order == order:
		order.customer._setOrder(null)
	order.queue_free()


func get_next_pending_order() -> Order:
	for order in pedidos:
		if order.current_state == Order.OrderState.PENDING:
			return order

	return null
