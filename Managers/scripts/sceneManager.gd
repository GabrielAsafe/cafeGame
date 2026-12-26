class_name SceneManager
extends Node

var world: Node2D
var player: Node2D


func setup(container: Node2D, player_node: Node2D) -> void:
	world = container
	player = player_node


func change_world(destination: PackedScene) -> void:
	for child in world.get_children():
		world.remove_child(child)
		child.queue_free()

	var scene = destination.instantiate()
	world.add_child(scene)

	var spawn = scene.get_node_or_null("SpawnPoint") as Marker2D

	if spawn != null:
		player.global_position = spawn.global_position
