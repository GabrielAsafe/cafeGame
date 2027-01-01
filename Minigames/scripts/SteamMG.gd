class_name Steam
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
#var setting := 62
#
#func _work_key(key: InputEventKey) -> bool:
	#if not key.pressed or not timer.is_stopped():
		#return false
	#if key.keycode in [KEY_LEFT, KEY_RIGHT]:
		#setting = clampi(setting + (1 if key.keycode == KEY_RIGHT else -1), 0, 100)
		#label.text = "Milk temperature: %d / 65 · Enter" % setting
		#return true
	#if key.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER] and get_viewport().gui_get_focus_owner() != _cancel:
		#if setting == 65:
			#_on_on_pressed()
		#else:
			#label.text = "← →   Milk temperature: %d / 65" % setting
		#return true
	#return false
