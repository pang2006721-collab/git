extends SceneTree
const EJECT=preload("res://modules/environment/platform_respawn_ejection.gd")
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,message:String):
 if not ok:
  failures+=1
  push_error(message)
func overlaps(body:CharacterBody2D,platform:Node) -> bool:
 var rid:=body.get_rid()
 var query:=PhysicsShapeQueryParameters2D.new()
 query.shape_rid=PhysicsServer2D.body_get_shape(rid,0)
 query.transform=body.global_transform*PhysicsServer2D.body_get_shape_transform(rid,0)
 query.collision_mask=8
 for hit in body.get_world_2d().direct_space_state.intersect_shape(query):
  if hit.collider==platform:return true
 return false
func run():
 var game=load("res://scenes/levels/formal_hell_entry.tscn").instantiate()
 root.add_child(game)
 current_scene=game
 for node in game.find_children("*","Node",true,false)+[game]:
  node.set_process(false);node.set_physics_process(false)
 game.get_node("WallEntry").reset_for_replay()
 var platform=game.get_node("Platforms/Breakable09")
 var enemy=load("res://scenes/enemies/flying_demon.tscn").instantiate()
 game.add_child(enemy)
 enemy.set_physics_process(false)
 var actors=[game.demon,enemy]
 game.soul.global_position=Vector2(-1000,-1000)
 for actor in actors:actor.global_position=Vector2(-1000,-1000)
 var poly:PackedVector2Array=platform.collision.polygon.duplicate()
 var surface:=Rect2(platform.collision.to_global(poly[0]),Vector2.ZERO)
 for point in poly:surface=surface.expand(platform.collision.to_global(point))
 for actor in actors:
  for offset in [Vector2.ZERO,Vector2(-75,0),Vector2(75,0),Vector2(0,40)]:
   platform.reset()
   await physics_frame
   platform._release_pieces()
   await physics_frame
   await physics_frame
   var shape_offset:Vector2=EJECT._body_bounds(actor).get_center()-actor.global_position
   actor.global_position=surface.get_center()-shape_offset+offset
   actor.velocity=Vector2.ZERO
   await physics_frame
   platform._update_debris(platform.respawn_seconds+.01)
   await physics_frame
   await physics_frame
   check(not platform.broken and not platform.collision.disabled,"Overlap is resolved before restoring solid platform")
   check(not overlaps(actor,platform),"Player and enemy never remain embedded after respawn")
   check(actor.velocity.length()>=419,"Overlapping body receives a visible outward kick")
   check(platform.collision.polygon==poly,"Ejection never changes edited platform collision")
   actor.global_position=Vector2(-1000,-1000)
  print("RESPAWN_EJECTION_ACTOR=",actor.name)
 # Multiple actors are cleared during the same regeneration.
 platform._release_pieces()
 await physics_frame
 await physics_frame
 game.demon.global_position=surface.get_center()+Vector2(-40,56)
 enemy.global_position=surface.get_center()+Vector2(50,0)
 await physics_frame
 platform._update_debris(platform.respawn_seconds+.01)
 await physics_frame
 await physics_frame
 check(not overlaps(game.demon,platform) and not overlaps(enemy,platform),"Simultaneous player/enemy overlap is cleared")
 game.demon.global_position=Vector2(-1000,-1000)
 enemy.global_position=Vector2(-1000,-1000)
 # Bodies on the standing surface should not be kicked when they are not inside it.
 platform._release_pieces()
 await physics_frame
 await physics_frame
 var actor=game.demon
 var bounds:Rect2=EJECT._body_bounds(actor)
 actor.global_position+=Vector2(surface.get_center().x-bounds.get_center().x,surface.position.y-bounds.end.y-2)
 actor.velocity=Vector2.ZERO
 await physics_frame
 var before:Vector2=actor.global_position
 platform._update_debris(platform.respawn_seconds+.01)
 check(actor.global_position==before and actor.velocity==Vector2.ZERO,"Non-overlapping actor is not kicked")
 actor.global_position=Vector2(-1000,-1000)
 # If every destination is blocked, defer solidity rather than push into terrain.
 platform._release_pieces()
 await physics_frame
 await physics_frame
 actor.global_position=surface.get_center()+Vector2(0,56)
 var wall=StaticBody2D.new()
 wall.collision_layer=8
 var shape=CollisionShape2D.new()
 shape.shape=RectangleShape2D.new()
 shape.shape.size=Vector2(2000,2000)
 wall.add_child(shape)
 wall.global_position=surface.get_center()
 root.add_child(wall)
 await physics_frame
 await physics_frame
 platform._update_debris(platform.respawn_seconds+.01)
 check(platform.broken and platform.collision.disabled,"No safe exit delays regeneration instead of trapping a body")
 wall.queue_free()
 await physics_frame
 await physics_frame
 platform._update_debris(.01)
 await physics_frame
 await physics_frame
 check(not platform.broken and not overlaps(actor,platform),"Regeneration retries and succeeds when space becomes free")
 print("BREAKABLE_RESPAWN_EJECTION_FAILURES=",failures)
 quit(failures)
