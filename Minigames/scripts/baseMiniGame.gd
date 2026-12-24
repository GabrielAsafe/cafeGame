class_name BaseMiniGame
extends Control

signal step_completed(step: int)

@onready var sprite = %TextureRect

func setTextureRect(in_texture:Texture2D):
	sprite.texture = in_texture
