class_name AddIngredientMG
extends BaseMiniGame

@export var ingredientList:Array[Resource]

#a ideia é para cada ingrediente da lista, criar um botão com o nome do ingrediente
#ao dar hover o ingrediente muda
#ao clicar, inicialmente ele só faz o finish mas quero que cada um tenha um minigame custom
#ao terminar ele fecha e marca finish

func _ready() -> void:
	var button
	for i in ingredientList:
		button = Button.new()
		button.text = i.recipe_name if i is Recipe else i.ingredient_name
		button.mouse_entered.connect(_set_image.bind(i))
		button.pressed.connect(on_click)
		content.add_child(button)
		
	button = Button.new()
	button.text = "cancel"
	button.pressed.connect(on_click_cancel)
	content.add_child(button)
	
		
func _set_image(ingredient:Resource):
	icon.texture = ingredient.image

func on_click():
	finish()
	
func on_click_cancel():
	cancel()
	
	
