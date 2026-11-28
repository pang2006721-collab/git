extends SceneTree
const SURFACE=preload("res://modules/environment/hell_surface.gd")
class ReferenceSurface extends RefCounted:
    static func landing_on(body: Node2D) -> Vector2:
        var best:=Vector2(INF,INF)
        for child in body.get_children():
            if not child is CollisionPolygon2D or child.disabled or child.polygon.is_empty():continue
            var bounds:=Rect2(child.to_global(child.polygon[0]),Vector2.ZERO)
            for vertex in child.polygon:bounds=bounds.expand(child.to_global(vertex))
            if bounds.size.x<90 or bounds.size.y>1500:continue
            var point:Vector2=SURFACE.top_at(child,bounds.get_center().x)
            if point.y<best.y:best=point+Vector2(0,-3)
        return best
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,message:String):
    if not ok:
        failures+=1
        push_error(message)
func run():
    var game=load("res://scenes/levels/formal_hell_entry.tscn").instantiate()
    root.add_child(game)
    current_scene=game
    game.process_mode=Node.PROCESS_MODE_DISABLED
    var old=ReferenceSurface
    var platforms=get_nodes_in_group("hell_platforms")
    for platform in platforms:
        check(SURFACE.landing_on(platform).is_equal_approx(old.landing_on(platform)),"Cached surface matches authored geometry")
    var body=Node2D.new()
    root.add_child(body)
    var polygon=CollisionPolygon2D.new()
    polygon.polygon=PackedVector2Array([Vector2(-100,0),Vector2(100,0),Vector2(100,50),Vector2(-100,50)])
    body.add_child(polygon)
    check(SURFACE.landing_on(body)==Vector2(0,-3),"Initial landing")
    body.position=Vector2(400,700)
    check(SURFACE.landing_on(body).is_equal_approx(old.landing_on(body)),"Parent translation invalidates cache")
    body.rotation=.2
    body.scale=Vector2(1.4,.8)
    check(SURFACE.landing_on(body).is_equal_approx(old.landing_on(body)),"Rotation and scale invalidate cache")
    var changed=polygon.polygon
    changed[0].y=-50
    polygon.polygon=changed
    check(SURFACE.landing_on(body).is_equal_approx(old.landing_on(body)),"Edited polygon invalidates cache")
    for step in 20:
        body.position+=Vector2(15,-23)
        check(SURFACE.landing_on(body).is_equal_approx(old.landing_on(body)),"Moving surface translation stays accurate")
    polygon.disabled=true
    check(not is_finite(SURFACE.landing_on(body).y),"Broken collision is excluded despite cache")
    polygon.disabled=false
    check(SURFACE.landing_on(body).is_equal_approx(old.landing_on(body)),"Restored collision works")
    for surface in [old,SURFACE]:
        var start=Time.get_ticks_usec()
        var checksum:=0.0
        for repeat in 250:
            for platform in platforms:
                var landing:Vector2=surface.landing_on(platform)
                if is_finite(landing.y):checksum+=landing.y
        print("SURFACE_BENCH ","old" if surface==old else "new"," us=",Time.get_ticks_usec()-start," checksum=",checksum)
    print("SURFACE_CACHE_FAILURES=",failures)
    quit(failures)
