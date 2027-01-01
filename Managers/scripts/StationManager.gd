#Receita em preparação e validação das etapas	Comportamento dos clientes
class_name StationManager
extends Node

#Signals
signal step_changed(step: int)
signal step_completed(order: Order, step: int)
signal preparation_finished(order: Order)
signal interaction_started
signal interaction_finished
signal upgrade_attempt(station:BaseStation, price:int )
signal register_code_requested
signal dishes_cleaned(count: int)
signal persistence_changed

@export var station_scenes: Array[PackedScene]

#Variables
var active_order: Order
var step_index: int = 0
var ui_layer: CanvasLayer

var cleanStation:CleanStation
var active_station: BaseStation
var station_container: Node2D
var minigame_active: bool = false

var interactions_enabled: bool = true
var stations: Array[BaseStation] = []
var register_code_enabled: bool = false
var _saved_rooms: Dictionary = {}
var _room_key: String = ""

func setup(canvas: CanvasLayer) -> void:
	ui_layer = canvas

	for node in get_tree().get_nodes_in_group("stations"):
		if node is BaseStation:
			register_station(node)

func _verify_upgradable(station: BaseStation) -> void:
	if not interactions_enabled or minigame_active or not station.can_upgrade():
		return

	upgrade_attempt.emit(
		station,
		station.upgradePrice[station.level]
	)
	
func register_station(station: BaseStation) -> void:
	station.ui_layer = ui_layer
	if not stations.has(station):
		stations.append(station)
	if station is CleanStation:
		cleanStation = station

	if not station.step_completed.is_connected(complete_step):
		station.step_completed.connect(complete_step)
	var opened_callback = _on_station_interaction.bind(station)
	if not station.minigame_opened.is_connected(opened_callback):
		station.minigame_opened.connect(opened_callback)
	
	var callback = _minigame_handdler.bind(station)
	if not station.interacted.is_connected(callback):
		station.interacted.connect(callback)
	
	if not station.minigame_closed.is_connected(reset_minigame):
		station.minigame_closed.connect(reset_minigame)
		
	var upgrade_callback = _verify_upgradable.bind(station)

	if not station.ask_upgrade.is_connected(upgrade_callback):
		station.ask_upgrade.connect(upgrade_callback)

func start_preparation(order: Order) -> void:
	if active_order != null:
		return

	if order == null or order.element == null:
		return

	if order.element.steps.is_empty():
		return

	active_order = order
	step_index = order.completed_steps.size()

	if step_index >= order.element.steps.size():
		active_order = null
		return
	step_changed.emit(active_order.element.steps[step_index])

func complete_step(step: int):
	# Washing is an independent activity; never advance the active recipe.
	if step == Recipe.Step.CLEAN:
		if is_instance_valid(cleanStation):
			var count := cleanStation.number_items_to_clean
			cleanStation.finish_cleaning()
			if count > 0:
				dishes_cleaned.emit(count)
			persistence_changed.emit()
		return
	if not is_instance_valid(active_order):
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

func can_use_station(station: BaseStation) -> bool:
	if not station.can_interact:
		return false
	if station is CleanStation:
		return station.number_items_to_clean > 0
	if not is_instance_valid(active_order) or active_order.current_state != Order.OrderState.PENDING:
		return false
	var steps = active_order.element.steps
	if step_index >= steps.size():
		return false
	return steps[step_index] == station.step

func _minigame_handdler(station: BaseStation) -> void:
	if not interactions_enabled or minigame_active:
		return

	if not can_use_station(station):
		if register_code_enabled and station.step == Recipe.Step.SERVE and station.can_interact:
			get_viewport().set_input_as_handled()
			register_code_requested.emit()
		return

	if station is CleanStation:
		station._open_minigame()
	else:
		station._open_minigame(active_order.element, step_index)

func _on_station_interaction(station: BaseStation) -> void:
	active_station = station
	minigame_active = true
	interaction_started.emit()

func reset_minigame() -> void:
	active_station = null
	minigame_active = false
	interaction_finished.emit()

func suspend_room() -> void:
	if is_instance_valid(active_station):
		active_station.cancel_open_minigame()
	if minigame_active:
		reset_minigame()
	if is_instance_valid(station_container):
		for child in station_container.get_children():
			if child is BaseStation:
				child.can_interact = false
				child.label.hide()
	_snapshot_room()
	stations.clear()
	_room_key = ""
	cleanStation = null
	station_container = null
	# active_order and step_index are intentionally preserved.

func register_room(room: Room) -> void:
	if not room.has_node("Markers/Station1"):
		return

	_room_key = room.scene_file_path
	station_container = room.get_node_or_null("Stations") as Node2D
	if station_container != null:
		for child in station_container.get_children():
			if child is BaseStation:
				register_station(child)
		_restore_room()
		return

	var container = Node2D.new()
	container.name = "Stations"
	station_container = container
	room.add_child(container)

	for i in range(station_scenes.size()):
		var marker = room.get_node_or_null(
			"Markers/Station%d" % (i + 1)
		) as Marker2D

		if marker == null or station_scenes[i] == null:
			continue

		var instance = station_scenes[i].instantiate() as BaseStation

		instance.scale = instance._station_scale

		container.add_child(instance)

		instance.global_position = marker.global_position

		register_station(instance)
	_restore_room()


func refresh_food() -> void:
	for station in stations:
		if station is FetchStation:
			station.refresh_food()

func insert_dishes() -> void:
	if is_instance_valid(cleanStation):
		cleanStation.increase_items_to_clean()

func _snapshot_room() -> void:
	if _room_key.is_empty() or not is_instance_valid(station_container):
		return
	var values: Dictionary = {}
	for station in stations:
		if not is_instance_valid(station):
			continue
		var value: Dictionary = {"level": station.level}
		if station is CleanStation:
			value["dirty"] = station.number_items_to_clean
		values[str(station.step)] = value
	_saved_rooms[_room_key] = values

func _restore_room() -> void:
	var values: Dictionary = _saved_rooms.get(_room_key, {})
	for station in stations:
		var value = values.get(str(station.step), {})
		if not value is Dictionary or value.is_empty():
			continue
		station.restore_level(int(value.get("level", 0)))
		if station is CleanStation:
			station.number_items_to_clean = maxi(0, int(value.get("dirty", 0)))
			station.update_label()

func get_save_data() -> Dictionary:
	_snapshot_room()
	return {"rooms": _saved_rooms.duplicate(true)}

func restore_save_data(data: Dictionary) -> void:
	var saved = data.get("rooms", {})
	_saved_rooms = saved.duplicate(true) if saved is Dictionary else {}
	_restore_room()
