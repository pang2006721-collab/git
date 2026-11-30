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
 var layout=stage.get_node("JungleLayout")
 var body=layout.get_node("Squirrel")
 body.get_node("Host").take_control()
 game.player=body
 game.camera.zoom=Vector2.ONE*1.35
 var encounter=layout.get_node("BeeEncounter")
 var shots=[0]
 encounter.stinger_fired.connect(func():shots[0]+=1)
 for hive_name in ["Beehive07","Beehive06"]:
  body.global_position=Vector2(960,28000)
  body.velocity=Vector2(0,-350)
  game.camera.global_position=body.global_position
  encounter._spawn(layout.get_node("Beehives/"+hive_name))
  var bee=encounter.enemies().back()
  bee.set_physics_process(false)
  bee.global_position=body.global_position+Vector2(-400,550)
  var warned:=false
  var attacked:=false
  var shot_before:int=shots[0]
  var visible_circling:float=0.0
  for tick in 1000:
   await physics_frame
   body.global_position+=Vector2(0,-350.0/120)
   game.camera.global_position=body.global_position
   if bee.mode==bee.Mode.FLYING and encounter.is_on_screen(bee.global_position) and bee.global_position.distance_to(encounter.target_position())<650:
    visible_circling+=1.0/120
   bee._physics_process(1.0/120)
   if bee.is_queued_for_deletion():break
   if bee.mode==bee.Mode.WINDUP:
    check(visible_circling>=2.99,"Three visible circling seconds precede either bee warning")
    warned=true
    check(encounter.is_on_screen(bee.global_position),"Bee warning happens visibly")
   if bee.mode==bee.Mode.DARTING or shots[0]>shot_before:
    attacked=true
    break
  check(not bee.is_queued_for_deletion() and warned and attacked,"Natural "+hive_name+" approach catches a climbing player and attacks after warning")
  encounter.reset()
  await process_frame
 body.velocity=Vector2.ZERO
 body.global_position=Vector2(960,28000)
 game.camera.global_position=body.global_position
 encounter._spawn(layout.get_node("Beehives/Beehive07"))
 var bee=encounter.enemies().back()
 bee.set_physics_process(false)
 for tick in 20:
  bee.global_position=game.camera.global_position+Vector2(2500,0)
  bee._physics_process(.1)
 check(not bee.is_queued_for_deletion(),"An offscreen bee survives two seconds, even beyond the old distance cutoff")
 bee.global_position=game.camera.global_position+Vector2(-200,-120)
 bee._physics_process(.01)
 check(is_zero_approx(bee._offscreen_elapsed),"Returning visibly resets offscreen lifetime")
 var lost_position:Vector2
 bee.velocity=Vector2.ZERO
 for tick in 10:
  bee.global_position=game.camera.global_position+Vector2(0,-1200)
  lost_position=bee.global_position
  bee._physics_process(.1)
  check(bee.global_position.distance_to(lost_position)<.01,"A previously seen bee loses target instead of chasing the descending player offscreen")
 bee.global_position=game.camera.global_position+Vector2(-200,-120)
 bee._physics_process(.01)
 check(is_zero_approx(bee._offscreen_elapsed),"Reentering before timeout restores the bee")
 for tick in 29:
  bee.global_position=game.camera.global_position+Vector2(2500,0)
  bee._physics_process(.1)
 check(not bee.is_queued_for_deletion(),"A bee remains until three uninterrupted offscreen seconds")
 bee.global_position=game.camera.global_position+Vector2(2500,0)
 bee._physics_process(.11)
 check(bee.is_queued_for_deletion(),"Three uninterrupted offscreen seconds remove the bee")
 print("BEE_ENGAGEMENT_VISIBILITY_FAILURES=",failures)
 quit(failures)
