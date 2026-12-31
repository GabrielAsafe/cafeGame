extends Room

@export var hiddenRoom: PackedScene
@export var park: PackedScene
var player:Node2D
@export var research_pc_position: Vector2 = Vector2(1880, 380)
@export var gardener_position: Vector2 = Vector2(2440, 500)
var _secret_unlocked: bool = false
var _pc: StorySpot
var _gardener: StorySpot
var _passage: StorySpot
var _hooded_cameo: AnimatedSprite2D
var _story_enabled: bool = true

func _ready() -> void:
	_pc = StorySpot.new()
	_pc.name = "ResearchPC"
	_pc.position = research_pc_position
	_pc.interaction_id = "research_pc"
	_pc.prompt = "E - Research"
	_pc.texture = preload("res://images/cozy_cafe_assets/cenario/electronics/retro_pc.png")
	add_child(_pc)
	_pc.interacted.connect(_on_story_spot)

func _on_area_2d_body_entered(body: Node2D) -> void:
	request_transition(body, park)

func _on_door_body_entered(_body: Node2D) -> void:
	# The concealed passage only opens through its story interaction.
	pass


func _on_area_2d_body_exited(body: Node2D) -> void:
	pass # Replace with function body.


func _on_layer_changer_body_entered(body: Node2D) -> void:
		player = Node2D.new()
		player.z_index = body.z_index
		body.z_index = 5
		print(body.z_index)


func _on_layer_changer_body_exited(body: Node2D) -> void:
	if player != null:
		body.z_index = player.z_index
		print(body.z_index)

func _on_story_spot(interaction_id: String) -> void:
	if interaction_id == "secret_passage" and _secret_unlocked:
		request_transition(get_tree().get_first_node_in_group("player") as Node2D, hiddenRoom)
		return
	story_interaction_requested.emit(interaction_id)

func set_story_interactions_enabled(enabled: bool) -> void:
	_story_enabled = enabled
	if is_instance_valid(_pc):
		_pc.enabled = enabled
	if is_instance_valid(_gardener):
		_gardener.enabled = enabled
	if is_instance_valid(_passage):
		_passage.enabled = enabled and _secret_unlocked

func set_story_progress(events: Array[String]) -> void:
	_secret_unlocked = events.has("secret_door_discovered")
	if not events.has("recipes_unlocked") and not is_instance_valid(_hooded_cameo):
		var path := "res://images/cozy_cafe_assets/characters/customer_05_hooded/sprite_frames.tres"
		if ResourceLoader.exists(path, "SpriteFrames"):
			_hooded_cameo = AnimatedSprite2D.new()
			_hooded_cameo.name = "MysteriousVisitor"
			_hooded_cameo.sprite_frames = load(path) as SpriteFrames
			_hooded_cameo.z_index = 3
			_hooded_cameo.position = gardener_position
			add_child(_hooded_cameo)
			if _hooded_cameo.sprite_frames.has_animation(&"idle_down"):
				_hooded_cameo.play(&"idle_down")
	elif events.has("recipes_unlocked") and is_instance_valid(_hooded_cameo):
		_hooded_cameo.hide()
		_hooded_cameo.queue_free()
		_hooded_cameo = null
	if _secret_unlocked and not is_instance_valid(_passage):
		_passage = StorySpot.new()
		_passage.name = "SecretPassage"
		_passage.position = Vector2(2772, 215)
		_passage.interaction_id = "secret_passage"
		_passage.prompt = "E - Open passage"
		_passage.enabled = _story_enabled
		add_child(_passage)
		_passage.interacted.connect(_on_story_spot)
	if events.has("sandwich_served") and not is_instance_valid(_gardener):
		_gardener = StorySpot.new()
		_gardener.name = "GardenerConversation"
		_gardener.position = gardener_position
		_gardener.interaction_id = "gardener"
		_gardener.prompt = "E - Talk"
		var frames_path := "res://images/cozy_cafe_assets/characters/gardener/sprite_frames.tres"
		if ResourceLoader.exists(frames_path, "SpriteFrames"):
			_gardener.frames = load(frames_path) as SpriteFrames
		_gardener.enabled = _story_enabled
		add_child(_gardener)
		_gardener.interacted.connect(_on_story_spot)
