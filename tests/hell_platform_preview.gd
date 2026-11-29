extends SceneTree
var failures := 0
func _initialize(): run.call_deferred()
func check(ok: bool, message: String):
    if not ok:
        failures += 1
        push_error(message)
func run():
    root.content_scale_size = Vector2i(1920,1080)
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    var game = load("res://scenes/levels/formal_hell_entry.tscn").instantiate()
    root.add_child(game)
    current_scene = game
    for node in game.find_children("*", "Node", true, false) + [game]:
        node.set_process(false)
        node.set_physics_process(false)
    game.get_node("WallEntry").reset_for_replay()
    game.get_node("WallEntry").completed = true
    game.demon.get_node("Host").take_control()
    game.player = game.demon
    game.camera.set_follow_target(game.demon)
    game.camera.zoom = Vector2.ONE * 1.35
    var preview = game.get_node("MovingPlatformPreview")
    check(preview._routes.size() == 5, "All five authored moving tracks have previews")
    game.demon.global_position = Vector2(500,51700)
    preview._process(1.0/60)
    check(game.camera.zoom.is_equal_approx(Vector2.ONE*1.35), "Starting room retains normal view")
    for name in ["Moving19", "Moving20", "Moving21", "Moving22", "Moving23"]:
        var platform = game.get_node("Platforms/" + name)
        var center: Vector2 = platform.get_parent().to_global(platform.origin + platform.travel*.5)
        game.demon.global_position = center
        for frame in 240: preview._process(1.0/60)
        check(absf(game.camera.zoom.x-1.18)<0.001, name+" settles to modest wider view")
        var zoom_before: Vector2 = game.camera.zoom
        for frame in 600:
            platform._physics_process(1.0/60)
            preview._process(1.0/60)
        check(game.camera.zoom.distance_to(zoom_before)<0.001, name+" view stays steady throughout motion")
        game.demon.global_position = Vector2(500,51700)
        for frame in 360:
            var previous: Vector2 = game.camera.zoom
            preview._process(1.0/60)
            check(game.camera.zoom.distance_to(previous)<0.008, "Returning view has no abrupt zoom step")
        check(game.camera.zoom.is_equal_approx(Vector2.ONE*1.35), "Leaving moving tracks restores original view")
    game.demon.global_position = Vector2(1500,47980)
    for frame in 240: preview._process(1.0/60)
    var route = game.get_node("RouteReveal")
    var route_entry: Vector2 = game.camera.zoom
    route._process(0.0)
    check(route.active and game.camera.zoom == route_entry, "Route reveal begins continuously from platform view")
    check(route._rest_zoom.is_equal_approx(Vector2.ONE*1.35), "Route reveal keeps the original normal zoom")
    for frame in 160:
        preview._process(1.0/60)
        route._process(1.0/60)
        if not route.active: break
    check(game.camera.zoom.is_equal_approx(Vector2.ONE*1.35), "Route reveal returns without retaining platform zoom")
    game.demon.global_position = Vector2(640,48800)
    for frame in 240: preview._process(1.0/60)
    var entering_zoom: Vector2 = game.camera.zoom
    var lava = game.get_node("LavaRiseReveal")
    lava._start()
    check(game.camera.zoom == entering_zoom, "Cinematic handoff preserves the current frame")
    check(lava._rest_zoom.is_equal_approx(Vector2.ONE*1.35), "Cinematic returns to normal view instead of adopting widened zoom")
    for frame in 150:
        preview._process(1.0/60)
        lava._process(1.0/60)
        if not lava.active: break
    check(game.camera.zoom.is_equal_approx(Vector2.ONE*1.35), "Lava cinematic restores normal zoom")
    game.demon.global_position = Vector2(640,48800)
    for frame in 180: preview._process(1.0/60)
    game.dead = true
    game.died.emit()
    check(game.camera.zoom.is_equal_approx(Vector2.ONE*1.35), "Death clears platform preview")
    print("HELL_PLATFORM_PREVIEW_FAILURES=",failures)
    quit(failures)
