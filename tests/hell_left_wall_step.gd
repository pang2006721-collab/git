extends SceneTree
const SURFACE=preload("res://modules/environment/hell_surface.gd")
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
 var body=game.demon
 var motor=body.get_node("Movement")
 var reader=body.get_node("Input")
 body.get_node("Host").take_control()
 game.player=body
 body.get_node("Visual").show()
 game.sleeping.hide()
 game.zzz.hide()
 game.get_node("LavaRiseReveal").reset()
 check(not game.has_node("Hazards/Hazard02"),"Old wall spike and damage region are gone")
 var step=game.get_node("Terrain/LeftWallStep")
 var upper=game.get_node("Terrain/Rock09")
 body.global_position=Vector2(350,42530)
 body.velocity=Vector2.ZERO
 motor.enabled=true
 reader.clear()
 for tick in 40:
  await physics_frame
  motor._physics_process(1.0/120)
 check(body.is_on_floor(),"Demon starts on the existing lower wall ledge")
 var start:Vector2=body.global_position
 check(not step.get_node("Collision").one_way_collision,"Wall step is solid on every side")
 reader.jump_held=true
 reader.jump_pressed=true
 motor._physics_process(1.0/120)
 reader.jump_pressed=false
 var hit_underside:=false
 for tick in 140:
  await physics_frame
  motor._physics_process(1.0/120)
  if body.is_on_ceiling():hit_underside=true
  check(body.global_position.y>42318,"Jumping underneath cannot pass through the solid step")
 check(hit_underside,"Jumping underneath hits the underside")
 reader.clear()
 body.global_position=Vector2(510,42530)
 body.velocity=Vector2.ZERO
 for tick in 40:
  await physics_frame
  motor._physics_process(1.0/120)
 check(body.is_on_floor(),"Player can stand beside the step before jumping around its outer edge")
 reader.jump_held=true
 reader.jump_pressed=true
 motor._physics_process(1.0/120)
 reader.jump_pressed=false
 var reached_step:=false
 for tick in 170:
  await physics_frame
  if body.global_position.y<42250:reader.move_axis=-1.0 if body.global_position.x>410 else 0.0
  motor._physics_process(1.0/120)
  if tick>15 and body.is_on_floor():
   for index in body.get_slide_collision_count():
    if body.get_slide_collision(index).get_collider()==step:reached_step=true
   if reached_step:break
 check(reached_step,"Normal jump around the outer edge still lands on the solid wall step")
 print("STEP_JUMP start=",start," landing=",body.global_position)
 reader.jump_pressed=true
 reader.move_axis=1.0
 motor._physics_process(1.0/120)
 reader.jump_pressed=false
 var reached_upper:=false
 for tick in 180:
  await physics_frame
  reader.move_axis=1.0 if body.global_position.x<650 else 0.0
  motor._physics_process(1.0/120)
  if tick>15 and body.is_on_floor():
   for index in body.get_slide_collision_count():
    if body.get_slide_collision(index).get_collider()==upper:reached_upper=true
   if reached_upper:break
 check(reached_upper,"The new step allows a normal jump to the higher existing platform")
 check(not game.dead,"Both jumps are safe and leave no invisible spike damage")
 print("UPPER_JUMP landing=",body.global_position)
 if DisplayServer.get_name()!="headless":
  root.size=Vector2i(1280,720)
  root.content_scale_size=Vector2i(1920,1080)
  root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
  var camera=Camera2D.new()
  root.add_child(camera)
  camera.make_current()
  camera.global_position=Vector2(770,42300)
  camera.zoom=Vector2.ONE*1.35
  camera.force_update_scroll()
  await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("C:/Users/14930/Documents/Codex/2026-11-18/m/hell_left_wall_step.png")
 print("HELL_LEFT_WALL_STEP_FAILURES=",failures)
 quit(failures)
