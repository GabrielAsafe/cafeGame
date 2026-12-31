class_name Furniture
extends StaticBody2D

signal RequestRemoval
signal PlacementConfirmed

@export var sprite_ui:Texture2D
@export var controlVisible:bool

# Constants
const MIN_SCALE: float = 0.2
const MAX_SCALE: float = 3.0
const SCALE_STEP: float = 0.1

# Variables
var can_interact: bool = false
var _nearby_bodies: Array[Node2D] = []

# Node references
@onready var sprite: Sprite2D = $Sprite2D

@onready var flipH: Button = %FlipH
@onready var flipV: Button = %FlipV
@onready var control:Control = $Control
@onready var scale_slider: HSlider = %Scale
@onready var _base_control_scale: Vector2 = control.scale
@onready var confirmar:Button = %ConfirmarPlacement
@onready var remover:Button = %RemoverPlacement
@onready var hitbox = %InteractionZone

@onready var collisionShapeinteracion = $InteractionZone/CollisionShape2D
@onready var collisionShapeHurbox = $HurtBox

func _ready() -> void:
	if not controlVisible:
		_hideControl()
	if sprite_ui != null:
		sprite.texture = sprite_ui
	sync_editor_controls()


# Public methods
func move_to(pos: Vector2) -> void:
	global_position = pos

func scale_item(x:float) -> void:
	var new_scale = clampf(x, MIN_SCALE, MAX_SCALE)
	self.scale = Vector2.ONE * new_scale
	sync_editor_controls()


func sync_editor_controls() -> void:
	# Keep controls readable without affecting the world sprite or hitboxes.
	control.scale = Vector2(
		_base_control_scale.x / maxf(absf(scale.x), 0.001),
		_base_control_scale.y / maxf(absf(scale.y), 0.001)
	)
	scale_slider.set_value_no_signal(absf(scale.x))

func flip_horizontally() -> void:
	sprite.flip_h = not sprite.flip_h

func flip_vertically() -> void:
	sprite.flip_v = not sprite.flip_v

func set_sprite(texture: Texture2D) -> void:
	sprite_ui = texture
	sprite.texture = texture
	setHitboxesSize()

func setHitboxesSize():
	if sprite.texture == null:
		return
	var rect := sprite.get_rect()
	var size := rect.size * sprite.scale.abs()

	for node in [collisionShapeinteracion, collisionShapeHurbox]:
		var shape = RectangleShape2D.new()
		shape.size = size

		node.shape = shape
		node.scale = Vector2.ONE
		node.position = node.get_parent().to_local(sprite.to_global(rect.get_center()))
	
# Signal callbacks
func _on_hit_box_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") or body.is_in_group("customer"):
		if not _nearby_bodies.has(body):
			_nearby_bodies.append(body)

		can_interact = true

func _on_hit_box_body_exited(body: Node2D) -> void:
	_nearby_bodies.erase(body)
	can_interact = not _nearby_bodies.is_empty()

func _on_flip_h_pressed() -> void:
	flip_horizontally()

func _on_flip_v_pressed() -> void:
	flip_vertically()

func _on_scale_value_changed(value: float) -> void:
	scale_item(value)

func _hideControl()-> void:
	control.hide()
	
func _on_placement_pressed() -> void:
	_hideControl()

func _on_confirmar_placement_pressed() -> void:
	PlacementConfirmed.emit()


func _on_remover_placement_pressed() -> void:
	RequestRemoval.emit()
