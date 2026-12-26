class_name Room
extends Node2D

signal transition_requested(destination: PackedScene)

func request_transition(
	body: Node2D,
	destination: PackedScene
) -> void:
	if body is Player and destination != null:
		transition_requested.emit(destination)
