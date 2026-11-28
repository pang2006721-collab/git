extends SceneTree
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,message:String):
    if not ok:
        failures+=1
        push_error(message)
func run():
    var fixture=Node2D.new()
    root.add_child(fixture)
    var camera=Camera2D.new()
    camera.name="Camera"
    fixture.add_child(camera)
    var map=Node2D.new()
    map.name="Map"
    fixture.add_child(map)
    var chunk=Sprite2D.new()
    chunk.centered=false
    chunk.texture=load("res://assets/art/ui/game_icon.png")
    chunk.set_meta("full_texture","res://assets/art/ui/game_icon.png")
    chunk.set_meta("pixel_height",1000)
    map.add_child(chunk)
    var streamer=load("res://modules/map/map_texture_streamer.gd").new()
    streamer.preload_margin=200
    streamer.retention_margin=800
    fixture.add_child(streamer)
    streamer.set_process(false)
    camera.position.y=500
    streamer._process(.001)
    for i in 100:
        streamer._poll_pending()
        if streamer._resident.has(chunk):break
        await process_frame
    check(streamer.is_view_ready() and streamer._resident.has(chunk),"Nearby tile loads before reveal")
    var half:float=camera.get_viewport_rect().size.y*.5/camera.zoom.y
    camera.position.y=1000+half+streamer.preload_margin+20
    streamer._process(.11)
    check(streamer._resident.has(chunk),"Crossing prefetch boundary keeps the resident tile")
    camera.position.y+=streamer.retention_margin+10
    streamer._process(.11)
    check(not streamer._resident.has(chunk) and not chunk.region_enabled,"Far tile releases its high resolution texture")
    camera.position.y=500
    streamer._process(.001)
    check(streamer._pending.has(chunk) or streamer._resident.has(chunk),"Teleport triggers immediate scan")
    for i in 100:
        streamer._poll_pending()
        if streamer._resident.has(chunk):break
        await process_frame
    check(streamer.is_view_ready(),"Returning tile becomes ready again")
    camera.zoom=Vector2.ONE*.5
    streamer._process(.001)
    check(streamer._last_view.y==.5,"Zoom triggers immediate scan")
    print("MAP_STREAMER_HYSTERESIS_FAILURES=",failures)
    quit(failures)
