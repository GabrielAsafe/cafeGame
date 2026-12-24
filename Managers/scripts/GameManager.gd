extends Node

const recipeBook = preload("res://UI/RecipeBook.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("order"):	
		print("order")
	if event.is_action_pressed("furniture"):
		print("furniture")
	if event.is_action_pressed("inventary"):
		print("inventary")
	if event.is_action_pressed("client"):
		print("client")
	if event.is_action_pressed("recipe"):
		print("recipe")
		add_child(recipeBook.instantiate())
