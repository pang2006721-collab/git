extends "res://modules/tutorial/gameplay_text_notice.gd"
## 换藤失败才计数；下一次抓稳时教 W/S，学会后本局不再提示。
const ART = {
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
var keys: Node2D
var key_labels: Array[Label] = []
@onready var climber: VineClimber = body.get_node("VineClimber")
@onready var reader: PlatformerInput = body.get_node("Input")


func _ready() -> void:
	super._ready()
	art.name = "VinePositionText"
	climber.grabbed.connect(_on_grabbed)
	climber.released.connect(_on_released)
	level.died.connect(_on_death)
	_build_keys()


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


func _build_keys() -> void:
	keys = Node2D.new()
	add_child(keys)
	for i in 2:
		var key := Label.new()
		key.text = ["W", "S"][i]
		key.size = Vector2(64, 64)
		key.position = Vector2(-76 + i * 88, -32)
		key.pivot_offset = key.size * .5
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		key.mouse_filter = Control.MOUSE_FILTER_IGNORE
		key.add_theme_font_size_override("font_size", 42)
		key.add_theme_color_override("font_color", Color.BLACK)
		var cap := StyleBoxFlat.new()
		cap.bg_color = Color.WHITE
		cap.set_border_width_all(4)
		cap.border_color = Color.BLACK
		cap.set_corner_radius_all(10)
		key.add_theme_stylebox_override("normal", cap)
		keys.add_child(key)
		key_labels.append(key)


func sample(time: float) -> void:
	super.sample(time)
	var size: Vector2 = get_viewport().get_visible_rect().size
	var fit: float = minf(1220.0, size.x * .72) / art.texture.get_width()
	keys.position = art.position + Vector2(0, 135)
	keys.scale = Vector2.ONE * art.scale.x / fit
	for i in 2:
		var phase: float = fposmod(time - enter_seconds - i * 1.1, 2.2)
		var press: float = sin(phase / .75 * PI) if phase < .75 else 0.0
		key_labels[i].scale = Vector2(1.0 + press * .08, 1.0 - press * .18)
