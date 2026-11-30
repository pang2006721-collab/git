extends Node2D
## Two small hops of the existing mouth artwork; no arrow, text or player auto-jump.
@export var approach_distance: float = 950.0
@export var pulse_period: float = 3.0
@export var hop_seconds: float = .32
@export var hop_height: float = 7.0
var _age: float = 0.0
var _rest_position: Vector2
@onready var link: Node2D = get_parent()
@onready var mouth_art: Polygon2D = get_node("../MouthForeground")


func _ready() -> void:
	_rest_position = mouth_art.position
	hide()


func _process(delta: float) -> void:
	var level: Node2D = link.level
	var body: CharacterBody2D = level.demon
	var show_hint: bool = (
		link.stage == link.Stage.HELL
		and not level.dead
		and not level.exit_in_progress
		and level.player == body
		and body.get_node("Host").claimed
		and body.global_position.distance_to(link.vortex.global_position) < approach_distance
	)
	visible = show_hint
	if not show_hint:
		_age = 0.0
		mouth_art.position = _rest_position
		return
	_age += delta
	var hop := maxf(.1, hop_seconds)
	var phase := fposmod(_age, maxf(hop * 2.0 + .5, pulse_period))
	var lift := 0.0
	if phase < hop * 2.0:
		lift = sin(fposmod(phase, hop) / hop * PI) * hop_height
	mouth_art.position = _rest_position + Vector2(0, lift)
