extends SceneTree
var failures:Array[String]=[]
var game:Node2D
var body:CharacterBody2D
var hint:CanvasLayer
var climber:VineClimber
var first:SwingVine
var second:SwingVine
func _initialize():run.call_deferred()
func check(ok:bool,message:String):
    if not ok:failures.append(message);push_error(message)
func grab(vine:SwingVine):
    body.velocity=Vector2.ZERO
    body.get_node("AirSpin").stop()
    body.get_node("Visual").reset()
    vine.rider_offset=Vector2(78,60)
    body.global_position=vine.to_global(Vector2(78,380))
    vine.catch(body,Vector2.ZERO,body.global_position)
    climber.adopt_vine(vine)
    climber.grabbed.emit()
func fail_transfer():
    grab(first)
    climber.detach(false)
    body.get_node("Movement").enabled=false
    body.global_position=game.get_node("JungleCheckpoint").ground_respawn_position()
    body.velocity=Vector2(0,500)
    await physics_frame
    body.move_and_slide()
    check(body.is_on_floor(),"Missed transfer fixture actually lands on existing floor")
    hint._process(0)
    body.velocity=Vector2.ZERO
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
    game.get_node("WallEntry").reset_for_replay()
    game.get_node("JungleCheckpoint").restore_player()
    for node in game.find_children("*","Node",true,false)+[game]:
        node.set_process(false)
        node.set_physics_process(false)
    hint=game.get_node("VinePositionHint")
    body=hint.body
    climber=hint.climber
    first=game.get_node("OceanLink/FishStage/JungleLayout/InteractiveVines/Vine09")
    second=game.get_node("OceanLink/FishStage/JungleLayout/InteractiveVines/Vine08")
    await fail_transfer()
    check(hint.streak==1 and not hint.pending,"One missed transfer does not nag")
    grab(first)
    climber.detach(false)
    grab(second)
    check(hint.streak==0,"Successful transfer to another vine breaks failure streak")
    climber.reset()
    grab(first)
    climber.detach(false)
    game.death_reason=&"bee"
    hint._on_death()
    check(hint.streak==0 and not hint.pending,"Bee death never counts as a missed-vine landing")
    grab(first)
    climber.detach(false)
    game.death_reason=&"fall"
    hint._on_death()
    check(hint.streak==1,"Fatal fall after a release counts as one missed transfer")
    hint.streak=0
    for i in 3:await fail_transfer()
    check(hint.pending and not hint.visible,"Three misses queue hint without covering landing")
    hint._process(1)
    check(not hint.visible,"Waits until the player grabs a vine again")
    var bee=game.get_node("BeeDeathHint")
    bee.pending=true
    bee._delay=0
    grab(first)
    hint._process(1)
    bee._process(.01)
    check(not hint.visible and bee.visible,"Bee and vine hints take turns")
    bee._process(6)
    hint._process(.51)
    check(hint.visible and not bee.visible,"Vine hint begins after bee text finishes")
    hint.sample(.6)
    check(hint.key_labels[0].text=="W" and hint.key_labels[1].text=="S","Visible keycaps show both actual controls")
    if DisplayServer.get_name()!="headless":
        game.camera.adopt_view(body.global_position+Vector2(0,-150),Vector2.ONE*1.35)
        game.camera.make_current()
        game.get_node("TextureStreamer").set_process(true)
        await create_timer(.6).timeout
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("C:/Users/14930/Documents/Codex/2026-11-18/m/vine-position-hint-en.png")
        settings.language_index=3
        settings.changed.emit()
        hint.sample(.6)
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("C:/Users/14930/Documents/Codex/2026-11-18/m/vine-position-hint-es.png")
    settings.language_index=3
    settings.changed.emit()
    check(hint.art.texture.resource_path.ends_with("/es.png"),"Spanish setting switches to authored Spanish hint")
    Input.action_press(&"possess")
    var reader=body.get_node("Input")
    reader.external_control=true
    reader.jump_held=true
    for i in 3:
        climber._physics_process(.1)
        first._physics_process(.1)
        hint._process(.1)
    check(hint.learned and not hint.visible and not hint.pending,"Real W movement along vine dismisses learned hint")
    Input.action_release(&"possess")
    reader.jump_held=false
    settings.language_index=old
    settings.changed.emit()
    print("VINE_POSITION_HINT_FAILURES=",failures.size())
    quit(0 if failures.is_empty() else 1)
