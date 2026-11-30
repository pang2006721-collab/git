extends Node2D
## 单一动画时钟：漂浮、收伞、翅膀弹出和两帧扑翼，不抢占任何物理运动。
@export var fold_seconds: float = .34
@export var wing_pop_seconds: float = .36
@export var parachute_drift: Vector2 = Vector2(100, 28)
@export var parachute_sway_period: float = 4.8
var active: bool = false
var _clock: float = 0.0
var _age: float = 0.0
var _drift_blend: float = 0.0
@onready var rig: Node2D = $Rig
@onready var parachute: Sprite2D = $Rig/Parachute
@onready var diamond: Sprite2D = $Rig/Diamond
@onready var wings: AnimatedSprite2D = $Rig/Wings


func _ready() -> void:
	wings.frame_changed.connect(_align_wing_frame)
	wings.hide()
	_align_wing_frame()
	_process(0.0)


func activate() -> void:
	if active:
		return
	active = true
	_age = 0.0


func _align_wing_frame() -> void:
	# 两张原图中的钻石中心不同；固定中心后翅膀交替也不会抖动。
	wings.offset = Vector2(0, -2) if wings.frame == 0 else Vector2(1.5, 3.5)


func _process(delta: float) -> void:
	_clock += delta
	# 从载入起持续飘动，镜头过场不会重置相位；收伞后平滑收回到小范围扑翼。
	if active:
		_drift_blend = move_toward(_drift_blend, 1.0, delta / .55)
	var sway := sin(_clock * TAU / maxf(parachute_sway_period, .1))
	var drift := parachute_drift.lerp(Vector2(14, 9), smoothstep(0.0, 1.0, _drift_blend))
	rig.position = Vector2(sway * drift.x, sin(_clock * 1.25) * drift.y)
	rig.rotation = sway * lerpf(.08, .035, _drift_blend)
	parachute.rotation = sway * .07
	if not active:
		return
	_age += delta
	var fold := clampf(_age / maxf(fold_seconds, .01), 0.0, 1.0)
	var gather := fold * fold * fold
	parachute.rotation *= 1.0 - gather
	parachute.position = Vector2(-3.5, -70).lerp(Vector2(0, -3), gather)
	parachute.scale = Vector2.ONE.lerp(Vector2(.02, .02), gather)
	parachute.visible = fold < 1.0
	var u := clampf((_age - fold_seconds * .85) / maxf(wing_pop_seconds, .01), 0.0, 1.0)
	wings.visible = u > 0.0
	var pop := 1.0 + 3.8 * pow(u - 1.0, 3) + 2.8 * pow(u - 1.0, 2)
	wings.scale = Vector2.ONE * maxf(.01, pop)
	diamond.visible = pop < .99
	if u >= 1.0:
		diamond.hide()
		wings.scale = Vector2(1.0 + sin(_clock * 18) * .025, 1.0 - sin(_clock * 18) * .025)
		if not wings.is_playing():
			wings.play(&"flap")
