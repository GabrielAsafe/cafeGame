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
	timer.start(get_duration())
	play_sound(0.0, true)


func _on_button_2_pressed() -> void:
	timer.stop()
	cancel()

func _on_timer_timeout() -> void:
	progress.value = 100
	finish()

func _work_key(key: InputEventKey) -> bool:
	if key.keycode != KEY_SPACE:
		return false
	if key.echo:
		return true
	if key.pressed:
		if timer.is_stopped():
			_on_button_pressed()
		elif timer.paused:
			timer.paused = false
			play_sound(0.0, true)
	elif not timer.is_stopped():
		timer.paused = true
		stop_sound()
	return true
