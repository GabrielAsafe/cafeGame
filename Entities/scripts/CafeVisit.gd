extends Node2D

# Local scene component. Routes are calculated when a chair is booked.
var actor: Customer
var chair: Furniture
var table: Furniture
var approach_point: Vector2
var route: PackedVector2Array
var destination: Vector2
var elapsed := 0.0
var food: Texture2D
var drink := false
var returning := false
var original_position: Vector2
var side := "left"
var prop: Sprite2D
var saved_frames: SpriteFrames
var original_z: int

func _path(a: Vector2, b: Vector2) -> PackedVector2Array:
	var grid := AStarGrid2D.new()
	var cell := 24.0
	var corner := Vector2i((a.min(b) / cell).floor()) - Vector2i(12, 12)
	var end := Vector2i((a.max(b) / cell).ceil()) + Vector2i(13, 13)
	grid.region = Rect2i(corner, end - corner)
	grid.cell_size = Vector2.ONE * cell
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for node in actor.get_parent().get_parent().find_children("*", "CollisionShape2D", true, false):
		var hit := node as CollisionShape2D
		if hit.disabled or not hit.get_parent() is StaticBody2D or hit.shape == null:
			continue
		var rect := (hit.global_transform * hit.shape.get_rect()).grow(14)
		var lower := Vector2i((rect.position / cell).floor())
		var upper := Vector2i((rect.end / cell).ceil())
		var region := Rect2i(lower, upper - lower).intersection(grid.region)
		if region.has_area():
			grid.fill_solid_region(region)
	var start := Vector2i((a / cell).round())
	var finish := Vector2i((b / cell).round())
	grid.set_point_solid(start, false)
	if grid.is_point_solid(finish):
		return PackedVector2Array()
	return grid.get_point_path(start, finish)

func book(c: Customer, seat: Furniture, desk: Furniture, recipe: Recipe) -> bool:
	actor = c
	chair = seat
	table = desk
	var center := chair.sprite.global_position
	var approach := center + Vector2.DOWN * (chair.sprite.get_rect().size.y * absf(chair.sprite.global_scale.y) * 0.5 + 56)
	approach_point = approach
	route = _path(actor.global_position, approach)
	if route.is_empty():
		return false
	destination = actor.leave_path.to_global(actor.leave_path.curve.sample_baked(0))
	chair.set_meta("occupied", true)
	table.set_meta("occupied", true)
	side = "left" if desk.global_position.x < center.x else "right"
	drink = Recipe.Step.FETCH not in recipe.steps
	food = recipe.image
	original_position = actor.sprite.position
	original_z = actor.z_index
	actor.dispose_follower()
	actor.current_state = Customer.State.WALKING_TO_SEAT
	actor.add_child(self)
	return true

func _physics_process(delta: float) -> void:
	if not is_instance_valid(chair) or not is_instance_valid(table):
		_exit_visit()
		return
	if not route.is_empty():
		var diff := route[0] - actor.global_position
		actor.global_position = actor.global_position.move_toward(route[0], actor.speed * delta)
		actor.update_walk_animation(diff)
		actor.update_footsteps(delta)
		if actor.global_position.is_equal_approx(route[0]):
			route.remove_at(0)
		return
	if returning:
		_exit_visit()
		return
	if actor.current_state == Customer.State.WALKING_TO_SEAT:
		_sit()
	elapsed += delta
	if elapsed >= 12:
		_stand()
		returning = true
		route = _path(approach_point, destination)
		return
	var action := "sit" if elapsed < 1.5 or elapsed > 10 else ("drink" if drink else "eat")
	actor.current_state = Customer.State.SITTING if action == "sit" else (Customer.State.DRINKING if drink else Customer.State.EATING)
	actor.sprite.play(action + "_" + side)
	var phase := int(elapsed * 5) % 6
	var lift := 0.0 if action == "sit" else float([0, 0.32, 0.78, 1, 0.85, 0.35][phase])
	var sign_x := -1.0 if side == "left" else 1.0
	prop.position = Vector2(sign_x * (64.0 - 20 * lift), 55 - 83 * lift)
	prop.rotation = sign_x * lift * (0.32 if drink else 0.07)

func _sit() -> void:
	actor.current_state = Customer.State.SITTING
	actor.z_index = maxi(original_z, chair.z_index + 1)
	actor.global_position = chair.sprite.global_position
	var sprite := actor.sprite
	saved_frames = sprite.sprite_frames
	sprite.sprite_frames = _seated_frames(saved_frames)
	prop = Sprite2D.new()
	prop.texture = food
	if food:
		prop.scale = Vector2.ONE * 62.0 / maxf(1, maxf(food.get_width(), food.get_height()))
	sprite.add_child(prop)

# Six poses per action and direction, composed from the customer's own pixel art.
func _seated_frames(source: SpriteFrames) -> SpriteFrames:
	var result := SpriteFrames.new()
	for direction: String in ["left", "right"]:
		var idle: String = "idle_" + direction
		if not source.has_animation(idle) or source.get_frame_count(idle) == 0:
			idle = "idle_down"
		for action: String in ["sit", "eat", "drink"]:
			var key: String = action + "_" + direction
			result.add_animation(key)
			result.set_animation_speed(key, 5)
			for i in 6:
				var texture := source.get_frame_texture(idle, i % source.get_frame_count(idle))
				var crop := AtlasTexture.new()
				crop.atlas = texture
				var size := texture.get_size()
				var bob := float([0, 1, 2, 3, 2, 1][i])
				crop.region = Rect2(Vector2.ZERO, Vector2(size.x, floorf(size.y * 0.78)))
				crop.margin = Rect2(0, 12 + bob, 0, size.y - crop.region.size.y)
				result.add_frame(key, crop)
	return result

func _stand() -> void:
	if saved_frames:
		actor.sprite.sprite_frames = saved_frames
		saved_frames = null
		actor.sprite.position = original_position
		actor.sprite.play("idle_" + side)
		actor.z_index = original_z
		prop.queue_free()
	actor.current_state = Customer.State.WALKING_TO_SEAT

func _exit_visit() -> void:
	_stand()
	for item in [chair, table]:
		if is_instance_valid(item):
			item.remove_meta("occupied")
	actor.leave_cafe()
	queue_free()
