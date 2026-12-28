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
@export var price: int = 0
@export var level:int = 0
