extends Node

signal changed
var game: GameManager
var clock: TimeManager
var entities: EntityManager
var orders: OrderManager
var accepting := true
var arrivals := 0
var served := 0
var sales := 0
var washed := 0
var status := Button.new()
var summary := ConfirmationDialog.new()
var dismissed := false

func setup(canvas: CanvasLayer, manager: GameManager, time: TimeManager, people: EntityManager, book: OrderManager) -> void:
	game = manager
	clock = time
	entities = people
	orders = book
	entities.shift = self
	entities.story_customer_departed.connect(_refresh)
	canvas.add_child(status)
	status.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	status.position += Vector2(16, -58)
	status.focus_mode = Control.FOCUS_NONE
	status.pressed.connect(_toggle)
	canvas.add_child(summary)
	summary.title = "Mel's Cozy Café"
	summary.ok_button_text = "Next morning"
	summary.cancel_button_text = "Stay up"
	summary.confirmed.connect(_morning)
	summary.canceled.connect(_stay)
	clock.period_changed.connect(_period)
	clock.time_changed.connect(_time)
	game.state_changed.connect(_refresh)
	_refresh()

func can_arrive() -> bool:
	return accepting and arrivals < 9 and clock.hour < 18 and game.current_state in [GameManager.GameState.PLAYING, GameManager.GameState.MINIGAME]

func _period(value: TimeManager.Period) -> void:
	if value == TimeManager.Period.EVENING:
		accepting = false
		changed.emit()
	_refresh()

func _time(_hour: int, _minute: int) -> void:
	_refresh()

func _refresh(_state: int = -1) -> void:
	status.visible = game.current_state == GameManager.GameState.PLAYING and is_instance_valid(entities.current_room) and entities.current_room.customer_mode == Room.CustomerMode.CAFE
	status.text = "[B] Close café" if accepting else "[B] Open café"
	if clock.hour >= 18:
		status.text = "[N] End day" if not _busy() else "Closed · Guests inside"
	elif arrivals >= 9:
		status.text = "Service finished"
	if clock.hour >= 24 and not dismissed:
		_end.call_deferred()

func _busy() -> bool:
	return entities.customers.any(func(c: Customer): return is_instance_valid(c) and c.current_state != Customer.State.LEAVING) or orders.get_next_pending_order() != null

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	if not event.pressed or event.is_echo() or not status.visible:
		return
	if event.keycode == (KEY_N if clock.hour >= 18 else KEY_B):
		get_viewport().set_input_as_handled()
		_toggle()

func _toggle() -> void:
	if not status.visible:
		return
	if clock.hour >= 18:
		_end()
	elif arrivals < 9:
		accepting = not accepting
		_refresh()
		changed.emit()

func _end() -> void:
	if not status.visible or _busy() or summary.visible:
		return
	game.set_game_state(GameManager.GameState.END_OF_DAY)
	summary.dialog_text = "Day %d\nCustomers served: %d\nSales: %d\nDishes washed: %d\nTotal earned: %d" % [clock.day, served, sales, washed, sales + washed]
	summary.popup_centered(Vector2i(360, 240))
	summary.get_ok_button().grab_focus()

func _stay() -> void:
	dismissed = true
	game.set_game_state(GameManager.GameState.PLAYING)

func _morning() -> void:
	restore({})
	dismissed = false
	accepting = true
	clock.next_morning()
	entities.start_spawning()
	game.set_game_state(GameManager.GameState.PLAYING)

func record_sale(price: int) -> void:
	served += 1
	sales += price
	game.add_money(price)
	_refresh.call_deferred()

func reward_cleaning(count: int) -> void:
	washed += count
	game.add_money(count)

func snapshot() -> Dictionary:
	return {"open": accepting, "arrivals": arrivals, "served": served, "sales": sales, "washed": washed}

func restore(data: Dictionary) -> void:
	accepting = data.get("open", true) and clock.hour < 18
	arrivals = int(data.get("arrivals", 0))
	served = int(data.get("served", 0))
	sales = int(data.get("sales", 0))
	washed = int(data.get("washed", 0))
