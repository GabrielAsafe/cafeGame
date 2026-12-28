class_name AddIngredientMG
extends BaseMiniGame

@export var ingredientList:Array[Resource]

#a ideia é para cada ingrediente da lista, criar um botão com o nome do ingrediente
#ao dar hover o ingrediente muda
#ao clicar, inicialmente ele só faz o finish mas quero que cada um tenha um minigame custom
#ao terminar ele fecha e marca finish

func _ready() -> void:
	for i in ingredientList:
		var button = Button.new()
		button.text = i.recipe_name if i is Recipe else i.ingredient_name
		button.pressed.connect(_set_image.bind(i))
		content.add_child(button)
		
func _set_image(ingredient:Resource):
	
	icon.texture = ingredient.image
	
