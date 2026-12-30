class_name BaseHud
extends Control

# Node references
@onready var description: Label = %Desc
@onready var lvl: Label = %lvl
@onready var title: Label = %title
@onready var money: Label = %money
@onready var progress: ProgressBar = %ProgressBar
@onready var goal: Label = %currAmnt
@onready var clock: Label = %Clock

# Public methods
func set_description(value: String) -> void:
	description.text = value


func set_lvl(value: String) -> void:
	lvl.text = value


func set_title(value: String) -> void:
	title.text = value


func set_money(amount: int) -> void:
	money.text = str(amount)


func set_progress(value: float, max_value: float) -> void:
	progress.max_value = max_value
	progress.value = value


func set_goal(value: String) -> void:
	goal.text = value


func update_progression(level: int, xp: int, required_xp: int) -> void:
	set_lvl("Level %d" % level)
	set_goal("%d / %d EXP" % [xp, required_xp])
	set_progress(xp, required_xp)

func set_time(hour: int, minute: int) -> void:
	clock.text = "%02d:%02d" % [hour, minute]
