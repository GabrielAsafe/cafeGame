class_name CleanStation
extends BaseStation

var number_items_to_clean: int = 0

func increase_items_to_clean() -> void:
	number_items_to_clean += 1
	update_label()


func finish_cleaning() -> void:
	number_items_to_clean = 0
	update_label()


func update_label() -> void:
	label.text = "%s\n%d to clean" % [
		"\n".join(label_text),
		number_items_to_clean
	]
	
