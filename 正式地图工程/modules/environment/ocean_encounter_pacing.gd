extends Node
## 前期粉红鲨、中段章鱼、后段追击鲨；只安排时机，不改敌人的动作与地图。
@export var pink_zone_top: float = 36200.0
@export var middle_zone_top: float = 34000.0
@export var pink_heights := PackedFloat32Array([37900, 36700])
@export var recovery_rest_seconds: float = 1.25
@export var checkpoint_rest_seconds: float = 2.5
@export var checkpoint_safe_radius: float = 360.0
@export var showcase_seconds: float = 2.0
var rest_remaining: float = 0.0
var stun_rest_remaining: float = 0.0
var showcase_remaining: float = 0.0
var side_tentacle_allowed: bool = false
@onready var stage: Node2D = get_parent()
@onready var level: Node2D = get_node("../../..")
@onready var fish: CharacterBody2D = get_node("../Fish")
@onready var shark: Node2D = get_node("../Shark")
@onready var pink: Node2D = get_node("../PinkSharks")
@onready var octopus: Node2D = get_node("../Octopus")
@onready var ink: CanvasLayer = get_node("../InkOverlay")
@onready var net: Node2D = get_node("../BossTentacleNet")
@onready var boss: Node2D = get_node("../JellyfishBoss")
@onready var final: Node2D = get_node("../FinalSharks")
@onready var checkpoint: Node2D = level.get_node("OceanCheckpoint")
@onready var height_pressure: Node2D = get_node("../HeightPressure")
@onready var shore: Node = get_node("../ShoreExit")
@onready var stun: Node = get_node("../Fish/Stun")


func _ready() -> void:
	var lanes := pink.get_children()
	for i in mini(lanes.size(), pink_heights.size()):
		lanes[i].global_position.y = level.to_global(Vector2(0, pink_heights[i])).y
	stun.stunned.connect(
		func():
			stun_rest_remaining = maxf(
				stun_rest_remaining, stun.stun_seconds + recovery_rest_seconds
			)
	)
	stun.recovered.connect(
		func(): stun_rest_remaining = maxf(stun_rest_remaining, recovery_rest_seconds)
	)
	boss.appeared.connect(func(): showcase_remaining = showcase_seconds)
	checkpoint.activated.connect(func(): request_rest(checkpoint_rest_seconds))


func request_rest(seconds: float) -> void:
	rest_remaining = maxf(rest_remaining, seconds)


func _protected(include_stun: bool = true) -> bool:
	var safe_checkpoint: bool = (
		checkpoint.active
		and fish.global_position.distance_to(checkpoint.global_position) < checkpoint_safe_radius
	)
	return (
		rest_remaining > 0
		or showcase_remaining > 0
		or (
			include_stun
			and (stun_rest_remaining > 0 or stun.stun_remaining > 0 or stun.dizzy_remaining > 0)
		)
		or checkpoint.grace_remaining > 0
		or safe_checkpoint
	)


func damage_allowed(ignore_stun: bool = false) -> bool:
	if shore.state != shore.State.SWIMMING:
		return false
	return (
		stage.active
		and stage.host.claimed
		and level.player == fish
		and not level.dead
		and not level.exit_in_progress
		and not _protected(not ignore_stun)
		and not ink.visible
	)


func can_start_final() -> bool:
	return damage_allowed(true)


func prepare_final() -> void:
	height_pressure.reset()
	shark.cancel_pending_attack()
	for lane in pink.get_children():
		lane.reset()
	octopus.enabled = false
	ink.reset()
	net.enabled = false
	net.reset()
	stage.get_node("SideTentacle").reset()
	side_tentacle_allowed = false


func update(delta: float, can_attack: bool, y: float) -> void:
	if level.dead:
		return
	rest_remaining = maxf(0, rest_remaining - delta)
	stun_rest_remaining = maxf(0, stun_rest_remaining - delta)
	showcase_remaining = maxf(0, showcase_remaining - delta)
	var final_phase: bool = final.triggered
	var blocked: bool = _protected()
	var screen_clear: bool = not ink.visible
	var early: bool = y >= pink_zone_top
	var middle: bool = y < pink_zone_top and y >= middle_zone_top
	var late: bool = (
		y < middle_zone_top and fish.position.y > shore.surface_y + stage.shark_surface_safe_depth
	)
	height_pressure.update(
		delta, can_attack and not final_phase and damage_allowed() and not _has_octopus_visit()
	)
	boss.enabled = can_attack
	# 两段早期横游；离开该段就清理队列，已入场的鲨鱼在短暂停顿时继续游但不伤人。
	var lanes := pink.get_children()
	for i in lanes.size():
		var use_lane: bool = i < pink_heights.size() and early and can_attack and not final_phase
		if not use_lane:
			if lanes[i].running or lanes[i].started:
				lanes[i].reset()
		else:
			lanes[i].running = true
			lanes[i].damage_enabled = not blocked and screen_clear
	# 喷墨和访客仍在场时不追加新的访客或追击。
	octopus.enabled = can_attack and middle and not final_phase
	octopus.spawn_allowed = not blocked and screen_clear and not _has_octopus_visit()
	var octopus_busy: bool = _has_octopus_visit()
	var shark_blocked: bool = _protected(false)
	var shark_allowed: bool = (
		can_attack
		and late
		and not final_phase
		and not shark_blocked
		and screen_clear
		and not octopus_busy
	)
	if shark_allowed:
		shark.enabled = true
	elif shark.state != shark.State.WAITING and (shark_blocked or not screen_clear):
		shark.finish_current_attack()
	else:
		shark.enabled = false
		if (not late or final_phase) and shark.state != shark.State.WAITING:
			shark.cancel_pending_attack()
	# 水母是全程压力，不随粉红鲨/章鱼/追击鲨的分段或访客入场而停攻。
	# 墨汁期间仍有预警和障碍，但命中回调沿用保护，避免盲视连续受罚。
	net.enabled = can_attack and not final_phase
	net.spawn_allowed = not blocked
	net.damage_enabled = damage_allowed()
	if not net.enabled and not net.rows.is_empty():
		net.reset()
	side_tentacle_allowed = (
		can_attack
		and not blocked
		and screen_clear
		and not final_phase
		and shark.state == shark.State.WAITING
		and not octopus_busy
	)
	if not can_attack:
		ink.reset()


func reset() -> void:
	stun_rest_remaining = 0
	rest_remaining = 0
	showcase_remaining = 0
	side_tentacle_allowed = false


func _has_octopus_visit() -> bool:
	return octopus.visitors.any(func(visitor): return visitor.state != visitor.State.WAITING)
