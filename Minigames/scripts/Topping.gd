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
	
func on_click(ingredient: Resource) -> void:
	play_one_shot()
	choose_resource(ingredient)
	
func on_click_cancel():
	cancel()
	
	#
#
#var pen := Line2D.new()
#var drawing := false
#
#func _work_key(key: InputEventKey) -> bool:
	#if key.keycode == KEY_SPACE:
		#drawing = key.pressed
		#if drawing and not pen.is_inside_tree():
			#animation_slot.add_child(pen)
			#pen.position = animation_slot.size * 0.5
			#pen.width = 5
			#pen.default_color = Color("fff3d4")
			#pen.add_point(Vector2.ZERO)
		#return true
	#if not drawing or not key.pressed:
		#return false
	#var direction: Vector2 = {KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_DOWN: Vector2.DOWN, KEY_UP: Vector2.UP}.get(key.keycode, Vector2.ZERO)
	#if direction.is_zero_approx():
		#return false
	#var bound := animation_slot.size * 0.47
	#pen.add_point((pen.points[-1] + direction * 5).clamp(-bound, bound))
	#return true
