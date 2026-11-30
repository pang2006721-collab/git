extends SceneTree
var failures:Array[String]=[]
var starts:int=0
func _initialize():run.call_deferred()
func check(ok:bool,message:String):
    if not ok:failures.append(message);push_error(message)
func press_numbers():
    for physical in [true,false]:
        for code in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8]:
            for down in [true,false]:
                var event=InputEventKey.new()
                event.pressed=down
                if physical:event.physical_keycode=code
                else:event.keycode=code
                Input.parse_input_event(event)
    await process_frame
    await process_frame
func run():
    var quick=root.get_node("SegmentQuickStart")
    quick.segment_started.connect(func(_index):starts+=1)
    check(not quick.has_method("_input"),"Test entry no longer listens for keyboard shortcuts")
    var menu=load("res://scenes/ui/main_menu.tscn").instantiate()
    root.add_child(menu)
    current_scene=menu
    await press_numbers()
    check(current_scene==menu and starts==0,"Numbers cannot skip from main menu")
    menu.queue_free()
    await process_frame
    var game=load("res://scenes/levels/formal_hell_entry.tscn").instantiate()
    root.add_child(game)
    current_scene=game
    game.get_node("WallEntry").reset_for_replay()
    for node in game.find_children("*","Node",true,false)+[game]:
        node.set_process(false)
        node.set_physics_process(false)
    var flow=game.get_node("DeathFlow")
    for state in [flow.State.PLAYING,flow.State.DEAD,flow.State.RETURNING,flow.State.ENTERING,flow.State.HOME]:
        flow.state=state
        await press_numbers()
        check(current_scene==game and starts==0,"Numbers cannot switch scenes during gameplay, death or transition")
    paused=true
    await press_numbers()
    check(current_scene==game and starts==0 and paused,"Numbers cannot bypass pause")
    paused=false
    print("NUMERIC_SHORTCUTS_DISABLED_FAILURES=",failures.size())
    quit(0 if failures.is_empty() else 1)
