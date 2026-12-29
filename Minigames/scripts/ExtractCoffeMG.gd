class_name ExtractCoffe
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
	set_waitTime()
	on.disabled = true
	timer.start()

func _on_cancel_pressed() -> void:
	timer.stop()
	cancel()


func _on_timer_timeout() -> void:
	progress.value = 100
	finish()
	
func set_waitTime() -> void:
	timer.wait_time = 10/stationLevel
