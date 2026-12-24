extends Node

@export_group("Players")
@export var playerScene: PackedScene

@export_group("Customers")
@export var customerScene: PackedScene


var player

#acho que faz sentido ser um array de customers
var customers
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	
	if playerScene != null:
		player = playerScene.instantiate()
		add_child(player)
	
	if customerScene != null:
			customers = customerScene.instantiate()
			add_child(customers)
