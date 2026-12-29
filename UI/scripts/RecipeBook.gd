class_name RecipeBook
extends Control


@export_category("Receitas")
@export var recipes: Array[Recipe] = []

# Node references
@onready var sprite: TextureRect = %TextureRect
@onready var label: Label = %Titulo
@onready var desc: TextEdit = %TextEdit
@onready var price: Label = %Price
@onready var stps: ItemList = %ItemList
@onready var recipe_area = %recipe_area


var current_level:int = 1

func _ready() -> void:
	create_recipe_buttons()



func create_recipe_buttons() -> void:
	for recipe in recipes:
		if recipe.level <= current_level:
			var button = Button.new()
			button.text = recipe.recipe_name
			button.pressed.connect(show_recipe.bind(recipe))
			recipe_area.add_child(button)


func show_recipe(recipe: Recipe) -> void:
	sprite.texture = recipe.image
	label.text = recipe.recipe_name
	desc.text = recipe.description
	price.text = str(recipe.price)

	stps.clear()

	for step in recipe.steps:
		stps.add_item(
			str(Recipe.Step.find_key(step)).capitalize()
		)
