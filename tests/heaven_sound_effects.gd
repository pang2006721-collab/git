extends SceneTree
var failures := 0
var cues: Array[StringName] = []
func _initialize(): run.call_deferred()
func check(ok: bool, message: String):
    if not ok: failures+=1; push_error(message)
func run():
    var sfx = root.get_node("Sfx")
    sfx.played.connect(func(cue):cues.append(cue))
    check(sfx.levels.size()==43,"All 43 sounds loaded")
    for cue in ["heaven_suction","heaven_eject","heaven_transition","settlement_ascend","settlement_number","orange_eat","heaven_dialogue","god_dialogue","shark_dash"]:
        check(sfx.levels[cue].output_peak_db<=-3 and sfx.levels[cue].output_rms_db>=-25,"Balanced level for "+cue)
    var orange = Node2D.new()
    orange.set_script(load("res://modules/collectibles/orange_pickup.gd"))
    var art := Sprite2D.new()
    art.name="Art"
    orange.add_child(art)
    root.add_child(orange)
    var body := CharacterBody2D.new()
    root.add_child(body)
    orange.collect(body)
    orange.collect(body)
    check(cues.count(&"orange_eat")==1,"Each orange sounds once")
    orange.queue_free()
    var ending = load("res://scenes/previews/settlement_descent.tscn").instantiate()
    ending.auto_play=false
    ending.oranges_total=0
    root.add_child(ending)
    current_scene=ending
    var reaction = ending.opening.under100
    for time in [0.0,.6,.7,2.6,2.7,4.7,4.8]: reaction.sample(time)
    check(cues.count(&"heaven_dialogue")==1 and cues.count(&"god_dialogue")==2,"God and ghost dialogue each sound once")
    ending.sample(8.4)
    ending.auto_play=true
    ending._review_time=22.0-8.4-.01
    ending._process(.02)
    ending._process(.02)
    check(cues.count(&"settlement_number")==1,"Statistics pop sounds once when crossing its cue")
    ending.flight.leave_upward()
    ending.flight.leave_upward()
    check(cues.count(&"settlement_ascend")==1,"Final ascent sounds once")
    ending.queue_free()
    body.queue_free()
    await process_frame
    print("HEAVEN_SOUND_FAILURES=",failures)
    quit(failures)
