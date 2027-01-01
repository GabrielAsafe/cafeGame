class_name  Customer
extends Area2D
signal left_cafe
signal arrived_at_counter(customer: Customer)

@export var speed: float = 120.0
@export var stepAudio:AudioStream
@export var doorAudio:AudioStream
@export var step_interval: float = 0.4


@onready var audio:AudioStreamPlayer = $AudioStreamPlayer
@onready var door_player: AudioStreamPlayer = $DoorAudioPlayer

@onready var visuals: Node2D = $Visuals
enum State {
	BUYING,
	WAITING,
	LEAVING,
	WANDERING, WALKING_TO_SEAT, SITTING, EATING, DRINKING
}

var story_customer: bool = false
var current_state: State = State.WAITING
var follower: PathFollow2D
var leave_path: Path2D
var sprite: AnimatedSprite2D
var order:Order
var queue_progress_limit: float = INF
var step_cooldown: float = 0.0


func _ready() -> void:
	randomize_sprite()


func _physics_process(delta: float) -> void:
	if current_state == State.WAITING:
		return

	if not is_instance_valid(follower):
		return

	var previous_position = global_position

	if current_state == State.BUYING:
		follower.progress = minf(follower.progress + speed * delta, queue_progress_limit)
	else:
		follower.progress += speed * delta
	global_position = follower.global_position

	var direction = global_position - previous_position

	if direction.is_zero_approx():
		step_cooldown = 0.0

		if str(sprite.animation).begins_with("walk_"):
			var idle_name = str(sprite.animation).replace("walk_", "idle_")

			if sprite.sprite_frames.has_animation(idle_name):
				sprite.play(idle_name)
	else:
		update_walk_animation(direction)
		update_footsteps(delta)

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


# Called on real removal, not when a room is temporarily detached.
func dispose_follower() -> void:
	if is_instance_valid(follower):
		follower.queue_free()
	follower = null
		
func randomize_sprite() -> void:
	var sprites = visuals.get_children()

	for child in sprites:
		child.hide()
		child.stop()

	sprite = sprites.pick_random() as AnimatedSprite2D
	if story_customer:
		var path := "res://images/cozy_cafe_assets/characters/customer_05_hooded/sprite_frames.tres"
		if ResourceLoader.exists(path, "SpriteFrames"):
			var special := AnimatedSprite2D.new()
			special.sprite_frames = load(path) as SpriteFrames
			visuals.add_child(special)
			sprite = special
	sprite.show()
	sprite.play("idle_down")

func _setOrder(_ord:Order)-> void:
	self.order = _ord

func update_footsteps(delta: float) -> void:
	if stepAudio == null:
		return

	step_cooldown -= delta

	if step_cooldown <= 0.0:
		audio.stream = stepAudio
		audio.pitch_scale = randf_range(0.3, 0.5)
		audio.play()

		step_cooldown = step_interval


func setup_paths(buy: Path2D, leave: Path2D) -> void:
	leave_path = leave
	follow_path(buy, State.BUYING)



func playDorbellAudio() -> void:
	if doorAudio == null:
		return

	door_player.stream = doorAudio
	door_player.pitch_scale = randf_range(0.6, 0.8)
	door_player.play()
	
	
func follow_path(path: Path2D, state: State) -> void:
	if not is_instance_valid(path) or path.curve == null:
		return
	dispose_follower()
	queue_progress_limit = INF

	follower = PathFollow2D.new()
	follower.loop = false
	follower.rotates = false

	path.add_child(follower)

	follower.progress = 0.0
	global_position = follower.global_position

	current_state = state
