class_name FetchStation
extends BaseStation

@export var capacity: Array[int] = [4, 8, 12]
@export var food_size := Vector2(83, 48)
var _offset := 0
var _cycle := 0.0
var _foods: Array[Recipe] = []

func _ready() -> void:
	super._ready()
	refresh_food()

func refresh_food() -> void:
	_foods.clear()
	for food in Globals.available_recipes():
		if Recipe.Step.FETCH in food.steps and food.image:
			_foods.append(food)
	_offset = 0
	_render()

func _process(delta: float) -> void:
	_cycle += delta
	if _cycle >= 9.0 and _foods.size() > capacity[level]:
		_cycle = 0
		_offset = (_offset + capacity[level]) % _foods.size()
		_render()

func _update_sprite() -> void:
	super._update_sprite()
	if is_node_ready():
		_render()

func _render() -> void:
	for slot in $Sprite/FoodSlots.get_children():
		var icon := slot.get_node_or_null("Food") as Sprite2D
		if not icon:
			icon = Sprite2D.new()
			icon.name = "Food"
			slot.add_child(icon)
		icon.visible = slot.get_index() < mini(capacity[level], _foods.size())
		if icon.visible:
			icon.texture = _foods[(_offset + slot.get_index()) % _foods.size()].image
			var fit := food_size / icon.texture.get_size()
			icon.scale = Vector2.ONE * minf(fit.x, fit.y)
