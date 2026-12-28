class_name Room
extends Node2D

signal transition_requested(destination: PackedScene)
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
