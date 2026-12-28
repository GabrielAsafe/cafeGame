class_name BaseMiniGame
extends Control

signal completed
signal cancelled

var finished: bool = false
@onready var label:Label = %Label
@onready var icon:TextureRect = %TextureRect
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
