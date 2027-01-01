extends Room

@export var hiddenRoom: PackedScene
@export var park: PackedScene

var _old_z := 0

func _on_area_2d_body_entered(body: Node2D) -> void:
	request_transition(body, park)

func _on_layer_changer_body_entered(body: Node2D) -> void:
	if body is Player:
		_old_z = body.z_index
		body.z_index = 5

func _on_layer_changer_body_exited(body: Node2D) -> void:
	if body is Player:
		body.z_index = _old_z
