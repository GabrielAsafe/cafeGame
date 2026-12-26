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
@onready var recipe_area = %Recipes


func _ready() -> void:
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sprite.custom_minimum_size = Vector2(200, 200)
	sprite.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sprite.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	
	create_recipe_buttons()

	if not recipes.is_empty():
		show_recipe(recipes[0])


func create_recipe_buttons() -> void:
	for recipe in recipes:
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
