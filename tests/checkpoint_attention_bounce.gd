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
 for n in game.find_children("*","Node",true,false)+[game]:
  n.set_process(false)
  n.set_physics_process(false)
 game.get_node("WallEntry").reset_for_replay()
 game.get_node("WallEntry").completed=true
 var stage=game.get_node("OceanLink/FishStage")
 stage.activate()
 for name in ["OceanCheckpoint","JungleCheckpoint"]:
  var point=game.get_node(name)
  var body=stage.fish if name=="OceanCheckpoint" else point.body
  body.get_node("Host").take_control()
  game.player=body
  body.global_position=point.global_position+Vector2(-300,0)
  var hint=point.get_node("Attention")
  hint._process(0)
  check(hint.visible and hint.scale.length()<.02,"New "+name+" cue starts from a tiny centered pop")
  check(hint._rest_position.length()<100,"Cue stays closer to the diamond")
  hint._process(.19)
  check(hint.scale.x>hint._rest_scale.x,"Entrance overshoots with a visible rebound")
  check(hint.position==hint._rest_position,"Entrance pop stays centered on the marker")
  hint._process(.19)
  check(hint.scale.is_equal_approx(hint._rest_scale),"Entrance settles exactly at authored size")
  hint._process(.6)
  check(hint.position==hint._rest_position,"There is a quiet interval after entrance")
  var pulses:=0
  var hopping:=false
  for frame in 300:
   hint._process(.01)
   var hop:float=hint._rest_position.y-hint.position.y
   if hop>.01 and not hopping:pulses+=1
   hopping=hop>.01
   check(hop<=7.01 and absf(hint.position.x-hint._rest_position.x)<.01,"Double bounce remains small and aligned")
  check(pulses==2,"Each quiet interval is followed by two short bounces")
  game.player=game.soul
  hint._process(.01)
  check(not hint.visible,"Leaving player context hides the cue")
  game.player=body
  hint._process(0)
  check(hint.visible and hint.scale.length()<.02,"Reappearing cue pops in again")
  point.activate()
  check(not hint.visible,"Activating the checkpoint hides the cue immediately")
  hint._process(.3)
  check(not hint.visible,"Activated cue cannot bounce back in")
 print("CHECKPOINT_ATTENTION_BOUNCE_FAILURES=",failures)
 quit(failures)
