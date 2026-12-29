class_name CleanStation
extends BaseStation

var number_items_to_clean:int = 1

func _process(delta: float) -> void:
	if number_items_to_clean >0:
		can_interact = true

func increase_items_to_clean():
	number_items_to_clean +=1
