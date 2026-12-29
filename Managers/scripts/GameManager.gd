#Modo de jogo, pausa, início e fim do dia	Detalhes de cada pedido ou móvel
class_name GameManager
extends Node

signal decorating_changed(enabled: bool)

const RECIPE_BOOK = preload("res://UI/Recipe.tscn")
const FURNITURE_BOOK = preload("res://UI/Furniture.tscn")
const ORDER_UI = preload("res://UI/Order.tscn")
const AUDIO_UI = preload("res://UI/Radio.tscn")


enum GameState {
	PLAYING,
	MINIGAME,
	DECORATING,
	MENU
}

var recipe_book: Control
var furniture_book: Control
var order_ui:Control
var audioManager:Control
var current_state: GameState = GameState.PLAYING
var money: int = 0



#instancia todos os menus
func setup(ui_layer: CanvasLayer) -> void:
	recipe_book = RECIPE_BOOK.instantiate()
	ui_layer.add_child(recipe_book)
	recipe_book.hide()
	
	furniture_book = FURNITURE_BOOK.instantiate()
	ui_layer.add_child(furniture_book)
	furniture_book.hide()
	
	order_ui = ORDER_UI.instantiate()
	ui_layer.add_child(order_ui)
	order_ui.hide()
	
	audioManager = AUDIO_UI.instantiate()
	ui_layer.add_child(audioManager)
	audioManager.hide()
	
func _setAudioListener(p:Player):
	audioManager._setAudio(p)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("order"):	
		order_ui.visible = not order_ui.visible
	if event.is_action_pressed("music"):	
		audioManager.visible = not audioManager.visible	
	#if event.is_action_pressed("inventary"):
		#print("inventary")
	#if event.is_action_pressed("client"):
		#print("client")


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



func add_money(amount: int) -> void:
	money += amount
