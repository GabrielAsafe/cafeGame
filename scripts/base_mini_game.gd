extends Control

@export var text: String = ""
@export var texture: Texture2D

@onready var label = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/Label

@onready var textureRect = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/TextureRect


func setLabel():
	label.text = text
	
func setTexture(img: Texture2D):
	textureRect.texture = img
