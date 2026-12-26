class_name  Customer
extends CharacterBody2D


@onready var visuals: Node2D = $Visuals

var sprite: AnimatedSprite2D
var order:Order

func _ready() -> void:
	randomize_sprite()

func setSprite(texture: Texture2D) -> void:
	sprite.texture = texture

func randomize_sprite() -> void:
	var sprites = visuals.get_children()

	for child in sprites:
		child.hide()
		child.stop()

	sprite = sprites.pick_random() as AnimatedSprite2D

	sprite.show()
	sprite.play("idle_down")

func setOrder(ord:Order)-> void:
	self.order = ord
