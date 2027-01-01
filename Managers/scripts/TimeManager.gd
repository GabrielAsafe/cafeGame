class_name TimeManager
extends Node

# Signals
signal time_changed(hour: int, minute: int)
signal period_changed(period: Period)
signal day_changed(day: int)

# Enums
enum Period {
	MORNING,
	AFTERNOON,
	EVENING
}

# Constants
const START_HOUR: int = 8
const END_HOUR: int = 24
const DAY_MINUTES: int = (END_HOUR - START_HOUR) * 60

# Exports
@export var day_duration: float = 480.0

# Variables
var day: int = 1
var hour: int = START_HOUR
var minute: int = 0
var current_period: Period = Period.MORNING

var _accumulator: float = 0.0


# Lifecycle methods
func _process(delta: float) -> void:
	if hour >= END_HOUR or day_duration <= 0.0:
		return

	_accumulator += delta * DAY_MINUTES / day_duration

	while _accumulator >= 1.0 and hour < END_HOUR:
		_accumulator -= 1.0
		_advance_minute()


# Private methods
func _advance_minute() -> void:
	minute += 1

	if minute >= 60:
		minute = 0
		hour += 1

	var new_period := get_period()

	if new_period != current_period:
		current_period = new_period
		period_changed.emit(current_period)

	time_changed.emit(hour, minute)


# Public methods
func get_period() -> Period:
	if hour < 12:
		return Period.MORNING

	if hour < 18:
		return Period.AFTERNOON

	return Period.EVENING


func get_formatted_time() -> String:
	return "%02d:%02d" % [hour, minute]


func get_save_data() -> Dictionary:
	return {
		"day": day,
		"hour": hour,
		"minute": minute
	}


func restore_save_data(data: Dictionary) -> void:
	day = data.get("day", 1)
	hour = data.get("hour", START_HOUR)
	minute = data.get("minute", 0)

	_accumulator = 0.0
	current_period = get_period()

	time_changed.emit(hour, minute)
	period_changed.emit(current_period)

func next_morning() -> void:
	day += 1
	hour = START_HOUR
	minute = 0
	_accumulator = 0.0
	current_period = Period.MORNING
	period_changed.emit(current_period)
	time_changed.emit(hour, minute)
	day_changed.emit(day)
