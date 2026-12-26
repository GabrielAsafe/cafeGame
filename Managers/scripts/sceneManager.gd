class_name SceneManager
extends Node
var transitioning: bool = false
var world: Node2D
var player: Node2D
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
	var scene = destination.instantiate()

	if not scene is Room:
		scene.free()
		transitioning = false
		return

	for child in world.get_children():
		world.remove_child(child)
		child.queue_free()

	world.add_child(scene)
	register_room(scene)

	var spawn = scene.get_node_or_null("SpawnPoint") as Marker2D

	if spawn != null:
		player.global_position = spawn.global_position

	transitioning = false

func register_room(room: Room) -> void:
	room.transition_requested.connect(change_world)
