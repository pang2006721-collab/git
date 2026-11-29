extends SceneTree
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,message:String):
 if not ok:
  failures+=1
  push_error(message)
func run():
 var lane=load("res://scenes/enemies/pink_shark_lane.tscn").instantiate()
 root.add_child(lane)
 lane.set_physics_process(false)
 var fish=CharacterBody2D.new()
 fish.collision_layer=2
 fish.collision_mask=0
 var collision=CollisionShape2D.new()
 var shape=CircleShape2D.new()
 shape.radius=1.0
 collision.shape=shape
 fish.add_child(collision)
 root.add_child(fish)
 var camera=FollowCamera.new()
 camera.target_path=NodePath("../"+str(fish.name))
 camera.world_bounds=Rect2(0,0,1920,52000)
 root.add_child(camera)
 camera.set_process(false)
 camera.make_current()
 lane.configure(fish,camera)
 lane.position=Vector2(11,37900)
 fish.position=Vector2(1400,38000)
 var hits=[0]
 lane.player_hit.connect(func(_direction):hits[0]+=1)
 for dir in [1,-1]:
  lane.reset()
  lane.direction=dir
  lane.running=true
  lane.damage_enabled=true
  camera.zoom=Vector2.ONE*1.35
  camera.global_position=Vector2(1400,38000)
  lane._physics_process(0)
  check(is_equal_approx(lane.left_edge+lane.global_position.x,-140),"Left entrance is beyond the map wall even with a right-shifted camera")
  check(is_equal_approx(lane.right_edge+lane.global_position.x,2060),"Right entrance remains beyond the map wall")
  var initial_edges:=Vector2(lane.left_edge,lane.right_edge)
  camera.global_position.x=650
  camera.zoom=Vector2.ONE
  lane._physics_process(.01)
  check(Vector2(lane.left_edge,lane.right_edge)==initial_edges,"Moving and zooming the camera does not relocate a swimming queue")
  lane.distance=(960-lane.global_position.x-lane.left_edge) if dir>0 else (lane.right_edge-(960-lane.global_position.x))
  lane._place_pair()
  var shark=lane.lead
  var before:int=hits[0]
  fish.global_position=shark.to_global(Vector2(206,25))
  for i in 3:await physics_frame
  lane._physics_process(0)
  check(hits[0]==before+1,"Expanded body-edge contact hits in direction %d"%dir)
  lane._physics_process(0)
  check(hits[0]==before+1,"One continuous contact emits one hit")
  fish.global_position=shark.to_global(Vector2(270,0))
  for i in 3:await physics_frame
  lane._physics_process(0)
  check(hits[0]==before+1,"Visible clearance beyond the body stays safe")
  for other in lane.sharks:
   check(other.get_node("Collision").scale.is_equal_approx(Vector2(1.08,1.06)),"All four sharks use the same adjusted body hitbox")
 print("PINK_SHARK_ENTRY_CONTACT_FAILURES=",failures)
 quit(failures)
