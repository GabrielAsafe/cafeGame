#Receita em preparação e validação das etapas	Comportamento dos clientes
class_name StationManager
extends Node

#Signals
signal step_changed(step: int)
signal step_completed(order: Order, step: int)
signal preparation_finished(order: Order)


#Variables
var active_order: Order
var step_index: int = 0
var ui_layer: CanvasLayer



func setup(canvas: CanvasLayer) -> void:
	ui_layer = canvas

	for node in get_tree().get_nodes_in_group("stations"):
		if node is BaseStation:
			register_station(node)

func register_station(station: BaseStation) -> void:
	station.ui_layer = ui_layer

	if not station.step_completed.is_connected(complete_step):
		station.step_completed.connect(complete_step)

func start_preparation(order: Order) -> void:
	if active_order != null:
		return

	if order == null or order.element == null:
		return

	if order.element.steps.is_empty():
		return

	active_order = order
	step_index = 0

	step_changed.emit(active_order.element.steps[0])

func complete_step(step: int):

	
	if active_order == null:
		return
		
	var recipe = active_order.element
	
	if recipe.steps[step_index] != step:
		return

	step_index += 1

	if step_index >= recipe.steps.size():
		recipe = null
		preparation_finished.emit()
		print("Fim da preparação")
	else:
		step_changed.emit(recipe.steps[step_index])
		print("passando para o proximo passo")
