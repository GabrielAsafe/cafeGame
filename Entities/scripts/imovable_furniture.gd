extends StaticBody2D

@export var img:Texture2D



func _ready() -> void:
	$Sprite2D.texture = img
