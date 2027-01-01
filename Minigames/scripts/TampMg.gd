class_name Tamp
extends BaseMiniGame


@onready var on =%On 
@onready var timer =%Timer
@onready var progress =%ProgressBar
@onready var _cancel = %Cancel

func _ready() -> void:
	on.pressed.connect(_on_on_pressed)
	_cancel.pressed.connect(_on_cancel_pressed)
	timer.timeout.connect(_on_timer_timeout)
	

func _process(_delta: float) -> void:
	if not timer.is_stopped():
		progress.value = (1.0 - timer.time_left / timer.wait_time) * 100.0


func _on_on_pressed() -> void:
	if finished or not timer.is_stopped():
		return
	progress.value = 0
	timer.one_shot = true
	on.disabled = true
	timer.start(get_duration())
	play_sound(0.0, true)

func _on_cancel_pressed() -> void:
	timer.stop()
	cancel()
	


func _on_timer_timeout() -> void:
	progress.value = 100
	finish()
#
#func _work_key(key: InputEventKey) -> bool:
	#if key.keycode != KEY_SPACE:
		#return false
	#if key.echo:
		#return true
	#if key.pressed:
		#if timer.is_stopped():
			#_on_on_pressed()
		#elif timer.paused:
			#timer.paused = false
			#play_sound(0.0, true)
	#elif not timer.is_stopped():
		#timer.paused = true
		#stop_sound()
	#return true
