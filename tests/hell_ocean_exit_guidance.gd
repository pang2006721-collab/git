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
  node.set_process(false);node.set_physics_process(false)
 game.get_node("WallEntry").reset_for_replay()
 game.get_node("WallEntry").completed=true
 var link=game.get_node("OceanLink")
 var body=game.demon
 body.get_node("Host").take_control()
 game.player=body
 game.soul.global_position=Vector2(-1000,-1000)
 var mouth:Vector2=link.vortex.global_position
 var guide=link.get_node("JumpGuide")
 var boundary_hits:=0
 for x in [-500.0,-300.0,300.0,500.0]:
  body.global_position=mouth+Vector2(x,160)
  await physics_frame
  var hit=body.move_and_collide(Vector2(0,-600),true)
  check(hit!=null,"Only the opening allows upward passage")
  if hit and hit.get_collider()==link.get_node("Exit/ExitBoundaries"):boundary_hits+=1
 check(boundary_hits>=2,"Both new ceiling sides block otherwise open upward paths")
 for side in [-1.0,1.0]:
  body.global_position=mouth+Vector2(side*650,350)
  await physics_frame
  check(body.move_and_collide(Vector2(side*800,0),true)!=null,"Exit side boundaries close the corridor")
 body.global_position=mouth+Vector2(0,170)
 await physics_frame
 check(body.move_and_collide(Vector2(0,-230),true)==null,"Jumping into the hole remains unobstructed before capture")
 var rest:Vector2=guide.mouth_art.position
 guide._process(.16)
 check(guide.visible and guide.get_child_count()==0,"Nearby demon gets a cue without arrows or extra artwork")
 check(guide.mouth_art.position.y>rest.y+6,"Mouth artwork performs the first small hop")
 guide._process(.32)
 check(guide.mouth_art.position.y>rest.y+6,"Mouth artwork performs the second small hop")
 guide._process(.32)
 check(guide.mouth_art.position==rest,"Artwork rests after exactly two hops")
 body.global_position=mouth+Vector2(0,1500)
 guide._process(.1)
 check(not guide.visible and guide.mouth_art.position==rest,"Guide rests away from the exit")
 body.global_position=mouth+Vector2(0,170)
 game.dead=true
 guide._process(.1)
 check(not guide.visible,"Death hides the exit guide")
 game.dead=false
 link.stage=link.Stage.CAPTURING
 guide._process(.1)
 check(not guide.visible and guide.mouth_art.position==rest,"Capture restores the original foreground for occlusion")
 link.stage=link.Stage.HELL
 if DisplayServer.get_name()!="headless":
  root.size=Vector2i(1280,720)
  root.content_scale_size=Vector2i(1920,1080)
  root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
  var camera=Camera2D.new()
  root.add_child(camera)
  camera.make_current()
  camera.global_position=mouth+Vector2(0,200)
  camera.zoom=Vector2.ONE*1.35
  camera.force_update_scroll()
  guide._process(.1)
  await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("C:/Users/14930/Documents/Codex/2026-11-18/m/hell_exit_guide.png")
 print("HELL_OCEAN_EXIT_GUIDANCE_FAILURES=",failures)
 quit(failures)
