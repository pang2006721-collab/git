extends SceneTree
var failures := 0
func _initialize(): run.call_deferred()
func check(ok: bool, message: String):
    if not ok:
        failures+=1
        push_error(message)
func run():
    root.size=Vector2i(1280,720)
    root.content_scale_size=Vector2i(1920,1080)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    var frame=Image.create(640,360,false,Image.FORMAT_RGB8)
    var colors=[Color.RED,Color.GREEN,Color.BLUE,Color.YELLOW]
    for i in 4: frame.fill_rect(Rect2i((i%2)*320,(i/2)*180,320,180),colors[i])
    var jpeg=frame.save_jpg_to_buffer(.76)
    var preview=load("res://scenes/previews/settlement_descent.tscn").instantiate()
    preview.auto_play=false
    preview.interactive=false
    root.add_child(preview)
    current_scene=preview
    var clips={}
    for stage in preview.STAGES: clips[stage]=[jpeg]
    preview.set_history({"deaths":{},"clips":clips,"fps":8})
    for mode in [Window.MODE_WINDOWED,Window.MODE_FULLSCREEN]:
        root.mode=mode
        if mode==Window.MODE_WINDOWED: root.size=Vector2i(1280,720)
        await create_timer(.3).timeout
        for stage in 4:
            preview.sample([22,29,36,43][stage])
            await process_frame
            await RenderingServer.frame_post_draw
            var screen=preview.screens[stage]
            var rendered=root.get_texture().get_image()
            var full_size: Vector2=root.get_visible_rect().size
            check((Vector2(screen.texture.get_size())*screen.scale).is_equal_approx(preview.WINDOWS[stage].size),"Full recording fits the replay frame")
            check(is_equal_approx(screen.scale.x,screen.scale.y),"Display modes never squash the replay")
            for i in 4:
                var local=Vector2((i%2)*320+160,(i/2)*180+90)
                var point: Vector2=screen.get_global_transform_with_canvas()*local
                var pixel=Vector2i(point*Vector2(rendered.get_size())/full_size)
                check(Rect2i(Vector2i.ZERO,rendered.get_size()).has_point(pixel),"Replay remains inside the screen")
                if not Rect2i(Vector2i.ZERO,rendered.get_size()).has_point(pixel): continue
                var actual=rendered.get_pixelv(pixel)
                var expected: Color=colors[i]
                check(Vector3(actual.r,actual.g,actual.b).distance_to(Vector3(expected.r,expected.g,expected.b))<.15,"All four quadrants remain visible in the settlement frame")
        print("SETTLEMENT_REPLAY_MODE=",mode," PASSED_STAGES=4")
    root.mode=Window.MODE_WINDOWED
    print("SETTLEMENT_REPLAY_DISPLAY_FAILURES=",failures)
    quit(failures)
