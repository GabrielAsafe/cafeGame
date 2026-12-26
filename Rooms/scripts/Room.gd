extends Node


@export var destination: PackedScene

func change_scene() -> void:
	get_tree().change_scene_to_packed(destination)
