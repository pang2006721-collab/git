extends SceneTree
var failures:Array[String]=[]
func _initialize():run.call_deferred()
func check(ok:bool,message:String):
    if not ok:failures.append(message);push_error(message)
func die_by(game:Node,reason:StringName):
    game.death_reason=reason
    game.dead=true
    game.died.emit()
func retry(game:Node):
    game.dead=false
    game.player.get_node("Defeat").reset()
    game.player.get_node("Visual").reset()
    game.get_node("DeathFlow").state=game.get_node("DeathFlow").State.PLAYING
    game.get_node("DeathFlow").retry_finished.emit()
func run():
    root.size=Vector2i(1280,720)
    root.content_scale_size=Vector2i(1920,1080)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    var settings=root.get_node("GameSettings")
    var old:int=settings.language_index
    settings.language_index=0
    settings.changed.emit()
    var game=load("res://scenes/levels/formal_hell_entry.tscn").instantiate()
    root.add_child(game)
    current_scene=game
    for node in game.find_children("*","Node",true,false)+[game]:
        node.set_process(false)
        node.set_physics_process(false)
    game.get_node("WallEntry").reset_for_replay()
    game.get_node("JungleCheckpoint").restore_player()
    var flow=game.get_node("DeathFlow")
    game.died.disconnect(flow._on_death)
    var hint=game.get_node("BeeDeathHint")
    die_by(game,&"bee")
    check(hint.streak==1 and not hint.pending,"First bee death does not nag")
    retry(game)
    die_by(game,&"bee")
    check(hint.pending and not hint.visible,"Second consecutive bee death queues, never covers death popup")
    retry(game)
    hint._process(.49)
    check(not hint.visible,"Waits for return camera to settle")
    hint._process(.02)
    check(hint.visible and hint.prompted_once,"Retry presents first tip after half a second")
    hint._process(.4)
    if DisplayServer.get_name()!="headless":
        game.get_node("TextureStreamer").set_process(true)
        await create_timer(.6).timeout
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("C:/Users/14930/Documents/Codex/2026-11-18/m/bee-offense-hint.png")
        settings.language_index=3
        settings.changed.emit()
        hint.sample(hint.age)
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("C:/Users/14930/Documents/Codex/2026-11-18/m/bee-offense-hint-es.png")
        settings.language_index=0
        settings.changed.emit()
        hint.sample(hint.age)
    hint._process(4.8)
    check(hint.visible,"Tip remains visible while the five second reading interval continues")
    hint._process(.5)
    check(not hint.visible,"Tip bounces away after five seconds of holding")
    for i in 2:
        die_by(game,&"bee")
        retry(game)
    check(not hint.pending,"Following two bee deaths do not repeat tip")
    die_by(game,&"bee")
    check(hint.pending,"Next streak of three queues next tip")
    retry(game)
    hint._process(.51)
    die_by(game,&"fall")
    check(hint.streak==0 and not hint.pending,"Other death reasons break streak and clear pending tip")
    retry(game)
    settings.language_index=3
    settings.changed.emit()
    check(hint.art.texture.resource_path.ends_with("/es.png"),"Spanish setting uses supplied Spanish art")
    settings.language_index=old
    settings.changed.emit()
    hint.pending=true
    game.get_node("OceanLink/FishStage/JungleLayout/BeeEncounter").bee_deflected()
    check(hint.learned and not hint.pending and not hint.visible,"Actual successful defense ends hint for this run")
    for i in 4:die_by(game,&"bee")
    check(not hint.pending,"Learned defense stays learned across retries")
    print("BEE_DEATH_HINT_FAILURES=",failures.size())
    quit(0 if failures.is_empty() else 1)
