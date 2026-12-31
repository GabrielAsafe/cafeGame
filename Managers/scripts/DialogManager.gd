class_name DialogManager
extends Node

signal dialogue_started(dialogue_id: String)
signal dialogue_finished(dialogue_id: String)

const DIALOGUE_UI = preload("res://UI/DialogueBox.tscn")

var ui: DialogueUI
var current_dialogue: Dialogue
var line_index: int = 0


func setup(canvas: CanvasLayer) -> void:
	ui = DIALOGUE_UI.instantiate() as DialogueUI
	canvas.add_child(ui)

	ui.advance_requested.connect(advance_dialogue)


func start_dialogue(dialogue: Dialogue) -> bool:
	if current_dialogue != null:
		return false

	if dialogue == null or dialogue.lines.is_empty():
		return false

	if not is_instance_valid(ui):
		return false

	current_dialogue = dialogue
	line_index = 0

	ui.show_line(current_dialogue, line_index)

	dialogue_started.emit(dialogue.dialogue_id)

	return true


func advance_dialogue() -> void:
	if current_dialogue == null:
		return

	line_index += 1

	if line_index >= current_dialogue.lines.size():
		finish_dialogue()
		return

	ui.show_line(current_dialogue, line_index)


func finish_dialogue() -> void:
	if current_dialogue == null:
		return

	var id = current_dialogue.dialogue_id

	current_dialogue = null
	line_index = 0

	ui.hide()

	dialogue_finished.emit(id)
	
	
func _input(event: InputEvent) -> void:
	if current_dialogue == null:
		return

	if event.is_action_pressed("interact") and not event.is_echo():
		get_viewport().set_input_as_handled()
		advance_dialogue()


#- Abrir a interface do diálogo.
#- Apresentar o nome da personagem.
#- Apresentar o retrato.
#- Mostrar as frases progressivamente.
#- Avançar as linhas.
#- Bloquear o movimento do jogador.
#- Emitir dialogue_finished.
