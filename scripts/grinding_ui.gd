extends Control

@onready var progress = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ProgressBar

func _on_button_pressed() -> void:
	progress.value += 10

func _on_button_2_pressed() -> void:
	progress.value = 0
