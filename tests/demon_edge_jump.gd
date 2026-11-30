extends SceneTree
var failures := 0
func _initialize():run.call_deferred()
func check(ok:bool,message:String):
 if not ok:
  failures+=1
  push_error(message)
func run():
 Engine.physics_ticks_per_second=120
 var world=Node2D.new()
 root.add_child(world)
 var ledge=StaticBody2D.new()
 ledge.collision_layer=8
 world.add_child(ledge)
 var floor_shape=CollisionShape2D.new()
 var rect=RectangleShape2D.new()
 rect.size=Vector2(240,40)
 floor_shape.shape=rect
 floor_shape.position=Vector2(0,20)
 ledge.add_child(floor_shape)
 var body=load("res://scenes/actors/demon.tscn").instantiate()
 world.add_child(body)
 for n in body.find_children("*","Node",true,false):
  n.set_process(false)
  n.set_physics_process(false)
 var motor=body.get_node("Movement")
 var reader=body.get_node("Input")
 motor.enabled=true
 check(is_equal_approx(motor.coyote_time,.16),"Only the demon scene receives 0.16-second edge grace")
 var jump_events=[0]
 motor.jumped.connect(func():jump_events[0]+=1)
 for delay_ticks in [14,19,20,24]:
  reader.clear()
  motor.reset()
  body.position=Vector2(60,-1)
  for tick in 20:
   await physics_frame
   motor._physics_process(1.0/120)
  check(body.is_on_floor(),"Demon settles on a real solid ledge")
  reader.move_axis=1.0
  for tick in 100:
   await physics_frame
   motor._physics_process(1.0/120)
   if not body.is_on_floor():break
  check(not body.is_on_floor(),"Demon really walks off the edge")
  var events_before:int=jump_events[0]
  for tick in delay_ticks:
   await physics_frame
   reader.jump_pressed=tick==delay_ticks-1
   reader.jump_held=reader.jump_pressed
   motor._physics_process(1.0/120)
  reader.jump_pressed=false
  var allowed:bool=delay_ticks<=19
  check((jump_events[0]>events_before)==allowed,"Edge jump at tick %d has correct grace boundary"%delay_ticks)
  if allowed:
   check(body.velocity.y<0,"Late edge press actually launches upward")
   reader.jump_held=false
   await physics_frame
   motor._physics_process(1.0/120)
   reader.jump_pressed=true
   reader.jump_held=true
   await physics_frame
   motor._physics_process(1.0/120)
   check(jump_events[0]==events_before+1,"Consumed edge grace cannot create a double jump")
  else:
   check(body.velocity.y>0,"Expired edge grace leaves normal falling physics")
 # 提前一帧按键后落地，原有跳跃缓冲仍能把这次输入接到下一帧。
 reader.clear()
 motor.reset()
 body.position=Vector2(0,-1)
 body.velocity=Vector2(0,240)
 reader.jump_pressed=true
 reader.jump_held=true
 var before_landing:int=jump_events[0]
 await physics_frame
 motor._physics_process(1.0/120)
 reader.jump_pressed=false
 await physics_frame
 motor._physics_process(1.0/120)
 check(jump_events[0]==before_landing+1 and body.velocity.y<0,"Press one tick before landing still triggers buffered jump")
 print("DEMON_EDGE_JUMP_FAILURES=",failures)
 quit(failures)
