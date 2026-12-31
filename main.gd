extends Node2D

@export_group("Managers")
@export var _managers:Array[PackedScene] 


@onready var stations = $Stations
@onready var entities = $Entities
@onready var canvas   = $UI
@onready var managers= $Managers
@onready var furniture = $Furniture
@onready var rooms: Node2D = $Rooms
@onready var lighting: CanvasModulate = $CanvasModulate

# Manager references
var entity_manager: EntityManager
var furniture_manager: FurnitureManager
var station_manager: StationManager
var inventory_manager: InventoryManager
var order_manager: OrderManager
var game_manager:GameManager
var scene_manager:SceneManager
var time_manager:TimeManager
var dialog_manager: DialogManager
var story_manager: StoryManager



func _ready() -> void:

	for manager in _managers:
		var instance = manager.instantiate()
		managers.add_child(instance)
		if instance is EntityManager:
			entity_manager = instance
		elif instance is FurnitureManager:
			furniture_manager = instance
		elif instance is StationManager:
			station_manager = instance
		elif instance is InventoryManager:
			inventory_manager = instance	
		elif instance is OrderManager:
			order_manager = instance
		elif  instance is GameManager:
			game_manager = instance
		elif  instance is SceneManager:
			scene_manager = instance
		elif instance is TimeManager:
			time_manager = instance
		elif instance is DialogManager:
			dialog_manager = instance
		elif instance is StoryManager:
			story_manager = instance
		

	#spawn entities
	if is_instance_valid(entity_manager):
		entity_manager.spawn_entity(entities, Vector2(300, 300),EntityManager.EntityType.PLAYER)
		station_manager.interaction_started.connect(_on_minigame_started)
		station_manager.interaction_finished.connect(_on_minigame_finished)
		entity_manager.setup(entities, Vector2(300, 300))

	
	#Canvas
	game_manager.setup(canvas)
	dialog_manager.setup(canvas)
	station_manager.setup(canvas)

	#signals
	game_manager.decorating_changed.connect(furniture_manager.set_editing_enabled)
	game_manager.state_changed.connect(_on_game_state_changed)
	station_manager.step_completed.connect(order_manager.complete_step)
	station_manager.preparation_finished.connect(order_manager.finish_order)
	entity_manager.customer_created.connect(_on_customer_created)
	scene_manager.room_changed.connect(entity_manager.setup_room)
	scene_manager.room_changed.connect(station_manager.register_room)
	order_manager.order_created.connect(station_manager.start_preparation)
	scene_manager.room_changing.connect(_on_room_changing)
	order_manager.order_finished.connect(_on_order_finished)
	station_manager.upgrade_attempt.connect(_on_upgrade_attempt)
	time_manager.time_changed.connect(game_manager.gameHud.set_time)
	time_manager.period_changed.connect(entity_manager.update_spawn_values)
	game_manager.gameHud.set_time(time_manager.hour,time_manager.minute)
	story_manager.dialogue_requested.connect(_on_dialogue_requested)
	dialog_manager.dialogue_started.connect(_on_dialogue_started)
	dialog_manager.dialogue_finished.connect(_on_dialogue_finished)
		
		#saving
	time_manager.period_changed.connect(save_progress)
	dialog_manager.dialogue_finished.connect(save_progress)

	#passa a UI de menu e o node host
	furniture_manager.setup(game_manager.furniture_book)
	scene_manager.room_changed.connect(furniture_manager.register_room)
	order_manager.setup(game_manager.recipe_book, game_manager.order_ui)
	scene_manager.setup(rooms, entity_manager.player)
	
	#canvas
	time_manager.period_changed.connect(_on_period_changed)
	
	
	#last
	if not SaveManager.pending_data.is_empty():
		restore_progress(SaveManager.pending_data)
		SaveManager.pending_data = {}
	
func _on_customer_created(customer: Customer) -> void:
	customer.arrived_at_counter.connect(order_manager.append_order_on_customer,CONNECT_ONE_SHOT)

	scene_manager.append_route_to_customer(customer)



func _on_period_changed(period: TimeManager.Period) -> void:
	var target_color: Color

	match period:
		TimeManager.Period.MORNING:
			target_color = Color("#ffffff")

		TimeManager.Period.AFTERNOON:
			target_color = Color("#ffce95")

		TimeManager.Period.EVENING:
			target_color = Color("#626b9c")

		_:
			return

	var tween = create_tween()
	tween.tween_property(lighting, "color", target_color, 5.0)
			
			
			
func _on_order_finished(order: Order) -> void:
	game_manager.add_money(order.element.price)
	game_manager.add_xp(1)
	station_manager.insert_dishes()
	entity_manager.send_customer_away(order.customer)
	
	var next_order = order_manager.get_next_pending_order()
	if next_order != null:
		station_manager.start_preparation(next_order)

	story_manager.on_customer_served()

func _on_room_changing() -> void:
	station_manager.suspend_room()
	furniture_manager.suspend_room()
	entity_manager.suspend_room()
	
func _on_upgrade_attempt(station: BaseStation, price: int) -> void:
	if game_manager.current_state != GameManager.GameState.PLAYING or not station.can_upgrade():
		return

	# Consume this world action once, even if station hitboxes overlap.
	get_viewport().set_input_as_handled()
	if game_manager.try_spend_money(price):
		station.upgrade()
	else:
		print("Not enough money")


func _on_game_state_changed(state: GameManager.GameState) -> void:
	var playing := state == GameManager.GameState.PLAYING
	var can_move := state in [GameManager.GameState.PLAYING, GameManager.GameState.DECORATING]
	entity_manager.player.set_movement_locked(not can_move)
	station_manager.interactions_enabled = playing
	scene_manager.transitions_enabled = playing


func _on_minigame_started() -> void:
	entity_manager.player.play_interaction()
	game_manager.set_game_state(GameManager.GameState.MINIGAME)


func _on_minigame_finished() -> void:
	entity_manager.player.finish_interaction()
	if game_manager.current_state == GameManager.GameState.MINIGAME:
		game_manager.set_game_state(GameManager.GameState.PLAYING)

func _on_dialogue_requested(dialogue: Dialogue) -> void:
	if game_manager.current_state != GameManager.GameState.PLAYING:
		return

	dialog_manager.start_dialogue(dialogue)


func _on_dialogue_started(_dialogue_id: String) -> void:
	game_manager.set_game_state(
		GameManager.GameState.DIALOGUE
	)


func _on_dialogue_finished(dialogue_id: String) -> void:
	story_manager.on_dialogue_finished(dialogue_id)

	game_manager.set_game_state(
		GameManager.GameState.PLAYING
	)


func save_progress() -> void:
	var data: Dictionary = {
		"game": game_manager.get_save_data(),
		"story": story_manager.get_save_data(),
		"time": time_manager.get_save_data()
	}

	var result := SaveManager.save_game(data)

	if result == OK:
		print("Game saved")
	else:
		push_error("Could not save game")


func restore_progress(data: Dictionary) -> void:
	story_manager.restore_save_data(
		data.get("story", {})
	)

	game_manager.restore_save_data(
		data.get("game", {})
	)

	time_manager.restore_save_data(
		data.get("time", {})
	)
