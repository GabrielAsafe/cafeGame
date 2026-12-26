extends Room

@export var hiddenRoom: PackedScene
@export var park: PackedScene

func _on_area_2d_body_entered(body: Node2D) -> void:
	request_transition(body, park)

func _on_door_body_entered(body: Node2D) -> void:
	request_transition(body, hiddenRoom)
