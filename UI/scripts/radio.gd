class_name RadioUI
extends Control

# Exports
@export var tracks: Array[AudioStream] = []

# Variables
var current_track: int = 0

# Node references
@onready var player: AudioStreamPlayer2D = %AudioStreamPlayer2D
@onready var icon: TextureRect = %TextureRect
@onready var title: Label = %Title
@onready var track: Label = %TrackName
@onready var status: Label = %MusicStatus

@onready var prev: BaseButton = %Previous
@onready var play: BaseButton = %PlayPause
@onready var next: BaseButton = %Next
@onready var vol: HSlider = %volume


# Lifecycle methods
func _ready() -> void:
	title.add_theme_font_size_override("font_size", 120)
	track.add_theme_font_size_override("font_size", 140)
	status.add_theme_font_size_override("font_size", 120)

	setup_signals()

	vol.min_value = 0.0
	vol.max_value = 1.0
	vol.step = 0.01
	vol.set_value_no_signal(db_to_linear(player.volume_db))

	if not tracks.is_empty():
		load_track()
	else:
		track.text = "No tracks available"

	update_ui()


# Setup
func setup_signals() -> void:
	if not play.pressed.is_connected(_on_play_pause_pressed):
		play.pressed.connect(_on_play_pause_pressed)

	if not next.pressed.is_connected(_on_next_pressed):
		next.pressed.connect(_on_next_pressed)

	if not prev.pressed.is_connected(_on_previous_pressed):
		prev.pressed.connect(_on_previous_pressed)

	if not vol.value_changed.is_connected(_on_volume_value_changed):
		vol.value_changed.connect(_on_volume_value_changed)

	if not player.finished.is_connected(_on_music_finished):
		player.finished.connect(_on_music_finished)


# Public methods
func load_track() -> void:
	player.stream = tracks[current_track]
	track.text = player.stream.resource_path.get_file().get_basename()


func update_ui() -> void:
	if player.stream_paused:
		status.text = "Paused"

		if play is Button:
			play.text = "Play"

	elif player.playing:
		status.text = "Playing"

		if play is Button:
			play.text = "Pause"

	else:
		status.text = "Stopped"

		if play is Button:
			play.text = "Play"


# Signal callbacks
func _on_play_pause_pressed() -> void:
	if player.stream == null:
		return

	if player.stream_paused:
		player.stream_paused = false
	elif player.playing:
		player.stream_paused = true
	else:
		player.play()

	update_ui()


func _on_next_pressed() -> void:
	if tracks.is_empty():
		return

	current_track = (current_track + 1) % tracks.size()

	load_track()
	player.stream_paused = false
	player.play()

	update_ui()


func _on_previous_pressed() -> void:
	if tracks.is_empty():
		return

	current_track = posmod(current_track - 1, tracks.size())

	load_track()
	player.stream_paused = false
	player.play()

	update_ui()


func _on_volume_value_changed(value: float) -> void:
	player.volume_db = linear_to_db(maxf(value, 0.0001))


func _on_music_finished() -> void:
	_on_next_pressed()
