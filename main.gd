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

var order_manager: OrderManager
var game_manager:GameManager
var scene_manager:SceneManager
var time_manager:TimeManager
var dialog_manager: DialogManager
var story_manager: StoryManager

var is_loading: bool = false


var _room_ready_once: bool = false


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
		entity_manager.setup(entities, Vector2(300, 300))
		entity_manager.spawn_entity(Vector2(300, 300),EntityManager.EntityType.PLAYER)
		station_manager.interaction_started.connect(_on_minigame_started)
		station_manager.interaction_finished.connect(_on_minigame_finished)
		

	
	#Canvas
	game_manager.setup(canvas)
	dialog_manager.setup(canvas)
	station_manager.setup(canvas)
	furniture_manager.setup(game_manager.furniture_book) #TODO maybe rewite it
	order_manager.setup(game_manager.recipe_book, game_manager.order_ui)#TODO maybe rewite it

	game_manager.research_ui.closed.connect(_on_research_closed)
	game_manager.research_ui.page_opened.connect(story_manager.on_research_page_opened)
	#game_manager.research_ui.audio_answer_submitted.connect(_on_audio_answer)
	#game_manager.research_ui.password_submitted.connect(_on_archive_password)
	#game_manager.research_ui.register_code_submitted.connect(_on_register_code)
#
	#
	#station_manager.register_code_requested.connect(_open_register)
	station_manager.persistence_changed.connect(save_progress)
	furniture_manager.furniture_changed.connect(save_progress)
#	story_manager.event_completed.connect(_on_story_event_completed)

	#signals
	game_manager.decorating_changed.connect(furniture_manager.set_editing_enabled)
	game_manager.state_changed.connect(_on_game_state_changed)
	station_manager.step_completed.connect(order_manager.complete_step)
	station_manager.preparation_finished.connect(order_manager.finish_order)
	entity_manager.customer_created.connect(_on_customer_created)
	entity_manager.story_customer_departed.connect(_sync_story_progress)
	scene_manager.room_changed.connect(entity_manager.setup_room)
	scene_manager.room_changed.connect(station_manager.register_room)
	order_manager.order_created.connect(station_manager.start_preparation)
	scene_manager.room_changing.connect(_on_room_changing)
	order_manager.order_finished.connect(_on_order_finished)
	station_manager.upgrade_attempt.connect(_on_upgrade_attempt)
	time_manager.time_changed.connect(game_manager.gameHud.set_time)
	time_manager.period_changed.connect(entity_manager.update_spawn_values)
	time_manager.day_changed.connect(_on_day_changed)
	game_manager.level_changed.connect(_on_level_changed)
	game_manager.gameHud.set_time(time_manager.hour,time_manager.minute)
	story_manager.dialogue_requested.connect(_on_dialogue_requested)
	dialog_manager.dialogue_started.connect(_on_dialogue_started)
	dialog_manager.dialogue_finished.connect(_on_dialogue_finished)
	time_manager.period_changed.connect(_on_period_changed)
	scene_manager.room_changed.connect(furniture_manager.register_room)
	#scene_manager.room_changed.connect(_on_story_room_changed)

	#last
	if not SaveManager.pending_data.is_empty():
		restore_progress(SaveManager.pending_data)
		SaveManager.pending_data = {}
	_sync_story_progress()
	scene_manager.setup(rooms, entity_manager.player)




#MANAGERS GAME LOGIC CONNECTION

#ENTITY
func _on_customer_created(customer: Customer) -> void:
	customer.arrived_at_counter.connect(order_manager.append_order_on_customer,CONNECT_ONE_SHOT)
	scene_manager.append_route_to_customer(customer)

#TIME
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

func _on_day_changed(day: int) -> void:
	if is_loading:
		return
	story_manager.report_trigger(StoryEvent.Trigger.DAY_STARTED, day)
	_try_story_dialogue.call_deferred()
	save_progress()

