#	Pedidos pendentes, entregues e cancelados	Etapas dos minijogos
class_name OrderManager
extends Node

@export_category("Recipes")
signal order_created(order: Order)

const ORDER_SCENE = preload("res://Entities/Order.tscn")
var minigameState:int
var order_book
var recipe_book
var ui_layer
var pedidos: Array[Order] = []



func setup(book: RecipeBook,canvas: Control) -> void:
	order_book = book 
	ui_layer = canvas



func createOrder(recipe: Recipe) -> Order:
	var new_order = ORDER_SCENE.instantiate() as Order

	new_order.setRecipe(recipe)
	new_order.current_state = Order.OrderState.PENDING

	add_child(new_order)
	pedidos.append(new_order)
	ui_layer._setOrders(pedidos)
	

	return new_order

func complete_step(order: Order, step: int) -> void:
	if not pedidos.has(order):
		return

	order.addStep(step)
	
func finish_order(order: Order) -> void:
	order.current_state = Order.OrderState.COMPLETE
	
func cancel_order(order: Order) -> void:
	order.current_state = Order.OrderState.CANCELD
	
func append_order_on_customer(customer: Customer) -> void:
	var order = createOrder(
		order_book.recipes.pick_random()
	)

	order.customer = customer
	customer._setOrder(order)
	order.customer = customer
	order_created.emit(order)
