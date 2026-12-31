class_name ResearchUI
extends Control

signal closed
signal page_opened(page_id: String)
signal audio_answer_submitted(answer: String)
signal password_submitted(password: String)
signal register_code_submitted(code: String)
@export var pages: Array[ResearchPage] = []
@export var episode_audio: AudioStream
@export var episode_video: VideoStream

@onready var browser: Control = %Browser
@onready var search_input: LineEdit = %SearchInput
@onready var results: ItemList = %Results
@onready var page_content: RichTextLabel = %PageContent
@onready var audio_answer: LineEdit = %AudioAnswer
@onready var password_input: LineEdit = %PasswordInput
@onready var feedback: Label = %Feedback
@onready var title_label: Label = %Title
@onready var audio_player: AudioStreamPlayer = %AudioPlayer
@onready var video_player: VideoStreamPlayer = %VideoPlayer
var completed_events: Array[String] = []
var _search_results: Array[ResearchPage] = []
var _register_mode: bool = false

func _ready() -> void:
	%SearchButton.pressed.connect(func(): search(search_input.text))
	search_input.text_submitted.connect(search)
	results.item_selected.connect(_open_page)
	%AudioSubmit.pressed.connect(func(): audio_answer_submitted.emit(audio_answer.text))
	audio_answer.text_submitted.connect(func(answer: String): audio_answer_submitted.emit(answer))
	%UnlockButton.pressed.connect(_submit_password)
	password_input.text_submitted.connect(func(_value: String): _submit_password())
	%CloseButton.pressed.connect(close)
	%PlayAudio.pressed.connect(_play_audio)
	%PlayVideo.pressed.connect(_play_video)
	if episode_audio != null:
		audio_player.stream = episode_audio
	if episode_video != null:
		video_player.stream = episode_video
	video_player.hide()
	hide()

func set_story_events(events: Array[String]) -> void:
	completed_events.assign(events)
	if visible and not _register_mode:
		search(search_input.text)

func open_browser(events: Array[String]) -> void:
	completed_events.assign(events)
	_register_mode = false
	title_label.text = "Café Search"
	browser.show()
	password_input.placeholder_text = "Archive password"
	password_input.clear()
	feedback.text = "Search the local archive. Investigate the audio before unlocking it."
	page_content.text = "Search for Berlin, audio, or an episode."
	search_input.clear()
	search("")
	show()
	search_input.grab_focus()

func open_register() -> void:
	_register_mode = true
	title_label.text = "Cash register — archive code"
	browser.hide()
	password_input.placeholder_text = "Code from the box"
	password_input.clear()
	feedback.text = "Enter the code found in the physical box."
	show()
	password_input.grab_focus()

func search(query: String) -> void:
	query = query.strip_edges().to_lower()
	results.clear()
	_search_results.clear()
	for page in pages:
		if page == null:
			continue
		if not page.required_event.is_empty() and not completed_events.has(page.required_event):
			continue
		var matched := query.is_empty() or query in page.title.to_lower()
		for keyword in page.keywords:
			if not query.is_empty() and (query in keyword.to_lower() or keyword.to_lower() in query):
				matched = true
		if matched:
			_search_results.append(page)
			results.add_item(page.title)
	if _search_results.is_empty():
		page_content.text = "No matching pages. Try a related keyword."

func _open_page(index: int) -> void:
	if index < 0 or index >= _search_results.size():
		return
	var page := _search_results[index]
	page_content.text = page.title + "\n\n" + page.content
	page_opened.emit(page.page_id)

func _submit_password() -> void:
	if _register_mode:
		register_code_submitted.emit(password_input.text)
	else:
		password_submitted.emit(password_input.text)

func show_feedback(message: String) -> void:
	feedback.text = message

func _play_audio() -> void:
	if audio_player.stream == null:
		feedback.text = "No recording configured yet. Use the temporary transcript in the audio page."
		return
	if audio_player.playing:
		audio_player.stop()
	else:
		audio_player.play()

func _play_video() -> void:
	if not completed_events.has("audio_found"):
		feedback.text = "Find the audio recording first."
		return
	if video_player.stream == null:
		feedback.text = "Add your own OGV video to Episode Video in the Inspector."
		return
	if video_player.is_playing():
		video_player.stop()
		video_player.hide()
	else:
		video_player.show()
		video_player.play()

func close() -> void:
	audio_player.stop()
	video_player.stop()
	video_player.hide()
	var focused := get_viewport().gui_get_focus_owner()
	if is_instance_valid(focused):
		focused.release_focus()
	hide()
	closed.emit()

func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
