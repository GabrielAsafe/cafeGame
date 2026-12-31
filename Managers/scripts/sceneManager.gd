class_name SceneManager
extends Node

signal room_changed(room: Room)
signal room_changing

var transitioning: bool = false
var transitions_enabled: bool = true
var world: Node2D
var player: Node2D
var scene: Room
var room_cache: Dictionary = {}

@export var initial_room: PackedScene

func setup(container: Node2D, player_node: Node2D) -> void:
	world = container
	player = player_node
	change_world(initial_room)

func change_world(destination: PackedScene) -> void:
	if transitioning or not transitions_enabled or destination == null:
		return

	transitioning = true
	_load_room.call_deferred(destination)

func _load_room(destination: PackedScene) -> void:
	# A menu may have opened between the request and its deferred execution.
	if is_instance_valid(scene) and not transitions_enabled:
		transitioning = false
		return
	var key = destination.resource_path
	if key.is_empty():
		key = str(destination.get_instance_id())

	var next_room = room_cache.get(key) as Room
	if not is_instance_valid(next_room):
		var instance = destination.instantiate()
		next_room = instance as Room
		if next_room == null:
			instance.free()
			transitioning = false
			return
		room_cache[key] = next_room

	if next_room == scene:
		transitioning = false
		return

	# Managers close transient interactions before the old room leaves the tree.
	room_changing.emit()
	if is_instance_valid(scene) and scene.get_parent() == world:
		world.remove_child(scene)

	scene = next_room
	world.add_child(scene)
	register_room(scene)
	update_camera_limits(scene)

	var spawn = scene.get_node_or_null("Markers/SpawnPoint") as Marker2D
	if spawn != null:
		player.global_position = spawn.global_position

	transitioning = false
	room_changed.emit(scene)

# Detached cached rooms do not have a parent to free them on game exit.
func _exit_tree() -> void:
	for cached in room_cache.values():
		if is_instance_valid(cached) and cached.get_parent() == null:
			cached.free()
	room_cache.clear()

func update_camera_limits(room: Node2D) -> void:
	var camera: Camera2D = player.get_node("Camera2D")

	var start = room.get_node("Markers/CameraTopLeft").global_position
	var end = room.get_node("Markers/CameraBottomRight").global_position

	var margin: int = 100

	camera.limit_left = roundi(start.x) - margin
	camera.limit_top = roundi(start.y) - margin
	camera.limit_right = roundi(end.x) + margin
	camera.limit_bottom = roundi(end.y) + margin

	camera.reset_smoothing()

func register_room(room: Room) -> void:
	if not room.transition_requested.is_connected(change_world):
		room.transition_requested.connect(change_world)

func append_route_to_customer(c: Customer) -> void:
	if not is_instance_valid(scene):
		return

	var rest_path = scene.get_node_or_null(
        "CustomerPath/Rest"
	) as Path2D

	if rest_path != null:
		c.follow_path(
			rest_path,
			Customer.State.WANDERING
		)
		return

	var buy = scene.get_node_or_null(
        "CustomerPath/Buy"
	) as Path2D

	var leave = scene.get_node_or_null(
        "CustomerPath/Leave"
	) as Path2D

	if buy == null or leave == null:
		return

	c.setup_paths(buy, leave)
	
