extends SceneTree
var failures:Array[String]=[]
var game:Node2D
var hint:CanvasLayer
var stage:Node2D
func _initialize():run.call_deferred()
func check(ok:bool,message:String):
    if not ok:failures.append(message);push_error(message)
func restore():
    game.get_node("OceanCheckpoint").restore_player()
    game.dead=false
    game.exit_in_progress=false
    stage.fish.global_position=game.to_global(Vector2(960,37000))
    game.get_node("DeathFlow").state=game.get_node("DeathFlow").State.PLAYING
    stage.get_node("Pacing").reset()
    for node in game.find_children("*","Node",true,false)+[game]:
        node.set_process(false)
        node.set_physics_process(false)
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
    stage=game.get_node("OceanLink/FishStage")
    hint=game.get_node("OceanStagnationHint")
    game.get_node("WallEntry").reset_for_replay()
    var flow=game.get_node("DeathFlow")
    game.died.disconnect(flow._on_death)
    restore()
    stage._on_pink_shark_hit(Vector2.RIGHT)
    check(game.dead and not hint.pending,"Normal pink shark death never gives stagnation advice")
    restore()
    stage.get_node("HeightPressure").rows[0].player_hit.emit(Vector2.RIGHT)
    check(game.dead and hint.pending and not hint.visible,"First committed pressure-shark death queues tip without covering death screen")
    check(not stage.stagnation_hit,"Damage source tag clears after the death signal")
    restore()
    flow.retry_finished.emit()
    hint._process(.49)
    check(not hint.visible,"Hint waits half a second after actual retry completion")
    hint._process(.02)
    check(hint.visible and hint.shown_once,"First retry shows tip once")
    hint._process(.4)
    if DisplayServer.get_name()!="headless":
        game.camera.adopt_view(stage.fish.global_position,Vector2.ONE*1.35)
        game.camera.make_current()
        game.get_node("TextureStreamer").set_process(true)
        await create_timer(.6).timeout
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("C:/Users/14930/Documents/Codex/2026-11-18/m/ocean-stagnation-hint-en.png")
        settings.language_index=3
        settings.changed.emit()
        hint.sample(.6)
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("C:/Users/14930/Documents/Codex/2026-11-18/m/ocean-stagnation-hint-es.png")
    settings.language_index=3
    settings.changed.emit()
    check(hint.art.texture.resource_path.ends_with("/es.png"),"Spanish uses supplied Spanish lettering")
    hint._process(4.8)
    check(hint.visible,"Reading interval remains five seconds")
    hint._process(.5)
    check(not hint.visible,"Hint bounces away after reading interval")
    stage.get_node("HeightPressure").rows[1].player_hit.emit(Vector2.LEFT)
    check(game.dead and not hint.pending,"Later pressure-shark death does not repeat tip")
    settings.language_index=old
    settings.changed.emit()
    print("OCEAN_STAGNATION_HINT_FAILURES=",failures.size())
    quit(0 if failures.is_empty() else 1)
