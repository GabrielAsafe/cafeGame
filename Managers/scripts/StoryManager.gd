class_name StoryManager
extends Node

const RESEARCH_UI = preload("res://UI/ResearchUI.tscn")
const GARDENER_HINT = preload("res://Dialog/GardenerDoorHint.tres")


signal save_requested
var _game: GameManager
var _ui: ResearchUI

signal dialogue_requested(dialogue: Dialogue)
signal event_completed(event_id: String)
@export var archive_password: String = "MEMORYROOM"
@export var register_code: String = "0317"
@export var episode_answer: String = "The Mystery of the Missing Recipe"

@export var first_dialogue: Dialogue
@export var events: Array[StoryEvent] = []

var completed_events: Array[String] = []
var customers_served: int = 0
var completed_dialogues: Array[String] = []
var _event_queue: Array[StoryEvent] = []
var _active_event: StoryEvent
var _last_triggers: Dictionary = {}


func on_customer_served(order: Order = null) -> void:
	customers_served += 1
	#if (order != null and is_instance_valid(order.customer) and order.customer.story_customer and order.element == RecipeBook.STORY_SANDWICH):
		#complete_event("sandwich_served")
	
	report_trigger(StoryEvent.Trigger.CUSTOMER_SERVED, customers_served)

	if first_dialogue == null:
		return

	if completed_dialogues.has(first_dialogue.dialogue_id):
		return

	if customers_served >= 1:
		dialogue_requested.emit(first_dialogue)


func on_dialogue_finished(dialogue_id: String) -> void:
	if not completed_dialogues.has(dialogue_id):
		completed_dialogues.append(dialogue_id)
	if _active_event != null and _active_event.dialogue != null and _active_event.dialogue.dialogue_id == dialogue_id:
		var event_id := _active_event.event_id
		_active_event = null
		complete_event(event_id)
	if dialogue_id == "gardener_door_hint":
		complete_event("secret_door_discovered")


func get_save_data() -> Dictionary:
	return {
		"customers_served": customers_served,
		"completed_dialogues": completed_dialogues.duplicate(),
		"completed_events": completed_events.duplicate()
	}


func restore_save_data(data: Dictionary) -> void:
	customers_served = data.get("customers_served", 0)

	completed_dialogues.assign(
		data.get("completed_dialogues", [])
	)

	completed_events.assign(
		data.get("completed_events", [])
	)
#- Determinar quando um diálogo deve acontecer.
#- Guardar o progresso da história.
#- Desbloquear investigações.
#- Solicitar o spawn de personagens especiais.
#- Desbloquear objetos, receitas e divisões.
#- Garantir que o mesmo acontecimento não acontece repetidamente.

func has_completed(event_id: String) -> bool:
	return completed_events.has(event_id)

func complete_event(event_id: String) -> void:
	if event_id.is_empty() or has_completed(event_id):
		return
	completed_events.append(event_id)
	event_completed.emit(event_id)
	# A prerequisite may have unlocked another event at an already reached milestone.
	for trigger in _last_triggers.keys():
		_evaluate_trigger(int(trigger), int(_last_triggers[trigger]))

func on_research_page_opened(page_id: String) -> void:
	if page_id == "exhibition_archive":
		complete_event("photo_found")
	if page_id == "audio_recording" and has_completed("photo_found"):
		complete_event("audio_found")

func try_complete_audio(answer: String) -> bool:
	if not has_completed("audio_found"):
		return false
	if answer.strip_edges().to_lower() != episode_answer.strip_edges().to_lower():
		return false
	complete_event("audio_investigated")
	return true

func try_unlock_archive(password: String) -> bool:
	if not has_completed("audio_investigated"):
		return false
	if password.strip_edges().to_upper() != archive_password.strip_edges().to_upper():
		return false
	complete_event("archive_unlocked")
	return true

func try_unlock_register(code: String) -> bool:
	if not has_completed("archive_unlocked") or code.strip_edges() != register_code:
		return false
	complete_event("recipes_unlocked")
	return true

func report_trigger(trigger: int, value: int) -> void:
	if trigger in [StoryEvent.Trigger.CUSTOMER_SERVED, StoryEvent.Trigger.LEVEL_REACHED, StoryEvent.Trigger.DAY_STARTED]:
		_last_triggers[trigger] = value
	_evaluate_trigger(trigger, value)

