#Spawn, despawn e lista de clientes	A lógica de movimento individual

class_name EntityManager
extends Node

signal  customer_created(customer:Customer)
signal player_created(player:Player)
signal story_customer_departed
const customer = preload("res://Entities/Customer.tscn")

enum EntityType {PLAYER,CUSTOMER}


@export_group("Players")
@export var playerScene: PackedScene
@export_group("Customers")
@export var customerScene: PackedScene
@export var customerSprites:Array[Texture2D]


@export var queue_spacing: float = 120.0
@onready var spawn_timer: Timer =$Timer

var customers:Array[Customer]
var player: Player
var entity_container: Node
var spawn_position: Vector2
var current_room: Room

var shift
var period := TimeManager.Period.MORNING
var story_customer_enabled: bool = false



func setup(container: Node, position: Vector2) -> void:
	entity_container = container
	spawn_position = position
	update_spawn_values(TimeManager.Period.MORNING)

func _physics_process(_delta: float) -> void:
	_update_queue()


func start_spawning() -> void:
	spawn_timer.one_shot = true
	if current_room == null or current_room.customer_mode == Room.CustomerMode.NONE:
		return
	if current_room.customer_mode == Room.CustomerMode.PARK:
		spawn_timer.start(20.0)
	elif period != TimeManager.Period.EVENING:
		var wait := randf_range(70, 100) if period == TimeManager.Period.MORNING else randf_range(45, 70)
		spawn_timer.start(10.0 if shift != null and shift.arrivals == 0 else wait)
	else:
		spawn_timer.stop()

func stop_spawning() -> void:
	spawn_timer.stop()

func spawn_entity(_spawn_position: Vector2, type:EntityType) -> void:
	match type:
		EntityType.PLAYER:
			player = playerScene.instantiate() as Player
			player.position = _spawn_position
			entity_container.add_child(player)
			player_created.emit(player)
		
		EntityType.CUSTOMER:
			var c = generateCustomer()
			
			if story_customer_enabled and is_instance_valid(current_room) and current_room.customer_mode == Room.CustomerMode.CAFE:
				var already_present := false
				for existing in customers:
					if is_instance_valid(existing) and existing.story_customer:
						already_present = true
				if not already_present:
					c.story_customer = true

			c.position =_spawn_position
			entity_container.add_child(c)
			customers.append(c)
			customer_created.emit(c)
			c.left_cafe.connect(remove_customer.bind(c))
			c.playDorbellAudio()
			_update_queue()

func remove_customer(_customer: Customer) -> void:
	if not customers.has(_customer):
		return

	var was_story_customer := _customer.story_customer
	customers.erase(_customer)
	if shift != null:
		shift._refresh.call_deferred()
	_customer.dispose_follower()
	_customer.queue_free()
	_update_queue()
	if was_story_customer:
		story_customer_departed.emit()

func generateCustomer():
	return (customerScene if customerScene != null else customer).instantiate() as Customer

func update_spawn_values(value: TimeManager.Period) -> void:
	period = value
	if not spawn_timer.is_stopped():
		start_spawning()

func _on_timer_timeout() -> void:
	if not is_instance_valid(entity_container) or not is_instance_valid(current_room):
		return
	if current_room.customer_mode == Room.CustomerMode.CAFE:
		if shift == null or not shift.can_arrive() or queue_size() >= 2:
			spawn_timer.start(5.0)
			return
		shift.arrivals += 1
	elif customers.size() >= 4:
		spawn_timer.start(12.0)
		return
	spawn_entity(spawn_position, EntityType.CUSTOMER)
	start_spawning()

func queue_size() -> int:
	var count := 0
	for c in customers:
		if is_instance_valid(c) and c.current_state in [Customer.State.BUYING, Customer.State.WAITING]:
			count += 1
	return count

func setup_room(room: Room) -> void:
	stop_spawning()
	current_room = room
	entity_container = null
	customers.clear()

	if room.customer_mode == Room.CustomerMode.NONE:
		return

	# Reuse the same customer nodes when coming back to this room.
	entity_container = room.get_node_or_null("Customers")
	if entity_container == null:
		entity_container = Node2D.new()
		entity_container.name = "Customers"
		room.add_child(entity_container)

	for child in entity_container.get_children():
		if child is Customer and not child.is_queued_for_deletion():
			customers.append(child)

	_update_queue()
	start_spawning()

# Only the active room has an active spawn timer. The scene cache owns the
# inactive Customers nodes and their PathFollow2D nodes.
func suspend_room() -> void:
	stop_spawning()
	customers.clear()
	entity_container = null
	current_room = null

func _update_queue() -> void:
	if not is_instance_valid(current_room) or current_room.customer_mode != Room.CustomerMode.CAFE:
		return
	var queue_index = 0
	for c in customers:
		if not is_instance_valid(c) or c.is_queued_for_deletion():
			continue
		if c.current_state not in [Customer.State.BUYING, Customer.State.WAITING]:
			continue
		if not is_instance_valid(c.follower):
			continue
		var path = c.follower.get_parent() as Path2D
		if path == null or path.curve == null:
			continue
		var slot = maxf(0.0, path.curve.get_baked_length() - queue_spacing * queue_index)
		c.queue_progress_limit = slot
		queue_index += 1

func clear_customers() -> void:
	stop_spawning()

	for customer in customers.duplicate():
		remove_customer(customer)

	entity_container = null
	
func send_customer_away(customer: Customer) -> void:
	if is_instance_valid(customer):
		customer.leave_cafe()
		_update_queue()
