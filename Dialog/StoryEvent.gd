class_name StoryEvent
extends Resource

enum Trigger {
	CUSTOMER_SERVED,
	LEVEL_REACHED,
	DAY_STARTED,
	ROOM_ENTERED,
	INTERACTION
}

@export var event_id: String
@export var trigger: Trigger
@export var required_value: int = 0
@export var dialogue: Dialogue
@export var prerequisites: Array[String] = []