func _evaluate_trigger(trigger: int, value: int) -> void:
	for event in events:
		if event == null or event.event_id.is_empty() or event.trigger != trigger or has_completed(event.event_id):
			continue
		if event == _active_event or _event_queue.has(event):
			continue
		if trigger in [StoryEvent.Trigger.ROOM_ENTERED, StoryEvent.Trigger.INTERACTION]:
			if value != event.required_value:
				continue
		elif value < event.required_value:
			continue
		var _ready := true
		for prerequisite in event.prerequisites:
			if not has_completed(prerequisite):
				_ready = false
				break
		if not _ready:
			continue
		if event.dialogue == null or event.dialogue.lines.is_empty():
			complete_event(event.event_id)
		else:
			_event_queue.append(event)

func take_next_event_dialogue() -> Dialogue:
	if _active_event != null:
		return null
	while not _event_queue.is_empty():
		var event := _event_queue.pop_front() as StoryEvent
		if event == null or has_completed(event.event_id):
			continue
		_active_event = event
		return event.dialogue
	return null

func requeue_current_event() -> void:
	if _active_event != null:
		_event_queue.push_front(_active_event)
		_active_event = null

func room_events(customers: Array[Customer]) -> Array[String]:
	var _events: Array[String] = completed_events.duplicate()
	if _events.has("sandwich_served"):
		for customer in customers:
			if is_instance_valid(customer) and customer.story_customer and not customer.is_queued_for_deletion():
				events.erase("sandwich_served")
				break
	return _events

func setup(canvas: CanvasLayer, game: GameManager) -> void:
	_game = game
	_ui = RESEARCH_UI.instantiate() as ResearchUI
	canvas.add_child(_ui)
	_ui.closed.connect(_close_research)
	_ui.page_opened.connect(on_research_page_opened)
	_ui.audio_answer_submitted.connect(_answer)
	_ui.password_submitted.connect(_password)
	_ui.register_code_submitted.connect(_code)
	event_completed.connect(_refresh_ui)

func _refresh_ui(_event_id: String) -> void:
	_ui.set_story_events(completed_events)

func register_room(room: Room, day: int) -> void:
	if not room.story_interaction_requested.is_connected(_interact):
		room.story_interaction_requested.connect(_interact)
	room.set_story_interactions_enabled(_game.current_state == GameManager.GameState.PLAYING)
	report_trigger(StoryEvent.Trigger.ROOM_ENTERED, room.customer_mode)
	report_trigger(StoryEvent.Trigger.CUSTOMER_SERVED, customers_served)
	report_trigger(StoryEvent.Trigger.LEVEL_REACHED, Globals.level)
	report_trigger(StoryEvent.Trigger.DAY_STARTED, day)

#func expects_visitor() -> bool:
	#return Globals.level >= RecipeBook.STORY_SANDWICH.level and has_completed("recipes_unlocked") and not has_completed("sandwich_served")

func accepts_register_code() -> bool:
	return has_completed("archive_unlocked") and not has_completed("recipes_unlocked")

func can_restore_room(path: String) -> bool:
	return path != "res://Rooms/SalaDeFotos.tscn" or has_completed("secret_door_discovered")

func _interact(id: String) -> void:
	if _game.current_state != GameManager.GameState.PLAYING:
		return
	report_trigger(StoryEvent.Trigger.INTERACTION, 1)
	match id:
		"research_pc":
			_game.set_game_state(GameManager.GameState.RESEARCH)
			_ui.open_browser(completed_events)
		"gardener":
			if has_completed("sandwich_served"):
				dialogue_requested.emit(GARDENER_HINT)

func open_register() -> void:
	if _game.current_state == GameManager.GameState.PLAYING and accepts_register_code():
		_game.set_game_state(GameManager.GameState.RESEARCH)
		_ui.open_register()

func _close_research() -> void:
	if _game.current_state == GameManager.GameState.RESEARCH:
		_game.set_game_state(GameManager.GameState.PLAYING)
		save_requested.emit()

func _answer(value: String) -> void:
	_ui.show_feedback("Episode identified." if try_complete_audio(value) else "Title not found.")

func _password(value: String) -> void:
	_ui.show_feedback("Archive unlocked." if try_unlock_archive(value) else "Access denied.")

func _code(value: String) -> void:
	_ui.show_feedback("Recipe filed. Available at level 10." if try_unlock_register(value) else "Invalid code.")
