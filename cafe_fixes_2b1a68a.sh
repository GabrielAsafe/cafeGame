#!/usr/bin/env bash
# cafeGame - approved fixes against GabrielAsafe/cafeGame 2b1a68a.
# Only changes local source files; asset repair is separate, transactional, and path-only.
set -euo pipefail

usage() {
cat <<'HELP'
Uso: executa a partir da pasta Git de cafeGame (fecha primeiro o Godot).
  --check [all|1|2|3|4]       verifica aplicabilidade, sem alterar
  --apply [all|1|2|3|4]       aplica código ao working tree
  --stat [all|1|2|3|4]        lista alterações
  --show [all|1|2|3|4]        mostra diff
  --reverse [all|1|2|3|4]     reverte código (primeiro --assets-reverse, se aplicável)
  --assets-preview            prevê correção dos caminhos de assets
  --assets-apply              corrige apenas caminhos cujo destino existe; faz backup
  --assets-reverse            repõe os recursos textuais guardados
  --doctor                    lista referências res:// inexistentes
  --smoke                     importa e arranca breve teste headless (GODOT_BIN opcional)
  --help

Etapas sequenciais:
  1  Minigames animados, cancelar, timers, bloqueio do jogador (FIX-02 a 05)
  2  HUD, pedidos, cache das salas e fila (FIX-06 a 08, 14, 15)
  3  Clean, Fetch, escala da label e receitas (FIX-09 a 11)
  4  FurnitureManager, confirmar, áudio antigo e script duplicado (FIX-12, 13, 16, 17)
  Após o código, usa --assets-preview e --assets-apply (FIX-01).
  Sem argumentos: --check all.
HELP
}
MODE=${1:---check}
STAGE=${2:-all}
case "$MODE" in
 --help|-h) usage; exit 0 ;;
 --check|--apply|--reverse|--show|--stat) case "$STAGE" in all|1|2|3|4) ;; *) usage >&2; exit 2 ;; esac ;;
 --assets-preview|--assets-apply|--assets-reverse|--doctor|--smoke) if [ "$#" -gt 1 ]; then usage >&2; exit 2; fi ;;
 *) usage >&2; exit 2 ;;
esac
[ "$#" -le 2 ] || { usage >&2; exit 2; }
ROOT=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "Executa dentro do Git de cafeGame." >&2; exit 1; }
cd "$ROOT"
[ -f project.godot ] && [ -f main.gd ] && [ -f Managers/scripts/StationManager.gd ] || { echo "Não parece ser cafeGame." >&2; exit 1; }
GIT_DIR=$(git rev-parse --absolute-git-dir)

patch_data() {
case "$STAGE" in
all) cat <<'PATCH_0'
diff --git a/Entities/scripts/Customer.gd b/Entities/scripts/Customer.gd
index 94a6e29..55586cb 100644
--- a/Entities/scripts/Customer.gd
+++ b/Entities/scripts/Customer.gd
@@ -19,6 +19,7 @@ var follower: PathFollow2D
 var leave_path: Path2D
 var sprite: AnimatedSprite2D
 var order:Order
+var queue_progress_limit: float = INF
 
 func _ready() -> void:
 	randomize_sprite()
@@ -32,12 +33,22 @@ func _physics_process(delta: float) -> void:
 
 	var previous_position = global_position
 
-	follower.progress += speed * delta
+	if current_state == State.BUYING:
+		follower.progress = minf(follower.progress + speed * delta, queue_progress_limit)
+	else:
+		follower.progress += speed * delta
 	global_position = follower.global_position
 
 	var direction = global_position - previous_position
 
-	update_walk_animation(direction)
+	if direction.is_zero_approx():
+		# A customer in the queue is waiting for the person ahead.
+		if str(sprite.animation).begins_with("walk_"):
+			var idle_name = str(sprite.animation).replace("walk_", "idle_")
+			if sprite.sprite_frames.has_animation(idle_name):
+				sprite.play(idle_name)
+	else:
+		update_walk_animation(direction)
 
 	if follower.progress_ratio >= 1.0:
 		if current_state == State.BUYING:
@@ -72,9 +83,11 @@ func leave_cafe() -> void:
 	follow_path(leave_path, State.LEAVING)
 
 
-func _exit_tree() -> void:
+# Called on real removal, not when a room is temporarily detached.
+func dispose_follower() -> void:
 	if is_instance_valid(follower):
 		follower.queue_free()
+	follower = null
 		
 func randomize_sprite() -> void:
 	var sprites = visuals.get_children()
@@ -100,8 +113,10 @@ func setup_paths(buy: Path2D, leave: Path2D) -> void:
 
 
 func follow_path(path: Path2D, state: State) -> void:
-	if is_instance_valid(follower):
-		follower.queue_free()
+	if not is_instance_valid(path) or path.curve == null:
+		return
+	dispose_follower()
+	queue_progress_limit = INF
 
 	follower = PathFollow2D.new()
 	follower.loop = false
diff --git a/Entities/scripts/Furniture.gd b/Entities/scripts/Furniture.gd
index 20c4bed..6d3b1f4 100644
--- a/Entities/scripts/Furniture.gd
+++ b/Entities/scripts/Furniture.gd
@@ -2,6 +2,7 @@ class_name Furniture
 extends StaticBody2D
 
 signal RequestRemoval
+signal PlacementConfirmed
 
 @export var sprite_ui:Texture2D
 @export var controlVisible:bool
@@ -39,7 +40,7 @@ func move_to(pos: Vector2) -> void:
 	global_position = pos
 
 func scale_item(x:float) -> void:
-	var new_scale = maxf(x - SCALE_STEP, MIN_SCALE)
+	var new_scale = clampf(x, MIN_SCALE, MAX_SCALE)
 	self.scale = Vector2.ONE * new_scale
 
 func flip_horizontally() -> void:
@@ -91,6 +92,7 @@ func _on_placement_pressed() -> void:
 
 func _on_confirmar_placement_pressed() -> void:
 	_hideControl()
+	PlacementConfirmed.emit()
 
 
 func _on_remover_placement_pressed() -> void:
diff --git a/Entities/scripts/Player.gd b/Entities/scripts/Player.gd
index 4b02db5..2629511 100644
--- a/Entities/scripts/Player.gd
+++ b/Entities/scripts/Player.gd
@@ -8,8 +8,8 @@ enum Direction { UP, DOWN,  LEFT, RIGHT }
 @export var speed: float = 300.0
 
 @onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
-@onready var audioPlayer:AudioStreamPlayer2D
 
+var interaction_active: bool = false
 var current_state: State = State.IDLE
 var last_direction: Direction = Direction.DOWN
 
@@ -44,7 +44,7 @@ func update_animation() -> void:
 
 func _physics_process(_delta: float) -> void:
 	
-	if current_state == State.INTERACT:
+	if interaction_active:
 		velocity = Vector2.ZERO
 		return
 		
@@ -62,9 +62,10 @@ func _physics_process(_delta: float) -> void:
 	
 func play_interaction() -> void:
 
-	if current_state == State.INTERACT:
+	if interaction_active:
 		return
-	
+
+	interaction_active = true
 	current_state = State.INTERACT
 	velocity = Vector2.ZERO
 	update_animation()
@@ -74,3 +75,10 @@ func _on_animation_finished() -> void:
 	if current_state == State.INTERACT:
 		current_state = State.IDLE
 		update_animation()
+
+# The animation may finish while the minigame is still open.
+func finish_interaction() -> void:
+	interaction_active = false
+	current_state = State.IDLE
+	velocity = Vector2.ZERO
+	update_animation()
diff --git a/Managers/scripts/EntityManager.gd b/Managers/scripts/EntityManager.gd
index cf7e0d5..d317d13 100644
--- a/Managers/scripts/EntityManager.gd
+++ b/Managers/scripts/EntityManager.gd
@@ -16,6 +16,7 @@ enum EntityType {PLAYER,CUSTOMER}
 @export var customerScene: PackedScene
 @export var customerSprites:Array[Texture2D]
 @export var max_customers: int = 5
+@export var queue_spacing: float = 120.0
 @onready var spawn_timer: Timer =$Timer
 
 var customers:Array[Customer]
@@ -51,19 +52,22 @@ func spawn_entity(parent: Node,_spawn_position: Vector2, type:EntityType) -> voi
 			customers.append(c)
 			customer_created.emit(c)
 			c.left_cafe.connect(remove_customer.bind(c))
+			_update_queue()
 
 func remove_customer(_customer: Customer) -> void:
 	if not customers.has(_customer):
 		return
 
 	customers.erase(_customer)
+	_customer.dispose_follower()
 	_customer.queue_free()
+	_update_queue()
 
 func generateCustomer():
-	return customer.instantiate()
+	return (customerScene if customerScene != null else customer).instantiate() as Customer
 
 func _on_timer_timeout() -> void:
