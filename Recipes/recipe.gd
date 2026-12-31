class_name Recipe
extends Resource

enum Step {
	SELECT_BEANS,#0
	GRIND,#1
	DOSE,#2
	TAMP,#3
	EXTRACT,#4
	STEAM_MILK,#5
	ADD_INGREDIENTS,#6
	TOPPINGS,#7
	SERVE,#8
	CLEAN,#9
	FETCH,#10
	BOIL_WATER#11
}

@export var recipe_name: String
@export_multiline var description: String
@export var image: Texture2D
@export var ingredients: Array[Resource]
@export var steps: Array[int]
@export var step_ingredients: Dictionary = {}
@export var price: int = 0
@export var level:int = 0
@export var required_event: String = ""

func get_step_ingredient(index: int) -> Resource:
	if index < 0 or index >= steps.size():
		return null
	if steps[index] == Step.FETCH:
		return self
	return step_ingredients.get(index) as Resource

func get_step_label(index: int) -> String:
	if index < 0 or index >= steps.size():
		return ""
	var result = str(Step.find_key(steps[index])).capitalize()
	var ingredient = get_step_ingredient(index)
	if ingredient is Ingredient:
		result += " — " + ingredient.ingredient_name
	elif ingredient is Recipe:
		result += " — " + ingredient.recipe_name
	return result
