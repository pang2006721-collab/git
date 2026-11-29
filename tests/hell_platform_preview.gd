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
    check(preview._sections.size() == 2, "Only the two breakable approach sections widen the view")
    game.demon.global_position = Vector2(500,51700)
    preview._process(1.0/60)
    check(game.camera.zoom.is_equal_approx(Vector2.ONE*1.35), "Starting room retains normal view")
    for name in ["Moving19", "Moving20", "Moving23"]:
        game.demon.global_position = game.get_node("Platforms/" + name).global_position
        for frame in 180: preview._process(1.0/60)
        check(game.camera.zoom.is_equal_approx(Vector2.ONE*1.35), name+" proximity alone no longer widens view")
    var pairs = [["Static06","Moving22",["Breakable17","Breakable16"]],["Static05","Moving21",["Breakable15","Breakable14","Breakable13"]]]
    for pair in pairs:
        var entry = game.get_node("Platforms/"+pair[0])
        var platform = game.get_node("Platforms/"+pair[1])
        var entry_top: Vector2 = preload("res://modules/environment/hell_surface.gd").landing_on(entry)
        check(preview._amount(entry_top+Vector2(0,110))>0.0,"Preview starts before reaching the route entrance")
        game.demon.global_position = entry_top
        for frame in 240: preview._process(1.0/60)
        check(absf(game.camera.zoom.x-1.18)<0.001, "View is already wide on the stable entrance before the first breakable")
        var attention = game.get_node("CameraAttention")
        preview.upward_peek_pixels=0.0
        game.camera.framing_bias=Vector2.ZERO
        for frame in 180: attention._process(1.0/60)
        var baseline: Vector2=game.camera.framing_bias
        preview.upward_peek_pixels=24.0
        for frame in 180: attention._process(1.0/60)
        var preview_bias: Vector2=game.camera.framing_bias
        check(preview_bias.y<baseline.y,"Each breakable approach gains a small upward look")
        check((baseline.y-preview_bias.y)*game.camera.zoom.y<=24.01,"Additional upward look stays within 24 logical screen pixels")
        check(absf(preview_bias.y*game.camera.zoom.y)<=attention.maximum_peek_pixels.y+.01,"Combined framing stays within the existing overall limit")
        check(absf(preview_bias.x-baseline.x)<.01,"Extra preview does not shift framing sideways")
        for breakable in pair[2]:
            game.demon.global_position = game.get_node("Platforms/"+breakable).global_position
            check(preview._amount(game.demon.global_position)>0.99,"View stays wide over "+breakable)
        game.demon.global_position = platform.get_parent().to_global(platform.origin+platform.travel*.5)
        for frame in 600:
            platform._physics_process(1.0/60)
            preview._process(1.0/60)
        check(absf(game.camera.zoom.x-1.18)<0.001,"Waiting for a full moving-platform cycle does not pulse zoom")
        game.demon.global_position = Vector2(500,51700)
        for frame in 360:
            var previous: Vector2 = game.camera.zoom
            preview._process(1.0/60)
            check(game.camera.zoom.distance_to(previous)<0.008,"Returning view has no abrupt zoom step")
        check(game.camera.zoom.is_equal_approx(Vector2.ONE*1.35),"Leaving the route restores normal view")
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
