extends Node
## 根据固定轨道预览移动平台；不跟随平台相位反复缩放，也不改动跟随中心。
@export_range(1.0, 1.35) var preview_zoom: float = 1.18
@export var approach_margin := Vector2(420, 300)
@export var fade_distance: float = 420.0
@export var widen_response: float = 2.5
@export var restore_response: float = 1.8
var _routes: Array[Rect2] = []
var _owned := false
var _rest_zoom := Vector2.ONE
@onready var level: Node2D = get_parent()
@onready var camera: FollowCamera = level.get_node("Camera")

func _ready() -> void:
    process_priority = 4
    for platform in level.get_node("Platforms").get_children():
        if platform.get("kind") != "moving": continue
        var start: Vector2 = platform.get_parent().to_global(platform.origin)
        var end: Vector2 = platform.get_parent().to_global(platform.origin + platform.travel)
        _routes.append(Rect2(start, Vector2.ZERO).expand(end).grow_individual(approach_margin.x, approach_margin.y, approach_margin.x, approach_margin.y))
    level.died.connect(reset)
    level.get_node("Fork").interaction_reset.connect(reset)

func _busy() -> bool:
    return level.get_node("LavaRiseReveal").active or level.get_node("RouteReveal").active or level.get_node("PossessionCamera").active

func _eligible() -> bool:
    return level.visible and not level.dead and not level.exit_in_progress and level.get_node("WallEntry").completed and level.player == level.demon and level.demon.get_node("Host").claimed and camera.target == level.demon and level.get_node("OceanLink").stage == 0

func _amount(point: Vector2) -> float:
    var weight := 0.0
    for route in _routes:
        var nearest := point.clamp(route.position, route.end)
        weight = maxf(weight, 1.0 - smoothstep(0.0, maxf(fade_distance, 1.0), point.distance_to(nearest)))
    return weight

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
