extends Node

#Signals
signal step_changed(step: int)
signal preparation_finished

#Variables
var recipe: Recipe
var step_index: int = 0


func start_preparation(new_recipe: Recipe):
	if recipe != null or new_recipe.steps.is_empty():
		return

	recipe = new_recipe
	step_index = 0
	step_changed.emit(recipe.steps[0])

func complete_step(step: int):
	if recipe == null:
		return

	if recipe.steps[step_index] != step:
		return

	step_index += 1

	if step_index >= recipe.steps.size():
		recipe = null
		preparation_finished.emit()
	else:
		step_changed.emit(recipe.steps[step_index])
