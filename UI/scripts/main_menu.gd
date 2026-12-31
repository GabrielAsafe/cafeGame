class_name MainMenu
extends Control

@onready var start:Button =%Start
@onready var load:Button =%Load 
@onready var options:Button =%Options
@onready var exit:Button =%Exit


func _ready() -> void:
	%Load.disabled = not SaveManager.has_save()


func _on_start_pressed() -> void:
	SaveManager.pending_data = {}

	get_tree().change_scene_to_file("res://main.tscn")


func _on_load_pressed() -> void:
	var data := SaveManager.load_game()

	if data.is_empty():
		push_warning("Could not load save")
		return

	SaveManager.pending_data = data

	get_tree().change_scene_to_file("res://main.tscn")


func _on_exit_pressed() -> void:
	get_tree().quit()
