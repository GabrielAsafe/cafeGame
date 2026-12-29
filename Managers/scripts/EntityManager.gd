#Spawn, despawn e lista de clientes	A lógica de movimento individual

class_name EntityManager
extends Node

signal  customer_created(customer:Customer)
signal player_created(player:Player)
const customer = preload("res://Entities/Customer.tscn")

enum EntityType {PLAYER,CUSTOMER}


@export_group("Players")
@export var playerScene: PackedScene
@export_group("Customers")
@export var customerScene: PackedScene
@export var customerSprites:Array[Texture2D]
@export var max_customers: int = 5
@onready var spawn_timer: Timer =$Timer

var customers:Array[Customer]
var player: Player
var entity_container: Node
var spawn_position: Vector2
var current_room: Room



func setup(container: Node, position: Vector2) -> void:
	entity_container = container
	spawn_position = position

func start_spawning() -> void:
	spawn_timer.start()

func stop_spawning() -> void:
	spawn_timer.stop()

func spawn_entity(parent: Node,_spawn_position: Vector2, type:EntityType) -> void:
	match type:
		EntityType.PLAYER:
			player = playerScene.instantiate() as Player
			player.position = _spawn_position
			parent.add_child(player)
			player_created.emit(player)
		
		EntityType.CUSTOMER:
			var c = generateCustomer()
			c.position =_spawn_position
			parent.add_child(c)
			customers.append(c)
			customer_created.emit(c)
			c.left_cafe.connect(remove_customer.bind(c))

func remove_customer(_customer: Customer) -> void:
	if not customers.has(_customer):
		return

	customers.erase(_customer)
	_customer.queue_free()

func generateCustomer():
	return customer.instantiate()

func _on_timer_timeout() -> void:
	if customers.size() >= max_customers:
		return

	spawn_entity(
		entity_container,
		spawn_position,
		EntityType.CUSTOMER
	)

func setup_room(room: Room) -> void:
	stop_spawning()

	current_room = room
	entity_container = null

	if room.customer_mode == Room.CustomerMode.NONE:
		return

	entity_container = Node2D.new()
	entity_container.name = "Customers"

	room.add_child(entity_container)

	start_spawning()

func clear_customers() -> void:
	stop_spawning()

	for customer in customers.duplicate():
		remove_customer(customer)

	entity_container = null
	
func send_customer_away(customer: Customer) -> void:
	if is_instance_valid(customer):
		customer.leave_cafe()
