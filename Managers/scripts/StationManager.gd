#Receita em preparação e validação das etapas	Comportamento dos clientes
class_name StationManager
extends Node

#Signals
signal step_changed(step: int)
signal step_completed(order: Order, step: int)
signal preparation_finished(order: Order)
signal interaction_started



#Variables
var active_order: Order
var step_index: int = 0
var ui_layer: CanvasLayer
var station:BaseStation


func setup(canvas: CanvasLayer) -> void:
	ui_layer = canvas

	for node in get_tree().get_nodes_in_group("stations"):
		if node is BaseStation:
			register_station(node)
			node.interacted.connect(_minigame_handdler.bind(node))

func register_room(room: Room) -> void:
	for node in get_tree().get_nodes_in_group("stations"):
		if node is BaseStation and room.is_ancestor_of(node):
			register_station(node)
func register_station(station: BaseStation) -> void:
	station.ui_layer = ui_layer

	if not station.step_completed.is_connected(complete_step):
		station.step_completed.connect(complete_step)
	if not station.minigame_opened.is_connected(_on_station_interaction):
		station.minigame_opened.connect(_on_station_interaction)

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
		
	var steps = active_order.element.steps
	
	if step_index >= steps.size():
		return
		
	if steps[step_index] != step:
		return

	step_index += 1
	step_completed.emit(active_order, step)

	if step_index >= steps.size():
		var finished_order = active_order
		active_order = null
		step_index = 0
		preparation_finished.emit(finished_order)
	else:
		step_changed.emit(steps[step_index])

func _on_station_interaction() -> void:
	interaction_started.emit()

func can_use_station(station: BaseStation) -> bool:
	if active_order == null:
		return false

	return active_order.element.steps[step_index] == station.step

func _minigame_handdler(station:BaseStation):
	station._open_minigame()
