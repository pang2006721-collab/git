extends SceneTree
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
    var count:=0
    for platform in get_nodes_in_group("hell_platforms"):
        if platform.kind!="moving":continue
        count+=1
        platform.sync_to_physics=false
        var distance:float=platform.travel.length()
        var duration:float=PI*distance/(2*platform.middle_speed)
        var dt:=1.0/120.0
        platform.reset()
        platform._physics_process(dt)
        var start_speed:float=platform.position.distance_to(platform.origin)/dt
        platform.elapsed=duration*.5-dt
        platform._physics_process(dt)
        var midpoint:Vector2=platform.position
        platform._physics_process(dt)
        var middle_speed:float=platform.position.distance_to(midpoint)/dt
        check(start_speed<middle_speed*.05,"Endpoint departure is much gentler than cruising")
        check(absf(middle_speed-platform.middle_speed)<1,"Route midpoint reaches configured peak speed")
        check(middle_speed>180,"Middle travel is faster than the old 180px/s")
        platform.elapsed=duration-dt
        platform._physics_process(dt)
        check(platform.position.distance_to(platform.origin+platform.travel)<.01,"Platform reaches its exact authored endpoint")
        var endpoint:Vector2=platform.position
        platform._physics_process(dt)
        check(platform.position.distance_to(endpoint)/dt<middle_speed*.05 and platform.direction<0,"Reversal starts slowly without an abrupt speed flip")
        for frame in 1200:
            platform._physics_process(dt)
            check(platform.progress>=0 and platform.progress<=1,"Motion stays inside its route")
        platform.reset()
        check(platform.progress==0 and platform.elapsed==0 and platform.position==platform.origin,"Retry restores original start")
        print("PLATFORM_EASE ",platform.name," endpoint_speed=",start_speed," middle_speed=",middle_speed," leg_seconds=",duration)
    check(count==5,"All five hell moving platforms use the profile")
    print("HELL_PLATFORM_EASING_FAILURES=",failures)
    quit(failures)
