extends SceneTree
var failures: Array[String] = []
func _initialize(): run.call_deferred()
func check(ok: bool,message: String):
    if not ok: failures.append(message); push_error(message)
func run():
    var game=load("res://scenes/levels/formal_hell_entry.tscn").instantiate()
    root.add_child(game)
    current_scene=game
    for node in game.find_children("*","Node",true,false)+[game]:
        node.set_process(false)
        node.set_physics_process(false)
    game.get_node("WallEntry").reset_for_replay()
    game.get_node("WallEntry").completed=true
    var layout=game.get_node("OceanLink/FishStage/JungleLayout")
    var body = layout.get_node("Squirrel")
    body.get_node("Host").take_control()
    body.set_physics_process(false)
    var climber = body.get_node("VineClimber")
    var motor = body.get_node("Movement")
    var reader = body.get_node("Input")
    climber.set_physics_process(false)
    motor.set_physics_process(false)
    reader.external_control = true
    for rope in layout.vines: rope.set_physics_process(false)
    check(climber.vine!=null and not motor.enabled,"Vine riding suspends the airborne jump motor")
    for press in 4:
        reader.jump_held=true
        reader.jump_pressed=true
        motor._physics_process(1.0/120)
        reader.jump_held=false
        reader.jump_pressed=false
        motor._physics_process(1.0/120)
    check(motor.air_jumps_remaining==1,"Repeated accidental jump presses while riding keep the air jump available")
    reader.jump_held = true
    climber.detach(true)
    check(motor.air_jumps_remaining==1,"Leaving a vine grants one air jump")
    body.global_position = Vector2(10000,20000)
    reader.jump_pressed = true
    motor._physics_process(1.0/120)
    check(motor.air_jumps_remaining==1,"The same held jump that leaves the rope cannot consume the air jump")
    reader.jump_held = false
    reader.jump_pressed = false
    motor._physics_process(1.0/120)
    # 甩出的短暂窗口内即使松开再误按，也保留空中跳跃。
    reader.jump_held = true
    reader.jump_pressed = true
    motor._physics_process(1.0/120)
    check(motor.air_jumps_remaining==1,"Accidental fresh press immediately after release preserves the air jump")
    reader.jump_pressed = false
    for frame in 18: motor._physics_process(1.0/120)
    check(motor.air_jumps_remaining==1,"Holding the early press never spends the saved jump later")
    reader.jump_held = false
    motor._physics_process(1.0/120)
    body.velocity = Vector2(700,300)
    reader.jump_held = true
    reader.jump_pressed = true
    motor._physics_process(1.0/120)
    check(motor.air_jumps_remaining==0 and body.velocity.y< -900,"A fresh jump press propels the falling squirrel upward exactly once")
    check(is_equal_approx(body.velocity.x,700),"Air jump preserves horizontal flight momentum")
    reader.jump_held = false
    reader.jump_pressed = false
    motor._physics_process(1.0/120)
    body.velocity.y = 300
    reader.jump_pressed = true
    reader.jump_held = true
    motor._physics_process(1.0/120)
    check(body.velocity.y>0 and motor.air_jumps_remaining==0,"A third jump is unavailable before landing or catching a vine")
    # 高速上甩时补跳也必须可感知，不能只扣次数却保持原有速度。
    motor.reset()
    reader.jump_held = false
    motor.launch_with_momentum(Vector2(875,-1900))
    var upward_before: float=body.velocity.y
    reader.jump_pressed = true
    reader.jump_held = true
    motor._physics_process(1.0/120)
    check(motor.air_jumps_remaining==0 and body.velocity.y<upward_before-140,"Air jump adds upward lift even during a fast upward vine launch")
    check(is_equal_approx(body.velocity.x,700),"Upward lift does not erase sideways launch momentum")
    reader.jump_pressed = false
    reader.jump_held = false
    body.global_position = Vector2(960,29300)
    body.velocity = Vector2(0,300)
    for frame in 120:
        await physics_frame
        motor._physics_process(1.0/120)
        if body.is_on_floor(): break
    check(body.is_on_floor() and motor.air_jumps_remaining==1,"Landing on jungle ground restores the air jump")
    motor.air_jumps_remaining = 0
    var rope = layout.vines[-2]
    body.global_position = rope.to_global(rope.rope.sample(rope.length*.6))-climber.hands_offset
    check(climber.try_grab() and motor.air_jumps_remaining==1,"Catching another thin vine restores the air jump")
    climber.detach(false)
    check(motor.air_jumps_remaining==1,"Releasing Shift keeps the restored air jump")
    print("SQUIRREL_AIR_JUMP_FAILURES=",failures.size())
    quit(0 if failures.is_empty() else 1)
