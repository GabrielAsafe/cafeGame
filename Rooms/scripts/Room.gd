class_name Room
extends Node2D

signal transition_requested(destination: PackedScene)
signal story_interaction_requested(interaction_id: String)
enum CustomerMode {
	NONE,
	CAFE,
	PARK
}

@export var customer_mode: CustomerMode = CustomerMode.NONE

func request_transition(
	body: Node2D,
	destination: PackedScene
) -> void:
	if body is Player and destination != null:
		transition_requested.emit(destination)

func set_story_progress(_events: Array[String]) -> void:
	pass

func set_story_interactions_enabled(_enabled: bool) -> void:
	pass
