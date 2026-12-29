class_name BaseMiniGame
extends Control

signal completed
signal cancelled

var finished: bool = false
@export
var images:Array[Texture2D]

@onready var icon:AnimatedSprite2D = %AnimatedSprite2D
@onready var label:Label = %Label
@onready var content:VBoxContainer = %content


func finish() -> void:
	if finished:
		return

	finished = true
	completed.emit()


func cancel() -> void:
	if finished:
		return

	finished = true
	cancelled.emit()
