class_name BaseMiniGame
extends Control

signal completed
signal cancelled


@export
var images:Array[Texture2D]

@export var base_duration: float = 10.0

@onready var icon:AnimatedSprite2D = %AnimatedSprite2D
@onready var animation_slot: Control = %AnimationSlot
@onready var label:Label = %Label
@onready var content:VBoxContainer = %content
@onready var audio: AudioStreamPlayer = $AudioStreamPlayer


	
var finished: bool = false
var recipe_context: Recipe
var expected_ingredient: Resource
# Keep the animated illustration; hover displays the ingredient in the corner.
var ingredient_preview: TextureRect
var station_level: int = 1
var permanent_audio_player:AudioStreamPlayer

func configure_step(recipe: Recipe, step_index: int) -> void:
	recipe_context = recipe
	expected_ingredient = recipe.get_step_ingredient(step_index) if recipe != null else null

func configurePermanentAudio(src:AudioStreamPlayer)-> void:
	audio = src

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


#
#func show_ingredient_preview(texture: Texture2D) -> void:
	#if not is_instance_valid(ingredient_preview):
		#ingredient_preview = TextureRect.new()
		#animation_slot.add_child(ingredient_preview)
		#ingredient_preview.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		#ingredient_preview.offset_left = -104.0
		#ingredient_preview.offset_top = -104.0
		#ingredient_preview.offset_right = -8.0
		#ingredient_preview.offset_bottom = -8.0
		#ingredient_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		#ingredient_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		#ingredient_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	#ingredient_preview.texture = texture

func set_station_level(level: int) -> void:
	station_level = maxi(1, level)

func get_duration() -> float:
	return maxf(0.01, base_duration / station_level)

func play_sound(start: float = 0.0) -> void:
	if audio.stream != null:
		audio.play(start)

func stop_sound() -> void:
	audio.stop()
