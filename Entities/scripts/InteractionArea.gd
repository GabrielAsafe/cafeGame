extends Area2D

signal interacted
@export var prompt := "E · Talk"
var enabled := true:
	set(value):
		enabled = value
		if is_node_ready():
			$Label.visible = enabled and nearby
var nearby := false

func _ready() -> void:
	$Label.text = prompt
	body_entered.connect(_near.bind(true))
	body_exited.connect(_near.bind(false))

func _near(body: Node2D, value: bool) -> void:
	if body is Player:
		nearby = value
		$Label.visible = enabled and nearby

func _unhandled_input(event: InputEvent) -> void:
	if enabled and nearby and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		interacted.emit()
