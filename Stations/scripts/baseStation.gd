class_name BaseStation
extends StaticBody2D

# Signals
signal interacted
signal minigame_opened
signal step_completed(step: int)


# Exports
@export_group("Station")
@export var label_text: String = "Press E to interact"
@export var step: Recipe.Step
@export var sprites: Array[Texture2D] = []

@export_group("Minigame")
@export var minigame_scene: PackedScene
@export var ui_layer: CanvasLayer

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
	label.text = label_text
	label.add_theme_font_size_override("font_size", 20)
	label.hide()

	_update_sprite()

	#hitbox.body_entered.connect(_on_hitbox_body_entered)
	#hitbox.body_exited.connect(_on_hitbox_body_exited)
	interacted.connect(_open_minigame)


func _unhandled_input(event: InputEvent) -> void:
	if can_interact and event.is_action_pressed("interact"):
		interacted.emit()



# Public methods
func upgrade() -> void:
	if level >= sprites.size() - 1:
		return

	level += 1
	_update_sprite()


# Private methods
func _update_sprite() -> void:
	if not sprites.is_empty():
		sprite.texture = sprites[level]


func _open_minigame() -> void:
	if is_instance_valid(_minigame):
		return

	if minigame_scene == null or ui_layer == null:
		return

	_minigame = minigame_scene.instantiate() as BaseMiniGame

	_minigame.completed.connect(
		_on_minigame_completed,
		CONNECT_ONE_SHOT
	)

	ui_layer.add_child(_minigame)

	_minigame.setTextureRect(sprite.texture)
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
