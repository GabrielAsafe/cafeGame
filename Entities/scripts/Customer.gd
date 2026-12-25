extends CharacterBody2D

@onready var sprite: Sprite2D = $Sprite2D

func setSprite(texture: Texture2D) -> void:
	sprite.texture = texture
