class_name CleaningMinigame
extends BaseMiniGame

@onready var timer: Timer = $Timer
@onready var progress: ProgressBar = %ProgressBar


func _process(_delta: float) -> void:
	if not timer.is_stopped():
		progress.value = (1.0 - timer.time_left / timer.wait_time) * 100.0


func _on_button_pressed() -> void:
	if finished or not timer.is_stopped():
		return
	progress.value = 0
	timer.one_shot = true
	set_waitTime()
	timer.start()


func _on_button_2_pressed() -> void:
	timer.stop()
	cancel()

func _on_timer_timeout() -> void:
	progress.value = 100
	finish()
	
func set_waitTime() -> void:
	timer.wait_time = 10/stationLevel
