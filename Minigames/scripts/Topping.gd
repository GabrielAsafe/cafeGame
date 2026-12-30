class_name Topping
extends BaseMiniGame

@export var listToppings:Array[Resource]


func _ready() -> void:
	var button
	for i in listToppings:
		button = Button.new()
		button.text = i.recipe_name if i is Recipe else i.ingredient_name
		#button.mouse_entered.connect(_set_image.bind(i))
		button.pressed.connect(on_click.bind(i))
		content.add_child(button)
		
	button = Button.new()
	button.text = "cancel"
	button.pressed.connect(on_click_cancel)
	content.add_child(button)
	
		
#func _set_image(ingredient:Resource):
	#show_ingredient_preview(ingredient.image)

func on_click(ingredient: Resource) -> void:
	play_sound()
	choose_resource(ingredient)
	
func on_click_cancel():
	stop_sound()
	cancel()
	
	
