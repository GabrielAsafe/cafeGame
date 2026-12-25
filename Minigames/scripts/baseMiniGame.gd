class_name BaseMiniGame
extends Control

signal completed

@onready var sprite: TextureRect = %TextureRect


func setTextureRect(in_texture: Texture2D) -> void:
	sprite.texture = in_texture


func finish() -> void:
	completed.emit()
