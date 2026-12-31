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
var completed_events: Array[String] = []
const STORY_SANDWICH = preload("res://Recipes/RusticTofuSandwich.tres")

func _ready() -> void:
	if not recipes.has(STORY_SANDWICH):
		recipes.append(STORY_SANDWICH)
	create_recipe_buttons()


func set_level(new_level: int) -> void:
	current_level = new_level

	for child in recipe_area.get_children():
		recipe_area.remove_child(child)
		child.queue_free()

	create_recipe_buttons()
	
func get_available_recipes() -> Array[Recipe]:
	var available: Array[Recipe] = []
	for recipe in recipes:
		if recipe != null and recipe.level <= current_level and not recipe.steps.is_empty():
			if recipe.required_event.is_empty() or completed_events.has(recipe.required_event):
				available.append(recipe)
	return available

func create_recipe_buttons() -> void:
	for recipe in get_available_recipes():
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

	for i in range(recipe.steps.size()):
		stps.add_item(recipe.get_step_label(i))

func set_story_events(events: Array[String]) -> void:
	completed_events.assign(events)
	set_level(current_level)
