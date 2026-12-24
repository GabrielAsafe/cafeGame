class_name EntityManager
extends Node

@export_group("Players")
@export var playerScene: PackedScene

@export_group("Customers")
@export var customerScene: PackedScene
@export var customerSprites:Array[Sprite2D]

var player: CharacterBody2D
#acho que faz sentido ser um array de customers
const customer = preload("res://Entities/Customer.tscn")


func spawn_entity(parent: Node,spawn_position: Vector2, type:String) -> void:
	if type== "Player":
		player = playerScene.instantiate()
		player.position = spawn_position
		parent.add_child(player)
	
	if type == "Customer":
		var c = generateCustomer()
		c.position =spawn_position
		parent.add_child(c)

func generateCustomer():
	var c = customer.instantiate()
	var rng = RandomNumberGenerator.new()
	c.setSprite(rng.randf_range(0, customerSprites.size()))
	return c
