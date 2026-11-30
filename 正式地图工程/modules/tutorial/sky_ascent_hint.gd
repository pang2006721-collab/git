extends "res://modules/tutorial/gameplay_text_notice.gd"
## 观察冰雹致死前的真实操作，避免把正常拍翅或认真躲避误判为只顾上冲。
const ART = {
	"zh": preload("res://assets/art/ui/sky_ascent_hint/zh.tres"),
	"ko": preload("res://assets/art/ui/sky_ascent_hint/ko.tres"),
	"en": preload("res://assets/art/ui/sky_ascent_hint/en.png"),
	"es": preload("res://assets/art/ui/sky_ascent_hint/es.png"),
}
@export var observation_seconds: float = 3.0
@export var minimum_observation_seconds: float = 1.5
@export var held_ratio: float = .65
@export var minimum_taps: int = 3
@export var maximum_steering_seconds: float = .35
@export var maximum_horizontal_span: float = 100.0
var streak: int = 0
var shown_once: bool = false
var history: Array[Dictionary] = []
var _clock: float = 0.0
var _bucket: float = 0.0
var _up: float = 0.0
var _steering: float = 0.0
var _taps: int = 0
var _defended: bool = false
var _was_up: bool = false
@onready var reader: PlatformerInput = body.get_node("Input")
@onready var fire: Node = body.get_node("Boost")


func _ready() -> void:
	super._ready()
	art.name = "AscentHint"
	art.material.set_shader_parameter("outline_color", Color(.22, .1, .055, 1.0))
	level.died.connect(_on_death)
	flow.retry_finished.connect(_on_retry_finished)


func _textures() -> Dictionary:
	return ART


func _can_begin() -> bool:
	return super._can_begin() and not level.get_node("SkyShiftReminder").visible


func _physics_process(delta: float) -> void:
	if shown_once or get_tree().paused:
		return
	if not _eligible():
		_clear_history()
		return
	_clock += delta
	_bucket += delta
	if reader.jump_held:
		_up += delta
	if reader.jump_pressed or (reader.jump_held and not _was_up):
		_taps += 1
	_was_up = reader.jump_held
	if absf(reader.move_axis) > .1:
		_steering += delta
	_defended = _defended or fire.burning or Input.is_action_pressed(&"bird_boost")
	if _bucket < .1:
		return
	history.append(
		{
			"time": _clock,
			"duration": _bucket,
			"up": _up,
			"taps": _taps,
			"steering": _steering,
			"defended": _defended,
			"point": body.global_position
		}
	)
	_bucket = 0.0
	_up = 0.0
	_steering = 0.0
	_taps = 0
	_defended = false
	while not history.is_empty() and _clock - history[0].time > observation_seconds:
		history.pop_front()


func _rushing_up() -> bool:
	if history.is_empty() or _defended:
		return false
	var seconds: float = _bucket
	var up: float = _up
	var steering: float = _steering
	var taps: int = _taps
	var minimum_x: float = body.global_position.x
	var maximum_x: float = body.global_position.x
	for sample in history:
		if sample.defended:
			return false
		seconds += sample.duration
		up += sample.up
		steering += sample.steering
		taps += sample.taps
		minimum_x = minf(minimum_x, sample.point.x)
		maximum_x = maxf(maximum_x, sample.point.x)
	return (
		seconds >= minimum_observation_seconds
		and (up / seconds >= held_ratio or taps >= minimum_taps)
		and steering < maximum_steering_seconds
		and maximum_x - minimum_x < maximum_horizontal_span
		and history[0].point.y - body.global_position.y >= 70.0
	)


func _clear_history() -> void:
	history.clear()
	_clock = 0.0
	_bucket = 0.0
	_up = 0.0
	_steering = 0.0
	_taps = 0
	_defended = false
	_was_up = false


func _on_death() -> void:
	cancel_notice()
	if not shown_once and level.player == body and level.death_reason == &"hail" and _rushing_up():
		streak += 1
		pending = streak >= 2
	else:
		streak = 0
	_clear_history()


func _on_retry_finished() -> void:
	if pending:
		_delay = retry_delay


func _on_presented() -> void:
	shown_once = true
