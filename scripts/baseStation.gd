extends StaticBody2D

@onready var hurtbox = $Hurtbox
@onready var hitbox: Area2D = $Hitbox
@onready var sprite: Sprite2D = $Sprite

#VARIABLES
var can_interact: bool = false


#SIGNALSsd
signal interacted
	
func _unhandled_input(event: InputEvent) -> void:
	if can_interact and event.is_action_pressed("interact"):	
		interacted.emit()

func _on_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		can_interact = true

func _on_hitbox_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		can_interact = false

func set_sprite(path: String) -> void:
	sprite.texture = load(path) as Texture2D
