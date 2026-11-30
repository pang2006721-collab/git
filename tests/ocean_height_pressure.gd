extends SceneTree
var failures:Array[String]=[]
func _initialize():run.call_deferred()
func check(ok:bool,message:String):
    if not ok:failures.append(message);push_error(message)
func run():
    var game=load("res://scenes/levels/formal_hell_entry.tscn").instantiate()
    root.add_child(game)
    current_scene=game
    await process_frame
    for node in game.find_children("*","Node",true,false)+[game]:
        node.set_process(false)
        node.set_physics_process(false)
    var stage=game.get_node("OceanLink/FishStage")
    var pressure=stage.get_node("HeightPressure")
    var fish=stage.fish
    fish.global_position=game.to_global(Vector2(960,37000))
    for i in 39:pressure.update(.1,true)
    check(pressure.warning_remaining==0,"No attack before four seconds")
    pressure.update(.11,true)
    check(pressure.warning_remaining>0 and pressure.warnings[0].visible,"Four seconds starts visible warning")
    var fixed_y=fish.global_position.y
    fish.global_position.y-=200
    pressure.update(1.01,true)
    check(pressure.rows[0].running and pressure.rows[0].global_position.y==fixed_y,"Warning locks original height, allowing escape")
    pressure.update(.46,true)
    check(pressure.rows[1].running and pressure.rows[0].direction==-pressure.rows[1].direction,"Second row swims in opposite direction")
    check(is_equal_approx(pressure.rows[1].global_position.y-fixed_y,240),"Lower row remains below upper row")
    pressure.finish_existing()
    check(pressure.rows[0].running and pressure.rows[1].running,"Already issued sharks persist after death")
    for row in pressure.rows:row._physics_process(20)
    pressure.update(.01,false)
    check(not pressure.wave_active and not pressure.rows[0].running,"Single pass leaves without wrapping")
    pressure.reset()
    for i in 100:
        fish.global_position.y-=20
        pressure.update(.1,true)
    check(pressure.warning_remaining==0,"Steady upward progress never triggers pressure")
    pressure.reset()
    fish.global_position.y=37000
    pressure.update(.1,true)
    for i in 39:
        fish.global_position.y=37000+200*(1+i%2)
        pressure.update(.1,true)
    pressure.update(.11,true)
    check(pressure.warning_remaining>0,"Moving down and oscillating below the record cannot reset four seconds")
    pressure.reset()
    fish.global_position.y=37000
    pressure.update(3,true)
    fish.global_position.y=36990
    pressure.update(.1,true)
    pressure.update(3.8,true)
    check(pressure.warning_remaining==0,"A genuine new highest point restarts the four second timer")
    pressure.update(.11,true)
    check(pressure.warning_remaining>0,"Four seconds without another record triggers warning")
    pressure.reset()
    pressure.update(3,true)
    pressure.update(.1,false)
    pressure.update(1.1,true)
    check(pressure.warning_remaining==0,"Protection clears accumulated dwell")
    pressure.reset()
    pressure.update(4.1,true)
    pressure.update(.1,false)
    check(not pressure.warnings[0].visible and not pressure.wave_active,"Transition cancels pending warning")
    print("OCEAN_HEIGHT_PRESSURE_FAILURES=",failures.size())
    quit(0 if failures.is_empty() else 1)