#ORDER
func _on_order_finished(order: Order) -> void:
	game_manager.add_money(order.element.price)
	game_manager.add_xp(1)
	station_manager.insert_dishes()
	entity_manager.send_customer_away(order.customer)
	
	var next_order = order_manager.get_next_pending_order()
	if next_order != null:
		station_manager.start_preparation(next_order)

	story_manager.on_customer_served()
	_try_story_dialogue.call_deferred()
	if is_instance_valid(order.customer) and order.customer.story_customer and order.element == RecipeBook.STORY_SANDWICH:
		story_manager.complete_event("sandwich_served")
	save_progress()

#SCENE
func _on_room_changing() -> void:
	station_manager.suspend_room()
	furniture_manager.suspend_room()
	entity_manager.suspend_room()

#STATION
func _on_upgrade_attempt(station: BaseStation, price: int) -> void:
	if game_manager.current_state != GameManager.GameState.PLAYING or not station.can_upgrade():
		return

	# Consume this world action once, even if station hitboxes overlap.
	get_viewport().set_input_as_handled()
	if game_manager.try_spend_money(price):
		station.upgrade()
		save_progress()
	else:
		print("Not enough money")

func _on_game_state_changed(state: GameManager.GameState) -> void:
	var playing := state == GameManager.GameState.PLAYING
	var can_move := state in [GameManager.GameState.PLAYING, GameManager.GameState.DECORATING]
	entity_manager.player.set_movement_locked(not can_move)
	station_manager.interactions_enabled = playing
	scene_manager.transitions_enabled = playing
	if is_instance_valid(scene_manager.scene):
		scene_manager.scene.set_story_interactions_enabled(playing)
	if playing:
		_try_story_dialogue.call_deferred()

func _on_minigame_started() -> void:
	entity_manager.player.play_interaction()
	game_manager.set_game_state(GameManager.GameState.MINIGAME)

func _on_minigame_finished() -> void:
	entity_manager.player.finish_interaction()
	if game_manager.current_state == GameManager.GameState.MINIGAME:
		game_manager.set_game_state(GameManager.GameState.PLAYING)

#DIALOG
func _on_dialogue_requested(dialogue: Dialogue) -> void:
	if game_manager.current_state != GameManager.GameState.PLAYING:
		return

	dialog_manager.start_dialogue(dialogue)

func _on_dialogue_started(_dialogue_id: String) -> void:
	game_manager.set_game_state(GameManager.GameState.DIALOGUE)

func _on_dialogue_finished(dialogue_id: String) -> void:
	story_manager.on_dialogue_finished(dialogue_id)
	game_manager.set_game_state(GameManager.GameState.PLAYING)
	save_progress()


#SAVE
func save_progress() -> void:
	if is_loading:
		return
	var data: Dictionary = {
		"game": game_manager.get_save_data(),
		"story": story_manager.get_save_data(),
		"time": time_manager.get_save_data(),
		"stations": station_manager.get_save_data(),
		"furniture": furniture_manager.get_save_data(),
		"scene": scene_manager.get_save_data()
	}

	var result := SaveManager.save_game(data)

	if result == OK:
		print("Game saved")
	else:
		push_error("Could not save game")

func restore_progress(data: Dictionary) -> void:
	is_loading = true

	story_manager.restore_save_data(
		data.get("story", {})
	)

	game_manager.restore_save_data(
		data.get("game", {})
	)

	time_manager.restore_save_data(
		data.get("time", {})
	)

	station_manager.restore_save_data(data.get("stations", {}))
	furniture_manager.restore_save_data(data.get("furniture", {}))
	var location: Dictionary = data.get("scene", {})
	if location.get("room", "") == "res://Rooms/SalaDeFotos.tscn" and not story_manager.has_completed("secret_door_discovered"):
		location = {}
	scene_manager.restore_save_data(location)
	is_loading = false

func _sync_story_progress() -> void:
	var events := story_manager.completed_events
	game_manager.recipe_book.set_story_events(events)
	entity_manager.story_customer_enabled = events.has("recipes_unlocked") and not events.has("sandwich_served")
	station_manager.register_code_enabled = events.has("archive_unlocked") and not events.has("recipes_unlocked")
	game_manager.research_ui.set_story_events(events)
	if is_instance_valid(scene_manager.scene):
		scene_manager.scene.set_story_progress(_story_events_for_room())


