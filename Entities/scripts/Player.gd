extends CharacterBody2D
signal interacted

enum State {IDLE, WALK, INTERACT }
enum Direction { UP, DOWN,  LEFT, RIGHT }

@export var speed: float = 150.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var current_state: State = State.IDLE
var last_direction: Direction = Direction.DOWN


func _ready() -> void:
	sprite.play("idle_down")
	self.scale = Vector2(0.7,0.7)
	interacted.connect(_on_player_interaction)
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

func _physics_process(_delta: float) -> void:
	
	if current_state == State.INTERACT:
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
	
func _on_player_interaction() -> void:
	if current_state == State.INTERACT:
		return

	current_state = State.INTERACT
	velocity = Vector2.ZERO
	update_animation()


func _on_animation_finished() -> void:
	if current_state == State.INTERACT:
		current_state = State.IDLE
		update_animation()
