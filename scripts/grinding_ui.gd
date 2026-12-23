extends Control

@onready var progress = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/content/ProgressBar
signal grinding_completed


func _on_button_pressed() -> void:
	progress.value += 10

	if progress.value >= 100:
		grinding_completed.emit()
		queue_free()

func _on_button_2_pressed() -> void:
	queue_free()
