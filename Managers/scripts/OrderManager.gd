#	Pedidos pendentes, entregues e cancelados	Etapas dos minijogos
class_name OrderManager
extends Node

var pedidos:Array[Order]
var pedido:Order

var minigameState:int


func createOrder():
	var newOrder = pedido.instantiate() as Order
	newOrder.current_state = pedido.OrderState.PENDING
	pedidos.append(newOrder)
	

func verifyCompleteness()-> void:
	pass

func complete_step(step:int)->void:
	pass
