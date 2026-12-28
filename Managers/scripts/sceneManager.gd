class_name SceneManager
extends Node

signal room_changed(room: Room)
signal room_changing

var transitioning: bool = false
var world: Node2D
var player: Node2D
var scene: Room

@export var initial_room: PackedScene

func setup(container: Node2D, player_node: Node2D) -> void:
	world = container
	player = player_node
	change_world(initial_room)

func change_world(destination: PackedScene) -> void:
	if transitioning or destination == null:
		return

	transitioning = true
	_load_room.call_deferred(destination)

func _load_room(destination: PackedScene) -> void:
	scene = destination.instantiate()

	if not scene is Room:
		scene.free()
		transitioning = false
		return
	room_changing.emit()
	for child in world.get_children():
		world.remove_child(child)
		child.queue_free()

	world.add_child(scene)
	register_room(scene)
	update_camera_limits(scene)
	
	var spawn = scene.get_node_or_null("Markers/SpawnPoint") as Marker2D

	if spawn != null:
		player.global_position = spawn.global_position
	
	transitioning = false
	room_changed.emit(scene)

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
	
