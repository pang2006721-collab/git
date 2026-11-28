extends SceneTree
var failures := 0
func _initialize(): run.call_deferred()
func check(ok: bool, message: String):
    if not ok:
        failures += 1
        push_error(message)
func run():
    var body := CharacterBody2D.new()
    root.add_child(body)
    body.position = Vector2(5000,5000)
    var camera = load("res://modules/camera/follow_camera.gd").new()
    camera.target_path = NodePath("../" + str(body.name))
    camera.world_bounds = Rect2(0,0,20000,20000)
    root.add_child(camera)
    camera.set_process(false)
    for velocity in [Vector2(520,0), Vector2(-520,0), Vector2(0,-1200), Vector2(0,1200)]:
        body.velocity = velocity
        camera.snap_to_target()
        var largest_error := Vector2.ZERO
        for frame in 180:
            body.position += velocity / 60.0
            camera._process(1.0/60.0)
            var error: Vector2 = (body.position-camera.global_position).abs()
            largest_error = largest_error.max(error)
        check(largest_error.x < 85 and largest_error.y < 155, "Fast travel stays near the center: " + str(largest_error))
    body.velocity = Vector2.ZERO
    for frame in 180: camera._process(1.0/60.0)
    check(absf(body.position.y-camera.position.y-40)<9, "Rest framing returns to the small visual-center offset")
    var previous: Vector2 = camera.position
    body.position += Vector2(400,-500)
    camera.blend_to_target(body,.28)
    camera._process(1.0/60.0)
    check(camera.position.distance_to(previous)<3, "Teleport starts without a camera snap")
    for frame in 180: camera._process(1.0/60.0)
    check(camera.position.distance_to(body.position+camera.framing_offset)<13, "Teleport settles back on the player")
    body.position=Vector2(10,10)
    camera.snap_to_target()
    var half: Vector2 = camera.get_viewport_rect().size*.5/camera.zoom
    check(camera.position.x>=half.x and camera.position.y>=half.y, "Map edges stay covered")
    print("CENTERED_FOLLOW_CAMERA failures=",failures)
    quit(failures)
