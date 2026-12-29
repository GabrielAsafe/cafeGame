class_name  Customer
extends Area2D
signal left_cafe
signal arrived_at_counter(customer: Customer)

@export var speed: float = 120.0


@onready var visuals: Node2D = $Visuals
enum State {
	BUYING,
	WAITING,
	LEAVING,
	WANDERING
}

var current_state: State = State.WAITING
var follower: PathFollow2D
var leave_path: Path2D
var sprite: AnimatedSprite2D
var order:Order

func _ready() -> void:
	randomize_sprite()

func _physics_process(delta: float) -> void:
	if current_state == State.WAITING:
		return

	if not is_instance_valid(follower):
		return

	var previous_position = global_position

	follower.progress += speed * delta
	global_position = follower.global_position

	var direction = global_position - previous_position

	update_walk_animation(direction)

	if follower.progress_ratio >= 1.0:
		if current_state == State.BUYING:
			current_state = State.WAITING
			sprite.play("idle_down")
			arrived_at_counter.emit(self)

		elif current_state in [State.LEAVING, State.WANDERING]:
			current_state = State.WAITING
			left_cafe.emit()

func update_walk_animation(direction: Vector2) -> void:
	if direction.is_zero_approx():
		return

	var animation_name: String

	if abs(direction.x) > abs(direction.y):
		if direction.x > 0:
			animation_name = "walk_right"
		else:
			animation_name = "walk_left"
	else:
		if direction.y > 0:
			animation_name = "walk_down"
		else:
			animation_name = "walk_up"

	if sprite.animation != animation_name:
		sprite.play(animation_name)
func leave_cafe() -> void:
	follow_path(leave_path, State.LEAVING)


func _exit_tree() -> void:
	if is_instance_valid(follower):
		follower.queue_free()
		
func randomize_sprite() -> void:
	var sprites = visuals.get_children()

	for child in sprites:
		child.hide()
		child.stop()

	sprite = sprites.pick_random() as AnimatedSprite2D

	sprite.show()
	sprite.play("idle_down")

func _setOrder(_ord:Order)-> void:
	self.order = _ord




func setup_paths(buy: Path2D, leave: Path2D) -> void:
	leave_path = leave
	follow_path(buy, State.BUYING)


func follow_path(path: Path2D, state: State) -> void:
	if is_instance_valid(follower):
		follower.queue_free()

	follower = PathFollow2D.new()
	follower.loop = false
	follower.rotates = false

	path.add_child(follower)

	follower.progress = 0.0
	global_position = follower.global_position

	current_state = state
