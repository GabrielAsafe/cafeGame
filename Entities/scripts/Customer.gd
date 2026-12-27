class_name  Customer
extends Area2D
signal left_cafe

@onready var visuals: Node2D = $Visuals

var sprite: AnimatedSprite2D
var order:Order
@onready var CustomerPath = $CustomerPath

func _ready() -> void:
	randomize_sprite()

func randomize_sprite() -> void:
	var sprites = visuals.get_children()

	for child in sprites:
		child.hide()
		child.stop()

	sprite = sprites.pick_random() as AnimatedSprite2D

	sprite.show()
	sprite.play("idle_down")

func _setOrder(_ord:Order)-> void:
	self.order = _ord
