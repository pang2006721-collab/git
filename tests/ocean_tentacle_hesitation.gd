extends SceneTree
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,message:String):
 if not ok:
  failures+=1
  push_error(message)
func run():
 var game=load("res://scenes/levels/formal_hell_entry.tscn").instantiate()
 root.add_child(game)
 current_scene=game
 for node in game.find_children("*","Node",true,false)+[game]:
  node.set_process(false)
  node.set_physics_process(false)
 game.get_node("WallEntry").reset_for_replay()
 game.get_node("WallEntry").completed=true
 var stage=game.get_node("OceanLink/FishStage")
 stage.activate()
 stage.host.take_control()
 stage._on_transfer_finished(stage.host)
 var fish=stage.fish
 var input=fish.get_node("Input")
 input.external_control=true
 input.clear()
 var motor=fish.get_node("Movement")
 motor.enabled=true
 var hint=game.get_node("OceanShiftReminder")
 var net=stage.get_node("BossTentacleNet")
 var row=Node2D.new()
 net.add_child(row)
 row.global_position=Vector2(0,35000)
 var arm=load("res://modules/visual/jellyfish_net_tendril.gd").new()
 arm.start=Vector2(200,0)
 arm.finish=Vector2(1700,0)
 row.add_child(arm)
 arm.sample(3.0)
 net.rows.append({"node":row,"arms":[arm],"age":3.0})
 fish.global_position=Vector2(950,35100)
 fish.velocity=Vector2.ZERO
 game.camera.set_follow_target(fish,true)
 for tick in 3:await physics_frame
 for tick in 150:hint._process(1.0/120)
 check(not hint.needed.tentacle and not hint.visible,"Idle near a barrier never triggers a hint")
 input.up_held=true
 for tick in 100:
  await physics_frame
  motor._physics_process(1.0/120)
  hint._process(1.0/120)
  if hint.needed.tentacle:break
 check(hint.needed.tentacle,"Pressing against real tentacle physics arms the Shift reminder before taking damage")
 for tick in 20:hint._process(1.0/120)
 check(hint.visible and not game.dead,"Blocked fish receives the existing nonmodal head prompt")
 hint.needed.tentacle=false
 hint._hesitation.reset()
 hint._reset_visual()
 input.clear()
 input.move_axis=1.0
 fish.global_position=Vector2(750,35115)
 fish.velocity=Vector2(160,0)
 for tick in 180:
  await physics_frame
  motor._physics_process(1.0/120)
  hint._process(1.0/120)
  if hint.needed.tentacle:break
 check(hint.needed.tentacle,"Lateral detour without upward progress also offers the Shift hint")
 hint.needed.tentacle=false
 hint._hesitation.reset()
 input.clear()
 input.move_axis=1.0
 fish.global_position=Vector2(800,35115)
 fish.velocity=Vector2.ZERO
 for tick in 20:
  fish.global_position.x+=2
  hint._process(1.0/120)
 check(not hint.needed.tentacle,"A brief normal pass is left uninterrupted")
 fish.global_position.y+=1500
 for tick in 180:hint._process(1.0/120)
 check(not hint.needed.tentacle,"Distant barriers do not prompt")
 fish.global_position=Vector2(800,35115)
 hint.learned.tentacle=true
 for tick in 180:
  fish.global_position.x+=1
  hint._process(1.0/120)
 check(not hint.needed.tentacle and not hint._wants_prompt(),"Learning the action suppresses further hesitation guidance")
 print("OCEAN_TENTACLE_HESITATION_FAILURES=",failures)
 quit(failures)
