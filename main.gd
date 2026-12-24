extends Node2D

#const GRIND_ELEMENT = preload("res://CounterElement/GrindElement.tscn")
#const PLAYER = preload("res://Player/Player.tscn")
@export_group("Managers")
@export var _managers:Array[PackedScene] 


@onready var stations = $Stations
@onready var entities = $Entities
@onready var canvas   = $UI
@onready var managers= $Managers


# Manager references
var entity_manager: EntityManager
var furniture_manager: FurnitureManager
var station_manager: StationManager
var inventory_manager: InventoryManager
var order_manager: OrderManager



func _ready() -> void:

	for manager in _managers:
		var instance = manager.instantiate()
		managers.add_child(instance)

		if instance is EntityManager:
			entity_manager = instance
		elif instance is FurnitureManager:
			furniture_manager = instance
		elif instance is StationManager:
			station_manager = instance
		elif instance is InventoryManager:
			inventory_manager = instance	
		elif instance is OrderManager:
			order_manager = instance
			
	if is_instance_valid(entity_manager):
		entity_manager.spawn_entity(entities, Vector2(300, 300),"Player")
