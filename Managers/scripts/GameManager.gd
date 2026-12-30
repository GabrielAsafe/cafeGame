#Modo de jogo, pausa, início e fim do dia	Detalhes de cada pedido ou móvel
class_name GameManager
extends Node

signal decorating_changed(enabled: bool)
signal progression_changed(level: int, xp: int, required_xp: int)
signal level_changed(level: int)
signal money_changed(amount: int)

const RECIPE_BOOK = preload("res://UI/Recipe.tscn")
const FURNITURE_BOOK = preload("res://UI/Furniture.tscn")
const ORDER_UI = preload("res://UI/Order.tscn")
const AUDIO_UI = preload("res://UI/Radio.tscn")
const GAMEHUD = preload("res://UI/BaseHud.tscn")

enum GameState {
	PLAYING,
	MINIGAME,
	DECORATING,
	MENU
}

var recipe_book: RecipeBook
var furniture_book: FurnitureBook
var order_ui:HudOrders
var audioManager:RadioUI
var gameHud:BaseHud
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
	
	audioManager = AUDIO_UI.instantiate()
	ui_layer.add_child(audioManager)
	audioManager.hide()
	
	gameHud = GAMEHUD.instantiate()
	ui_layer.add_child(gameHud)
	gameHud.update_progression(level, xp, get_required_xp())
	gameHud.set_money(money)
	
	

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("order"):	
		order_ui.visible = not order_ui.visible
	if event.is_action_pressed("music"):	
		audioManager.visible = not audioManager.visible	

	if event.is_action_pressed("furniture"):
		if is_instance_valid(furniture_book):
			furniture_book.visible = not furniture_book.visible
			
			if furniture_book.visible:
				current_state = GameState.DECORATING
			else:
				current_state = GameState.PLAYING
				
			decorating_changed.emit(current_state == GameState.DECORATING)
			

	if event.is_action_pressed("recipe"):
		if is_instance_valid(recipe_book):
			recipe_book.visible = not recipe_book.visible

func try_spend_money(amount: int) -> bool:
	if amount < 0 or money < amount:
		return false

	money -= amount
	money_changed.emit(money)
	money_changed.connect(gameHud.set_money)
	progression_changed.connect(gameHud.update_progression)

	return true

func get_required_xp() -> int:
	return 3 + (level - 1) * 2


func add_xp(amount: int) -> void:
	xp += amount

	while xp >= get_required_xp():
		xp -= get_required_xp()
		level += 1
		level_changed.emit(level)

	progression_changed.emit(level, xp, get_required_xp())


func add_money(amount: int) -> void:
	money += amount
	money_changed.emit(money)
