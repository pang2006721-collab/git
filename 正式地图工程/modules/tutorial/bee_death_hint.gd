extends "res://modules/tutorial/gameplay_text_notice.gd"
## 连续蜂蛰失败后的短提示；计数跨重试保留，不改变伤害和玩家控制。
const ART = {
	"zh": preload("res://assets/art/ui/bee_offense_hint/zh.tres"),
	"ko": preload("res://assets/art/ui/bee_offense_hint/ko.tres"),
	"en": preload("res://assets/art/ui/bee_offense_hint/en.png"),
	"es": preload("res://assets/art/ui/bee_offense_hint/es.png"),
}
@export var first_streak: int = 2
@export var repeat_streak: int = 3
var streak: int = 0
var prompted_once: bool = false
var learned: bool = false


func _ready() -> void:
	super._ready()
	art.name = "OffenseHint"
	level.died.connect(_on_death)
	flow.retry_finished.connect(_on_retry_finished)
	level.get_node("OceanLink/FishStage/JungleLayout/BeeEncounter").defense_succeeded.connect(
		_on_defense_succeeded
	)


func _textures() -> Dictionary:
	return ART


func _can_begin() -> bool:
	var other: CanvasLayer = level.get_node_or_null("VinePositionHint")
	return super._can_begin() and (other == null or not other.visible)


func _on_presented() -> void:
	prompted_once = true


func _on_death() -> void:
	age = -1.0
	hide()
	pending = false
	if learned:
		return
	if level.death_reason != &"bee" or level.player != body:
		streak = 0
		return
	streak += 1
	var threshold: int = repeat_streak if prompted_once else first_streak
	if streak >= threshold:
		streak = 0
		pending = true


func _on_retry_finished() -> void:
	if pending:
		_delay = retry_delay


func _on_defense_succeeded() -> void:
	learned = true
	streak = 0
	pending = false
	age = -1.0
	hide()
