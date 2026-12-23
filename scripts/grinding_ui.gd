extends Control

@onready var progress = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ProgressBar

signal grinding_completed


func _on_button_pressed() -> void:
	if progress.values >= 100:
		grinding_completed.emit()
	progress.value += 10

func _on_button_2_pressed() -> void:
	progress.value = 0
	hide()
