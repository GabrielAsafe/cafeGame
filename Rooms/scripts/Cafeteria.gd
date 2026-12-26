extends Node


@export var hiddenRoom: PackedScene
@export var park: PackedScene



func _on_area_2d_body_entered(body: Node2D) -> void:
	get_tree().change_scene_to_packed(park)


func _on_door_body_entered(body: Node2D) -> void:
	get_tree().change_scene_to_packed(hiddenRoom) 
