class_name Steam
extends BaseMiniGame

@onready var slider = %HSlider
@onready var img =%TextureRect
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
	timer.wait_time = 10
	timer.start()

func _on_cancel_pressed() -> void:
	finish()


func _on_timer_timeout() -> void:
	progress.step = 100
	finish()
	
#colocar várias areas 2d e validar se o medidor está mais perto ou mais longe de determinada área para esquentar mais ou menos
func doseFailLogic():
	pass
