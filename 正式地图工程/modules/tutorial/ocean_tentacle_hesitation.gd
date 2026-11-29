extends RefCounted
## 只观察已成形触手附近的主动输入与通行进展，不改变敌人和玩家运动。
var push_seconds: float = .4
var detour_seconds: float = 1.2
var _arm_id: int = 0
var _pushing: float = 0.0
var _detouring: float = 0.0
var _start := Vector2.ZERO
var _previous := Vector2.ZERO
var _lateral_distance: float = 0.0

func reset() -> void:
    _arm_id=0
    _pushing=0.0
    _detouring=0.0
    _lateral_distance=0.0

func update(fish: CharacterBody2D,rows: Array,delta: float) -> bool:
    var reader: Node=fish.get_node("Input")
    var input:=Vector2(reader.move_axis,reader.get_vertical_axis())
    if input.length_squared()<.01:
        reset()
        return false
    var center: Vector2=fish.get_node("Collision").global_position
    var candidate: Node2D
    var nearest:=INF
    for row in rows:
        for arm in row.arms:
            if not is_instance_valid(arm) or arm.cancelled or not arm.geometry_locked or arm.body.collision_layer==0 or not arm.is_visible_in_tree(): continue
            var local: Vector2=arm.to_local(center)
            for i in arm.centerline.size()-1:
                var point: Vector2=arm.to_global(Geometry2D.get_closest_point_to_segment(local,arm.centerline[i],arm.centerline[i+1]))
                var gap:=point-center
                var distance:=gap.length()
                # 已在身后的触手和远处预警都不算正在挡路。
                if gap.y>40 or distance>arm.thickness*.5+184.0: continue
                if distance<nearest:
                    nearest=distance
                    candidate=arm
    if candidate==null:
        reset()
        return false
    var id:=candidate.get_instance_id()
    if id!=_arm_id:
        reset()
        _arm_id=id
        _start=center
        _previous=center
    if _start.y-center.y>100:
        reset()
        return false
    var pushing:=false
    for i in fish.get_slide_collision_count():
        var collision:=fish.get_slide_collision(i)
        if collision.get_collider()==candidate.body and input.normalized().dot(-collision.get_normal())>.4:
            pushing=true
    _pushing=_pushing+delta if pushing else 0.0
    if absf(input.x)>.2:
        _detouring+=delta
        _lateral_distance+=absf(center.x-_previous.x)
    else:
        _detouring=0.0
        _lateral_distance=0.0
    _previous=center
    return _pushing>=push_seconds or (_detouring>=detour_seconds and _lateral_distance>=70.0)
