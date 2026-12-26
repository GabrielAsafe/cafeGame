extends Room


func _on_area_2d_body_entered(body: Node2D) -> void:
	if body is Player:
		var cafe = load("res://Rooms/Cafateria.tscn") as PackedScene
		request_transition(body, cafe)
