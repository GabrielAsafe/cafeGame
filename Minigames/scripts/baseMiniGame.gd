class_name BaseMiniGame
extends Control

signal completed
signal cancelled


@export
var images:Array[Texture2D]

@export var base_duration: float = 8.0

@onready var icon:AnimatedSprite2D = %AnimatedSprite2D
@onready var animation_slot: Control = %AnimationSlot
@onready var label:Label = %Label
@onready var content:VBoxContainer = %content
var audio: AudioStreamPlayer



var finished: bool = false
var recipe_context: Recipe
var expected_ingredient: Resource
# Keep the animated illustration; hover displays the ingredient in the corner.
var ingredient_preview: TextureRect
var station_level: int = 1
var stop_audio_on_finish: bool = true
var _repeat_work_audio: bool = false
var _work_audio_start: float = 0.0

func configure_step(recipe: Recipe, step_index: int) -> void:
	recipe_context = recipe
	expected_ingredient = recipe.get_step_ingredient(step_index) if recipe != null else null

func configure_audio(source: AudioStreamPlayer) -> void:
	audio = source
	if is_instance_valid(audio) and not audio.finished.is_connected(_on_audio_finished):
		audio.finished.connect(_on_audio_finished)

func choose_resource(item: Resource) -> void:
	if finished:
		return
	if expected_ingredient == null:
		label.text = "No ingredient configured"
		return
	if item == expected_ingredient or (not expected_ingredient.resource_path.is_empty() and item.resource_path == expected_ingredient.resource_path):
		finish()
	else:
		label.text = "Try another item"

func finish() -> void:
	if finished:
		return

	finished = true
	if stop_audio_on_finish:
		stop_sound()
	completed.emit()

func cancel() -> void:
	if finished:
		return
		
	finished = true
	stop_sound()
	cancelled.emit()

# Called by BaseStation after the instance enters the tree. Child _ready()
# implementations do not need to remember to call super._ready().
func start_animation() -> void:
	_focus_first.call_deferred()
	if icon.sprite_frames == null:
		return
	var animations = icon.sprite_frames.get_animation_names()
	if animations.is_empty():
		return
	if icon.sprite_frames.has_animation(&"default"):
		icon.play(&"default")
	elif icon.sprite_frames.has_animation(icon.animation):
		icon.play(icon.animation)
	else:
		icon.play(animations[0])

	if not animation_slot.item_rect_changed.is_connected(_layout_animation):
		animation_slot.item_rect_changed.connect(_layout_animation)
	_layout_animation.call_deferred()

func _layout_animation() -> void:
	if icon.sprite_frames == null or not icon.sprite_frames.has_animation(icon.animation):
		return
	if icon.sprite_frames.get_frame_count(icon.animation) == 0:
		return
	var texture = icon.sprite_frames.get_frame_texture(icon.animation, 0)
	if texture == null or animation_slot.size.x <= 0 or animation_slot.size.y <= 0:
		return
	var image_size = texture.get_size()
	if image_size.x <= 0 or image_size.y <= 0:
		return
	var fit = minf(animation_slot.size.x / image_size.x, animation_slot.size.y / image_size.y)
	icon.centered = true
	icon.scale = Vector2.ONE * fit
	icon.position = animation_slot.size * 0.5

func set_station_level(level: int) -> void:
	station_level = maxi(1, level)

func get_duration() -> float:
	return maxf(0.01, base_duration / station_level)

# Timed activity: stop on finish/cancel. Repeat short samples when requested.
func play_sound(start: float = 0.0, repeat: bool = false) -> void:
	if finished or not is_instance_valid(audio) or audio.stream == null:
		return
	stop_audio_on_finish = true
	_repeat_work_audio = repeat
	_work_audio_start = _safe_audio_start(start)
	audio.play(_work_audio_start)


# A short effect remains audible after this minigame is freed.
func play_one_shot(start: float = 0.0) -> void:
	if finished or not is_instance_valid(audio) or audio.stream == null:
		return
	stop_audio_on_finish = false
	_repeat_work_audio = false
	audio.play(_safe_audio_start(start))


func _safe_audio_start(start: float) -> float:
	var duration := audio.stream.get_length()
	return maxf(0.0, start) if start < duration else 0.0


func _on_audio_finished() -> void:
	if not finished and _repeat_work_audio and is_instance_valid(audio):
		audio.play(_work_audio_start)


func stop_sound() -> void:
	_repeat_work_audio = false
	if is_instance_valid(audio):
		audio.stop()

func _buttons() -> Array[BaseButton]:
	var buttons: Array[BaseButton] = []
	for child in find_children("*", "BaseButton", true, false):
		if child.is_visible_in_tree() and not child.disabled:
			child.focus_mode = Control.FOCUS_ALL
			buttons.append(child)
	return buttons

func _focus_first() -> void:
	var buttons := _buttons()
	if not buttons.is_empty():
		buttons[0].grab_focus()

func _input(event: InputEvent) -> void:
	if finished or not is_visible_in_tree() or not event is InputEventKey:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		cancel()
		return
	if _work_key(event):
		get_viewport().set_input_as_handled()
		return
	if not event.pressed:
		return
	var buttons := _buttons()
	if buttons.is_empty():
		return
	var focus := get_viewport().gui_get_focus_owner()
	var index := buttons.find(focus)
	if event.keycode in [KEY_UP, KEY_LEFT, KEY_DOWN, KEY_RIGHT]:
		var move := 1 if event.keycode in [KEY_DOWN, KEY_RIGHT] else -1
		buttons[posmod(index + move, buttons.size())].grab_focus()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept") and index < 0:
		buttons[0].grab_focus()

func _work_key(_key: InputEventKey) -> bool:
	return false
