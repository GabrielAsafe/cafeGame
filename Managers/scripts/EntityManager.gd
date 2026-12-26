#Spawn, despawn e lista de clientes	A lógica de movimento individual

class_name EntityManager
extends Node

@export_group("Players")
@export var playerScene: PackedScene

@export_group("Customers")
@export var customerScene: PackedScene
@export var customerSprites:Array[Texture2D]


var player: CharacterBody2D
#acho que faz sentido ser um array de customers
const customer = preload("res://Entities/Customer.tscn")

enum EntityType {
	PLAYER,
	CUSTOMER
}

func spawn_entity(parent: Node,spawn_position: Vector2, type:EntityType) -> void:
	match type:
		EntityType.PLAYER:
			player = playerScene.instantiate()
			player.position = spawn_position
			parent.add_child(player)
		
		EntityType.CUSTOMER:
			var c = generateCustomer()
			c.position =spawn_position
			parent.add_child(c)

func remove_entity():
	pass

func moveCustomer():
	pass

func generateCustomer():
	return customer.instantiate()
