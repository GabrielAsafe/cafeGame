class_name StorySpot
extends Area2D

signal interacted(interaction_id: String)
@export var interaction_id: String
@export var prompt: String = "E - Interact"
@export var texture: Texture2D
@export var frames: SpriteFrames
var enabled: bool = true
var _prompt: Label

func _ready() -> void:
	z_index = 4
	collision_layer = 0
	collision_mask = 1
	var shape := CircleShape2D.new()
	shape.radius = 110.0
	var collision := CollisionShape2D.new()
	collision.shape = shape
	add_child(collision)
	if texture != null:
		var sprite := Sprite2D.new()
		sprite.texture = texture
		sprite.scale = Vector2.ONE * (135.0 / maxf(texture.get_width(), texture.get_height()))
		add_child(sprite)
	elif frames != null:
		var sprite := AnimatedSprite2D.new()
		sprite.sprite_frames = frames
		add_child(sprite)
		if frames.has_animation(&"idle_down"):
			sprite.play(&"idle_down")
	_prompt = Label.new()
	_prompt.text = prompt
	_prompt.position = Vector2(-60, -100)
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.hide()
	add_child(_prompt)

func _process(_delta: float) -> void:
	_prompt.visible = enabled and _player_near()

func _player_near() -> bool:
	for body in get_overlapping_bodies():
		if body.is_in_group("player"):
			return true
	return false

func _unhandled_input(event: InputEvent) -> void:
	if enabled and event.is_action_pressed("interact") and not event.is_echo() and _player_near():
		get_viewport().set_input_as_handled()
		interacted.emit(interaction_id)
