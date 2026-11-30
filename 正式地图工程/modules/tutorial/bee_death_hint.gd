extends CanvasLayer
## 连续蜂蛰失败后的短提示；计数跨重试保留，不改变伤害和玩家控制。
const ART = {
	"en": preload("res://assets/art/ui/bee_offense_hint/en.png"),
	"es": preload("res://assets/art/ui/bee_offense_hint/es.png"),
}
@export var first_streak: int = 2
@export var repeat_streak: int = 3
@export var retry_delay: float = .5
@export var enter_seconds: float = .38
@export var hold_seconds: float = 5.0
@export var exit_seconds: float = .28
var streak: int = 0
var prompted_once: bool = false
var learned: bool = false
var pending: bool = false
var age: float = -1.0
var _delay: float = 0.0
var art: Sprite2D
@onready var level: Node2D = get_parent()
@onready var flow: Node = level.get_node("DeathFlow")
@onready var body: CharacterBody2D = level.get_node("OceanLink/FishStage/JungleLayout/Squirrel")


func _ready() -> void:
	layer = 80
	art = Sprite2D.new()
	art.name = "OffenseHint"
	var outline := ShaderMaterial.new()
	outline.shader = preload("res://shaders/bee_hint_outline.gdshader")
	art.material = outline
	add_child(art)
	level.died.connect(_on_death)
	flow.retry_finished.connect(_on_retry_finished)
	level.get_node("OceanLink/FishStage/JungleLayout/BeeEncounter").defense_succeeded.connect(
		_on_defense_succeeded
	)
	GameSettings.changed.connect(_update_language)
	_update_language()
	hide()


func _update_language() -> void:
	var locale: String = GameSettings.LANGUAGES[GameSettings.language_index]
	art.texture = ART.get(locale, ART.en)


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


func _eligible() -> bool:
	return (
		level.visible
		and not level.dead
		and not level.exit_in_progress
		and level.player == body
		and body.get_node("Host").claimed
		and flow.state == flow.State.PLAYING
	)


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	if pending:
		if not _eligible():
			return
		_delay = maxf(0.0, _delay - delta)
		if _delay > 0:
			return
		pending = false
		prompted_once = true
		age = 0.0
		show()
	if age < 0:
		return
	if not _eligible():
		age = -1.0
		hide()
		return
	age += delta
	sample(age)


func sample(time: float) -> void:
	var size: Vector2 = get_viewport().get_visible_rect().size
	art.position = Vector2(size.x * .5, size.y * .12)
	var fit: float = minf(1220.0, size.x * .72) / art.texture.get_width()
	var pop: float = 1.0
	if time < enter_seconds:
		var u: float = clampf(time / enter_seconds, 0.0, 1.0)
		pop = 1.0 + 3.2 * pow(u - 1.0, 3) + 2.2 * pow(u - 1.0, 2)
	elif time >= enter_seconds + hold_seconds:
		var u: float = clampf((time - enter_seconds - hold_seconds) / exit_seconds, 0.0, 1.0)
		pop = lerpf(1.0, 1.12, u / .25) if u < .25 else 1.12 * (1.0 - pow((u - .25) / .75, 2))
		if u >= 1:
			age = -1.0
			hide()
	art.scale = Vector2.ONE * fit * maxf(.001, pop)