-	if customers.size() >= max_customers:
+	if not is_instance_valid(entity_container) or customers.size() >= max_customers:
 		return
 
 	spawn_entity(
@@ -74,20 +78,56 @@ func _on_timer_timeout() -> void:
 
 func setup_room(room: Room) -> void:
 	stop_spawning()
-
 	current_room = room
 	entity_container = null
+	customers.clear()
 
 	if room.customer_mode == Room.CustomerMode.NONE:
 		return
 
-	entity_container = Node2D.new()
-	entity_container.name = "Customers"
+	# Reuse the same customer nodes when coming back to this room.
+	entity_container = room.get_node_or_null("Customers")
+	if entity_container == null:
+		entity_container = Node2D.new()
+		entity_container.name = "Customers"
+		room.add_child(entity_container)
 
-	room.add_child(entity_container)
+	for child in entity_container.get_children():
+		if child is Customer and not child.is_queued_for_deletion():
+			customers.append(child)
 
+	_update_queue()
 	start_spawning()
 
+# Only the active room has an active spawn timer. The scene cache owns the
+# inactive Customers nodes and their PathFollow2D nodes.
+func suspend_room() -> void:
+	stop_spawning()
+	customers.clear()
+	entity_container = null
+	current_room = null
+
+func _physics_process(_delta: float) -> void:
+	_update_queue()
+
+func _update_queue() -> void:
+	if not is_instance_valid(current_room) or current_room.customer_mode != Room.CustomerMode.CAFE:
+		return
+	var queue_index = 0
+	for c in customers:
+		if not is_instance_valid(c) or c.is_queued_for_deletion():
+			continue
+		if c.current_state not in [Customer.State.BUYING, Customer.State.WAITING]:
+			continue
+		if not is_instance_valid(c.follower):
+			continue
+		var path = c.follower.get_parent() as Path2D
+		if path == null or path.curve == null:
+			continue
+		var slot = maxf(0.0, path.curve.get_baked_length() - queue_spacing * queue_index)
+		c.queue_progress_limit = slot
+		queue_index += 1
+
 func clear_customers() -> void:
 	stop_spawning()
 
@@ -99,3 +139,4 @@ func clear_customers() -> void:
 func send_customer_away(customer: Customer) -> void:
 	if is_instance_valid(customer):
 		customer.leave_cafe()
+		_update_queue()
diff --git a/Managers/scripts/FurnitureManager.gd b/Managers/scripts/FurnitureManager.gd
index 14e7d9e..e922e19 100644
--- a/Managers/scripts/FurnitureManager.gd
+++ b/Managers/scripts/FurnitureManager.gd
@@ -11,21 +11,26 @@ var furniture_book: FurnitureBook
 var furniture_container: Node2D # local na cena principal onde ancoramos as furnitures
 var selected_furniture: Furniture
 var editing_enabled: bool = false
+var new_preview: bool = false
 
 
 # Lifecycle methods
 #move o item pelo mapa para o placement
 func _process(_delta: float) -> void:
-	if is_instance_valid(selected_furniture):
-		selected_furniture.move_to(selected_furniture.get_global_mouse_position())
+	if not editing_enabled or not new_preview or not is_instance_valid(selected_furniture):
+		return
+	if get_viewport().gui_get_hovered_control() != null:
+		return
+	selected_furniture.move_to(selected_furniture.get_global_mouse_position())
 
 func _unhandled_input(event: InputEvent) -> void:
-	if not is_instance_valid(selected_furniture):
+	if not editing_enabled or not is_instance_valid(selected_furniture):
 		return
 
 	if event is InputEventMouseButton and event.pressed:
 		match event.button_index:
 			MOUSE_BUTTON_LEFT:
+				selected_furniture.move_to(selected_furniture.get_global_mouse_position())
 				place_selected()
 				get_viewport().set_input_as_handled()
 
@@ -39,6 +44,10 @@ func setup(book: FurnitureBook) -> void:
 	furniture_book.item_selected.connect(on_furniture_selected)
 
 
+func suspend_room() -> void:
+	_end_selection()
+	furniture_container = null
+
 func register_room(room: Room) -> void:
 	selected_furniture = null
 
@@ -52,14 +61,23 @@ func register_room(room: Room) -> void:
 			register_furniture(child)
 
 func on_furniture_selected(img: Texture2D) -> void:
-	if not is_instance_valid(furniture_container):
+	if not editing_enabled or not is_instance_valid(furniture_container):
 		return
-	
+
+	# Catalog clicks replace only an unplaced preview, not existing decor.
+	if is_instance_valid(selected_furniture) and not new_preview:
+		place_selected()
 	if not is_instance_valid(selected_furniture):
-		selected_furniture = FURNITURE_SCENE.instantiate() as Furniture #instancia
-		furniture_container.add_child(selected_furniture)# adiciona na node host
-		register_furniture(selected_furniture)#
-	selected_furniture.set_sprite(img) #define a imagem
+		selected_furniture = FURNITURE_SCENE.instantiate() as Furniture
+		furniture_container.add_child(selected_furniture)
+		register_furniture(selected_furniture)
+		new_preview = true
+		selected_furniture.modulate.a = 0.5
+		selected_furniture.collisionShapeHurbox.set_deferred("disabled", true)
+		selected_furniture.hitbox.input_pickable = false
+		selected_furniture.move_to(selected_furniture.get_global_mouse_position())
+
+	selected_furniture.set_sprite(img)
 
 func rotate_selected() -> void:
 	if is_instance_valid(selected_furniture):
@@ -77,38 +95,69 @@ func register_furniture(furniture: Furniture) -> void:
 	if not furniture.hitbox.input_event.is_connected(callback):
 		furniture.hitbox.input_event.connect(callback)
 	
-	furniture.RequestRemoval.connect(removeFurniture.bind(furniture))
+	var removal_callback = removeFurniture.bind(furniture)
+	if not furniture.RequestRemoval.is_connected(removal_callback):
+		furniture.RequestRemoval.connect(removal_callback)
+
+	var placement_callback = _on_placement_confirmed.bind(furniture)
+	if not furniture.PlacementConfirmed.is_connected(placement_callback):
+		furniture.PlacementConfirmed.connect(placement_callback)
 
 func select_furniture(furniture: Furniture) -> void:
 	if not editing_enabled:
 		return
 	selected_furniture = furniture
+	new_preview = false
 	selected_furniture.modulate.a = 0.5
+	selected_furniture.control.show()
 
 func remove_selected() -> void:
 	if is_instance_valid(selected_furniture):
-		selected_furniture.queue_free()
-		selected_furniture = null
+		removeFurniture(selected_furniture)
 
 func place_selected() -> void:
-	if is_instance_valid(selected_furniture):
-		selected_furniture.modulate.a = 1.0
+	if not is_instance_valid(selected_furniture):
+		return
+	selected_furniture.modulate.a = 1.0
+	selected_furniture.control.hide()
+	if new_preview:
+		selected_furniture.collisionShapeHurbox.set_deferred("disabled", false)
+		selected_furniture.hitbox.input_pickable = true
+	selected_furniture = null
+	new_preview = false
+
+func _end_selection() -> void:
+	if new_preview and is_instance_valid(selected_furniture):
+		selected_furniture.queue_free()
 		selected_furniture = null
+		new_preview = false
+	else:
+		place_selected()
 
 func set_editing_enabled(enabled: bool) -> void:
+	if not enabled:
+		_end_selection()
 	editing_enabled = enabled
-	
-func removeFurniture(furniture: Furniture) ->void:
+
+func removeFurniture(furniture: Furniture) -> void:
+	if not editing_enabled or not is_instance_valid(furniture):
+		return
+	if selected_furniture == furniture:
+		selected_furniture = null
+		new_preview = false
 	furniture.queue_free()
 
+func _on_placement_confirmed(furniture: Furniture) -> void:
+	if editing_enabled and selected_furniture == furniture:
+		place_selected()
+
 func _on_furniture_clicked(	_viewport: Node,event: InputEvent,	_shape_idx: int,	furniture: Furniture) -> void:
-	if is_instance_valid(selected_furniture):
+	if not editing_enabled or is_instance_valid(selected_furniture):
 		return
 
 	if event is InputEventMouseButton and event.pressed:
 		match event.button_index:
 			MOUSE_BUTTON_LEFT:
-				furniture.control.show()
 				select_furniture(furniture)
 
 			MOUSE_BUTTON_RIGHT:
diff --git a/Managers/scripts/GameManager.gd b/Managers/scripts/GameManager.gd
index f37cad4..e839971 100644
--- a/Managers/scripts/GameManager.gd
+++ b/Managers/scripts/GameManager.gd
@@ -44,8 +44,6 @@ func setup(ui_layer: CanvasLayer) -> void:
 	ui_layer.add_child(audioManager)
 	audioManager.hide()
 	
-func _setAudioListener(p:Player):
-	audioManager._setAudio(p)
 
 func _unhandled_input(event: InputEvent) -> void:
 	if event.is_action_pressed("order"):	
diff --git a/Managers/scripts/OrderManager.gd b/Managers/scripts/OrderManager.gd
index 9d9e7c0..90a50e4 100644
--- a/Managers/scripts/OrderManager.gd
+++ b/Managers/scripts/OrderManager.gd
@@ -8,19 +8,19 @@ signal order_finished(order: Order)
 
 const ESPRESSO = preload("res://Recipes/Espresso.tres")
 const ORDER_SCENE = preload("res://Entities/Order.tscn")
+@export var debug_espresso_only: bool = false
 
 
 var minigameState:int
-var order_book
-var recipe_book
-var ui_layer
+var order_book: RecipeBook
+var ui_layer: HudOrders
 var pedidos: Array[Order] = []
 
 
 
 func setup(book: RecipeBook,canvas: Control) -> void:
 	order_book = book 
-	ui_layer = canvas
+	ui_layer = canvas as HudOrders
 
 
 
@@ -38,13 +38,23 @@ func createOrder(recipe: Recipe) -> Order:
 	return new_order
 
 func complete_step(order: Order, step: int) -> void:
-	if not pedidos.has(order):
+	if not is_instance_valid(order) or not pedidos.has(order):
+		return
+	if order.current_state != Order.OrderState.PENDING:
+		return
+	var index = order.completed_steps.size()
+	if index >= order.element.steps.size() or order.element.steps[index] != step:
 		return
 
 	order.addStep(step)
+	ui_layer.refresh_order(order)
 	
 func cancel_order(order: Order) -> void:
+	if not is_instance_valid(order) or not pedidos.has(order):
+		return
 	order.current_state = Order.OrderState.CANCELD
+	_remove_order(order)
+
 	
 #func append_order_on_customer(customer: Customer) -> void:
 	#var order = createOrder(
@@ -56,7 +66,14 @@ func cancel_order(order: Order) -> void:
 	
 	#order_created.emit(order)
 func append_order_on_customer(customer: Customer) -> void:
-	var order = createOrder(ESPRESSO)
+	if not is_instance_valid(customer) or is_instance_valid(customer.order):
+		return
+	var recipe = ESPRESSO as Recipe
+	if not debug_espresso_only:
+		var available = order_book.get_available_recipes()
+		if not available.is_empty():
+			recipe = available.pick_random() as Recipe
+	var order = createOrder(recipe)
 
 	order.customer = customer
 	customer._setOrder(order)
@@ -70,8 +87,25 @@ func finish_order(order: Order) -> void:
 	if order.current_state != Order.OrderState.PENDING:
 		return
 
+	if order.completed_steps.size() != order.element.steps.size():
+		return
+
 	order.current_state = Order.OrderState.COMPLETE
+	pedidos.erase(order)
+	ui_layer._setOrders(pedidos)
+	# Receivers still need the customer and price while this signal is emitted.
 	order_finished.emit(order)
+	_release_order(order)
+
+func _remove_order(order: Order) -> void:
+	pedidos.erase(order)
+	ui_layer._setOrders(pedidos)
+	_release_order(order)
+
+func _release_order(order: Order) -> void:
+	if is_instance_valid(order.customer) and order.customer.order == order:
+		order.customer._setOrder(null)
+	order.queue_free()
 
 
 func get_next_pending_order() -> Order:
diff --git a/Managers/scripts/StationManager.gd b/Managers/scripts/StationManager.gd
index 27a257a..4dbbb25 100644
--- a/Managers/scripts/StationManager.gd
+++ b/Managers/scripts/StationManager.gd
@@ -20,25 +20,28 @@ var step_index: int = 0
 var ui_layer: CanvasLayer
 #var station:BaseStation
 var cleanStation:CleanStation
+var active_station: BaseStation
+var station_container: Node2D
 
 
 func setup(canvas: CanvasLayer) -> void:
 	ui_layer = canvas
 
 	for node in get_tree().get_nodes_in_group("stations"):
-		if node is CleanStation:
-			cleanStation = node
 		if node is BaseStation:
 			register_station(node)
 
 
 func register_station(station: BaseStation) -> void:
 	station.ui_layer = ui_layer
+	if station is CleanStation:
+		cleanStation = station
 
 	if not station.step_completed.is_connected(complete_step):
 		station.step_completed.connect(complete_step)
-	if not station.minigame_opened.is_connected(_on_station_interaction):
-		station.minigame_opened.connect(_on_station_interaction)
+	var opened_callback = _on_station_interaction.bind(station)
+	if not station.minigame_opened.is_connected(opened_callback):
+		station.minigame_opened.connect(opened_callback)
 	
 	var callback = _minigame_handdler.bind(station)
 	if not station.interacted.is_connected(callback):
@@ -58,12 +61,20 @@ func start_preparation(order: Order) -> void:
 		return
 
 	active_order = order
-	step_index = 0
+	step_index = order.completed_steps.size()
 
-	step_changed.emit(active_order.element.steps[0])
+	if step_index >= order.element.steps.size():
+		active_order = null
+		return
+	step_changed.emit(active_order.element.steps[step_index])
 
 func complete_step(step: int):
-	if active_order == null:
+	# Washing is an independent activity; never advance the active recipe.
+	if step == Recipe.Step.CLEAN:
+		if is_instance_valid(cleanStation):
+			cleanStation.finish_cleaning()
+		return
+	if not is_instance_valid(active_order):
 		return
 		
 	var steps = active_order.element.steps
@@ -86,10 +97,16 @@ func complete_step(step: int):
 		step_changed.emit(steps[step_index])
 
 func can_use_station(station: BaseStation) -> bool:
-	if active_order == null:
+	if not station.can_interact:
 		return false
-
-	return active_order.element.steps[step_index] == station.step
+	if station is CleanStation:
+		return station.number_items_to_clean > 0
+	if not is_instance_valid(active_order) or active_order.current_state != Order.OrderState.PENDING:
+		return false
+	var steps = active_order.element.steps
+	if step_index >= steps.size():
+		return false
+	return steps[step_index] == station.step
 
 func _minigame_handdler(station: BaseStation) -> void:
 	if minigame_active:
@@ -98,24 +115,50 @@ func _minigame_handdler(station: BaseStation) -> void:
 	if not can_use_station(station):
 		return
 
-	station._open_minigame()
+	if station is CleanStation:
+		station._open_minigame()
+	else:
+		station._open_minigame(active_order.element, step_index)
 
-func _on_station_interaction() -> void:
+func _on_station_interaction(station: BaseStation) -> void:
+	active_station = station
 	minigame_active = true
 	interaction_started.emit()
 
 func reset_minigame() -> void:
+	active_station = null
 	minigame_active = false
 	interaction_finished.emit()
 
 #quem faz place das stations
+func suspend_room() -> void:
+	if is_instance_valid(active_station):
+		active_station.cancel_open_minigame()
+	if minigame_active:
+		reset_minigame()
+	if is_instance_valid(station_container):
+		for child in station_container.get_children():
+			if child is BaseStation:
+				child.can_interact = false
+				child.label.hide()
+	cleanStation = null
+	station_container = null
+	# active_order and step_index are intentionally preserved.
+
 func register_room(room: Room) -> void:
 	if not room.has_node("Markers/Station1"):
 		return
 
+	station_container = room.get_node_or_null("Stations") as Node2D
+	if station_container != null:
+		for child in station_container.get_children():
+			if child is BaseStation:
+				register_station(child)
+		return
+
 	var container = Node2D.new()
 	container.name = "Stations"
-
+	station_container = container
 	room.add_child(container)
 
 	for i in range(station_scenes.size()):
@@ -140,5 +183,6 @@ func register_room(room: Room) -> void:
 
 
 #cleanStationOnly
-func insert_dishes():
-	cleanStation.increase_items_to_clean()
+func insert_dishes() -> void:
+	if is_instance_valid(cleanStation):
+		cleanStation.increase_items_to_clean()
diff --git a/Managers/scripts/sceneManager.gd b/Managers/scripts/sceneManager.gd
index 3acc80a..d2c0319 100644
--- a/Managers/scripts/sceneManager.gd
+++ b/Managers/scripts/sceneManager.gd
@@ -8,6 +8,7 @@ var transitioning: bool = false
 var world: Node2D
 var player: Node2D
 var scene: Room
+var room_cache: Dictionary = {}
 
 @export var initial_room: PackedScene
 
@@ -24,29 +25,48 @@ func change_world(destination: PackedScene) -> void:
 	_load_room.call_deferred(destination)
 
 func _load_room(destination: PackedScene) -> void:
-	scene = destination.instantiate()
-
-	if not scene is Room:
-		scene.free()
+	var key = destination.resource_path
+	if key.is_empty():
+		key = str(destination.get_instance_id())
+
+	var next_room = room_cache.get(key) as Room
+	if not is_instance_valid(next_room):
+		var instance = destination.instantiate()
+		next_room = instance as Room
+		if next_room == null:
+			instance.free()
+			transitioning = false
+			return
+		room_cache[key] = next_room
+
+	if next_room == scene:
 		transitioning = false
 		return
+
+	# Managers close transient interactions before the old room leaves the tree.
 	room_changing.emit()
-	for child in world.get_children():
-		world.remove_child(child)
-		child.queue_free()
+	if is_instance_valid(scene) and scene.get_parent() == world:
+		world.remove_child(scene)
 
+	scene = next_room
 	world.add_child(scene)
 	register_room(scene)
 	update_camera_limits(scene)
-	
-	var spawn = scene.get_node_or_null("Markers/SpawnPoint") as Marker2D
 
+	var spawn = scene.get_node_or_null("Markers/SpawnPoint") as Marker2D
 	if spawn != null:
 		player.global_position = spawn.global_position
-	
+
 	transitioning = false
 	room_changed.emit(scene)
 
+# Detached cached rooms do not have a parent to free them on game exit.
+func _exit_tree() -> void:
+	for cached in room_cache.values():
+		if is_instance_valid(cached) and cached.get_parent() == null:
+			cached.free()
+	room_cache.clear()
+
 func update_camera_limits(room: Node2D) -> void:
 	var camera: Camera2D = player.get_node("Camera2D")
 
@@ -63,7 +83,8 @@ func update_camera_limits(room: Node2D) -> void:
 	camera.reset_smoothing()
 
 func register_room(room: Room) -> void:
-	room.transition_requested.connect(change_world)
+	if not room.transition_requested.is_connected(change_world):
+		room.transition_requested.connect(change_world)
 
 func append_route_to_customer(c: Customer) -> void:
 	if not is_instance_valid(scene):
diff --git a/Minigames/BaseMiniGame.tscn b/Minigames/BaseMiniGame.tscn
index 114225e..9519c1e 100644
--- a/Minigames/BaseMiniGame.tscn
+++ b/Minigames/BaseMiniGame.tscn
@@ -37,6 +37,12 @@ horizontal_alignment = 1
 [node name="AnimatedSprite2D" type="AnimatedSprite2D" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer" unique_id=444467282]
 unique_name_in_owner = true
 
+[node name="AnimationSlot" type="Control" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer" unique_id=1456100981]
+unique_name_in_owner = true
+custom_minimum_size = Vector2(500, 300)
+layout_mode = 2
+mouse_filter = 2
+
 [node name="content" type="VBoxContainer" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer" unique_id=349226856]
 unique_name_in_owner = true
 custom_minimum_size = Vector2(500, 200)
diff --git a/Minigames/FetchMinigame.tscn b/Minigames/FetchMinigame.tscn
new file mode 100644
index 0000000..4bc5e7b
--- /dev/null
+++ b/Minigames/FetchMinigame.tscn
@@ -0,0 +1,29 @@
+[gd_scene format=3]
+
+[ext_resource type="PackedScene" path="res://Minigames/BaseMiniGame.tscn" id="1_base"]
+[ext_resource type="Script" path="res://Minigames/scripts/FetchMG.gd" id="2_script"]
+[ext_resource type="Script" path="res://Recipes/recipe.gd" id="4_recipe"]
+[ext_resource type="SpriteFrames" path="res://images/cozy_cafe_assets/minigames/fetch/animation.tres" id="3_animation"]
+[ext_resource type="Resource" path="res://Recipes/Burrito.tres" id="4_food"]
+[ext_resource type="Resource" path="res://Recipes/Croquete.tres" id="5_food"]
+[ext_resource type="Resource" path="res://Recipes/DuckPastry.tres" id="6_food"]
+[ext_resource type="Resource" path="res://Recipes/GreenSeawead.tres" id="7_food"]
+[ext_resource type="Resource" path="res://Recipes/HotDogs.tres" id="8_food"]
+[ext_resource type="Resource" path="res://Recipes/PastaAlPesto.tres" id="9_food"]
+[ext_resource type="Resource" path="res://Recipes/PestoToasts.tres" id="10_food"]
+[ext_resource type="Resource" path="res://Recipes/RiceSalad.tres" id="11_food"]
+[ext_resource type="Resource" path="res://Recipes/Tacos.tres" id="12_food"]
+[ext_resource type="Resource" path="res://Recipes/TacosBow.tres" id="13_food"]
+[ext_resource type="Resource" path="res://Recipes/Toasts.tres" id="14_food"]
+[ext_resource type="Resource" path="res://Recipes/VanillaIce.tres" id="15_food"]
+[ext_resource type="Resource" path="res://Recipes/VanillaIceCoup.tres" id="16_food"]
+
+[node name="FetchMG" instance=ExtResource("1_base")]
+script = ExtResource("2_script")
+food_list = Array[ExtResource("4_recipe")]([ExtResource("4_food"), ExtResource("5_food"), ExtResource("6_food"), ExtResource("7_food"), ExtResource("8_food"), ExtResource("9_food"), ExtResource("10_food"), ExtResource("11_food"), ExtResource("12_food"), ExtResource("13_food"), ExtResource("14_food"), ExtResource("15_food"), ExtResource("16_food")])
+
+[node name="Label" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer" index="0"]
+text = "Fetch food"
+
+[node name="AnimatedSprite2D" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer" index="1"]
+sprite_frames = ExtResource("3_animation")
diff --git a/Minigames/scripts/AddIngredientMG.gd b/Minigames/scripts/AddIngredientMG.gd
index 23e1199..1a76e0f 100644
--- a/Minigames/scripts/AddIngredientMG.gd
+++ b/Minigames/scripts/AddIngredientMG.gd
@@ -14,7 +14,7 @@ func _ready() -> void:
 		button = Button.new()
 		button.text = i.recipe_name if i is Recipe else i.ingredient_name
 		button.mouse_entered.connect(_set_image.bind(i))
-		button.pressed.connect(on_click)
+		button.pressed.connect(on_click.bind(i))
 		content.add_child(button)
 		
 	button = Button.new()
@@ -24,10 +24,10 @@ func _ready() -> void:
 	
 		
 func _set_image(ingredient:Resource):
-	icon.texture = ingredient.image
+	show_ingredient_preview(ingredient.image)
 
-func on_click():
-	finish()
+func on_click(ingredient: Resource) -> void:
+	choose_resource(ingredient)
 	
 func on_click_cancel():
 	cancel()
diff --git a/Minigames/scripts/BoilWaterMG.gd b/Minigames/scripts/BoilWaterMG.gd
index 48f8b00..59075b5 100644
--- a/Minigames/scripts/BoilWaterMG.gd
+++ b/Minigames/scripts/BoilWaterMG.gd
@@ -2,7 +2,6 @@ class_name BoilWater
 extends BaseMiniGame
 
 @onready var slider = %HSlider
-@onready var img =%TextureRect
 @onready var on =%On 
 @onready var timer =%Timer
 @onready var progress =%ProgressBar
@@ -12,19 +11,23 @@ func _process(_delta: float) -> void:
 
 
 func _on_on_pressed() -> void:
+	if finished or not timer.is_stopped():
+		return
+	progress.value = 0
+	timer.one_shot = true
 	timer.wait_time = 10
+	on.disabled = true
 	timer.start()
 
 func _on_cancel_pressed() -> void:
-	finish()
+	timer.stop()
+	cancel()
 
 
 func _on_timer_timeout() -> void:
-	progress.step = 100
+	progress.value = 100
 	finish()
 	
 #validar se a temperatura era maior ou menor que x e aumentar ou diminuir o ganho
 func temperatureFailLogic():
 	pass
-
-	
diff --git a/Minigames/scripts/CleningMG.gd b/Minigames/scripts/CleningMG.gd
index 8b04675..d3c3c32 100644
--- a/Minigames/scripts/CleningMG.gd
+++ b/Minigames/scripts/CleningMG.gd
@@ -11,11 +11,15 @@ func _process(_delta: float) -> void:
 
 
 func _on_button_pressed() -> void:
+	if finished or not timer.is_stopped():
+		return
 	progress.value = 0
+	timer.one_shot = true
 	timer.start()
 
 
 func _on_button_2_pressed() -> void:
+	timer.stop()
 	cancel()
 
 func _on_timer_timeout() -> void:
diff --git a/Minigames/scripts/DoseBeanMG.gd b/Minigames/scripts/DoseBeanMG.gd
index 5cb4117..b80eb3a 100644
--- a/Minigames/scripts/DoseBeanMG.gd
+++ b/Minigames/scripts/DoseBeanMG.gd
@@ -4,37 +4,34 @@ extends BaseMiniGame
 
 
 @onready var slider = %HSlider
-@onready var img =%TextureRect
 @onready var on =%On 
 @onready var timer =%Timer
 @onready var progress =%ProgressBar
 @onready var _cancel = %Cancel
 
-func _ready() -> void:
-	on.pressed.connect(_on_on_pressed)
-	_cancel.pressed.connect(_on_cancel_pressed)
-	timer.timeout.connect(_on_timer_timeout)
-	
-
 func _process(_delta: float) -> void:
 	if not timer.is_stopped():
 		progress.value = (1.0 - timer.time_left / timer.wait_time) * 100.0
 
 
 func _on_on_pressed() -> void:
+	if finished or not timer.is_stopped():
+		return
+	progress.value = 0
+	timer.one_shot = true
 	timer.wait_time = 10
+	on.disabled = true
 	timer.start()
 
 func _on_cancel_pressed() -> void:
-	finish()
+	timer.stop()
+	cancel()
 
 
 func _on_timer_timeout() -> void:
-	progress.step = 100
+	progress.value = 100
 	finish()
 	
 #validar se a temperatura era maior ou menor que x e aumentar ou diminuir o ganho
 func doseFailLogic():
 	pass
-
-	
diff --git a/Minigames/scripts/ExtractCoffeMG.gd b/Minigames/scripts/ExtractCoffeMG.gd
index 881f603..4c47436 100644
--- a/Minigames/scripts/ExtractCoffeMG.gd
+++ b/Minigames/scripts/ExtractCoffeMG.gd
@@ -3,7 +3,6 @@ extends BaseMiniGame
 
 
 @onready var slider = %HSlider
-@onready var img =%TextureRect
 @onready var on =%On 
 @onready var timer =%Timer
 @onready var progress =%ProgressBar
@@ -21,19 +20,23 @@ func _process(_delta: float) -> void:
 
 
 func _on_on_pressed() -> void:
+	if finished or not timer.is_stopped():
+		return
+	progress.value = 0
+	timer.one_shot = true
 	timer.wait_time = 10
+	on.disabled = true
 	timer.start()
 
 func _on_cancel_pressed() -> void:
-	finish()
+	timer.stop()
+	cancel()
 
 
 func _on_timer_timeout() -> void:
-	progress.step = 100
+	progress.value = 100
 	finish()
 	
 #validar se a temperatura era maior ou menor que x e aumentar ou diminuir o ganho
 func doseFailLogic():
 	pass
-
-	
diff --git a/Minigames/scripts/FetchMG.gd b/Minigames/scripts/FetchMG.gd
new file mode 100644
index 0000000..a18e833
--- /dev/null
+++ b/Minigames/scripts/FetchMG.gd
@@ -0,0 +1,31 @@
+class_name FetchMG
+extends BaseMiniGame
+
+@export var food_list: Array[Recipe] = []
+
+func _ready() -> void:
+	if recipe_context == null:
+		label.text = "No recipe selected"
+		return
+
+	var choices: Array[Recipe] = [recipe_context]
+	var alternatives: Array[Recipe] = []
+	for food in food_list:
+		if food != null and food != recipe_context and food.level <= recipe_context.level:
+			alternatives.append(food)
+	alternatives.shuffle()
+	for i in range(mini(2, alternatives.size())):
+		choices.append(alternatives[i])
+	choices.shuffle()
+
+	for food in choices:
+		var button = Button.new()
+		button.text = food.recipe_name
+		button.mouse_entered.connect(show_ingredient_preview.bind(food.image))
+		button.pressed.connect(choose_resource.bind(food))
+		content.add_child(button)
+
+	var exit_button = Button.new()
+	exit_button.text = "Exit"
+	exit_button.pressed.connect(cancel)
+	content.add_child(exit_button)
diff --git a/Minigames/scripts/PaymentMG.gd b/Minigames/scripts/PaymentMG.gd
index 8c9a31c..7232790 100644
--- a/Minigames/scripts/PaymentMG.gd
+++ b/Minigames/scripts/PaymentMG.gd
@@ -4,7 +4,6 @@ extends BaseMiniGame
 
 
 @onready var slider = %HSlider
-@onready var img =%TextureRect
 @onready var on =%On 
 @onready var timer =%Timer
 @onready var progress =%ProgressBar
@@ -22,15 +21,21 @@ func _process(_delta: float) -> void:
 
 
 func _on_on_pressed() -> void:
+	if finished or not timer.is_stopped():
+		return
+	progress.value = 0
+	timer.one_shot = true
 	timer.wait_time = 10
+	on.disabled = true
 	timer.start()
 
 func _on_cancel_pressed() -> void:
-	finish()
+	timer.stop()
+	cancel()
 
 
 func _on_timer_timeout() -> void:
-	progress.step = 100
+	progress.value = 100
 	finish()
 	
 #validar se a temperatura era maior ou menor que x e aumentar ou diminuir o ganho
diff --git a/Minigames/scripts/SteamMG.gd b/Minigames/scripts/SteamMG.gd
index 6be3ec7..1bda985 100644
--- a/Minigames/scripts/SteamMG.gd
+++ b/Minigames/scripts/SteamMG.gd
@@ -2,7 +2,6 @@ class_name Steam
 extends BaseMiniGame
 
 @onready var slider = %HSlider
-@onready var img =%TextureRect
 @onready var on =%On 
 @onready var timer =%Timer
 @onready var progress =%ProgressBar
@@ -20,15 +19,21 @@ func _process(_delta: float) -> void:
 
 
 func _on_on_pressed() -> void:
+	if finished or not timer.is_stopped():
+		return
+	progress.value = 0
+	timer.one_shot = true
 	timer.wait_time = 10
+	on.disabled = true
 	timer.start()
 
 func _on_cancel_pressed() -> void:
-	finish()
+	timer.stop()
+	cancel()
 
 
 func _on_timer_timeout() -> void:
-	progress.step = 100
+	progress.value = 100
 	finish()
 	
 #colocar várias areas 2d e validar se o medidor está mais perto ou mais longe de determinada área para esquentar mais ou menos
diff --git a/Minigames/scripts/TampMg.gd b/Minigames/scripts/TampMg.gd
index f951613..f8f0356 100644
--- a/Minigames/scripts/TampMg.gd
+++ b/Minigames/scripts/TampMg.gd
@@ -2,7 +2,6 @@ class_name Tamp
 extends BaseMiniGame
 
 @onready var slider = %HSlider
-@onready var img =%TextureRect
 @onready var on =%On 
 @onready var timer =%Timer
 @onready var progress =%ProgressBar
@@ -20,15 +19,21 @@ func _process(_delta: float) -> void:
 
 
 func _on_on_pressed() -> void:
+	if finished or not timer.is_stopped():
+		return
+	progress.value = 0
+	timer.one_shot = true
 	timer.wait_time = 10
+	on.disabled = true
 	timer.start()
 
 func _on_cancel_pressed() -> void:
-	finish()
+	timer.stop()
+	cancel()
 
 
 func _on_timer_timeout() -> void:
-	progress.step = 100
+	progress.value = 100
 	finish()
 	
 #minigame de abaixar o slider para apertar com mais força
diff --git a/Minigames/scripts/Topping.gd b/Minigames/scripts/Topping.gd
index 0a9d738..d29b3f9 100644
--- a/Minigames/scripts/Topping.gd
+++ b/Minigames/scripts/Topping.gd
@@ -10,7 +10,7 @@ func _ready() -> void:
 		button = Button.new()
 		button.text = i.recipe_name if i is Recipe else i.ingredient_name
 		button.mouse_entered.connect(_set_image.bind(i))
-		button.pressed.connect(on_click)
+		button.pressed.connect(on_click.bind(i))
 		content.add_child(button)
 		
 	button = Button.new()
@@ -20,10 +20,10 @@ func _ready() -> void:
 	
 		
 func _set_image(ingredient:Resource):
-	icon.texture = ingredient.image
+	show_ingredient_preview(ingredient.image)
 
-func on_click():
-	finish()
+func on_click(ingredient: Resource) -> void:
+	choose_resource(ingredient)
 	
 func on_click_cancel():
 	cancel()
diff --git a/Minigames/scripts/baseMiniGame.gd b/Minigames/scripts/baseMiniGame.gd
index 1190530..b5ac668 100644
--- a/Minigames/scripts/baseMiniGame.gd
+++ b/Minigames/scripts/baseMiniGame.gd
@@ -5,10 +5,29 @@ signal completed
 signal cancelled
 
 var finished: bool = false
+var recipe_context: Recipe
+var expected_ingredient: Resource
+
+func configure_step(recipe: Recipe, step_index: int) -> void:
+	recipe_context = recipe
+	expected_ingredient = recipe.get_step_ingredient(step_index) if recipe != null else null
+
+func choose_resource(item: Resource) -> void:
+	if finished:
+		return
+	if expected_ingredient == null:
+		label.text = "No ingredient configured"
+		return
+	if item == expected_ingredient or (not expected_ingredient.resource_path.is_empty() and item.resource_path == expected_ingredient.resource_path):
+		finish()
+	else:
+		label.text = "Try another item"
+
 @export
 var images:Array[Texture2D]
 
 @onready var icon:AnimatedSprite2D = %AnimatedSprite2D
+@onready var animation_slot: Control = %AnimationSlot
 @onready var label:Label = %Label
 @onready var content:VBoxContainer = %content
 
@@ -27,3 +46,55 @@ func cancel() -> void:
 
 	finished = true
 	cancelled.emit()
+
+# Called by BaseStation after the instance enters the tree. Child _ready()
+# implementations do not need to remember to call super._ready().
+func start_animation() -> void:
+	if icon.sprite_frames == null:
+		return
+	var animations = icon.sprite_frames.get_animation_names()
+	if animations.is_empty():
+		return
+	if icon.sprite_frames.has_animation(&"default"):
+		icon.play(&"default")
+	elif icon.sprite_frames.has_animation(icon.animation):
+		icon.play(icon.animation)
+	else:
+		icon.play(animations[0])
+
+	if not animation_slot.item_rect_changed.is_connected(_layout_animation):
+		animation_slot.item_rect_changed.connect(_layout_animation)
+	_layout_animation.call_deferred()
+
+func _layout_animation() -> void:
+	if icon.sprite_frames == null or not icon.sprite_frames.has_animation(icon.animation):
+		return
+	if icon.sprite_frames.get_frame_count(icon.animation) == 0:
+		return
+	var texture = icon.sprite_frames.get_frame_texture(icon.animation, 0)
+	if texture == null or animation_slot.size.x <= 0 or animation_slot.size.y <= 0:
+		return
+	var image_size = texture.get_size()
+	if image_size.x <= 0 or image_size.y <= 0:
+		return
+	var fit = minf(animation_slot.size.x / image_size.x, animation_slot.size.y / image_size.y)
+	icon.centered = true
+	icon.scale = Vector2.ONE * fit
+	icon.position = animation_slot.position + animation_slot.size * 0.5
+
+# Keep the animated illustration; hover displays the ingredient in the corner.
+var ingredient_preview: TextureRect
+
+func show_ingredient_preview(texture: Texture2D) -> void:
+	if not is_instance_valid(ingredient_preview):
+		ingredient_preview = TextureRect.new()
+		animation_slot.add_child(ingredient_preview)
+		ingredient_preview.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
+		ingredient_preview.offset_left = -104.0
+		ingredient_preview.offset_top = -104.0
+		ingredient_preview.offset_right = -8.0
+		ingredient_preview.offset_bottom = -8.0
+		ingredient_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
+		ingredient_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
+		ingredient_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
+	ingredient_preview.texture = texture
diff --git a/Minigames/scripts/grindingMG.gd b/Minigames/scripts/grindingMG.gd
index a0d202a..4ec8a80 100644
--- a/Minigames/scripts/grindingMG.gd
+++ b/Minigames/scripts/grindingMG.gd
@@ -2,7 +2,6 @@ class_name Grind
 extends BaseMiniGame
 
 @onready var slider = %HSlider
-@onready var img =%TextureRect
 @onready var on =%On 
 @onready var timer =%Timer
 @onready var progress =%ProgressBar
@@ -20,15 +19,21 @@ func _process(_delta: float) -> void:
 
 
 func _on_on_pressed() -> void:
+	if finished or not timer.is_stopped():
+		return
+	progress.value = 0
+	timer.one_shot = true
 	timer.wait_time = 10
+	on.disabled = true
 	timer.start()
 
 func _on_cancel_pressed() -> void:
-	finish()
+	timer.stop()
+	cancel()
 
 
 func _on_timer_timeout() -> void:
-	progress.step = 100
+	progress.value = 100
 	finish()
 	
 #validar se a temperatura era maior ou menor que x e aumentar ou diminuir o ganho
diff --git a/Recipes/Affogato.tres b/Recipes/Affogato.tres
index 21bceb9..ead079b 100644
--- a/Recipes/Affogato.tres
+++ b/Recipes/Affogato.tres
@@ -12,6 +12,9 @@ recipe_name = "Affogato"
 description = "Hummmmm, cafézinho gotoso"
 image = ExtResource("1_xwjm2")
 ingredients = Array[Resource]([ExtResource("2_ilrk1"), ExtResource("3_pdj2m")])
-steps = Array[int]([0, 1, 2, 3, 4, 5, 8])
+steps = Array[int]([0, 1, 2, 3, 4, 6, 8])
+step_ingredients = {
+5: ExtResource("3_pdj2m")
+}
 price = 2
 level = 5
diff --git a/Recipes/Burrito.tres b/Recipes/Burrito.tres
index aa789ab..7c784a3 100644
--- a/Recipes/Burrito.tres
+++ b/Recipes/Burrito.tres
@@ -8,6 +8,6 @@ resource_name = "Espresso"
 script = ExtResource("2_xt0pg")
 recipe_name = "Burrito"
 image = ExtResource("1_6sbfp")
-steps = Array[int]([10])
+steps = Array[int]([10, 8])
 price = 2
 level = 10
diff --git a/Recipes/Cappuccino.tres b/Recipes/Cappuccino.tres
index bf69149..96ab6ec 100644
--- a/Recipes/Cappuccino.tres
+++ b/Recipes/Cappuccino.tres
@@ -13,6 +13,9 @@ recipe_name = "Cappuccino"
 description = "	Espresso, leite vaporizado, espuma de leite"
 image = ExtResource("1_irr3u")
 ingredients = Array[Resource]([ExtResource("2_j50ld"), ExtResource("3_j50ld"), ExtResource("4_vl7d3")])
-steps = Array[int]([0, 1, 2, 3, 4, 5, 8])
+steps = Array[int]([0, 1, 2, 3, 4, 5, 6, 8])
+step_ingredients = {
+6: ExtResource("4_vl7d3")
+}
 price = 4
 level = 3
diff --git a/Recipes/Croquete.tres b/Recipes/Croquete.tres
index f5b1951..3e05448 100644
--- a/Recipes/Croquete.tres
+++ b/Recipes/Croquete.tres
@@ -8,6 +8,6 @@ resource_name = "Espresso"
 script = ExtResource("2_w0cxk")
 recipe_name = "Croquete"
 image = ExtResource("1_ptq6k")
-steps = Array[int]([10])
+steps = Array[int]([10, 8])
 price = 2
 level = 10
diff --git a/Recipes/DuckPastry.tres b/Recipes/DuckPastry.tres
index 7fddca1..32f6b55 100644
--- a/Recipes/DuckPastry.tres
+++ b/Recipes/DuckPastry.tres
@@ -8,6 +8,6 @@ resource_name = "Espresso"
 script = ExtResource("2_ac5yv")
 recipe_name = "Pastry"
 image = ExtResource("1_24snx")
-steps = Array[int]([10])
+steps = Array[int]([10, 8])
 price = 2
 level = 10
diff --git a/Recipes/EspressoTonic.tres b/Recipes/EspressoTonic.tres
index b3f2798..7fb2d39 100644
--- a/Recipes/EspressoTonic.tres
+++ b/Recipes/EspressoTonic.tres
@@ -14,6 +14,11 @@ recipe_name = "Espresso Tonic"
 description = "Espresso, água tónica, gelo, lima"
 image = ExtResource("1_e27dv")
 ingredients = Array[Resource]([ExtResource("2_lbl57"), ExtResource("3_ke270"), ExtResource("4_87slj"), ExtResource("5_ahb1h")])
-steps = Array[int]([0, 1, 2, 3, 4, 7, 7, 7, 8])
+steps = Array[int]([0, 1, 2, 3, 4, 6, 6, 6, 8])
+step_ingredients = {
+5: ExtResource("2_lbl57"),
+6: ExtResource("3_ke270"),
+7: ExtResource("5_ahb1h")
+}
 price = 2
 level = 5
diff --git a/Recipes/GreenSeawead.tres b/Recipes/GreenSeawead.tres
index 7869e33..0ef0908 100644
--- a/Recipes/GreenSeawead.tres
+++ b/Recipes/GreenSeawead.tres
@@ -8,6 +8,6 @@ resource_name = "Espresso"
 script = ExtResource("2_p3w81")
 recipe_name = "Grean Seaweed"
 image = ExtResource("1_8vtem")
-steps = Array[int]([10])
+steps = Array[int]([10, 8])
 price = 2
 level = 10
diff --git a/Recipes/HotChocolate.tres b/Recipes/HotChocolate.tres
index 1d7dda1..f1c635d 100644
--- a/Recipes/HotChocolate.tres
+++ b/Recipes/HotChocolate.tres
@@ -11,9 +11,14 @@
 resource_name = "Espresso"
 script = ExtResource("2_875m2")
 recipe_name = "Hot Chocolate"
-description = "	Leite, cacau, açúcar, chantilly opcional"
+description = "	Leite, cacau, açúcar, chantilly"
 image = ExtResource("1_rhwoa")
 ingredients = Array[Resource]([ExtResource("2_ibg1s"), ExtResource("3_1unho"), ExtResource("4_1hrlu"), ExtResource("5_myydg")])
-steps = Array[int]([5, 7, 7, 7, 8])
+steps = Array[int]([5, 6, 6, 7, 8])
+step_ingredients = {
+1: ExtResource("3_1unho"),
+2: ExtResource("4_1hrlu"),
+3: ExtResource("5_myydg")
+}
 price = 5
 level = 2
diff --git a/Recipes/HotDogs.tres b/Recipes/HotDogs.tres
index 8ba9742..8eb5507 100644
--- a/Recipes/HotDogs.tres
+++ b/Recipes/HotDogs.tres
@@ -8,6 +8,6 @@ resource_name = "Espresso"
 script = ExtResource("2_b1251")
 recipe_name = "Hot Dog"
 image = ExtResource("1_vya2d")
-steps = Array[int]([10])
+steps = Array[int]([10, 8])
 price = 2
 level = 10
diff --git a/Recipes/IcedLatte.tres b/Recipes/IcedLatte.tres
index 22dceb2..82c760e 100644
--- a/Recipes/IcedLatte.tres
+++ b/Recipes/IcedLatte.tres
@@ -13,6 +13,10 @@ recipe_name = "Iced Latte"
 description = "Espresso, leite, gelo"
 image = ExtResource("1_cv24u")
 ingredients = Array[Resource]([ExtResource("2_hp25k"), ExtResource("3_hmaut"), ExtResource("4_8vund")])
-steps = Array[int]([0, 1, 2, 3, 4, 6, 7, 8])
+steps = Array[int]([0, 1, 2, 3, 4, 6, 6, 8])
+step_ingredients = {
+5: ExtResource("3_hmaut"),
+6: ExtResource("4_8vund")
+}
 price = 2
 level = 4
diff --git a/Recipes/Latte.tres b/Recipes/Latte.tres
index 0b5de54..6d1ced0 100644
--- a/Recipes/Latte.tres
+++ b/Recipes/Latte.tres
@@ -13,6 +13,9 @@ recipe_name = "Latte"
 description = "	Espresso, leite vaporizado"
 image = ExtResource("1_m5i81")
 ingredients = Array[Resource]([ExtResource("2_mdsww"), ExtResource("3_iba6s"), ExtResource("4_lsn5y")])
-steps = Array[int]([0, 1, 2, 3, 4, 5, 8])
+steps = Array[int]([0, 1, 2, 3, 4, 5, 6, 8])
+step_ingredients = {
+6: ExtResource("4_lsn5y")
+}
 price = 4
 level = 3
diff --git a/Recipes/Macchiato.tres b/Recipes/Macchiato.tres
index 8763ee9..fd5876e 100644
--- a/Recipes/Macchiato.tres
+++ b/Recipes/Macchiato.tres
@@ -4,12 +4,18 @@
 [ext_resource type="Resource" uid="uid://4satobu8hao4" path="res://Recipes/Ingredients/MilkFoam.tres" id="2_hfw6w"]
 [ext_resource type="Script" uid="uid://ds00rdr1n1pim" path="res://Recipes/recipe.gd" id="2_x64pi"]
 
+[ext_resource type="Texture2D" path="res://images/cozy_cafe_assets/comestiveis/drinks/Macchiato.png" id="3_macchiato"]
+
 [resource]
 resource_name = "Espresso"
 script = ExtResource("2_x64pi")
 recipe_name = "Macchiato"
 description = "	Espresso, espuma de leite"
+image = ExtResource("3_macchiato")
 ingredients = Array[Resource]([ExtResource("1_x64pi"), ExtResource("2_hfw6w")])
-steps = Array[int]([0, 1, 2, 3, 4, 8])
+steps = Array[int]([0, 1, 2, 3, 4, 6, 8])
+step_ingredients = {
+5: ExtResource("2_hfw6w")
+}
 price = 3
 level = 2
diff --git a/Recipes/Mocha.tres b/Recipes/Mocha.tres
index 3fda4e0..357c613 100644
--- a/Recipes/Mocha.tres
+++ b/Recipes/Mocha.tres
@@ -13,6 +13,9 @@ recipe_name = "Mocha"
 description = "	Espresso, leite, chocolate"
 image = ExtResource("1_kcnin")
 ingredients = Array[Resource]([ExtResource("2_uklsg"), ExtResource("3_obg1q"), ExtResource("4_1mupw")])
-steps = Array[int]([0, 1, 2, 3, 4, 6, 7, 8])
+steps = Array[int]([0, 1, 2, 3, 4, 5, 6, 8])
+step_ingredients = {
+6: ExtResource("3_obg1q")
+}
 price = 3
 level = 4
diff --git a/Recipes/PastaAlPesto.tres b/Recipes/PastaAlPesto.tres
index f9a34a5..af0e32b 100644
--- a/Recipes/PastaAlPesto.tres
+++ b/Recipes/PastaAlPesto.tres
@@ -9,6 +9,6 @@ script = ExtResource("2_4kkn7")
 recipe_name = "Pasta al Pesto"
 description = "Hummmmm, cafézinho gotoso"
 image = ExtResource("1_xqvup")
-steps = Array[int]([10])
+steps = Array[int]([10, 8])
 price = 2
 level = 6
diff --git a/Recipes/PestoToasts.tres b/Recipes/PestoToasts.tres
index 33669cd..f58d7c9 100644
--- a/Recipes/PestoToasts.tres
+++ b/Recipes/PestoToasts.tres
@@ -9,6 +9,6 @@ script = ExtResource("2_syq3w")
 recipe_name = "Peso Toast"
 description = "Hummmmm, cafézinho gotoso"
 image = ExtResource("1_vlf52")
-steps = Array[int]([10])
+steps = Array[int]([10, 8])
 price = 3
 level = 6
diff --git a/Recipes/RiceSalad.tres b/Recipes/RiceSalad.tres
index e04932b..e24bb05 100644
--- a/Recipes/RiceSalad.tres
+++ b/Recipes/RiceSalad.tres
@@ -8,6 +8,6 @@ resource_name = "Espresso"
 script = ExtResource("2_1vf5w")
 recipe_name = "Rice Salad"
 image = ExtResource("1_vom3e")
-steps = Array[int]([10])
+steps = Array[int]([10, 8])
 price = 2
 level = 10
diff --git a/Recipes/Tacos.tres b/Recipes/Tacos.tres
index f51424d..0cb9bf1 100644
--- a/Recipes/Tacos.tres
+++ b/Recipes/Tacos.tres
@@ -9,6 +9,6 @@ script = ExtResource("2_sfp5e")
 recipe_name = "Tacos"
 description = "Hummmmm, cafézinho gotoso"
 image = ExtResource("1_as7cb")
-steps = Array[int]([10])
+steps = Array[int]([10, 8])
 price = 2
 level = 6
diff --git a/Recipes/TacosBow.tres b/Recipes/TacosBow.tres
index b1b1610..8b3d909 100644
--- a/Recipes/TacosBow.tres
+++ b/Recipes/TacosBow.tres
@@ -9,6 +9,6 @@ script = ExtResource("2_mbbnc")
 recipe_name = "Taco Bow"
 description = "Hummmmm, cafézinho gotoso"
 image = ExtResource("1_ljqih")
-steps = Array[int]([10])
+steps = Array[int]([10, 8])
 price = 2
 level = 6
diff --git a/Recipes/Toasts.tres b/Recipes/Toasts.tres
index 480303c..52fd4a5 100644
--- a/Recipes/Toasts.tres
+++ b/Recipes/Toasts.tres
@@ -8,6 +8,6 @@ resource_name = "Espresso"
 script = ExtResource("2_gv78n")
 recipe_name = "Toasts"
 image = ExtResource("1_1oti4")
-steps = Array[int]([10])
+steps = Array[int]([10, 8])
 price = 3
 level = 1
diff --git a/Recipes/VanillaIce.tres b/Recipes/VanillaIce.tres
index 93f7e5b..f514719 100644
--- a/Recipes/VanillaIce.tres
+++ b/Recipes/VanillaIce.tres
@@ -11,6 +11,6 @@ recipe_name = "Ice"
 description = "Hummmmm, cafézinho gotoso"
 image = ExtResource("1_xcmhg")
 ingredients = Array[Resource]([ExtResource("2_byqa7")])
-steps = Array[int]([10])
+steps = Array[int]([10, 8])
 price = 2
 level = 4
diff --git a/Recipes/VanillaIceCoup.tres b/Recipes/VanillaIceCoup.tres
index 3b14a04..3590608 100644
--- a/Recipes/VanillaIceCoup.tres
+++ b/Recipes/VanillaIceCoup.tres
@@ -11,6 +11,6 @@ recipe_name = "Ice in a coup"
 description = "Hummmmm, cafézinho gotoso"
 image = ExtResource("1_xvkqa")
 ingredients = Array[Resource]([ExtResource("2_h8bcv")])
-steps = Array[int]([10])
+steps = Array[int]([10, 8])
 price = 2
 level = 4
diff --git a/Recipes/recipe.gd b/Recipes/recipe.gd
index cad1b65..c709338 100644
--- a/Recipes/recipe.gd
+++ b/Recipes/recipe.gd
@@ -21,5 +21,24 @@ enum Step {
 @export var image: Texture2D
 @export var ingredients: Array[Resource]
 @export var steps: Array[int]
+@export var step_ingredients: Dictionary = {}
 @export var price: int = 0
 @export var level:int = 0
+
+func get_step_ingredient(index: int) -> Resource:
+	if index < 0 or index >= steps.size():
+		return null
+	if steps[index] == Step.FETCH:
+		return self
+	return step_ingredients.get(index) as Resource
+
+func get_step_label(index: int) -> String:
+	if index < 0 or index >= steps.size():
+		return ""
+	var result = str(Step.find_key(steps[index])).capitalize()
+	var ingredient = get_step_ingredient(index)
+	if ingredient is Ingredient:
+		result += " — " + ingredient.ingredient_name
+	elif ingredient is Recipe:
+		result += " — " + ingredient.recipe_name
+	return result
diff --git a/Stations/FetchStation.tscn b/Stations/FetchStation.tscn
index 80bcf05..5b17e95 100644
--- a/Stations/FetchStation.tscn
+++ b/Stations/FetchStation.tscn
@@ -4,6 +4,8 @@
 [ext_resource type="Texture2D" uid="uid://gvdchgcdygth" path="res://images/cozy_cafe_assets/interactables/stations/fetch/fetch1.png" id="2_kqkeu"]
 [ext_resource type="Script" uid="uid://qdpjabe7eod4" path="res://Stations/scripts/FetchStation.gd" id="2_lqdb8"]
 
+[ext_resource type="PackedScene" path="res://Minigames/FetchMinigame.tscn" id="3_fetch_mg"]
+
 [sub_resource type="RectangleShape2D" id="RectangleShape2D_b4dd7"]
 size = Vector2(465.00012, 130.00003)
 
@@ -13,6 +15,7 @@ script = ExtResource("2_lqdb8")
 step = 10
 sprites = Array[Texture2D]([ExtResource("2_kqkeu")])
 _station_scale = Vector2(1, 1)
+minigame_scene = ExtResource("3_fetch_mg")
 
 [node name="CollisionShape2D" parent="Hitbox" parent_id_path=PackedInt32Array(93348772) index="0" unique_id=1595759462]
 position = Vector2(0.24999994, 17)
@@ -21,6 +24,9 @@ scale = Vector2(0.9999998, 0.9999998)
 [node name="Sprite" parent="." index="1" unique_id=968411964]
 texture = ExtResource("2_kqkeu")
 
+[node name="Control" parent="." index="2" unique_id=1111296904]
+scale = Vector2(1.2, 1.2)
+
 [node name="RigidBody2D" type="StaticBody2D" parent="." index="3" unique_id=889279670]
 
 [node name="CollisionShape2D" type="CollisionShape2D" parent="RigidBody2D" index="0" unique_id=829879775]
diff --git a/Stations/scripts/CleanStation.gd b/Stations/scripts/CleanStation.gd
index eb13e06..2a0f652 100644
--- a/Stations/scripts/CleanStation.gd
+++ b/Stations/scripts/CleanStation.gd
@@ -1,11 +1,10 @@
 class_name CleanStation
 extends BaseStation
 
-var number_items_to_clean:int = 1
+var number_items_to_clean: int = 0
 
-func _process(delta: float) -> void:
-	if number_items_to_clean >0:
-		can_interact = true
+func increase_items_to_clean() -> void:
+	number_items_to_clean += 1
 
-func increase_items_to_clean():
-	number_items_to_clean +=1
+func finish_cleaning() -> void:
+	number_items_to_clean = 0
diff --git a/Stations/scripts/GrindStation.gd b/Stations/scripts/GrindStation.gd
deleted file mode 100644
index fe5fdaf..0000000
--- a/Stations/scripts/GrindStation.gd
+++ /dev/null
@@ -1,2 +0,0 @@
-class_name GrindStation
-extends BaseStation
diff --git a/Stations/scripts/baseStation.gd b/Stations/scripts/baseStation.gd
index 7ca1a37..ff8a5c4 100644
--- a/Stations/scripts/baseStation.gd
+++ b/Stations/scripts/baseStation.gd
@@ -65,19 +65,29 @@ func _update_sprite() -> void:
 func _cancel_minigame():
 	_close_minigame()
 
-func _open_minigame() -> void:
+func cancel_open_minigame() -> void:
+	if is_instance_valid(_minigame):
+		_minigame.cancel()
+
+func _open_minigame(recipe: Recipe = null, step_index: int = -1) -> void:
 	if is_instance_valid(_minigame):
 		return
 
 	if minigame_scene == null or ui_layer == null:
 		return
 
-	_minigame = minigame_scene.instantiate() as BaseMiniGame
+	var instance = minigame_scene.instantiate()
+	_minigame = instance as BaseMiniGame
+	if _minigame == null:
+		instance.free()
+		return
+	_minigame.configure_step(recipe, step_index)
 
 	_minigame.completed.connect(_on_minigame_completed,	CONNECT_ONE_SHOT)
 	_minigame.cancelled.connect(_cancel_minigame,CONNECT_ONE_SHOT)
 
 	ui_layer.add_child(_minigame)
+	_minigame.start_animation()
 
 	
 	minigame_opened.emit()
@@ -98,8 +108,9 @@ func _on_minigame_completed() -> void:
 	step_completed.emit(step)
 
 func _close_minigame() -> void:
-	if is_instance_valid(_minigame):
-		_minigame.queue_free()
-		_minigame = null
-
+	if not is_instance_valid(_minigame):
+		return
+	_minigame.hide()
+	_minigame.queue_free()
+	_minigame = null
 	minigame_closed.emit()
diff --git a/Stations/scripts/grindStation.gd b/Stations/scripts/grindStation.gd
index cb42e2b..fe5fdaf 100644
--- a/Stations/scripts/grindStation.gd
+++ b/Stations/scripts/grindStation.gd
@@ -1 +1,2 @@
+class_name GrindStation
 extends BaseStation
diff --git a/UI/scripts/HudOrders.gd b/UI/scripts/HudOrders.gd
index 264e7e8..beb03fc 100644
--- a/UI/scripts/HudOrders.gd
+++ b/UI/scripts/HudOrders.gd
@@ -1,45 +1,58 @@
 class_name HudOrders
 extends Control
 
+@onready var ui_order: VBoxContainer = %Steps
+@onready var ui_steps: ItemList = %ItemList
 
-@onready var ui_order:VBoxContainer =%Steps
-@onready var ui_steps:ItemList =%ItemList
-
-var orders:Array[Order]
-var trackedOrders:Array[Order]
-
-func _ready() -> void:	
-	
-	if not orders.is_empty():
-		show_order(trackedOrders[0])
-
+var orders: Array[Order] = []
+var trackedOrders: Array[Order] = []
+var order_buttons: Dictionary = {}
+var displayed_order: Order
 
 func create_order_buttons() -> void:
+	for old_order in trackedOrders.duplicate():
+		if orders.has(old_order):
+			continue
+		var button = order_buttons.get(old_order) as Button
+		if is_instance_valid(button):
+			button.hide()
+			button.queue_free()
+		order_buttons.erase(old_order)
+		trackedOrders.erase(old_order)
+
 	for order in orders:
-		if trackedOrders.has(order) :
+		if not is_instance_valid(order) or trackedOrders.has(order):
 			continue
-			
 		var button = Button.new()
 		button.text = order.element.recipe_name
 		button.pressed.connect(show_order.bind(order))
 		ui_order.add_child(button)
+		order_buttons[order] = button
 		trackedOrders.append(order)
 
-
 func show_order(order: Order) -> void:
 	ui_steps.clear()
+	displayed_order = null
+	if not is_instance_valid(order) or not orders.has(order):
+		return
 
+	displayed_order = order
 	for i in range(order.element.steps.size()):
-		var step = order.element.steps[i]
-		var step_name = Recipe.Step.find_key(step)
+		var step_name = order.element.get_step_label(i)
 		var completed = i < order.completed_steps.size()
-
 		var prefix = "✓ " if completed else "○ "
+		ui_steps.add_item(prefix + step_name)
 
-		ui_steps.add_item(
-			prefix + str(step_name).capitalize()
-		)
+func refresh_order(order: Order) -> void:
+	if displayed_order == order:
+		show_order(order)
 
-func _setOrders(_ord:Array[Order]):
-	orders= _ord
+func _setOrders(new_orders: Array[Order]) -> void:
+	orders.assign(new_orders)
 	create_order_buttons()
+	if is_instance_valid(displayed_order) and orders.has(displayed_order):
+		show_order(displayed_order)
+	elif not orders.is_empty():
+		show_order(orders[0])
+	else:
+		show_order(null)
diff --git a/UI/scripts/RecipeBook.gd b/UI/scripts/RecipeBook.gd
index 1794557..7609fc8 100644
--- a/UI/scripts/RecipeBook.gd
+++ b/UI/scripts/RecipeBook.gd
@@ -21,13 +21,19 @@ func _ready() -> void:
 
 
 
-func create_recipe_buttons() -> void:
+func get_available_recipes() -> Array[Recipe]:
+	var available: Array[Recipe] = []
 	for recipe in recipes:
-		if recipe.level <= current_level:
-			var button = Button.new()
-			button.text = recipe.recipe_name
-			button.pressed.connect(show_recipe.bind(recipe))
-			recipe_area.add_child(button)
+		if recipe != null and recipe.level <= current_level and not recipe.steps.is_empty():
+			available.append(recipe)
+	return available
+
+func create_recipe_buttons() -> void:
+	for recipe in get_available_recipes():
+		var button = Button.new()
+		button.text = recipe.recipe_name
+		button.pressed.connect(show_recipe.bind(recipe))
+		recipe_area.add_child(button)
 
 
 func show_recipe(recipe: Recipe) -> void:
@@ -38,7 +44,5 @@ func show_recipe(recipe: Recipe) -> void:
 
 	stps.clear()
 
-	for step in recipe.steps:
-		stps.add_item(
-			str(Recipe.Step.find_key(step)).capitalize()
-		)
+	for i in range(recipe.steps.size()):
+		stps.add_item(recipe.get_step_label(i))
diff --git a/main.gd b/main.gd
index 7ae0f55..b7e9d3d 100644
--- a/main.gd
+++ b/main.gd
@@ -47,6 +47,7 @@ func _ready() -> void:
 	if is_instance_valid(entity_manager):
 		entity_manager.spawn_entity(entities, Vector2(300, 300),EntityManager.EntityType.PLAYER)
 		station_manager.interaction_started.connect(entity_manager.player.play_interaction)
+		station_manager.interaction_finished.connect(entity_manager.player.finish_interaction)
 		entity_manager.setup(entities, Vector2(300, 300))
 
 	
@@ -62,7 +63,7 @@ func _ready() -> void:
 	scene_manager.room_changed.connect(entity_manager.setup_room)
 	scene_manager.room_changed.connect(station_manager.register_room)
 	order_manager.order_created.connect(station_manager.start_preparation)
-	scene_manager.room_changing.connect(entity_manager.clear_customers)
+	scene_manager.room_changing.connect(_on_room_changing)
 	order_manager.order_finished.connect(_on_order_finished)
 	
 
@@ -84,6 +85,7 @@ func _on_customer_created(customer: Customer) -> void:
 
 func _on_order_finished(order: Order) -> void:
 	game_manager.add_money(order.element.price)
+	station_manager.insert_dishes()
 	entity_manager.send_customer_away(order.customer)
 	var next_order = order_manager.get_next_pending_order()
 
@@ -91,3 +93,8 @@ func _on_order_finished(order: Order) -> void:
 		station_manager.start_preparation(next_order)
 		
 	
+
+func _on_room_changing() -> void:
+	station_manager.suspend_room()
+	furniture_manager.suspend_room()
+	entity_manager.suspend_room()
PATCH_0
;;
1) cat <<'PATCH_1'
diff --git a/Entities/scripts/Player.gd b/Entities/scripts/Player.gd
index 4b02db5..f2598ec 100644
--- a/Entities/scripts/Player.gd
+++ b/Entities/scripts/Player.gd
@@ -10,6 +10,7 @@ enum Direction { UP, DOWN,  LEFT, RIGHT }
 @onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
 @onready var audioPlayer:AudioStreamPlayer2D
 
+var interaction_active: bool = false
 var current_state: State = State.IDLE
 var last_direction: Direction = Direction.DOWN
 
@@ -44,7 +45,7 @@ func update_animation() -> void:
 
 func _physics_process(_delta: float) -> void:
 	
-	if current_state == State.INTERACT:
+	if interaction_active:
 		velocity = Vector2.ZERO
 		return
 		
@@ -62,9 +63,10 @@ func _physics_process(_delta: float) -> void:
 	
 func play_interaction() -> void:
 
-	if current_state == State.INTERACT:
+	if interaction_active:
 		return
-	
+
+	interaction_active = true
 	current_state = State.INTERACT
 	velocity = Vector2.ZERO
 	update_animation()
@@ -74,3 +76,10 @@ func _on_animation_finished() -> void:
 	if current_state == State.INTERACT:
 		current_state = State.IDLE
 		update_animation()
+
+# The animation may finish while the minigame is still open.
+func finish_interaction() -> void:
+	interaction_active = false
+	current_state = State.IDLE
+	velocity = Vector2.ZERO
+	update_animation()
diff --git a/Minigames/BaseMiniGame.tscn b/Minigames/BaseMiniGame.tscn
index 114225e..9519c1e 100644
--- a/Minigames/BaseMiniGame.tscn
+++ b/Minigames/BaseMiniGame.tscn
@@ -37,6 +37,12 @@ horizontal_alignment = 1
 [node name="AnimatedSprite2D" type="AnimatedSprite2D" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer" unique_id=444467282]
 unique_name_in_owner = true
 
+[node name="AnimationSlot" type="Control" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer" unique_id=1456100981]
+unique_name_in_owner = true
+custom_minimum_size = Vector2(500, 300)
+layout_mode = 2
+mouse_filter = 2
+
 [node name="content" type="VBoxContainer" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer" unique_id=349226856]
 unique_name_in_owner = true
 custom_minimum_size = Vector2(500, 200)
diff --git a/Minigames/scripts/AddIngredientMG.gd b/Minigames/scripts/AddIngredientMG.gd
index 23e1199..ce00dfd 100644
--- a/Minigames/scripts/AddIngredientMG.gd
+++ b/Minigames/scripts/AddIngredientMG.gd
@@ -24,7 +24,7 @@ func _ready() -> void:
 	
 		
 func _set_image(ingredient:Resource):
-	icon.texture = ingredient.image
+	show_ingredient_preview(ingredient.image)
 
 func on_click():
 	finish()
diff --git a/Minigames/scripts/BoilWaterMG.gd b/Minigames/scripts/BoilWaterMG.gd
index 48f8b00..59075b5 100644
--- a/Minigames/scripts/BoilWaterMG.gd
+++ b/Minigames/scripts/BoilWaterMG.gd
@@ -2,7 +2,6 @@ class_name BoilWater
 extends BaseMiniGame
 
 @onready var slider = %HSlider
-@onready var img =%TextureRect
 @onready var on =%On 
 @onready var timer =%Timer
 @onready var progress =%ProgressBar
@@ -12,19 +11,23 @@ func _process(_delta: float) -> void:
 
 
 func _on_on_pressed() -> void:
+	if finished or not timer.is_stopped():
+		return
+	progress.value = 0
+	timer.one_shot = true
 	timer.wait_time = 10
+	on.disabled = true
 	timer.start()
 
 func _on_cancel_pressed() -> void:
-	finish()
+	timer.stop()
+	cancel()
 
 
 func _on_timer_timeout() -> void:
-	progress.step = 100
+	progress.value = 100
 	finish()
 	
 #validar se a temperatura era maior ou menor que x e aumentar ou diminuir o ganho
 func temperatureFailLogic():
 	pass
-
-	
diff --git a/Minigames/scripts/CleningMG.gd b/Minigames/scripts/CleningMG.gd
index 8b04675..d3c3c32 100644
--- a/Minigames/scripts/CleningMG.gd
+++ b/Minigames/scripts/CleningMG.gd
@@ -11,11 +11,15 @@ func _process(_delta: float) -> void:
 
 
 func _on_button_pressed() -> void:
+	if finished or not timer.is_stopped():
+		return
 	progress.value = 0
+	timer.one_shot = true
 	timer.start()
 
 
 func _on_button_2_pressed() -> void:
+	timer.stop()
 	cancel()
 
 func _on_timer_timeout() -> void:
diff --git a/Minigames/scripts/DoseBeanMG.gd b/Minigames/scripts/DoseBeanMG.gd
index 5cb4117..b80eb3a 100644
--- a/Minigames/scripts/DoseBeanMG.gd
+++ b/Minigames/scripts/DoseBeanMG.gd
@@ -4,37 +4,34 @@ extends BaseMiniGame
 
 
 @onready var slider = %HSlider
-@onready var img =%TextureRect
 @onready var on =%On 
 @onready var timer =%Timer
 @onready var progress =%ProgressBar
 @onready var _cancel = %Cancel
 
-func _ready() -> void:
-	on.pressed.connect(_on_on_pressed)
-	_cancel.pressed.connect(_on_cancel_pressed)
-	timer.timeout.connect(_on_timer_timeout)
-	
-
 func _process(_delta: float) -> void:
 	if not timer.is_stopped():
 		progress.value = (1.0 - timer.time_left / timer.wait_time) * 100.0
 
 
 func _on_on_pressed() -> void:
+	if finished or not timer.is_stopped():
+		return
+	progress.value = 0
+	timer.one_shot = true
 	timer.wait_time = 10
+	on.disabled = true
 	timer.start()
 
 func _on_cancel_pressed() -> void:
-	finish()
+	timer.stop()
+	cancel()
 
 
 func _on_timer_timeout() -> void:
-	progress.step = 100
+	progress.value = 100
 	finish()
 	
 #validar se a temperatura era maior ou menor que x e aumentar ou diminuir o ganho
 func doseFailLogic():
 	pass
-
-	
diff --git a/Minigames/scripts/ExtractCoffeMG.gd b/Minigames/scripts/ExtractCoffeMG.gd
index 881f603..4c47436 100644
--- a/Minigames/scripts/ExtractCoffeMG.gd
+++ b/Minigames/scripts/ExtractCoffeMG.gd
@@ -3,7 +3,6 @@ extends BaseMiniGame
 
 
 @onready var slider = %HSlider
-@onready var img =%TextureRect
 @onready var on =%On 
 @onready var timer =%Timer
 @onready var progress =%ProgressBar
@@ -21,19 +20,23 @@ func _process(_delta: float) -> void:
 
 
 func _on_on_pressed() -> void:
+	if finished or not timer.is_stopped():
+		return
+	progress.value = 0
+	timer.one_shot = true
 	timer.wait_time = 10
+	on.disabled = true
 	timer.start()
 
 func _on_cancel_pressed() -> void:
-	finish()
+	timer.stop()
+	cancel()
 
 
 func _on_timer_timeout() -> void:
-	progress.step = 100
+	progress.value = 100
 	finish()
 	
 #validar se a temperatura era maior ou menor que x e aumentar ou diminuir o ganho
 func doseFailLogic():
 	pass
-
-	
diff --git a/Minigames/scripts/PaymentMG.gd b/Minigames/scripts/PaymentMG.gd
index 8c9a31c..7232790 100644
--- a/Minigames/scripts/PaymentMG.gd
+++ b/Minigames/scripts/PaymentMG.gd
@@ -4,7 +4,6 @@ extends BaseMiniGame
 
 
 @onready var slider = %HSlider
-@onready var img =%TextureRect
 @onready var on =%On 
 @onready var timer =%Timer
 @onready var progress =%ProgressBar
@@ -22,15 +21,21 @@ func _process(_delta: float) -> void:
 
 
 func _on_on_pressed() -> void:
+	if finished or not timer.is_stopped():
+		return
+	progress.value = 0
+	timer.one_shot = true
 	timer.wait_time = 10
+	on.disabled = true
 	timer.start()
 
 func _on_cancel_pressed() -> void:
-	finish()
+	timer.stop()
+	cancel()
 
 
 func _on_timer_timeout() -> void:
-	progress.step = 100
+	progress.value = 100
 	finish()
 	
 #validar se a temperatura era maior ou menor que x e aumentar ou diminuir o ganho
diff --git a/Minigames/scripts/SteamMG.gd b/Minigames/scripts/SteamMG.gd
index 6be3ec7..1bda985 100644
--- a/Minigames/scripts/SteamMG.gd
+++ b/Minigames/scripts/SteamMG.gd
@@ -2,7 +2,6 @@ class_name Steam
 extends BaseMiniGame
 
 @onready var slider = %HSlider
-@onready var img =%TextureRect
 @onready var on =%On 
 @onready var timer =%Timer
 @onready var progress =%ProgressBar
@@ -20,15 +19,21 @@ func _process(_delta: float) -> void:
 
 
 func _on_on_pressed() -> void:
+	if finished or not timer.is_stopped():
+		return
+	progress.value = 0
+	timer.one_shot = true
 	timer.wait_time = 10
+	on.disabled = true
 	timer.start()
 
 func _on_cancel_pressed() -> void:
-	finish()
+	timer.stop()
+	cancel()
 
 
 func _on_timer_timeout() -> void:
-	progress.step = 100
+	progress.value = 100
 	finish()
 	
 #colocar várias areas 2d e validar se o medidor está mais perto ou mais longe de determinada área para esquentar mais ou menos
diff --git a/Minigames/scripts/TampMg.gd b/Minigames/scripts/TampMg.gd
index f951613..f8f0356 100644
--- a/Minigames/scripts/TampMg.gd
+++ b/Minigames/scripts/TampMg.gd
@@ -2,7 +2,6 @@ class_name Tamp
 extends BaseMiniGame
 
 @onready var slider = %HSlider
-@onready var img =%TextureRect
 @onready var on =%On 
 @onready var timer =%Timer
 @onready var progress =%ProgressBar
@@ -20,15 +19,21 @@ func _process(_delta: float) -> void:
 
 
 func _on_on_pressed() -> void:
+	if finished or not timer.is_stopped():
+		return
+	progress.value = 0
+	timer.one_shot = true
 	timer.wait_time = 10
+	on.disabled = true
 	timer.start()
 
 func _on_cancel_pressed() -> void:
-	finish()
+	timer.stop()
+	cancel()
 
 
 func _on_timer_timeout() -> void:
-	progress.step = 100
+	progress.value = 100
 	finish()
 	
 #minigame de abaixar o slider para apertar com mais força
diff --git a/Minigames/scripts/Topping.gd b/Minigames/scripts/Topping.gd
index 0a9d738..115e53c 100644
--- a/Minigames/scripts/Topping.gd
+++ b/Minigames/scripts/Topping.gd
@@ -20,7 +20,7 @@ func _ready() -> void:
 	
 		
 func _set_image(ingredient:Resource):
-	icon.texture = ingredient.image
+	show_ingredient_preview(ingredient.image)
 
 func on_click():
 	finish()
diff --git a/Minigames/scripts/baseMiniGame.gd b/Minigames/scripts/baseMiniGame.gd
index 1190530..65cb983 100644
--- a/Minigames/scripts/baseMiniGame.gd
+++ b/Minigames/scripts/baseMiniGame.gd
@@ -9,6 +9,7 @@ var finished: bool = false
 var images:Array[Texture2D]
 
 @onready var icon:AnimatedSprite2D = %AnimatedSprite2D
+@onready var animation_slot: Control = %AnimationSlot
 @onready var label:Label = %Label
 @onready var content:VBoxContainer = %content
 
@@ -27,3 +28,55 @@ func cancel() -> void:
 
 	finished = true
 	cancelled.emit()
+
+# Called by BaseStation after the instance enters the tree. Child _ready()
+# implementations do not need to remember to call super._ready().
+func start_animation() -> void:
+	if icon.sprite_frames == null:
+		return
+	var animations = icon.sprite_frames.get_animation_names()
+	if animations.is_empty():
+		return
+	if icon.sprite_frames.has_animation(&"default"):
+		icon.play(&"default")
+	elif icon.sprite_frames.has_animation(icon.animation):
+		icon.play(icon.animation)
+	else:
+		icon.play(animations[0])
+
+	if not animation_slot.item_rect_changed.is_connected(_layout_animation):
+		animation_slot.item_rect_changed.connect(_layout_animation)
+	_layout_animation.call_deferred()
+
+func _layout_animation() -> void:
+	if icon.sprite_frames == null or not icon.sprite_frames.has_animation(icon.animation):
+		return
+	if icon.sprite_frames.get_frame_count(icon.animation) == 0:
+		return
+	var texture = icon.sprite_frames.get_frame_texture(icon.animation, 0)
+	if texture == null or animation_slot.size.x <= 0 or animation_slot.size.y <= 0:
+		return
+	var image_size = texture.get_size()
+	if image_size.x <= 0 or image_size.y <= 0:
+		return
+	var fit = minf(animation_slot.size.x / image_size.x, animation_slot.size.y / image_size.y)
+	icon.centered = true
+	icon.scale = Vector2.ONE * fit
+	icon.position = animation_slot.position + animation_slot.size * 0.5
+
+# Keep the animated illustration; hover displays the ingredient in the corner.
+var ingredient_preview: TextureRect
+
+func show_ingredient_preview(texture: Texture2D) -> void:
+	if not is_instance_valid(ingredient_preview):
+		ingredient_preview = TextureRect.new()
+		animation_slot.add_child(ingredient_preview)
+		ingredient_preview.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
+		ingredient_preview.offset_left = -104.0
+		ingredient_preview.offset_top = -104.0
+		ingredient_preview.offset_right = -8.0
+		ingredient_preview.offset_bottom = -8.0
+		ingredient_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
+		ingredient_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
+		ingredient_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
+	ingredient_preview.texture = texture
diff --git a/Minigames/scripts/grindingMG.gd b/Minigames/scripts/grindingMG.gd
index a0d202a..4ec8a80 100644
--- a/Minigames/scripts/grindingMG.gd
+++ b/Minigames/scripts/grindingMG.gd
@@ -2,7 +2,6 @@ class_name Grind
 extends BaseMiniGame
 
 @onready var slider = %HSlider
-@onready var img =%TextureRect
 @onready var on =%On 
 @onready var timer =%Timer
 @onready var progress =%ProgressBar
@@ -20,15 +19,21 @@ func _process(_delta: float) -> void:
 
 
 func _on_on_pressed() -> void:
+	if finished or not timer.is_stopped():
+		return
+	progress.value = 0
+	timer.one_shot = true
 	timer.wait_time = 10
+	on.disabled = true
 	timer.start()
 
 func _on_cancel_pressed() -> void:
-	finish()
+	timer.stop()
+	cancel()
 
 
 func _on_timer_timeout() -> void:
-	progress.step = 100
+	progress.value = 100
 	finish()
 	
 #validar se a temperatura era maior ou menor que x e aumentar ou diminuir o ganho
diff --git a/Stations/scripts/baseStation.gd b/Stations/scripts/baseStation.gd
index 7ca1a37..a76cae1 100644
--- a/Stations/scripts/baseStation.gd
+++ b/Stations/scripts/baseStation.gd
@@ -78,6 +78,7 @@ func _open_minigame() -> void:
 	_minigame.cancelled.connect(_cancel_minigame,CONNECT_ONE_SHOT)
 
 	ui_layer.add_child(_minigame)
+	_minigame.start_animation()
 
 	
 	minigame_opened.emit()
@@ -98,8 +99,9 @@ func _on_minigame_completed() -> void:
 	step_completed.emit(step)
 
 func _close_minigame() -> void:
-	if is_instance_valid(_minigame):
-		_minigame.queue_free()
-		_minigame = null
-
+	if not is_instance_valid(_minigame):
+		return
+	_minigame.hide()
+	_minigame.queue_free()
+	_minigame = null
 	minigame_closed.emit()
diff --git a/main.gd b/main.gd
index 7ae0f55..19ad1f0 100644
--- a/main.gd
+++ b/main.gd
@@ -47,6 +47,7 @@ func _ready() -> void:
 	if is_instance_valid(entity_manager):
 		entity_manager.spawn_entity(entities, Vector2(300, 300),EntityManager.EntityType.PLAYER)
 		station_manager.interaction_started.connect(entity_manager.player.play_interaction)
+		station_manager.interaction_finished.connect(entity_manager.player.finish_interaction)
 		entity_manager.setup(entities, Vector2(300, 300))
 
 	
PATCH_1
;;
2) cat <<'PATCH_2'
diff --git a/Entities/scripts/Customer.gd b/Entities/scripts/Customer.gd
index 94a6e29..55586cb 100644
--- a/Entities/scripts/Customer.gd
+++ b/Entities/scripts/Customer.gd
@@ -19,6 +19,7 @@ var follower: PathFollow2D
 var leave_path: Path2D
 var sprite: AnimatedSprite2D
 var order:Order
+var queue_progress_limit: float = INF
 
 func _ready() -> void:
 	randomize_sprite()
@@ -32,12 +33,22 @@ func _physics_process(delta: float) -> void:
 
 	var previous_position = global_position
 
-	follower.progress += speed * delta
+	if current_state == State.BUYING:
+		follower.progress = minf(follower.progress + speed * delta, queue_progress_limit)
+	else:
+		follower.progress += speed * delta
 	global_position = follower.global_position
 
 	var direction = global_position - previous_position
 
-	update_walk_animation(direction)
+	if direction.is_zero_approx():
+		# A customer in the queue is waiting for the person ahead.
+		if str(sprite.animation).begins_with("walk_"):
+			var idle_name = str(sprite.animation).replace("walk_", "idle_")
+			if sprite.sprite_frames.has_animation(idle_name):
+				sprite.play(idle_name)
+	else:
+		update_walk_animation(direction)
 
 	if follower.progress_ratio >= 1.0:
 		if current_state == State.BUYING:
@@ -72,9 +83,11 @@ func leave_cafe() -> void:
 	follow_path(leave_path, State.LEAVING)
 
 
-func _exit_tree() -> void:
+# Called on real removal, not when a room is temporarily detached.
+func dispose_follower() -> void:
 	if is_instance_valid(follower):
 		follower.queue_free()
+	follower = null
 		
 func randomize_sprite() -> void:
 	var sprites = visuals.get_children()
@@ -100,8 +113,10 @@ func setup_paths(buy: Path2D, leave: Path2D) -> void:
 
 
 func follow_path(path: Path2D, state: State) -> void:
-	if is_instance_valid(follower):
-		follower.queue_free()
+	if not is_instance_valid(path) or path.curve == null:
+		return
+	dispose_follower()
+	queue_progress_limit = INF
 
 	follower = PathFollow2D.new()
 	follower.loop = false
diff --git a/Managers/scripts/EntityManager.gd b/Managers/scripts/EntityManager.gd
index cf7e0d5..d317d13 100644
--- a/Managers/scripts/EntityManager.gd
+++ b/Managers/scripts/EntityManager.gd
@@ -16,6 +16,7 @@ enum EntityType {PLAYER,CUSTOMER}
 @export var customerScene: PackedScene
 @export var customerSprites:Array[Texture2D]
 @export var max_customers: int = 5
+@export var queue_spacing: float = 120.0
 @onready var spawn_timer: Timer =$Timer
 
 var customers:Array[Customer]
@@ -51,19 +52,22 @@ func spawn_entity(parent: Node,_spawn_position: Vector2, type:EntityType) -> voi
 			customers.append(c)
 			customer_created.emit(c)
 			c.left_cafe.connect(remove_customer.bind(c))
+			_update_queue()
 
 func remove_customer(_customer: Customer) -> void:
 	if not customers.has(_customer):
 		return
 
 	customers.erase(_customer)
+	_customer.dispose_follower()
 	_customer.queue_free()
+	_update_queue()
 
 func generateCustomer():
-	return customer.instantiate()
+	return (customerScene if customerScene != null else customer).instantiate() as Customer
 
 func _on_timer_timeout() -> void:
-	if customers.size() >= max_customers:
+	if not is_instance_valid(entity_container) or customers.size() >= max_customers:
 		return
 
 	spawn_entity(
@@ -74,20 +78,56 @@ func _on_timer_timeout() -> void:
 
 func setup_room(room: Room) -> void:
 	stop_spawning()
-
 	current_room = room
 	entity_container = null
+	customers.clear()
 
 	if room.customer_mode == Room.CustomerMode.NONE:
 		return
 
-	entity_container = Node2D.new()
-	entity_container.name = "Customers"
+	# Reuse the same customer nodes when coming back to this room.
+	entity_container = room.get_node_or_null("Customers")
+	if entity_container == null:
+		entity_container = Node2D.new()
+		entity_container.name = "Customers"
+		room.add_child(entity_container)
 
-	room.add_child(entity_container)
+	for child in entity_container.get_children():
+		if child is Customer and not child.is_queued_for_deletion():
+			customers.append(child)
 
+	_update_queue()
 	start_spawning()
 
+# Only the active room has an active spawn timer. The scene cache owns the
+# inactive Customers nodes and their PathFollow2D nodes.
+func suspend_room() -> void:
+	stop_spawning()
+	customers.clear()
+	entity_container = null
+	current_room = null
+
+func _physics_process(_delta: float) -> void:
+	_update_queue()
+
+func _update_queue() -> void:
+	if not is_instance_valid(current_room) or current_room.customer_mode != Room.CustomerMode.CAFE:
+		return
+	var queue_index = 0
+	for c in customers:
+		if not is_instance_valid(c) or c.is_queued_for_deletion():
+			continue
+		if c.current_state not in [Customer.State.BUYING, Customer.State.WAITING]:
+			continue
+		if not is_instance_valid(c.follower):
+			continue
+		var path = c.follower.get_parent() as Path2D
+		if path == null or path.curve == null:
+			continue
+		var slot = maxf(0.0, path.curve.get_baked_length() - queue_spacing * queue_index)
+		c.queue_progress_limit = slot
+		queue_index += 1
+
 func clear_customers() -> void:
 	stop_spawning()
 
@@ -99,3 +139,4 @@ func clear_customers() -> void:
 func send_customer_away(customer: Customer) -> void:
 	if is_instance_valid(customer):
 		customer.leave_cafe()
+		_update_queue()
diff --git a/Managers/scripts/FurnitureManager.gd b/Managers/scripts/FurnitureManager.gd
index 14e7d9e..65deb0e 100644
--- a/Managers/scripts/FurnitureManager.gd
+++ b/Managers/scripts/FurnitureManager.gd
@@ -39,6 +39,10 @@ func setup(book: FurnitureBook) -> void:
 	furniture_book.item_selected.connect(on_furniture_selected)
 
 
+func suspend_room() -> void:
+	place_selected()
+	furniture_container = null
+
 func register_room(room: Room) -> void:
 	selected_furniture = null
 
@@ -77,7 +81,9 @@ func register_furniture(furniture: Furniture) -> void:
 	if not furniture.hitbox.input_event.is_connected(callback):
 		furniture.hitbox.input_event.connect(callback)
 	
-	furniture.RequestRemoval.connect(removeFurniture.bind(furniture))
+	var removal_callback = removeFurniture.bind(furniture)
+	if not furniture.RequestRemoval.is_connected(removal_callback):
+		furniture.RequestRemoval.connect(removal_callback)
 
 func select_furniture(furniture: Furniture) -> void:
 	if not editing_enabled:
diff --git a/Managers/scripts/OrderManager.gd b/Managers/scripts/OrderManager.gd
index 9d9e7c0..b8e14c0 100644
--- a/Managers/scripts/OrderManager.gd
+++ b/Managers/scripts/OrderManager.gd
@@ -11,16 +11,15 @@ const ORDER_SCENE = preload("res://Entities/Order.tscn")
 
 
 var minigameState:int
-var order_book
-var recipe_book
-var ui_layer
+var order_book: RecipeBook
+var ui_layer: HudOrders
 var pedidos: Array[Order] = []
 
 
 
 func setup(book: RecipeBook,canvas: Control) -> void:
 	order_book = book 
-	ui_layer = canvas
+	ui_layer = canvas as HudOrders
 
 
 
@@ -38,13 +37,23 @@ func createOrder(recipe: Recipe) -> Order:
 	return new_order
 
 func complete_step(order: Order, step: int) -> void:
-	if not pedidos.has(order):
+	if not is_instance_valid(order) or not pedidos.has(order):
+		return
+	if order.current_state != Order.OrderState.PENDING:
+		return
+	var index = order.completed_steps.size()
+	if index >= order.element.steps.size() or order.element.steps[index] != step:
 		return
 
 	order.addStep(step)
+	ui_layer.refresh_order(order)
 	
 func cancel_order(order: Order) -> void:
+	if not is_instance_valid(order) or not pedidos.has(order):
+		return
 	order.current_state = Order.OrderState.CANCELD
+	_remove_order(order)
+
 	
 #func append_order_on_customer(customer: Customer) -> void:
 	#var order = createOrder(
@@ -56,6 +65,8 @@ func cancel_order(order: Order) -> void:
 	
 	#order_created.emit(order)
 func append_order_on_customer(customer: Customer) -> void:
+	if not is_instance_valid(customer) or is_instance_valid(customer.order):
+		return
 	var order = createOrder(ESPRESSO)
 
 	order.customer = customer
@@ -70,8 +81,25 @@ func finish_order(order: Order) -> void:
 	if order.current_state != Order.OrderState.PENDING:
 		return
 
+	if order.completed_steps.size() != order.element.steps.size():
+		return
+
 	order.current_state = Order.OrderState.COMPLETE
+	pedidos.erase(order)
+	ui_layer._setOrders(pedidos)
+	# Receivers still need the customer and price while this signal is emitted.
 	order_finished.emit(order)
+	_release_order(order)
+
+func _remove_order(order: Order) -> void:
+	pedidos.erase(order)
+	ui_layer._setOrders(pedidos)
+	_release_order(order)
+
+func _release_order(order: Order) -> void:
+	if is_instance_valid(order.customer) and order.customer.order == order:
+		order.customer._setOrder(null)
+	order.queue_free()
 
 
 func get_next_pending_order() -> Order:
diff --git a/Managers/scripts/StationManager.gd b/Managers/scripts/StationManager.gd
index 27a257a..8c4a81d 100644
--- a/Managers/scripts/StationManager.gd
+++ b/Managers/scripts/StationManager.gd
@@ -20,6 +20,8 @@ var step_index: int = 0
 var ui_layer: CanvasLayer
 #var station:BaseStation
 var cleanStation:CleanStation
+var active_station: BaseStation
+var station_container: Node2D
 
 
 func setup(canvas: CanvasLayer) -> void:
@@ -37,8 +39,9 @@ func register_station(station: BaseStation) -> void:
 
 	if not station.step_completed.is_connected(complete_step):
 		station.step_completed.connect(complete_step)
-	if not station.minigame_opened.is_connected(_on_station_interaction):
-		station.minigame_opened.connect(_on_station_interaction)
+	var opened_callback = _on_station_interaction.bind(station)
+	if not station.minigame_opened.is_connected(opened_callback):
+		station.minigame_opened.connect(opened_callback)
 	
 	var callback = _minigame_handdler.bind(station)
 	if not station.interacted.is_connected(callback):
@@ -58,9 +61,12 @@ func start_preparation(order: Order) -> void:
 		return
 
 	active_order = order
-	step_index = 0
+	step_index = order.completed_steps.size()
 
-	step_changed.emit(active_order.element.steps[0])
+	if step_index >= order.element.steps.size():
+		active_order = null
+		return
+	step_changed.emit(active_order.element.steps[step_index])
 
 func complete_step(step: int):
 	if active_order == null:
@@ -86,10 +92,12 @@ func complete_step(step: int):
 		step_changed.emit(steps[step_index])
 
 func can_use_station(station: BaseStation) -> bool:
-	if active_order == null:
+	if not is_instance_valid(active_order) or active_order.current_state != Order.OrderState.PENDING:
 		return false
-
-	return active_order.element.steps[step_index] == station.step
+	var steps = active_order.element.steps
+	if step_index >= steps.size():
+		return false
+	return steps[step_index] == station.step
 
 func _minigame_handdler(station: BaseStation) -> void:
 	if minigame_active:
@@ -100,22 +108,45 @@ func _minigame_handdler(station: BaseStation) -> void:
 
 	station._open_minigame()
 
-func _on_station_interaction() -> void:
+func _on_station_interaction(station: BaseStation) -> void:
+	active_station = station
 	minigame_active = true
 	interaction_started.emit()
 
 func reset_minigame() -> void:
+	active_station = null
 	minigame_active = false
 	interaction_finished.emit()
 
 #quem faz place das stations
+func suspend_room() -> void:
+	if is_instance_valid(active_station):
+		active_station.cancel_open_minigame()
+	if minigame_active:
+		reset_minigame()
+	if is_instance_valid(station_container):
+		for child in station_container.get_children():
+			if child is BaseStation:
+				child.can_interact = false
+				child.label.hide()
+	cleanStation = null
+	station_container = null
+	# active_order and step_index are intentionally preserved.
+
 func register_room(room: Room) -> void:
 	if not room.has_node("Markers/Station1"):
 		return
 
+	station_container = room.get_node_or_null("Stations") as Node2D
+	if station_container != null:
+		for child in station_container.get_children():
+			if child is BaseStation:
+				register_station(child)
+		return
+
 	var container = Node2D.new()
 	container.name = "Stations"
-
+	station_container = container
 	room.add_child(container)
 
 	for i in range(station_scenes.size()):
diff --git a/Managers/scripts/sceneManager.gd b/Managers/scripts/sceneManager.gd
index 3acc80a..d2c0319 100644
--- a/Managers/scripts/sceneManager.gd
+++ b/Managers/scripts/sceneManager.gd
@@ -8,6 +8,7 @@ var transitioning: bool = false
 var world: Node2D
 var player: Node2D
 var scene: Room
+var room_cache: Dictionary = {}
 
 @export var initial_room: PackedScene
 
@@ -24,29 +25,48 @@ func change_world(destination: PackedScene) -> void:
 	_load_room.call_deferred(destination)
 
 func _load_room(destination: PackedScene) -> void:
-	scene = destination.instantiate()
-
-	if not scene is Room:
-		scene.free()
+	var key = destination.resource_path
+	if key.is_empty():
+		key = str(destination.get_instance_id())
+
+	var next_room = room_cache.get(key) as Room
+	if not is_instance_valid(next_room):
+		var instance = destination.instantiate()
+		next_room = instance as Room
+		if next_room == null:
+			instance.free()
+			transitioning = false
+			return
+		room_cache[key] = next_room
+
+	if next_room == scene:
 		transitioning = false
 		return
+
+	# Managers close transient interactions before the old room leaves the tree.
 	room_changing.emit()
-	for child in world.get_children():
-		world.remove_child(child)
-		child.queue_free()
+	if is_instance_valid(scene) and scene.get_parent() == world:
+		world.remove_child(scene)
 
+	scene = next_room
 	world.add_child(scene)
 	register_room(scene)
 	update_camera_limits(scene)
-	
-	var spawn = scene.get_node_or_null("Markers/SpawnPoint") as Marker2D
 
+	var spawn = scene.get_node_or_null("Markers/SpawnPoint") as Marker2D
 	if spawn != null:
 		player.global_position = spawn.global_position
-	
+
 	transitioning = false
 	room_changed.emit(scene)
 
+# Detached cached rooms do not have a parent to free them on game exit.
+func _exit_tree() -> void:
+	for cached in room_cache.values():
+		if is_instance_valid(cached) and cached.get_parent() == null:
+			cached.free()
+	room_cache.clear()
+
 func update_camera_limits(room: Node2D) -> void:
 	var camera: Camera2D = player.get_node("Camera2D")
 
@@ -63,7 +83,8 @@ func update_camera_limits(room: Node2D) -> void:
 	camera.reset_smoothing()
 
 func register_room(room: Room) -> void:
-	room.transition_requested.connect(change_world)
+	if not room.transition_requested.is_connected(change_world):
+		room.transition_requested.connect(change_world)
 
 func append_route_to_customer(c: Customer) -> void:
 	if not is_instance_valid(scene):
diff --git a/Stations/scripts/baseStation.gd b/Stations/scripts/baseStation.gd
index a76cae1..874366e 100644
--- a/Stations/scripts/baseStation.gd
+++ b/Stations/scripts/baseStation.gd
@@ -65,6 +65,10 @@ func _update_sprite() -> void:
 func _cancel_minigame():
 	_close_minigame()
 
+func cancel_open_minigame() -> void:
+	if is_instance_valid(_minigame):
+		_minigame.cancel()
+
 func _open_minigame() -> void:
 	if is_instance_valid(_minigame):
 		return
diff --git a/UI/scripts/HudOrders.gd b/UI/scripts/HudOrders.gd
index 264e7e8..405bcde 100644
--- a/UI/scripts/HudOrders.gd
+++ b/UI/scripts/HudOrders.gd
@@ -1,45 +1,59 @@
 class_name HudOrders
 extends Control
 
+@onready var ui_order: VBoxContainer = %Steps
+@onready var ui_steps: ItemList = %ItemList
 
-@onready var ui_order:VBoxContainer =%Steps
-@onready var ui_steps:ItemList =%ItemList
-
-var orders:Array[Order]
-var trackedOrders:Array[Order]
-
-func _ready() -> void:	
-	
-	if not orders.is_empty():
-		show_order(trackedOrders[0])
-
+var orders: Array[Order] = []
+var trackedOrders: Array[Order] = []
+var order_buttons: Dictionary = {}
+var displayed_order: Order
 
 func create_order_buttons() -> void:
+	for old_order in trackedOrders.duplicate():
+		if orders.has(old_order):
+			continue
+		var button = order_buttons.get(old_order) as Button
+		if is_instance_valid(button):
+			button.hide()
+			button.queue_free()
+		order_buttons.erase(old_order)
+		trackedOrders.erase(old_order)
+
 	for order in orders:
-		if trackedOrders.has(order) :
+		if not is_instance_valid(order) or trackedOrders.has(order):
 			continue
-			
 		var button = Button.new()
 		button.text = order.element.recipe_name
 		button.pressed.connect(show_order.bind(order))
 		ui_order.add_child(button)
+		order_buttons[order] = button
 		trackedOrders.append(order)
 
-
 func show_order(order: Order) -> void:
 	ui_steps.clear()
+	displayed_order = null
+	if not is_instance_valid(order) or not orders.has(order):
+		return
 
+	displayed_order = order
 	for i in range(order.element.steps.size()):
 		var step = order.element.steps[i]
 		var step_name = Recipe.Step.find_key(step)
 		var completed = i < order.completed_steps.size()
-
 		var prefix = "✓ " if completed else "○ "
+		ui_steps.add_item(prefix + str(step_name).capitalize())
 
-		ui_steps.add_item(
-			prefix + str(step_name).capitalize()
-		)
+func refresh_order(order: Order) -> void:
+	if displayed_order == order:
+		show_order(order)
 
-func _setOrders(_ord:Array[Order]):
-	orders= _ord
+func _setOrders(new_orders: Array[Order]) -> void:
+	orders.assign(new_orders)
 	create_order_buttons()
+	if is_instance_valid(displayed_order) and orders.has(displayed_order):
+		show_order(displayed_order)
+	elif not orders.is_empty():
+		show_order(orders[0])
+	else:
+		show_order(null)
diff --git a/main.gd b/main.gd
index 19ad1f0..67d1a20 100644
--- a/main.gd
+++ b/main.gd
@@ -63,7 +63,7 @@ func _ready() -> void:
 	scene_manager.room_changed.connect(entity_manager.setup_room)
 	scene_manager.room_changed.connect(station_manager.register_room)
 	order_manager.order_created.connect(station_manager.start_preparation)
-	scene_manager.room_changing.connect(entity_manager.clear_customers)
+	scene_manager.room_changing.connect(_on_room_changing)
 	order_manager.order_finished.connect(_on_order_finished)
 	
 
@@ -92,3 +92,8 @@ func _on_order_finished(order: Order) -> void:
 		station_manager.start_preparation(next_order)
 		
 	
+
+func _on_room_changing() -> void:
+	station_manager.suspend_room()
+	furniture_manager.suspend_room()
+	entity_manager.suspend_room()
PATCH_2
;;
3) cat <<'PATCH_3'
diff --git a/Managers/scripts/OrderManager.gd b/Managers/scripts/OrderManager.gd
index b8e14c0..90a50e4 100644
--- a/Managers/scripts/OrderManager.gd
+++ b/Managers/scripts/OrderManager.gd
@@ -8,6 +8,7 @@ signal order_finished(order: Order)
 
 const ESPRESSO = preload("res://Recipes/Espresso.tres")
 const ORDER_SCENE = preload("res://Entities/Order.tscn")
+@export var debug_espresso_only: bool = false
 
 
 var minigameState:int
@@ -67,7 +68,12 @@ func cancel_order(order: Order) -> void:
 func append_order_on_customer(customer: Customer) -> void:
 	if not is_instance_valid(customer) or is_instance_valid(customer.order):
 		return
-	var order = createOrder(ESPRESSO)
+	var recipe = ESPRESSO as Recipe
+	if not debug_espresso_only:
+		var available = order_book.get_available_recipes()
+		if not available.is_empty():
+			recipe = available.pick_random() as Recipe
+	var order = createOrder(recipe)
 
 	order.customer = customer
 	customer._setOrder(order)
diff --git a/Managers/scripts/StationManager.gd b/Managers/scripts/StationManager.gd
index 8c4a81d..4dbbb25 100644
--- a/Managers/scripts/StationManager.gd
+++ b/Managers/scripts/StationManager.gd
@@ -28,14 +28,14 @@ func setup(canvas: CanvasLayer) -> void:
 	ui_layer = canvas
 
 	for node in get_tree().get_nodes_in_group("stations"):
-		if node is CleanStation:
-			cleanStation = node
 		if node is BaseStation:
 			register_station(node)
 
 
 func register_station(station: BaseStation) -> void:
 	station.ui_layer = ui_layer
+	if station is CleanStation:
+		cleanStation = station
 
 	if not station.step_completed.is_connected(complete_step):
 		station.step_completed.connect(complete_step)
@@ -69,7 +69,12 @@ func start_preparation(order: Order) -> void:
 	step_changed.emit(active_order.element.steps[step_index])
 
 func complete_step(step: int):
-	if active_order == null:
+	# Washing is an independent activity; never advance the active recipe.
+	if step == Recipe.Step.CLEAN:
+		if is_instance_valid(cleanStation):
+			cleanStation.finish_cleaning()
+		return
+	if not is_instance_valid(active_order):
 		return
 		
 	var steps = active_order.element.steps
@@ -92,6 +97,10 @@ func complete_step(step: int):
 		step_changed.emit(steps[step_index])
 
 func can_use_station(station: BaseStation) -> bool:
+	if not station.can_interact:
+		return false
+	if station is CleanStation:
+		return station.number_items_to_clean > 0
 	if not is_instance_valid(active_order) or active_order.current_state != Order.OrderState.PENDING:
 		return false
 	var steps = active_order.element.steps
@@ -106,7 +115,10 @@ func _minigame_handdler(station: BaseStation) -> void:
 	if not can_use_station(station):
 		return
 
-	station._open_minigame()
+	if station is CleanStation:
+		station._open_minigame()
+	else:
+		station._open_minigame(active_order.element, step_index)
 
 func _on_station_interaction(station: BaseStation) -> void:
 	active_station = station
@@ -171,5 +183,6 @@ func register_room(room: Room) -> void:
 
 
 #cleanStationOnly
-func insert_dishes():
-	cleanStation.increase_items_to_clean()
+func insert_dishes() -> void:
+	if is_instance_valid(cleanStation):
+		cleanStation.increase_items_to_clean()
diff --git a/Minigames/FetchMinigame.tscn b/Minigames/FetchMinigame.tscn
new file mode 100644
index 0000000..4bc5e7b
--- /dev/null
+++ b/Minigames/FetchMinigame.tscn
@@ -0,0 +1,29 @@
+[gd_scene format=3]
+
+[ext_resource type="PackedScene" path="res://Minigames/BaseMiniGame.tscn" id="1_base"]
+[ext_resource type="Script" path="res://Minigames/scripts/FetchMG.gd" id="2_script"]
+[ext_resource type="Script" path="res://Recipes/recipe.gd" id="4_recipe"]
+[ext_resource type="SpriteFrames" path="res://images/cozy_cafe_assets/minigames/fetch/animation.tres" id="3_animation"]
+[ext_resource type="Resource" path="res://Recipes/Burrito.tres" id="4_food"]
+[ext_resource type="Resource" path="res://Recipes/Croquete.tres" id="5_food"]
+[ext_resource type="Resource" path="res://Recipes/DuckPastry.tres" id="6_food"]
+[ext_resource type="Resource" path="res://Recipes/GreenSeawead.tres" id="7_food"]
+[ext_resource type="Resource" path="res://Recipes/HotDogs.tres" id="8_food"]
+[ext_resource type="Resource" path="res://Recipes/PastaAlPesto.tres" id="9_food"]
+[ext_resource type="Resource" path="res://Recipes/PestoToasts.tres" id="10_food"]
+[ext_resource type="Resource" path="res://Recipes/RiceSalad.tres" id="11_food"]
+[ext_resource type="Resource" path="res://Recipes/Tacos.tres" id="12_food"]
+[ext_resource type="Resource" path="res://Recipes/TacosBow.tres" id="13_food"]
+[ext_resource type="Resource" path="res://Recipes/Toasts.tres" id="14_food"]
+[ext_resource type="Resource" path="res://Recipes/VanillaIce.tres" id="15_food"]
+[ext_resource type="Resource" path="res://Recipes/VanillaIceCoup.tres" id="16_food"]
+
+[node name="FetchMG" instance=ExtResource("1_base")]
+script = ExtResource("2_script")
+food_list = Array[ExtResource("4_recipe")]([ExtResource("4_food"), ExtResource("5_food"), ExtResource("6_food"), ExtResource("7_food"), ExtResource("8_food"), ExtResource("9_food"), ExtResource("10_food"), ExtResource("11_food"), ExtResource("12_food"), ExtResource("13_food"), ExtResource("14_food"), ExtResource("15_food"), ExtResource("16_food")])
+
+[node name="Label" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer" index="0"]
+text = "Fetch food"
+
+[node name="AnimatedSprite2D" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer" index="1"]
+sprite_frames = ExtResource("3_animation")
diff --git a/Minigames/scripts/AddIngredientMG.gd b/Minigames/scripts/AddIngredientMG.gd
index ce00dfd..1a76e0f 100644
--- a/Minigames/scripts/AddIngredientMG.gd
+++ b/Minigames/scripts/AddIngredientMG.gd
@@ -14,7 +14,7 @@ func _ready() -> void:
 		button = Button.new()
 		button.text = i.recipe_name if i is Recipe else i.ingredient_name
 		button.mouse_entered.connect(_set_image.bind(i))
-		button.pressed.connect(on_click)
+		button.pressed.connect(on_click.bind(i))
 		content.add_child(button)
 		
 	button = Button.new()
@@ -26,8 +26,8 @@ func _ready() -> void:
 func _set_image(ingredient:Resource):
 	show_ingredient_preview(ingredient.image)
 
-func on_click():
-	finish()
+func on_click(ingredient: Resource) -> void:
+	choose_resource(ingredient)
 	
 func on_click_cancel():
 	cancel()
diff --git a/Minigames/scripts/FetchMG.gd b/Minigames/scripts/FetchMG.gd
new file mode 100644
index 0000000..a18e833
--- /dev/null
+++ b/Minigames/scripts/FetchMG.gd
@@ -0,0 +1,31 @@
+class_name FetchMG
+extends BaseMiniGame
+
+@export var food_list: Array[Recipe] = []
+
+func _ready() -> void:
+	if recipe_context == null:
+		label.text = "No recipe selected"
+		return
+
+	var choices: Array[Recipe] = [recipe_context]
+	var alternatives: Array[Recipe] = []
+	for food in food_list:
+		if food != null and food != recipe_context and food.level <= recipe_context.level:
+			alternatives.append(food)
+	alternatives.shuffle()
+	for i in range(mini(2, alternatives.size())):
+		choices.append(alternatives[i])
+	choices.shuffle()
+
+	for food in choices:
+		var button = Button.new()
+		button.text = food.recipe_name
+		button.mouse_entered.connect(show_ingredient_preview.bind(food.image))
+		button.pressed.connect(choose_resource.bind(food))
+		content.add_child(button)
+
+	var exit_button = Button.new()
+	exit_button.text = "Exit"
+	exit_button.pressed.connect(cancel)
+	content.add_child(exit_button)
diff --git a/Minigames/scripts/Topping.gd b/Minigames/scripts/Topping.gd
index 115e53c..d29b3f9 100644
--- a/Minigames/scripts/Topping.gd
+++ b/Minigames/scripts/Topping.gd
@@ -10,7 +10,7 @@ func _ready() -> void:
 		button = Button.new()
 		button.text = i.recipe_name if i is Recipe else i.ingredient_name
 		button.mouse_entered.connect(_set_image.bind(i))
-		button.pressed.connect(on_click)
+		button.pressed.connect(on_click.bind(i))
 		content.add_child(button)
 		
 	button = Button.new()
@@ -22,8 +22,8 @@ func _ready() -> void:
 func _set_image(ingredient:Resource):
 	show_ingredient_preview(ingredient.image)
 
-func on_click():
-	finish()
+func on_click(ingredient: Resource) -> void:
+	choose_resource(ingredient)
 	
 func on_click_cancel():
 	cancel()
diff --git a/Minigames/scripts/baseMiniGame.gd b/Minigames/scripts/baseMiniGame.gd
index 65cb983..b5ac668 100644
--- a/Minigames/scripts/baseMiniGame.gd
+++ b/Minigames/scripts/baseMiniGame.gd
@@ -5,6 +5,24 @@ signal completed
 signal cancelled
 
 var finished: bool = false
+var recipe_context: Recipe
+var expected_ingredient: Resource
+
+func configure_step(recipe: Recipe, step_index: int) -> void:
+	recipe_context = recipe
+	expected_ingredient = recipe.get_step_ingredient(step_index) if recipe != null else null
+
+func choose_resource(item: Resource) -> void:
+	if finished:
+		return
+	if expected_ingredient == null:
+		label.text = "No ingredient configured"
+		return
+	if item == expected_ingredient or (not expected_ingredient.resource_path.is_empty() and item.resource_path == expected_ingredient.resource_path):
+		finish()
+	else:
+		label.text = "Try another item"
+
 @export
 var images:Array[Texture2D]
 
diff --git a/Recipes/Affogato.tres b/Recipes/Affogato.tres
index 21bceb9..ead079b 100644
--- a/Recipes/Affogato.tres
+++ b/Recipes/Affogato.tres
@@ -12,6 +12,9 @@ recipe_name = "Affogato"
 description = "Hummmmm, cafézinho gotoso"
 image = ExtResource("1_xwjm2")
 ingredients = Array[Resource]([ExtResource("2_ilrk1"), ExtResource("3_pdj2m")])
-steps = Array[int]([0, 1, 2, 3, 4, 5, 8])
+steps = Array[int]([0, 1, 2, 3, 4, 6, 8])
+step_ingredients = {
+5: ExtResource("3_pdj2m")
+}
 price = 2
 level = 5
diff --git a/Recipes/Burrito.tres b/Recipes/Burrito.tres
index aa789ab..7c784a3 100644
--- a/Recipes/Burrito.tres
+++ b/Recipes/Burrito.tres
@@ -8,6 +8,6 @@ resource_name = "Espresso"
 script = ExtResource("2_xt0pg")
 recipe_name = "Burrito"
 image = ExtResource("1_6sbfp")
-steps = Array[int]([10])
+steps = Array[int]([10, 8])
 price = 2
 level = 10
diff --git a/Recipes/Cappuccino.tres b/Recipes/Cappuccino.tres
index bf69149..96ab6ec 100644
--- a/Recipes/Cappuccino.tres
+++ b/Recipes/Cappuccino.tres
@@ -13,6 +13,9 @@ recipe_name = "Cappuccino"
 description = "	Espresso, leite vaporizado, espuma de leite"
 image = ExtResource("1_irr3u")
 ingredients = Array[Resource]([ExtResource("2_j50ld"), ExtResource("3_j50ld"), ExtResource("4_vl7d3")])
-steps = Array[int]([0, 1, 2, 3, 4, 5, 8])
+steps = Array[int]([0, 1, 2, 3, 4, 5, 6, 8])
+step_ingredients = {
+6: ExtResource("4_vl7d3")
+}
 price = 4
 level = 3
diff --git a/Recipes/Croquete.tres b/Recipes/Croquete.tres
index f5b1951..3e05448 100644
--- a/Recipes/Croquete.tres
+++ b/Recipes/Croquete.tres
@@ -8,6 +8,6 @@ resource_name = "Espresso"
 script = ExtResource("2_w0cxk")
 recipe_name = "Croquete"
 image = ExtResource("1_ptq6k")
-steps = Array[int]([10])
+steps = Array[int]([10, 8])
 price = 2
 level = 10
diff --git a/Recipes/DuckPastry.tres b/Recipes/DuckPastry.tres
index 7fddca1..32f6b55 100644
--- a/Recipes/DuckPastry.tres
+++ b/Recipes/DuckPastry.tres
@@ -8,6 +8,6 @@ resource_name = "Espresso"
 script = ExtResource("2_ac5yv")
 recipe_name = "Pastry"
 image = ExtResource("1_24snx")
-steps = Array[int]([10])
+steps = Array[int]([10, 8])
 price = 2
 level = 10
diff --git a/Recipes/EspressoTonic.tres b/Recipes/EspressoTonic.tres
index b3f2798..7fb2d39 100644
--- a/Recipes/EspressoTonic.tres
+++ b/Recipes/EspressoTonic.tres
@@ -14,6 +14,11 @@ recipe_name = "Espresso Tonic"
 description = "Espresso, água tónica, gelo, lima"
 image = ExtResource("1_e27dv")
 ingredients = Array[Resource]([ExtResource("2_lbl57"), ExtResource("3_ke270"), ExtResource("4_87slj"), ExtResource("5_ahb1h")])
-steps = Array[int]([0, 1, 2, 3, 4, 7, 7, 7, 8])
+steps = Array[int]([0, 1, 2, 3, 4, 6, 6, 6, 8])
+step_ingredients = {
+5: ExtResource("2_lbl57"),
+6: ExtResource("3_ke270"),
+7: ExtResource("5_ahb1h")
+}
 price = 2
 level = 5
diff --git a/Recipes/GreenSeawead.tres b/Recipes/GreenSeawead.tres
index 7869e33..0ef0908 100644
--- a/Recipes/GreenSeawead.tres
+++ b/Recipes/GreenSeawead.tres
@@ -8,6 +8,6 @@ resource_name = "Espresso"
 script = ExtResource("2_p3w81")
 recipe_name = "Grean Seaweed"
 image = ExtResource("1_8vtem")
-steps = Array[int]([10])
+steps = Array[int]([10, 8])
 price = 2
 level = 10
diff --git a/Recipes/HotChocolate.tres b/Recipes/HotChocolate.tres
index 1d7dda1..f1c635d 100644
--- a/Recipes/HotChocolate.tres
+++ b/Recipes/HotChocolate.tres
@@ -11,9 +11,14 @@
 resource_name = "Espresso"
 script = ExtResource("2_875m2")
 recipe_name = "Hot Chocolate"
-description = "	Leite, cacau, açúcar, chantilly opcional"
+description = "	Leite, cacau, açúcar, chantilly"
 image = ExtResource("1_rhwoa")
 ingredients = Array[Resource]([ExtResource("2_ibg1s"), ExtResource("3_1unho"), ExtResource("4_1hrlu"), ExtResource("5_myydg")])
-steps = Array[int]([5, 7, 7, 7, 8])
+steps = Array[int]([5, 6, 6, 7, 8])
+step_ingredients = {
+1: ExtResource("3_1unho"),
+2: ExtResource("4_1hrlu"),
+3: ExtResource("5_myydg")
+}
 price = 5
 level = 2
diff --git a/Recipes/HotDogs.tres b/Recipes/HotDogs.tres
index 8ba9742..8eb5507 100644
--- a/Recipes/HotDogs.tres
+++ b/Recipes/HotDogs.tres
@@ -8,6 +8,6 @@ resource_name = "Espresso"
 script = ExtResource("2_b1251")
 recipe_name = "Hot Dog"
 image = ExtResource("1_vya2d")
-steps = Array[int]([10])
+steps = Array[int]([10, 8])
 price = 2
 level = 10
diff --git a/Recipes/IcedLatte.tres b/Recipes/IcedLatte.tres
index 22dceb2..82c760e 100644
--- a/Recipes/IcedLatte.tres
+++ b/Recipes/IcedLatte.tres
@@ -13,6 +13,10 @@ recipe_name = "Iced Latte"
 description = "Espresso, leite, gelo"
 image = ExtResource("1_cv24u")
 ingredients = Array[Resource]([ExtResource("2_hp25k"), ExtResource("3_hmaut"), ExtResource("4_8vund")])
-steps = Array[int]([0, 1, 2, 3, 4, 6, 7, 8])
+steps = Array[int]([0, 1, 2, 3, 4, 6, 6, 8])
+step_ingredients = {
+5: ExtResource("3_hmaut"),
+6: ExtResource("4_8vund")
+}
 price = 2
 level = 4
diff --git a/Recipes/Latte.tres b/Recipes/Latte.tres
index 0b5de54..6d1ced0 100644
--- a/Recipes/Latte.tres
+++ b/Recipes/Latte.tres
@@ -13,6 +13,9 @@ recipe_name = "Latte"
 description = "	Espresso, leite vaporizado"
 image = ExtResource("1_m5i81")
 ingredients = Array[Resource]([ExtResource("2_mdsww"), ExtResource("3_iba6s"), ExtResource("4_lsn5y")])
-steps = Array[int]([0, 1, 2, 3, 4, 5, 8])
+steps = Array[int]([0, 1, 2, 3, 4, 5, 6, 8])
+step_ingredients = {
+6: ExtResource("4_lsn5y")
+}
 price = 4
 level = 3
diff --git a/Recipes/Macchiato.tres b/Recipes/Macchiato.tres
index 8763ee9..fd5876e 100644
--- a/Recipes/Macchiato.tres
+++ b/Recipes/Macchiato.tres
@@ -4,12 +4,18 @@
 [ext_resource type="Resource" uid="uid://4satobu8hao4" path="res://Recipes/Ingredients/MilkFoam.tres" id="2_hfw6w"]
 [ext_resource type="Script" uid="uid://ds00rdr1n1pim" path="res://Recipes/recipe.gd" id="2_x64pi"]
 
+[ext_resource type="Texture2D" path="res://images/cozy_cafe_assets/comestiveis/drinks/Macchiato.png" id="3_macchiato"]
+
 [resource]
 resource_name = "Espresso"
 script = ExtResource("2_x64pi")
 recipe_name = "Macchiato"
 description = "	Espresso, espuma de leite"
+image = ExtResource("3_macchiato")
 ingredients = Array[Resource]([ExtResource("1_x64pi"), ExtResource("2_hfw6w")])
-steps = Array[int]([0, 1, 2, 3, 4, 8])
+steps = Array[int]([0, 1, 2, 3, 4, 6, 8])
+step_ingredients = {
+5: ExtResource("2_hfw6w")
+}
 price = 3
 level = 2
diff --git a/Recipes/Mocha.tres b/Recipes/Mocha.tres
index 3fda4e0..357c613 100644
--- a/Recipes/Mocha.tres
+++ b/Recipes/Mocha.tres
@@ -13,6 +13,9 @@ recipe_name = "Mocha"
 description = "	Espresso, leite, chocolate"
 image = ExtResource("1_kcnin")
 ingredients = Array[Resource]([ExtResource("2_uklsg"), ExtResource("3_obg1q"), ExtResource("4_1mupw")])
-steps = Array[int]([0, 1, 2, 3, 4, 6, 7, 8])
+steps = Array[int]([0, 1, 2, 3, 4, 5, 6, 8])
+step_ingredients = {
+6: ExtResource("3_obg1q")
+}
 price = 3
 level = 4
diff --git a/Recipes/PastaAlPesto.tres b/Recipes/PastaAlPesto.tres
index f9a34a5..af0e32b 100644
--- a/Recipes/PastaAlPesto.tres
+++ b/Recipes/PastaAlPesto.tres
@@ -9,6 +9,6 @@ script = ExtResource("2_4kkn7")
 recipe_name = "Pasta al Pesto"
 description = "Hummmmm, cafézinho gotoso"
 image = ExtResource("1_xqvup")
-steps = Array[int]([10])
+steps = Array[int]([10, 8])
 price = 2
 level = 6
diff --git a/Recipes/PestoToasts.tres b/Recipes/PestoToasts.tres
index 33669cd..f58d7c9 100644
--- a/Recipes/PestoToasts.tres
+++ b/Recipes/PestoToasts.tres
@@ -9,6 +9,6 @@ script = ExtResource("2_syq3w")
 recipe_name = "Peso Toast"
 description = "Hummmmm, cafézinho gotoso"
 image = ExtResource("1_vlf52")
-steps = Array[int]([10])
+steps = Array[int]([10, 8])
 price = 3
 level = 6
diff --git a/Recipes/RiceSalad.tres b/Recipes/RiceSalad.tres
index e04932b..e24bb05 100644
--- a/Recipes/RiceSalad.tres
+++ b/Recipes/RiceSalad.tres
@@ -8,6 +8,6 @@ resource_name = "Espresso"
 script = ExtResource("2_1vf5w")
 recipe_name = "Rice Salad"
 image = ExtResource("1_vom3e")
-steps = Array[int]([10])
+steps = Array[int]([10, 8])
 price = 2
 level = 10
diff --git a/Recipes/Tacos.tres b/Recipes/Tacos.tres
index f51424d..0cb9bf1 100644
--- a/Recipes/Tacos.tres
+++ b/Recipes/Tacos.tres
@@ -9,6 +9,6 @@ script = ExtResource("2_sfp5e")
 recipe_name = "Tacos"
 description = "Hummmmm, cafézinho gotoso"
 image = ExtResource("1_as7cb")
-steps = Array[int]([10])
+steps = Array[int]([10, 8])
 price = 2
 level = 6
diff --git a/Recipes/TacosBow.tres b/Recipes/TacosBow.tres
index b1b1610..8b3d909 100644
--- a/Recipes/TacosBow.tres
+++ b/Recipes/TacosBow.tres
@@ -9,6 +9,6 @@ script = ExtResource("2_mbbnc")
 recipe_name = "Taco Bow"
 description = "Hummmmm, cafézinho gotoso"
 image = ExtResource("1_ljqih")
-steps = Array[int]([10])
+steps = Array[int]([10, 8])
 price = 2
 level = 6
diff --git a/Recipes/Toasts.tres b/Recipes/Toasts.tres
index 480303c..52fd4a5 100644
--- a/Recipes/Toasts.tres
+++ b/Recipes/Toasts.tres
@@ -8,6 +8,6 @@ resource_name = "Espresso"
 script = ExtResource("2_gv78n")
 recipe_name = "Toasts"
 image = ExtResource("1_1oti4")
-steps = Array[int]([10])
+steps = Array[int]([10, 8])
 price = 3
 level = 1
diff --git a/Recipes/VanillaIce.tres b/Recipes/VanillaIce.tres
index 93f7e5b..f514719 100644
--- a/Recipes/VanillaIce.tres
+++ b/Recipes/VanillaIce.tres
@@ -11,6 +11,6 @@ recipe_name = "Ice"
 description = "Hummmmm, cafézinho gotoso"
 image = ExtResource("1_xcmhg")
 ingredients = Array[Resource]([ExtResource("2_byqa7")])
-steps = Array[int]([10])
+steps = Array[int]([10, 8])
 price = 2
 level = 4
diff --git a/Recipes/VanillaIceCoup.tres b/Recipes/VanillaIceCoup.tres
index 3b14a04..3590608 100644
--- a/Recipes/VanillaIceCoup.tres
+++ b/Recipes/VanillaIceCoup.tres
@@ -11,6 +11,6 @@ recipe_name = "Ice in a coup"
 description = "Hummmmm, cafézinho gotoso"
 image = ExtResource("1_xvkqa")
 ingredients = Array[Resource]([ExtResource("2_h8bcv")])
-steps = Array[int]([10])
+steps = Array[int]([10, 8])
 price = 2
 level = 4
diff --git a/Recipes/recipe.gd b/Recipes/recipe.gd
index cad1b65..c709338 100644
--- a/Recipes/recipe.gd
+++ b/Recipes/recipe.gd
@@ -21,5 +21,24 @@ enum Step {
 @export var image: Texture2D
 @export var ingredients: Array[Resource]
 @export var steps: Array[int]
+@export var step_ingredients: Dictionary = {}
 @export var price: int = 0
 @export var level:int = 0
+
+func get_step_ingredient(index: int) -> Resource:
+	if index < 0 or index >= steps.size():
+		return null
+	if steps[index] == Step.FETCH:
+		return self
+	return step_ingredients.get(index) as Resource
+
+func get_step_label(index: int) -> String:
+	if index < 0 or index >= steps.size():
+		return ""
+	var result = str(Step.find_key(steps[index])).capitalize()
+	var ingredient = get_step_ingredient(index)
+	if ingredient is Ingredient:
+		result += " — " + ingredient.ingredient_name
+	elif ingredient is Recipe:
+		result += " — " + ingredient.recipe_name
+	return result
diff --git a/Stations/FetchStation.tscn b/Stations/FetchStation.tscn
index 80bcf05..5b17e95 100644
--- a/Stations/FetchStation.tscn
+++ b/Stations/FetchStation.tscn
@@ -4,6 +4,8 @@
 [ext_resource type="Texture2D" uid="uid://gvdchgcdygth" path="res://images/cozy_cafe_assets/interactables/stations/fetch/fetch1.png" id="2_kqkeu"]
 [ext_resource type="Script" uid="uid://qdpjabe7eod4" path="res://Stations/scripts/FetchStation.gd" id="2_lqdb8"]
 
+[ext_resource type="PackedScene" path="res://Minigames/FetchMinigame.tscn" id="3_fetch_mg"]
+
 [sub_resource type="RectangleShape2D" id="RectangleShape2D_b4dd7"]
 size = Vector2(465.00012, 130.00003)
 
@@ -13,6 +15,7 @@ script = ExtResource("2_lqdb8")
 step = 10
 sprites = Array[Texture2D]([ExtResource("2_kqkeu")])
 _station_scale = Vector2(1, 1)
+minigame_scene = ExtResource("3_fetch_mg")
 
 [node name="CollisionShape2D" parent="Hitbox" parent_id_path=PackedInt32Array(93348772) index="0" unique_id=1595759462]
 position = Vector2(0.24999994, 17)
@@ -21,6 +24,9 @@ scale = Vector2(0.9999998, 0.9999998)
 [node name="Sprite" parent="." index="1" unique_id=968411964]
 texture = ExtResource("2_kqkeu")
 
+[node name="Control" parent="." index="2" unique_id=1111296904]
+scale = Vector2(1.2, 1.2)
+
 [node name="RigidBody2D" type="StaticBody2D" parent="." index="3" unique_id=889279670]
 
 [node name="CollisionShape2D" type="CollisionShape2D" parent="RigidBody2D" index="0" unique_id=829879775]
diff --git a/Stations/scripts/CleanStation.gd b/Stations/scripts/CleanStation.gd
index eb13e06..2a0f652 100644
--- a/Stations/scripts/CleanStation.gd
+++ b/Stations/scripts/CleanStation.gd
@@ -1,11 +1,10 @@
 class_name CleanStation
 extends BaseStation
 
-var number_items_to_clean:int = 1
+var number_items_to_clean: int = 0
 
-func _process(delta: float) -> void:
-	if number_items_to_clean >0:
-		can_interact = true
+func increase_items_to_clean() -> void:
+	number_items_to_clean += 1
 
-func increase_items_to_clean():
-	number_items_to_clean +=1
+func finish_cleaning() -> void:
+	number_items_to_clean = 0
diff --git a/Stations/scripts/baseStation.gd b/Stations/scripts/baseStation.gd
index 874366e..ff8a5c4 100644
--- a/Stations/scripts/baseStation.gd
+++ b/Stations/scripts/baseStation.gd
@@ -69,14 +69,19 @@ func cancel_open_minigame() -> void:
 	if is_instance_valid(_minigame):
 		_minigame.cancel()
 
-func _open_minigame() -> void:
+func _open_minigame(recipe: Recipe = null, step_index: int = -1) -> void:
 	if is_instance_valid(_minigame):
 		return
 
 	if minigame_scene == null or ui_layer == null:
 		return
 
-	_minigame = minigame_scene.instantiate() as BaseMiniGame
+	var instance = minigame_scene.instantiate()
+	_minigame = instance as BaseMiniGame
+	if _minigame == null:
+		instance.free()
+		return
+	_minigame.configure_step(recipe, step_index)
 
 	_minigame.completed.connect(_on_minigame_completed,	CONNECT_ONE_SHOT)
 	_minigame.cancelled.connect(_cancel_minigame,CONNECT_ONE_SHOT)
diff --git a/UI/scripts/HudOrders.gd b/UI/scripts/HudOrders.gd
index 405bcde..beb03fc 100644
--- a/UI/scripts/HudOrders.gd
+++ b/UI/scripts/HudOrders.gd
@@ -38,11 +38,10 @@ func show_order(order: Order) -> void:
 
 	displayed_order = order
 	for i in range(order.element.steps.size()):
-		var step = order.element.steps[i]
-		var step_name = Recipe.Step.find_key(step)
+		var step_name = order.element.get_step_label(i)
 		var completed = i < order.completed_steps.size()
 		var prefix = "✓ " if completed else "○ "
-		ui_steps.add_item(prefix + str(step_name).capitalize())
+		ui_steps.add_item(prefix + step_name)
 
 func refresh_order(order: Order) -> void:
 	if displayed_order == order:
diff --git a/UI/scripts/RecipeBook.gd b/UI/scripts/RecipeBook.gd
index 1794557..7609fc8 100644
--- a/UI/scripts/RecipeBook.gd
+++ b/UI/scripts/RecipeBook.gd
@@ -21,13 +21,19 @@ func _ready() -> void:
 
 
 
-func create_recipe_buttons() -> void:
+func get_available_recipes() -> Array[Recipe]:
+	var available: Array[Recipe] = []
 	for recipe in recipes:
-		if recipe.level <= current_level:
-			var button = Button.new()
-			button.text = recipe.recipe_name
-			button.pressed.connect(show_recipe.bind(recipe))
-			recipe_area.add_child(button)
+		if recipe != null and recipe.level <= current_level and not recipe.steps.is_empty():
+			available.append(recipe)
+	return available
+
+func create_recipe_buttons() -> void:
+	for recipe in get_available_recipes():
+		var button = Button.new()
+		button.text = recipe.recipe_name
+		button.pressed.connect(show_recipe.bind(recipe))
+		recipe_area.add_child(button)
 
 
 func show_recipe(recipe: Recipe) -> void:
@@ -38,7 +44,5 @@ func show_recipe(recipe: Recipe) -> void:
 
 	stps.clear()
 
-	for step in recipe.steps:
-		stps.add_item(
-			str(Recipe.Step.find_key(step)).capitalize()
-		)
+	for i in range(recipe.steps.size()):
+		stps.add_item(recipe.get_step_label(i))
diff --git a/main.gd b/main.gd
index 67d1a20..b7e9d3d 100644
--- a/main.gd
+++ b/main.gd
@@ -85,6 +85,7 @@ func _on_customer_created(customer: Customer) -> void:
 
 func _on_order_finished(order: Order) -> void:
 	game_manager.add_money(order.element.price)
+	station_manager.insert_dishes()
 	entity_manager.send_customer_away(order.customer)
 	var next_order = order_manager.get_next_pending_order()
 
PATCH_3
;;
4) cat <<'PATCH_4'
diff --git a/Entities/scripts/Furniture.gd b/Entities/scripts/Furniture.gd
index 20c4bed..6d3b1f4 100644
--- a/Entities/scripts/Furniture.gd
+++ b/Entities/scripts/Furniture.gd
@@ -2,6 +2,7 @@ class_name Furniture
 extends StaticBody2D
 
 signal RequestRemoval
+signal PlacementConfirmed
 
 @export var sprite_ui:Texture2D
 @export var controlVisible:bool
@@ -39,7 +40,7 @@ func move_to(pos: Vector2) -> void:
 	global_position = pos
 
 func scale_item(x:float) -> void:
-	var new_scale = maxf(x - SCALE_STEP, MIN_SCALE)
+	var new_scale = clampf(x, MIN_SCALE, MAX_SCALE)
 	self.scale = Vector2.ONE * new_scale
 
 func flip_horizontally() -> void:
@@ -91,6 +92,7 @@ func _on_placement_pressed() -> void:
 
 func _on_confirmar_placement_pressed() -> void:
 	_hideControl()
+	PlacementConfirmed.emit()
 
 
 func _on_remover_placement_pressed() -> void:
diff --git a/Entities/scripts/Player.gd b/Entities/scripts/Player.gd
index f2598ec..2629511 100644
--- a/Entities/scripts/Player.gd
+++ b/Entities/scripts/Player.gd
@@ -8,7 +8,6 @@ enum Direction { UP, DOWN,  LEFT, RIGHT }
 @export var speed: float = 300.0
 
 @onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
-@onready var audioPlayer:AudioStreamPlayer2D
 
 var interaction_active: bool = false
 var current_state: State = State.IDLE
diff --git a/Managers/scripts/FurnitureManager.gd b/Managers/scripts/FurnitureManager.gd
index 65deb0e..e922e19 100644
--- a/Managers/scripts/FurnitureManager.gd
+++ b/Managers/scripts/FurnitureManager.gd
@@ -11,21 +11,26 @@ var furniture_book: FurnitureBook
 var furniture_container: Node2D # local na cena principal onde ancoramos as furnitures
 var selected_furniture: Furniture
 var editing_enabled: bool = false
+var new_preview: bool = false
 
 
 # Lifecycle methods
 #move o item pelo mapa para o placement
 func _process(_delta: float) -> void:
-	if is_instance_valid(selected_furniture):
-		selected_furniture.move_to(selected_furniture.get_global_mouse_position())
+	if not editing_enabled or not new_preview or not is_instance_valid(selected_furniture):
+		return
+	if get_viewport().gui_get_hovered_control() != null:
+		return
+	selected_furniture.move_to(selected_furniture.get_global_mouse_position())
 
 func _unhandled_input(event: InputEvent) -> void:
-	if not is_instance_valid(selected_furniture):
+	if not editing_enabled or not is_instance_valid(selected_furniture):
 		return
 
 	if event is InputEventMouseButton and event.pressed:
 		match event.button_index:
 			MOUSE_BUTTON_LEFT:
+				selected_furniture.move_to(selected_furniture.get_global_mouse_position())
 				place_selected()
 				get_viewport().set_input_as_handled()
 
@@ -40,7 +45,7 @@ func setup(book: FurnitureBook) -> void:
 
 
 func suspend_room() -> void:
-	place_selected()
+	_end_selection()
 	furniture_container = null
 
 func register_room(room: Room) -> void:
@@ -56,14 +61,23 @@ func register_room(room: Room) -> void:
 			register_furniture(child)
 
 func on_furniture_selected(img: Texture2D) -> void:
-	if not is_instance_valid(furniture_container):
+	if not editing_enabled or not is_instance_valid(furniture_container):
 		return
-	
+
+	# Catalog clicks replace only an unplaced preview, not existing decor.
+	if is_instance_valid(selected_furniture) and not new_preview:
+		place_selected()
 	if not is_instance_valid(selected_furniture):
-		selected_furniture = FURNITURE_SCENE.instantiate() as Furniture #instancia
-		furniture_container.add_child(selected_furniture)# adiciona na node host
-		register_furniture(selected_furniture)#
-	selected_furniture.set_sprite(img) #define a imagem
+		selected_furniture = FURNITURE_SCENE.instantiate() as Furniture
+		furniture_container.add_child(selected_furniture)
+		register_furniture(selected_furniture)
+		new_preview = true
+		selected_furniture.modulate.a = 0.5
+		selected_furniture.collisionShapeHurbox.set_deferred("disabled", true)
+		selected_furniture.hitbox.input_pickable = false
+		selected_furniture.move_to(selected_furniture.get_global_mouse_position())
+
+	selected_furniture.set_sprite(img)
 
 func rotate_selected() -> void:
 	if is_instance_valid(selected_furniture):
@@ -85,36 +99,65 @@ func register_furniture(furniture: Furniture) -> void:
 	if not furniture.RequestRemoval.is_connected(removal_callback):
 		furniture.RequestRemoval.connect(removal_callback)
 
+	var placement_callback = _on_placement_confirmed.bind(furniture)
+	if not furniture.PlacementConfirmed.is_connected(placement_callback):
+		furniture.PlacementConfirmed.connect(placement_callback)
+
 func select_furniture(furniture: Furniture) -> void:
 	if not editing_enabled:
 		return
 	selected_furniture = furniture
+	new_preview = false
 	selected_furniture.modulate.a = 0.5
+	selected_furniture.control.show()
 
 func remove_selected() -> void:
 	if is_instance_valid(selected_furniture):
-		selected_furniture.queue_free()
-		selected_furniture = null
+		removeFurniture(selected_furniture)
 
 func place_selected() -> void:
-	if is_instance_valid(selected_furniture):
-		selected_furniture.modulate.a = 1.0
+	if not is_instance_valid(selected_furniture):
+		return
+	selected_furniture.modulate.a = 1.0
+	selected_furniture.control.hide()
+	if new_preview:
+		selected_furniture.collisionShapeHurbox.set_deferred("disabled", false)
+		selected_furniture.hitbox.input_pickable = true
+	selected_furniture = null
+	new_preview = false
+
+func _end_selection() -> void:
+	if new_preview and is_instance_valid(selected_furniture):
+		selected_furniture.queue_free()
 		selected_furniture = null
+		new_preview = false
+	else:
+		place_selected()
 
 func set_editing_enabled(enabled: bool) -> void:
+	if not enabled:
+		_end_selection()
 	editing_enabled = enabled
-	
-func removeFurniture(furniture: Furniture) ->void:
+
+func removeFurniture(furniture: Furniture) -> void:
+	if not editing_enabled or not is_instance_valid(furniture):
+		return
+	if selected_furniture == furniture:
+		selected_furniture = null
+		new_preview = false
 	furniture.queue_free()
 
+func _on_placement_confirmed(furniture: Furniture) -> void:
+	if editing_enabled and selected_furniture == furniture:
+		place_selected()
+
 func _on_furniture_clicked(	_viewport: Node,event: InputEvent,	_shape_idx: int,	furniture: Furniture) -> void:
-	if is_instance_valid(selected_furniture):
+	if not editing_enabled or is_instance_valid(selected_furniture):
 		return
 
 	if event is InputEventMouseButton and event.pressed:
 		match event.button_index:
 			MOUSE_BUTTON_LEFT:
-				furniture.control.show()
 				select_furniture(furniture)
 
 			MOUSE_BUTTON_RIGHT:
diff --git a/Managers/scripts/GameManager.gd b/Managers/scripts/GameManager.gd
index f37cad4..e839971 100644
--- a/Managers/scripts/GameManager.gd
+++ b/Managers/scripts/GameManager.gd
@@ -44,8 +44,6 @@ func setup(ui_layer: CanvasLayer) -> void:
 	ui_layer.add_child(audioManager)
 	audioManager.hide()
 	
-func _setAudioListener(p:Player):
-	audioManager._setAudio(p)
 
 func _unhandled_input(event: InputEvent) -> void:
 	if event.is_action_pressed("order"):	
diff --git a/Stations/scripts/GrindStation.gd b/Stations/scripts/GrindStation.gd
deleted file mode 100644
index fe5fdaf..0000000
--- a/Stations/scripts/GrindStation.gd
+++ /dev/null
@@ -1,2 +0,0 @@
-class_name GrindStation
-extends BaseStation
diff --git a/Stations/scripts/grindStation.gd b/Stations/scripts/grindStation.gd
index cb42e2b..fe5fdaf 100644
--- a/Stations/scripts/grindStation.gd
+++ b/Stations/scripts/grindStation.gd
@@ -1 +1,2 @@
+class_name GrindStation
 extends BaseStation
PATCH_4
;;
esac
}

case "$MODE" in
 --assets-preview|--assets-apply|--assets-reverse|--doctor)
  python3 - "$MODE" "$ROOT" "$GIT_DIR" <<'ASSET_PY'
from pathlib import Path
import hashlib, json, os, re, shutil, stat, sys, tempfile

mode, root_s, git_dir_s = sys.argv[1:]
root = Path(root_s).resolve()
backup = Path(git_dir_s) / "cafe_fix_2b1a68a_assets"
manifest_path = backup / "manifest.json"
pattern = re.compile(rb'path="res://([^"\r\n]+)"')
base = "images/cozy_cafe_assets/"
mapping = {
    "stations/": "interactables/stations/",
    "utensils/": "interactables/utensils/",
    "food/": "comestiveis/food/",
    "drinks/": "comestiveis/drinks/",
    "ingredients/": "comestiveis/food/ingredients/",
    "furniture/": "cenario/furniture/",
    "park/": "cenario/park/",
    "signs/": "cenario/caffee/signs/",
    "facade/": "cenario/caffee/facade/",
    "decor/": "cenario/decor/",
    "books/": "cenario/decor/",
    "player/": "characters/player/",
    **{f"customer_{i:02d}/": f"characters/customer_{i:02d}/" for i in range(1, 5)},
}
def digest(b):
    return hashlib.sha256(b).hexdigest()
def safe_path(relative):
    p = root / relative
    if not p.resolve().is_relative_to(root) or p.is_symlink():
        raise ValueError(f"Fora da pasta do projeto ou symlink: {relative}")
    return p
def atomic_write(p, data):
    fd, temp = tempfile.mkstemp(prefix=".cafe_fix_", dir=p.parent)
    try:
        with os.fdopen(fd, "wb") as stream:
            stream.write(data)
        os.chmod(temp, stat.S_IMODE(p.stat().st_mode))
        os.replace(temp, p)
    finally:
        if os.path.exists(temp):
            os.unlink(temp)
def text_files():
    for path, dirs, names in os.walk(root, followlinks=False):
        dirs[:] = [d for d in dirs if d not in (".git", ".godot", ".import", "android") and not (Path(path)/d).is_symlink()]
        for name in sorted(names):
            p = Path(path) / name
            if p.suffix in (".tscn", ".tres") and not p.is_symlink():
                yield p
def target_for(old):
    if not old.startswith(base):
        return None
    tail = old[len(base):]
    for src, dst in mapping.items():
        if tail.startswith(src):
            candidate = base + dst + tail[len(src):]
            if safe_path(candidate).is_file():
                return candidate
    return None

if mode == "--assets-reverse":
    if not manifest_path.is_file():
        print("Não há backup de referências deste patch.")
        sys.exit(0)
    manifest = json.loads(manifest_path.read_text())
    for record in manifest:
        p = safe_path(record["path"])
        orig = backup/"original"/record["path"]
        if not p.is_file() or digest(p.read_bytes()) != record["after"] or not orig.is_file() or digest(orig.read_bytes()) != record["before"]:
            sys.exit("STOP: recurso alterado depois da correção ou backup danificado: "+record["path"]+". Nada foi reposto.")
    for record in manifest:
        atomic_write(safe_path(record["path"]), (backup/"original"/record["path"]).read_bytes())
    # Keep the actual backup for review, move directory to a new name.
    import time
    archive = backup.with_name(backup.name+"-reverted-"+str(time.time_ns()))
    backup.rename(archive)
    print(f"OK: {len(manifest)} ficheiros repostos. Backup preservado em {archive}")
    sys.exit(0)

planned = []
unresolved = {}
total_paths = 0
missing_before = 0
for p in sorted(text_files()):
    raw = p.read_bytes()
    changes = {}
    not_found = set()
    for match in pattern.finditer(raw):
        try:
            old = match.group(1).decode("utf-8")
        except UnicodeDecodeError:
            continue
        total_paths += 1
        if safe_path(old).is_file():
            continue
        if old in changes or old in not_found:
            continue
        missing_before += 1
        new = target_for(old)
        if new:
            changes[old] = new
        else:
            not_found.add(old)
    if changes:
        def replacement(m):
            old = m.group(1).decode("utf-8")
            new = changes.get(old)
            return m.group(0) if new is None else b'path="res://' + new.encode("utf-8") + b'"'
        new_raw = pattern.sub(replacement, raw)
        planned.append((p, raw, new_raw, changes))
    if not_found:
        unresolved[str(p.relative_to(root))] = sorted(not_found)

count = sum(len(x[3]) for x in planned)
print(f"Referências analisadas: {total_paths}")
print(f"Caminhos inexistentes (contagem por ficheiro): {missing_before}")
print(f"Correções com destino confirmado: {count} em {len(planned)} ficheiros")
for p, _, _, changes in planned:
    old, new = next(iter(changes.items()))
    print(f"  {p.relative_to(root)}: {len(changes)} | {old.removeprefix(base)} -> {new.removeprefix(base)}")
print(f"Sem destino confirmado: {sum(map(len, unresolved.values()))}")
for p, paths in unresolved.items():
    print(f"  {p}: {len(paths)} | exemplo: res://{paths[0]}")

if mode == "--doctor":
    print("O diagnóstico é textual: não valida UID cache, importações ou GDScript.")
    sys.exit(1 if missing_before else 0)
if mode == "--assets-preview":
    print("Simulação: nenhum ficheiro alterado.")
    sys.exit(0)
if not planned:
    print("Nenhuma referência a corrigir automaticamente.")
    sys.exit(0)
if backup.exists():
    sys.exit("STOP: já existe um backup de correção. Revê-o ou usa --assets-reverse antes de repetir: "+str(backup))
# All destinations validated above. Backup every original before making any change.
backup.mkdir()
records = []
for p, old, new, _ in planned:
    rel = str(p.relative_to(root))
    saved = backup/"original"/rel
    saved.parent.mkdir(parents=True, exist_ok=True)
    saved.write_bytes(old)
    records.append({"path": rel, "before": digest(old), "after": digest(new)})
manifest_path.write_text(json.dumps(records, indent=2, ensure_ascii=False))
# Check for changes since scan; don't overwrite unsaved editor work.
for p, old, _, _ in planned:
    if p.read_bytes() != old:
        shutil.rmtree(backup)
        sys.exit("STOP: ficheiro mudou durante o diagnóstico: "+str(p))
done = []
try:
    for p, old, new, _ in planned:
        if p.read_bytes() != old:
            raise RuntimeError(f"Ficheiro mudou durante a aplicação: {p}")
        atomic_write(p, new)
        done.append((p, old, new))
except Exception:
    for p, old, new in reversed(done):
        if p.read_bytes() == new:
            atomic_write(p, old)
    print("Aplicação interrompida. Confere o backup em", backup, file=sys.stderr)
    raise
print(f"OK: {count} caminhos atualizados. Backup em {backup}")
print("Nenhuma imagem, faixa de áudio, UID ou definição de frames alterada.")
ASSET_PY
  ;;

 --smoke)
  GODOT=${GODOT_BIN:-}
  if [ -z "$GODOT" ]; then GODOT=$(command -v godot4 || command -v godot || true); fi
  [ -n "$GODOT" ] || { echo "Godot não encontrado. Define GODOT_BIN=/caminho/para/godot"; exit 1; }
  log=$(mktemp)
  trap 'rm -f "$log"' EXIT
  echo "Importação headless..."
  "$GODOT" --headless --path "$ROOT" --editor --import --quit 2>&1 | tee "$log"
  if grep -Eq 'SCRIPT ERROR|Parse Error|ERROR:' "$log"; then echo "Foram encontrados erros na importação."; exit 1; fi
  echo "Teste de arranque..."
  "$GODOT" --headless --path "$ROOT" --quit-after 120 2>&1 | tee "$log"
  if grep -Eq 'SCRIPT ERROR|Parse Error|ERROR:' "$log"; then echo "Foram encontrados erros durante o arranque."; exit 1; fi
  echo "Arranque sem erros registados; ainda é necessário testar as interações manualmente."
  ;;
 --show) patch_data ;;
 --stat) patch_data | git apply --stat ;;
 --check)
  patch_data | git apply --check -
  echo "OK: etapa $STAGE aplicável. Nenhum ficheiro alterado."
  ;;
 --apply)
  patch_data | git apply --check -
  patch_data | git apply -
  echo "OK: etapa $STAGE aplicada ao working tree. Revê git diff; não houve commit nem push."
  ;;
 --reverse)
  if [ -d "$GIT_DIR/cafe_fix_2b1a68a_assets" ]; then
    echo "STOP: reverte primeiro os caminhos usando --assets-reverse." >&2; exit 1
  fi
  patch_data | git apply -R --check -
  patch_data | git apply -R -
  echo "OK: etapa $STAGE revertida."
  ;;
esac
