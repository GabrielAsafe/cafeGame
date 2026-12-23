extends Node2D

@export var label_text: String = "Press E to grind"
@onready var label: Label = $Control/Label


#CONSTS
const BASE_STATION = preload("res://Stations/BaseStation.tscn")
const GrindMinigame = preload("res://Minigames/GrindeBeans.tscn")
const SPRITES = [
	"res://images/grindStation/grind1.png",
	"res://images/grindStation/grind2.png",
    "res://images/grindStation/grind3.png"
]

#VARIABLES
var station
var hitbox: Area2D
var level: int = 0
var minigame
var ui_layer: CanvasLayer

#signals
signal step_completed(step: int)

func _ready() -> void:
	#INSTANTIATE
	station = BASE_STATION.instantiate()
	add_child(station)
	
	station.set_sprite(SPRITES[level])

	label.text = label_text
	label.hide()

	hitbox = station.get_node("Hitbox")
	hitbox.body_entered.connect(_on_body_entered)
	hitbox.body_exited.connect(_on_body_exited)
	
	#SIGNALS
	station.interacted.connect(_on_station_interacted)
	

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		label.show()

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		label.hide()

func upgradeElement() -> void:
	if level >= SPRITES.size() - 1:
		return

	level += 1
	station.set_sprite(SPRITES[level])

func _on_station_interacted() -> void:
	if is_instance_valid(minigame):
		return
	minigame = GrindMinigame.instantiate()
	minigame.grinding_completed.connect(_on_grinding_completed)
	ui_layer.add_child(minigame)

func _on_grinding_completed() -> void:
	step_completed.emit(Recipe.Step.GRIND)
