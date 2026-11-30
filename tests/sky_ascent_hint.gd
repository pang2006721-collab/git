extends SceneTree
var failures:Array[String]=[]
var game:Node2D
var hint:CanvasLayer
var bird:CharacterBody2D
var reader:PlatformerInput
var fire:Node
var flow:Node
var start:Vector2
func _initialize():run.call_deferred()
func check(ok:bool,message:String):
    if not ok:failures.append(message);push_error(message)
func restore():
    game.get_node("SkyCheckpoint").restore_player()
    game.dead=false
    game.exit_in_progress=false
    flow.state=flow.State.PLAYING
    for node in game.find_children("*","Node",true,false)+[game]:
        node.set_process(false)
        node.set_physics_process(false)
    start=bird.global_position
    reader.external_control=true
func record(mode:String,frames:int=30):
    hint._clear_history()
    for i in frames:
        reader.jump_held=mode!="tap" or i%4==0
        reader.jump_pressed=mode=="tap" and i%4==0
        reader.move_axis=1 if mode=="steer" else 0
        fire.burning=mode=="burn" and i==15
        bird.global_position=start+Vector2(i*8 if mode=="steer" or mode=="drift" else 0,-i*12)
        hint._physics_process(.1)
func run():
    root.size=Vector2i(1280,720)
    root.content_scale_size=Vector2i(1920,1080)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    var settings=root.get_node("GameSettings")
    var old:int=settings.language_index
    settings.language_index=0
    game=load("res://scenes/levels/formal_hell_entry.tscn").instantiate()
    root.add_child(game)
    current_scene=game
    flow=game.get_node("DeathFlow")
    game.died.disconnect(flow._on_death)
    hint=game.get_node("SkyAscentHint")
    bird=hint.body
    reader=bird.get_node("Input")
    fire=bird.get_node("Boost")
    game.get_node("WallEntry").reset_for_replay()
    restore()
    record("hold")
    check(hint._rushing_up(),"Sustained ascent with W is recognized")
    record("tap")
    check(hint._rushing_up(),"Repeated W taps during ascent are recognized")
    record("steer")
    check(not hint._rushing_up(),"Actual horizontal avoidance suppresses advice")
    record("drift")
    check(not hint._rushing_up(),"Horizontal momentum also counts as avoidance")
    record("burn")
    check(not hint._rushing_up(),"Recently used burning defense suppresses advice")
    record("hold",8)
    check(not hint._rushing_up(),"Short takeoff history does not misclassify a player")
    record("hold")
    game.die(&"eagle")
    check(hint.streak==0 and not hint.pending,"Non-hail death cannot trigger ascent advice")
    restore()
    record("hold")
    game.die(&"hail")
    check(game.dead and hint.streak==1 and not hint.pending,"First matching hail death only records streak")
    restore()
    record("steer")
    game.die(&"hail")
    check(hint.streak==0 and not hint.pending,"A hail death while avoiding breaks the matching streak")
    restore()
    record("hold")
    game.die(&"hail")
    check(hint.streak==1,"A fresh consecutive sequence begins after avoidance")
    restore()
    record("tap")
    game.die(&"hail")
    check(hint.pending and not hint.visible,"Second matching hail death queues one hint")
    restore()
    flow.retry_finished.emit()
    var shift=game.get_node("SkyShiftReminder")
    shift.show()
    hint._process(1)
    check(not hint.visible,"Ascent text waits for existing Shift prompt")
    shift.hide()
    hint._process(.49)
    hint._process(.02)
    check(hint.visible and hint.shown_once,"Text appears after safe retry delay")
    check(not shift._eligible(),"Shift prompt cannot overlap visible ascent text")
    hint._process(.4)
    if DisplayServer.get_name()!="headless":
        game.camera.adopt_view(bird.global_position+Vector2(0,-80),Vector2.ONE*1.35)
        game.camera.make_current()
        game.get_node("TextureStreamer").set_process(true)
        await create_timer(.6).timeout
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("C:/Users/14930/Documents/Codex/2026-11-18/m/sky-ascent-hint-en.png")
        settings.language_index=3
        settings.changed.emit()
        hint.sample(.6)
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("C:/Users/14930/Documents/Codex/2026-11-18/m/sky-ascent-hint-es.png")
    settings.language_index=3
    settings.changed.emit()
    check(hint.art.texture.resource_path.ends_with("/es.png"),"Spanish selection uses supplied Spanish art")
    hint._process(4.8)
    check(hint.visible,"Reading interval holds for five seconds")
    hint._process(.5)
    check(not hint.visible,"Text bounces out after reading interval")
    record("hold")
    game.die(&"hail")
    check(not hint.pending,"Later hail deaths do not repeat this run's advice")
    settings.language_index=old
    settings.changed.emit()
    print("SKY_ASCENT_HINT_FAILURES=",failures.size())
    quit(0 if failures.is_empty() else 1)
