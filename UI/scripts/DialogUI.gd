class_name DialogueUI
extends Control

signal advance_requested

@onready var portrait: TextureRect = %Portrait
@onready var character_name: Label = %CharacterName
@onready var dialogue_text: Label = %DialogueText
@onready var continue_button: Button = %ContinueButton


func _ready() -> void:
	continue_button.pressed.connect(_on_continue_pressed)
	hide()


func show_line(dialogue: Dialogue, index: int) -> void:
	portrait.texture = dialogue.portrait
	portrait.visible = dialogue.portrait != null

	character_name.text = dialogue.character_name
	dialogue_text.text = dialogue.lines[index]

	show()


func _on_continue_pressed() -> void:
	advance_requested.emit()
