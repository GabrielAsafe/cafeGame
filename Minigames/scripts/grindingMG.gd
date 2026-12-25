extends BaseMiniGame

@onready var progress = %ProgressBar

func _on_button_pressed() -> void:
	progress.value += 10

	if progress.value >= 100:
		finish()

func _on_button_2_pressed() -> void:
	queue_free()
