class_name SelectBeansMG
extends BaseMiniGame

func _ready() -> void:
	for child in content.get_children():
		if child is Button:
			child.pressed.connect(on_press)


func on_press()->void:
	play_one_shot()
	finish()
