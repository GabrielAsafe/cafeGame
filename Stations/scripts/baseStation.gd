class_name BaseStation
extends Node2D

# Signals
signal interacted
signal minigame_opened
signal step_completed(step: int)
signal minigame_closed


# Exports
@export_group("Station")
@export var label_text: Array[String] =["Press E to interact", "Press U to upgrade"] 
@export var step: Recipe.Step
@export var sprites: Array[Texture2D] = []
@export var _station_scale:Vector2 = Vector2(0.4,0.4)

@export_group("Minigame")
@export var minigame_scene: PackedScene
var ui_layer: CanvasLayer

# Variables
var can_interact: bool = false
var level: int = 0
var _minigame: BaseMiniGame




# Node references
@onready var hitbox: Area2D = $Hitbox
@onready var sprite: Sprite2D = $Sprite
@onready var label: Label = %Label



# Lifecycle methods
func _ready() -> void:
	label.text = "\n".join(label_text)
	label.add_theme_font_size_override("font_size", 20)
	label.hide()
	_update_sprite()


func _unhandled_input(event: InputEvent) -> void:
	if can_interact and event.is_action_pressed("interact"):
		interacted.emit()
	if can_interact and event.is_action_pressed("upgrade"):
		upgrade()

# Public methods
func upgrade() -> void:
	if level >= sprites.size() - 1:
		if label_text.size() > 1:
			label_text.pop_at(-1)
			label.text = "\n".join(label_text)
		
		return

	level += 1
	_update_sprite()

# Private methods
func _update_sprite() -> void:
	if not sprites.is_empty():
		sprite.texture = sprites[level]

func _cancel_minigame():
	_close_minigame()

func _open_minigame() -> void:
	if is_instance_valid(_minigame):
		return

	if minigame_scene == null or ui_layer == null:
		return

	_minigame = minigame_scene.instantiate() as BaseMiniGame

	_minigame.completed.connect(_on_minigame_completed,	CONNECT_ONE_SHOT)
	_minigame.cancelled.connect(_cancel_minigame,CONNECT_ONE_SHOT)

	ui_layer.add_child(_minigame)

	
	minigame_opened.emit()

# Signal callbacks
func _on_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		can_interact = true
		label.show()

func _on_hitbox_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		can_interact = false
		label.hide()

func _on_minigame_completed() -> void:
	_minigame.queue_free()
	step_completed.emit(step)

func _close_minigame() -> void:
	if is_instance_valid(_minigame):
		_minigame.queue_free()
		_minigame = null

	minigame_closed.emit()
