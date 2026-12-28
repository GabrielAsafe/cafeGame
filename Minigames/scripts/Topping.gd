class_name Topping
extends BaseMiniGame

@export var listToppings:Array[Resource]


func _ready() -> void:
	var button
	for i in listToppings:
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
	
	
