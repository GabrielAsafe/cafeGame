class_name StoryManager
extends Node

signal dialogue_requested(dialogue: Dialogue)

@export var first_dialogue: Dialogue
@export var events: Array[StoryEvent] = []

var completed_events: Array[String] = []
var customers_served: int = 0
var completed_dialogues: Array[String] = []


func on_customer_served() -> void:
	customers_served += 1

	if first_dialogue == null:
		return

	if completed_dialogues.has(first_dialogue.dialogue_id):
		return

	if customers_served >= 1:
		dialogue_requested.emit(first_dialogue)


func on_dialogue_finished(dialogue_id: String) -> void:
	if not completed_dialogues.has(dialogue_id):
		completed_dialogues.append(dialogue_id)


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
