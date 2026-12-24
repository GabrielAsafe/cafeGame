extends Node2D

#const GRIND_ELEMENT = preload("res://CounterElement/GrindElement.tscn")
#const PLAYER = preload("res://Player/Player.tscn")
@export_group("Managers")
@export var _managers:Array[PackedScene] 


@onready var stations = $Stations
@onready var entities = $Entities
@onready var canvas   = $UI
@onready var managers= $Managers





func _ready() -> void:
	for manager in _managers:
		managers.add_child(manager.instantiate())
		
	
	#grinder = GRIND_ELEMENT.instantiate()
	#grinder.label_text = "Press E to grind"
	#grinder.position = Vector2(200, 150)
	#grinder.scale = Vector2(0.4,0.4)
	#grinder.ui_layer = canvas
	#stations.add_child(grinder)
	#
	#player = PLAYER.instantiate()
	#player.position = Vector2(300,300)
	#entities.add_child(player)
	

	#grinder.step_completed.connect( BrewingManager.complete_step)
	#
	#var test_recipe = Recipe.new()
	#test_recipe.recipe_name = "Test coffee"
	#test_recipe.steps.append(Recipe.Step.GRIND)
#
	#BrewingManager.start_preparation(test_recipe)
