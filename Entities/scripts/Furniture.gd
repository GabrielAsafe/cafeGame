class_name Furniture
extends StaticBody2D

# Constants
const MIN_SCALE: float = 0.2
const MAX_SCALE: float = 3.0
const SCALE_STEP: float = 0.1

# Variables
var can_interact: bool = false
var _nearby_bodies: Array[Node2D] = []

# Node references
@onready var sprite: Sprite2D = $Sprite2D
@onready var hitbox: Area2D = $HitBox
@onready var flipH: Button = %FlipH
@onready var flipV: Button = %FlipV


# Public methods
func move_to(pos: Vector2) -> void:
	global_position = pos

func scale(x:float) -> void:
	var new_scale = maxf(x - SCALE_STEP, MIN_SCALE)
	sprite.scale = Vector2.ONE * new_scale

func flip_horizontally() -> void:
	sprite.flip_h = not sprite.flip_h


func flip_vertically() -> void:
	sprite.flip_v = not sprite.flip_v


func set_sprite(texture: Texture2D) -> void:
	sprite.texture = texture


# Signal callbacks
func _on_hit_box_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") or body.is_in_group("customer"):
		if not _nearby_bodies.has(body):
			_nearby_bodies.append(body)

		can_interact = true


func _on_hit_box_body_exited(body: Node2D) -> void:
	_nearby_bodies.erase(body)
	can_interact = not _nearby_bodies.is_empty()


func _on_flip_h_pressed() -> void:
	flip_horizontally()


func _on_flip_v_pressed() -> void:
	flip_vertically()


func _on_scale_value_changed(value: float) -> void:
	scale(value)
