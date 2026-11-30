extends "res://modules/tutorial/gameplay_text_notice.gd"
## 换藤失败才计数；下一次抓稳时教 W/S，学会后本局不再提示。
const ART = {
	"zh": preload("res://assets/art/ui/vine_position_hint/zh.tres"),
	"ko": preload("res://assets/art/ui/vine_position_hint/ko.tres"),
	"en": preload("res://assets/art/ui/vine_position_hint/en.png"),
	"es": preload("res://assets/art/ui/vine_position_hint/es.png"),
}
@export var failed_transfers: int = 3
@export var learned_climb_distance: float = 60.0
var streak: int = 0
var learned: bool = false
var prompted_once: bool = false
var _attempt: bool = false
var _release_vine: int = 0
var _last_vine: int = 0
var _last_grip: float = 0.0
var _climbed: float = 0.0
@onready var climber: VineClimber = body.get_node("VineClimber")
@onready var reader: PlatformerInput = body.get_node("Input")


func _ready() -> void:
	super._ready()
	art.name = "VinePositionText"
	climber.grabbed.connect(_on_grabbed)
	climber.released.connect(_on_released)
	level.died.connect(_on_death)


func _textures() -> Dictionary:
	return ART


func _can_begin() -> bool:
	var bee: CanvasLayer = level.get_node("BeeDeathHint")
	return super._can_begin() and climber.vine != null and not bee.visible and not bee.pending


func _on_presented() -> void:
	prompted_once = true


func _on_released(_velocity: Vector2) -> void:
	if learned or level.dead or level.player != body or _last_vine == 0:
		return
	_attempt = true
	_release_vine = _last_vine


func _on_grabbed() -> void:
	if not _eligible() or climber.vine == null:
		return
	var id: int = climber.vine.get_instance_id()
	if _attempt and id != _release_vine:
		streak = 0
		_attempt = false
	_last_vine = id
	_last_grip = climber.vine.grip_length


func _record_failure() -> void:
	if not _attempt:
		return
	_attempt = false
	_last_vine = 0
	if learned or prompted_once:
		return
	streak += 1
	if streak >= failed_transfers:
		pending = true
		_delay = retry_delay


func _on_death() -> void:
	age = -1.0
	hide()
	if level.player == body and level.death_reason == &"fall" and _attempt:
		_record_failure()
	else:
		streak = 0
		_attempt = false
		pending = false
	_last_vine = 0


func _observe() -> void:
	if learned or not _eligible():
		return
	if climber.vine != null:
		var id: int = climber.vine.get_instance_id()
		if id != _last_vine:
			_on_grabbed()
		if reader.jump_held or reader.down_held:
			_climbed += absf(climber.vine.grip_length - _last_grip)
			if _climbed >= learned_climb_distance:
				learned = true
				streak = 0
				cancel_notice()
		_last_grip = climber.vine.grip_length
	elif _attempt and body.is_on_floor():
		_record_failure()


func _process(delta: float) -> void:
	if not get_tree().paused:
		_observe()
	super._process(delta)
