extends "res://modules/tutorial/gameplay_text_notice.gd"
## 仅停滞粉鲨致死后提醒；不改变普通粉鲨伤害、本局只显示一次。
const ART = {
	"zh": preload("res://assets/art/ui/ocean_stagnation_hint/zh.tres"),
	"ko": preload("res://assets/art/ui/ocean_stagnation_hint/ko.tres"),
	"en": preload("res://assets/art/ui/ocean_stagnation_hint/en.png"),
	"es": preload("res://assets/art/ui/ocean_stagnation_hint/es.png"),
}
var shown_once: bool = false
@onready var stage: Node2D = level.get_node("OceanLink/FishStage")


func _ready() -> void:
	super._ready()
	art.name = "StagnationHint"
	art.material.set_shader_parameter("outline_color", Color(.025, .13, .23, 1.0))
	level.died.connect(_on_death)
	flow.retry_finished.connect(_on_retry_finished)


func _textures() -> Dictionary:
	return ART


func _eligible() -> bool:
	return (
		super._eligible()
		and stage.active
		and stage.get_node("ShoreExit").state == stage.get_node("ShoreExit").State.SWIMMING
	)


func _on_death() -> void:
	cancel_notice()
	if (
		not shown_once
		and level.player == body
		and level.death_reason == &"pink_shark"
		and stage.stagnation_hit
	):
		pending = true


func _on_retry_finished() -> void:
	if pending:
		_delay = retry_delay


func _on_presented() -> void:
	shown_once = true
