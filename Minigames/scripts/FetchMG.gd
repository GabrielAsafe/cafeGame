class_name FetchMG
extends BaseMiniGame

@export var food_list: Array[Recipe] = []


func _ready() -> void:
	if recipe_context == null:
		label.text = "No recipe selected"
		return

	var choices: Array[Recipe] = [recipe_context]
	var alternatives: Array[Recipe] = []

	for food in food_list:
		if food != null and food != recipe_context and food.level <= recipe_context.level:
			alternatives.append(food)

	alternatives.shuffle()

	for i in range(mini(2, alternatives.size())):
		choices.append(alternatives[i])

	choices.shuffle()

	for food in choices:
		var button = Button.new()
		button.text = food.recipe_name
		button.pressed.connect(_button_pressed.bind(food))
		content.add_child(button)

	var exit_button = Button.new()
	exit_button.text = "Exit"
	exit_button.pressed.connect(_button_cancel)
	content.add_child(exit_button)


func _button_pressed(food: Recipe) -> void:
	audio.play()
	play_sound()
	choose_resource(food)


func _button_cancel() -> void:
	stop_sound()
	cancel()
