#Modo de jogo, pausa, início e fim do dia	Detalhes de cada pedido ou móvel
class_name GameManager
extends Node

signal decorating_changed(enabled: bool)
signal state_changed(state: GameState)
signal progression_changed(level: int, xp: int, required_xp: int)
signal level_changed(level: int)
signal money_changed(amount: int)

const RECIPE_BOOK = preload("res://UI/Recipe.tscn")
const FURNITURE_BOOK = preload("res://UI/Furniture.tscn")
const ORDER_UI = preload("res://UI/Order.tscn")
const RADIO = preload("res://UI/Radio.tscn")
const GAMEHUD = preload("res://UI/BaseHud.tscn")
const RESEARCH_UI = preload("res://UI/ResearchUI.tscn")
const GARDENER_HINT = preload("res://Dialog/GardenerDoorHint.tres")


enum GameState {
	PLAYING,
	MINIGAME,
	DECORATING,
	MENU,
	DIALOGUE,
	RESEARCH
}

var recipe_book: RecipeBook
var furniture_book: FurnitureBook
var order_ui:HudOrders
var audioManager:RadioUI
var gameHud:BaseHud
var active_menu: Control
var research_ui: ResearchUI

var current_state: GameState = GameState.PLAYING
var money: int = 0
var level: int = 1
var xp: int = 0

#instancia todos os menus
func setup(ui_layer: CanvasLayer) -> void:
	recipe_book = RECIPE_BOOK.instantiate()
	ui_layer.add_child(recipe_book)
	recipe_book.hide()
	level_changed.connect(recipe_book.set_level)
	
	furniture_book = FURNITURE_BOOK.instantiate()
	ui_layer.add_child(furniture_book)
	furniture_book.hide()
	
	order_ui = ORDER_UI.instantiate()
	ui_layer.add_child(order_ui)
	order_ui.hide()
	
	audioManager = RADIO.instantiate()
	ui_layer.add_child(audioManager)
	audioManager.hide()
	
	gameHud = GAMEHUD.instantiate()
	ui_layer.add_child(gameHud)
	gameHud.update_progression(level, xp, get_required_xp())
	gameHud.set_money(money)
	money_changed.connect(gameHud.set_money)
	progression_changed.connect(gameHud.update_progression)
	research_ui = RESEARCH_UI.instantiate() as ResearchUI
	ui_layer.add_child(research_ui)
	
	research_ui = RESEARCH_UI.instantiate()
	ui_layer.add_child(research_ui)
	research_ui.hide()

# GameManager owns the global interaction mode; Main distributes it.
func set_game_state(new_state: GameState) -> void:
	if current_state == new_state:
		return
	var was_decorating := current_state == GameState.DECORATING
	current_state = new_state
	var decorating := current_state == GameState.DECORATING

	if current_state != GameState.MENU and is_instance_valid(active_menu):
		active_menu.hide()
		active_menu = null
	if is_instance_valid(furniture_book):
		furniture_book.visible = decorating
	if is_instance_valid(order_ui) and current_state not in [GameState.PLAYING, GameState.MINIGAME]:
		order_ui.hide()

	if was_decorating != decorating:
		decorating_changed.emit(decorating)
	state_changed.emit(current_state)


func _toggle_menu(menu: Control) -> void:
	if current_state not in [GameState.PLAYING, GameState.MENU]:
		return
	if active_menu == menu and current_state == GameState.MENU:
		set_game_state(GameState.PLAYING)
		return
	if is_instance_valid(active_menu):
		active_menu.hide()
	active_menu = menu
	menu.show()
	set_game_state(GameState.MENU)


# Global keyboard shortcuts must also work while a catalog ItemList has focus.
# Text entry keeps priority. Mouse clicks remain under GUI input handling.
func _input(event: InputEvent) -> void:
	if not is_instance_valid(furniture_book) or not event is InputEventKey or event.is_echo():
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused is LineEdit and (focused as LineEdit).editable:
		return
	if focused is TextEdit and (focused as TextEdit).editable:
		return

	# Orders are a non-modal overlay and may be inspected during preparation.
	if event.is_action_pressed("order"):
		if current_state in [GameState.PLAYING, GameState.MINIGAME]:
			order_ui.visible = not order_ui.visible
		get_viewport().set_input_as_handled()
		return

	if current_state in [GameState.MINIGAME, GameState.DIALOGUE, GameState.RESEARCH]:
		return

	if event.is_action_pressed("furniture"):
		if current_state == GameState.PLAYING:
			set_game_state(GameState.DECORATING)
		elif current_state == GameState.DECORATING:
			set_game_state(GameState.PLAYING)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("recipe"):
		_toggle_menu(recipe_book)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("music"):
		_toggle_menu(audioManager)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and current_state == GameState.MENU:
		set_game_state(GameState.PLAYING)
		get_viewport().set_input_as_handled()


func try_spend_money(amount: int) -> bool:
	if amount < 0 or money < amount:
		return false

	money -= amount
	money_changed.emit(money)
	return true

func get_required_xp() -> int:
	return 3 + (level - 1) * 2


func add_xp(amount: int) -> void:
	xp += amount

	while xp >= get_required_xp():
		xp -= get_required_xp()
		level += 1
		level_changed.emit(level)
		Globals.level = level
		

	progression_changed.emit(level, xp, get_required_xp())


func add_money(amount: int) -> void:
	money += amount
	money_changed.emit(money)
	Globals.money = money


func get_save_data() -> Dictionary:
	return {
		"money": money,
		"level": level,
		"xp": xp
	}


func restore_save_data(data: Dictionary) -> void:
	money = data.get("money", 0)
	level = data.get("level", 1)
	xp = data.get("xp", 0)
	
	Globals.level = level
	Globals.money = money
	

	money_changed.emit(money)
	level_changed.emit(level)

	progression_changed.emit(
		level, xp, get_required_xp()
	)
