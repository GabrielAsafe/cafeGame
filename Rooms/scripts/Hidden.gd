extends Room

@export var cafe: PackedScene

func _on_area_2d_body_entered(body: Node2D) -> void:
	request_transition(body, cafe)
