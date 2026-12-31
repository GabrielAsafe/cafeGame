class_name MainMenu
extends Control

@onready var start:Button =%Start
@onready var load:Button =%Load 
@onready var options:Button =%Options
@onready var exit:Button =%Exit
@onready var dialog:ConfirmationDialog = %ConfirmationDialog

func _ready() -> void:
	%Load.disabled = not SaveManager.has_save()


func _on_start_pressed() -> void:
	var data := SaveManager.load_game()
	
	if data!= null:
		dialog.show()
		return
		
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


func _on_options_pressed() -> void:
	pass


func _on_confirmation_dialog_confirmed() -> void:
	SaveManager.pending_data = {}
	get_tree().change_scene_to_file("res://main.tscn")


func _on_confirmation_dialog_canceled() -> void:
	dialog.hide()
	return
