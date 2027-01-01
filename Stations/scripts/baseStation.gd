class_name BaseStation
extends Node2D

# Signals
signal interacted
signal minigame_opened
signal step_completed(step: int)
signal minigame_closed
signal ask_upgrade


# Exports
@export_group("Station")
@export var label_text: Array[String] =["Press E to interact", "Press U to upgrade"] 
@export var step: Recipe.Step
@export var sprites: Array[Texture2D] = []
@export var _station_scale:Vector2 = Vector2(0.4,0.4)

@export_group("Minigame")
@export var minigame_scene: PackedScene
@export_group("Audio")
@export var station_sounds: Array[AudioStream]
var stationCurSound:AudioStream




# Variables
var ui_layer: CanvasLayer
var can_interact: bool = false
var level: int = 0
var _minigame: BaseMiniGame
var upgradePrice:Array[int] =[10,20]

# Node references
@onready var hitbox: Area2D = $Hitbox
@onready var sprite: Sprite2D = $Sprite
@onready var label: Label = %Label
@onready var audioStreamPlayer: AudioStreamPlayer = $AudioStreamPlayer


# Lifecycle methods
func _ready() -> void:
	label.text = "\n".join(label_text)
	label.add_theme_font_size_override("font_size", 20)
	label.hide()
	_update_sprite()
	_update_station_sound(level)


func _unhandled_input(event: InputEvent) -> void:
	if can_interact and event.is_action_pressed("interact"):
		interacted.emit()
		
	if can_interact and event.is_action_pressed("upgrade"):
		if can_upgrade():
			ask_upgrade.emit()
		
func can_upgrade() -> bool:
	return level < sprites.size() - 1 and level < upgradePrice.size()		

func _update_station_sound(lvl: int) -> void:
	if station_sounds.is_empty():
		stationCurSound = null
		return

	var index = clampi(lvl, 0, station_sounds.size() - 1)

	stationCurSound = station_sounds[index]
	
	
	
# Public methods
func upgrade() -> void:
	if level >= sprites.size() - 1:
		return

	level += 1
	_update_sprite()
	_update_station_sound(level)
	
	
	#tremove a label de update
	if level == sprites.size() - 1:
		if label_text.size() > 1:
			label_text.pop_back()
			label.text = "\n".join(label_text)

# Private methods
func _update_sprite() -> void:
	if not sprites.is_empty():
		sprite.texture = sprites[level]

func _cancel_minigame():
	_close_minigame()

func cancel_open_minigame() -> void:
	if is_instance_valid(_minigame):
		_minigame.cancel()

func _open_minigame(recipe: Recipe = null, step_index: int = -1) -> void:
	if is_instance_valid(_minigame):
		return

	if minigame_scene == null or ui_layer == null:
		return

	var instance = minigame_scene.instantiate()
	_minigame = instance as BaseMiniGame
	if _minigame == null:
		instance.free()
		return
	_minigame.configure_step(recipe, step_index)
	if stationCurSound != null and audioStreamPlayer.stream != stationCurSound:
		audioStreamPlayer.stream = stationCurSound
	_minigame.configure_audio(audioStreamPlayer)
	_minigame.completed.connect(_on_minigame_completed,	CONNECT_ONE_SHOT)
	_minigame.cancelled.connect(_cancel_minigame,CONNECT_ONE_SHOT)
	_minigame.set_station_level(level + 1)
	ui_layer.add_child(_minigame)
	_minigame.start_animation()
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
	_close_minigame()
	step_completed.emit(step)

func _close_minigame() -> void:
	if not is_instance_valid(_minigame):
		return
	_minigame.hide()
	_minigame.queue_free()
	_minigame = null
	minigame_closed.emit()

# Restore without spending money or opening minigames.
func restore_level(saved_level: int) -> void:
	level = clampi(saved_level, 0, maxi(0, sprites.size() - 1))
	_update_sprite()
	_update_station_sound(level)
	if not can_upgrade():
		for i in range(label_text.size() - 1, -1, -1):
			if "upgrade" in label_text[i].to_lower():
				label_text.remove_at(i)
	label.text = "\n".join(label_text)