##STORY
#func _on_story_event_completed(_event_id: String) -> void:
	#_sync_story_progress()
	#save_progress()
	#_try_story_dialogue.call_deferred()
#
#func _on_story_room_changed(room: Room) -> void:
	#if not room.story_interaction_requested.is_connected(_on_story_interaction):
		#room.story_interaction_requested.connect(_on_story_interaction)
	#room.set_story_progress(_story_events_for_room())
	#room.set_story_interactions_enabled(game_manager.current_state == GameManager.GameState.PLAYING)
	#story_manager.report_trigger(StoryEvent.Trigger.ROOM_ENTERED, room.customer_mode)
	#story_manager.report_trigger(StoryEvent.Trigger.CUSTOMER_SERVED, story_manager.customers_served)
	#story_manager.report_trigger(StoryEvent.Trigger.LEVEL_REACHED, game_manager.level)
	#story_manager.report_trigger(StoryEvent.Trigger.DAY_STARTED, time_manager.day)
	#_try_story_dialogue.call_deferred()
	#if _room_ready_once:
		#save_progress()
	#_room_ready_once = true
#
#func _on_story_interaction(interaction_id: String) -> void:
	#if game_manager.current_state != GameManager.GameState.PLAYING:
		#return
	#story_manager.report_trigger(StoryEvent.Trigger.INTERACTION, 1)
	#match interaction_id:
		#"research_pc":
			#game_manager.set_game_state(GameManager.GameState.RESEARCH)
			#research_ui.open_browser(story_manager.completed_events)
		#"gardener":
			#if story_manager.has_completed("sandwich_served"):
				#dialog_manager.start_dialogue(game_manager.GARDENER_HINT)
#
#func _open_register() -> void:
	#if game_manager.current_state != GameManager.GameState.PLAYING:
		#return
	#game_manager.set_game_state(GameManager.GameState.RESEARCH)
	#research_ui.open_register()
#
#func _on_audio_answer(answer: String) -> void:
	#if story_manager.try_complete_audio(answer):
		#research_ui.show_feedback("Episode identified. The archive password can now be checked.")
	#else:
		#research_ui.show_feedback("Find the recording and identify the correct episode first.")
#
#func _on_archive_password(password: String) -> void:
	#if story_manager.try_unlock_archive(password):
		#research_ui.show_feedback("Archive unlocked. Search for the private exhibition collection.")
	#else:
		#research_ui.show_feedback("Access denied. Complete the audio investigation and check the password.")
#
#func _on_register_code(code: String) -> void:
	#if story_manager.try_unlock_register(code):
		#research_ui.show_feedback("Recipe unlocked. The mysterious customer will visit the café.")
	#else:
		#research_ui.show_feedback("Incorrect code or archive not unlocked.")

func _on_research_closed() -> void:
	if game_manager.current_state == GameManager.GameState.RESEARCH:
		game_manager.set_game_state(GameManager.GameState.PLAYING)
		save_progress()


func _on_level_changed(player_level: int) -> void:
	if is_loading:
		return
	story_manager.report_trigger(StoryEvent.Trigger.LEVEL_REACHED, player_level)
	_try_story_dialogue.call_deferred()
	
	
	

func _try_story_dialogue() -> void:
	if is_loading or game_manager.current_state != GameManager.GameState.PLAYING or dialog_manager.current_dialogue != null:
		return
	var dialogue := story_manager.take_next_event_dialogue()
	if dialogue != null and not dialog_manager.start_dialogue(dialogue):
		story_manager.requeue_current_event()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(scene_manager) and is_instance_valid(scene_manager.scene):
		save_progress()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.is_echo() and event.physical_keycode == KEY_F5:
		if is_instance_valid(scene_manager.scene):
			save_progress()
			get_viewport().set_input_as_handled()

func _story_events_for_room() -> Array[String]:
	var events: Array[String] = story_manager.completed_events.duplicate()
	if events.has("sandwich_served"):
		for customer in entity_manager.customers:
			if is_instance_valid(customer) and customer.story_customer and not customer.is_queued_for_deletion():
				events.erase("sandwich_served")
				break
	return events
