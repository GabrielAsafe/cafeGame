class_name Recipe
extends Resource

enum Step {
	SELECT_BEANS,
	GRIND,
	DOSE,
	TAMP,
	EXTRACT,
	STEAM_MILK,
	ADD_INGREDIENTS,
	TOPPINGS,
	SERVE,
	CLEAN
}

@export var recipe_name: String
@export_multiline var description: String
@export var image: Texture2D
@export var ingredients: Array[String]
@export var steps: Array[int]
@export var price: int = 5
