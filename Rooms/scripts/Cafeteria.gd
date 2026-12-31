extends Room

@export var hiddenRoom: PackedScene
@export var park: PackedScene
var player:Node2D

func _on_area_2d_body_entered(body: Node2D) -> void:
	request_transition(body, park)

func _on_door_body_entered(body: Node2D) -> void:
	request_transition(body, hiddenRoom)


func _on_area_2d_body_exited(body: Node2D) -> void:
	pass # Replace with function body.


func _on_layer_changer_body_entered(body: Node2D) -> void:
		player = Node2D.new()
		player.z_index = body.z_index
		body.z_index = 5
		print(body.z_index)


func _on_layer_changer_body_exited(body: Node2D) -> void:
	if player != null:
		body.z_index = player.z_index
		print(body.z_index)
		
