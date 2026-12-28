class_name BaseMiniGame
extends Control

signal completed
signal cancelled

var finished: bool = false

func finish() -> void:
	if finished:
		return

	finished = true
	completed.emit()


func cancel() -> void:
	if finished:
		return

	finished = false
	cancelled.emit()
