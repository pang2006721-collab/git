extends Node
## 在两段碎裂平台的入口提前放宽视野，持续至移动平台路线结束。
@export_range(1.0, 1.35) var preview_zoom: float = 1.18
const SURFACE = preload("res://modules/environment/hell_surface.gd")
@export var entry_paths: Array[NodePath] = [^"../Platforms/Static06", ^"../Platforms/Static05"]
@export var moving_paths: Array[NodePath] = [^"../Platforms/Moving22", ^"../Platforms/Moving21"]
@export_range(0.0, 40.0) var upward_peek_pixels: float = 24.0
@export var approach_lead: float = 220.0
@export var exit_clearance: float = 100.0
@export var exit_fade_distance: float = 200.0
@export var widen_response: float = 2.5
@export var restore_response: float = 1.8
var _sections: Array[Vector2] = []
var _owned := false
var _rest_zoom := Vector2.ONE
@onready var level: Node2D = get_parent()
@onready var camera: FollowCamera = level.get_node("Camera")

func _ready() -> void:
    process_priority = 4
    for index in mini(entry_paths.size(), moving_paths.size()):
        var entry: Node2D = get_node(entry_paths[index])
        var platform: Node2D = get_node(moving_paths[index])
        var entry_top: Vector2 = SURFACE.landing_on(entry)
        var start: Vector2 = platform.get_parent().to_global(platform.origin)
        var end: Vector2 = platform.get_parent().to_global(platform.origin + platform.travel)
        _sections.append(Vector2(entry_top.y, minf(start.y, end.y) - exit_clearance))
    level.died.connect(reset)
    level.get_node("Fork").interaction_reset.connect(reset)

func _busy() -> bool:
    return level.get_node("LavaRiseReveal").active or level.get_node("RouteReveal").active or level.get_node("PossessionCamera").active

func _eligible() -> bool:
    return level.visible and not level.dead and not level.exit_in_progress and level.get_node("WallEntry").completed and level.player == level.demon and level.demon.get_node("Host").claimed and camera.target == level.demon and level.get_node("OceanLink").stage == 0

func _amount(point: Vector2) -> float:
    var weight := 0.0
    for section in _sections:
        # 进入前开始，在起跳前的稳定平台上已展开；整个碎裂段与等待区保持。
        # 只按固定路线高度判断，横跳与移动平台升降均不会引起反复缩放。
        var approaching := 1.0 - smoothstep(section.x, section.x + maxf(approach_lead, 1.0), point.y)
        var leaving := smoothstep(section.y - maxf(exit_fade_distance, 1.0), section.y, point.y)
        weight = maxf(weight, approaching * leaving)
    return weight

func upward_bias() -> float:
    if _busy() or not _eligible(): return 0.0
    return -upward_peek_pixels * _amount(level.demon.global_position) / camera.zoom.y

func _process(delta: float) -> void:
    if _busy(): return
    if not _eligible():
        reset()
        return
    var weight := _amount(level.demon.global_position)
    if not _owned:
        if weight <= 0.0: return
        _rest_zoom = camera.zoom
        _owned = true
    # 原图边界仍是视野上限，角色与场景一起等比例缩小。
    var minimum := maxf(camera.get_viewport_rect().size.x / camera.world_bounds.size.x, camera.get_viewport_rect().size.y / camera.world_bounds.size.y)
    var wide := Vector2.ONE * maxf(minimum, minf(preview_zoom, _rest_zoom.x))
    var goal := _rest_zoom.lerp(wide, weight)
    var response := widen_response if goal.x < camera.zoom.x else restore_response
    camera.zoom = camera.zoom.lerp(goal, 1.0 - exp(-response * delta))
    if weight <= 0.0 and camera.zoom.distance_to(_rest_zoom) < 0.0002:
        reset()

func handoff() -> Vector2:
    # 特写从当前画面连续开始，但结束时回到正常视野，不把平台缩放存成新基准。
    var normal := _rest_zoom if _owned else camera.zoom
    _owned = false
    return normal

func reset() -> void:
    if _owned: camera.zoom = _rest_zoom
    _owned = false
