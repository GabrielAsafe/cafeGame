class_name Player
extends CharacterBody2D


enum State {IDLE, WALK, INTERACT }
enum Direction { UP, DOWN,  LEFT, RIGHT }

@export var speed: float = 300.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var _step_delay := 0.0
var interaction_active: bool = false
var movement_locked: bool = false
var current_state: State = State.IDLE
var last_direction: Direction = Direction.DOWN


func _ready() -> void:
	sprite.play("idle_down")
	self.scale = Vector2(0.7,0.7)
	sprite.animation_finished.connect( _on_animation_finished)
	

func update_direction(direction: Vector2) -> void:
	if direction == Vector2.ZERO:
		return
	if abs(direction.x) > abs(direction.y):
		if direction.x > 0:
			last_direction = Direction.RIGHT
		else:
			last_direction = Direction.LEFT
	else:
		if direction.y > 0:
			last_direction = Direction.DOWN
		else:
			last_direction = Direction.UP

func update_animation() -> void:
	var state_name = str(State.find_key(current_state)).to_lower()
	var direction_name = str(Direction.find_key(last_direction)).to_lower()
	var animation_name = state_name + "_" + direction_name
	
	if sprite.animation != animation_name:
		sprite.play(animation_name)

func _physics_process(delta: float) -> void:
	
	if interaction_active or movement_locked:
		velocity = Vector2.ZERO
		return
		
	var direction = Input.get_vector("left","right","up","down")
	
	if direction == Vector2.ZERO:
		current_state = State.IDLE
	else:
		current_state = State.WALK
		update_direction(direction)

	update_animation()
	velocity = direction * speed
	move_and_slide()
	if get_real_velocity().length() < 1:
		_step_delay = 0.0
	else:
		_step_delay -= delta
		if _step_delay <= 0.0:
			$AudioStreamPlayer2D.pitch_scale = randf_range(0.94, 1.06)
			$AudioStreamPlayer2D.play()
			_step_delay = 0.35
	
func set_movement_locked(locked: bool) -> void:
	movement_locked = locked
	if locked:
		velocity = Vector2.ZERO
		if not interaction_active:
			current_state = State.IDLE
			update_animation()


func play_interaction() -> void:

	if interaction_active:
		return

	interaction_active = true
	current_state = State.INTERACT
	velocity = Vector2.ZERO
	update_animation()


func _on_animation_finished() -> void:
	if current_state == State.INTERACT:
		current_state = State.IDLE
		update_animation()

# The animation may finish while the minigame is still open.
func finish_interaction() -> void:
	interaction_active = false
	current_state = State.IDLE
	velocity = Vector2.ZERO
	update_animation()
