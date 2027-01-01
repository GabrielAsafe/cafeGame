class_name FetchMG
extends BaseMiniGame

var choices: Array[Recipe] = [recipe_context]
var alternatives: Array[Recipe] = []

func _ready() -> void:
	

	if recipe_context == null:
		label.text = "No recipe selected"
		return

	for food in Globals.available_recipes():
		if  Recipe.Step.FETCH in food.steps:
			alternatives.append(food)
	
	for food in alternatives:
		var button = Button.new()
		button.text = food.recipe_name
		button.pressed.connect(_button_pressed.bind(food))
		content.add_child(button)

	_draw_exit()


func _draw_exit() -> void:
	var exit_button = Button.new()
	exit_button.text = "Exit"
	exit_button.pressed.connect(_button_cancel)
	content.add_child(exit_button)
	(content.get_child(0) as Control).grab_focus()

func _button_pressed(food: Recipe) -> void:
	play_one_shot()
	choose_resource(food)


func _button_cancel() -> void:
	cancel()
