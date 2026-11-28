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
 game.process_mode=Node.PROCESS_MODE_DISABLED
 for n in [19,20,21,22,23]:
  var platform=game.get_node("Platforms/Moving%d"%n)
  var support=game.get_node("PlatformSupports/Support%d"%n)
  var art=platform.get_node("Art")
  platform.sync_to_physics=false
  var rail:Rect2=support.get_rect()
  var cap:float=minf(rail.size.x,rail.size.y)*.5
  var vertical:bool=absf(platform.travel.y)>absf(platform.travel.x)
  var lo:Vector2=support.to_global(rail.position+Vector2.ONE*cap)
  var hi:Vector2=support.to_global(rail.end-Vector2.ONE*cap)
  var leg:float=PI*platform.travel.length()/(2*platform.middle_speed)
  for frame in 481:
   platform.elapsed=leg*2*frame/480.0
   platform._physics_process(0)
   var a:Vector2=art.to_global(art.get_rect().position)
   var b:Vector2=art.to_global(art.get_rect().end)
   if vertical:
    check(a.y>=lo.y-.05 and b.y<=hi.y+.05,"Whole vertical platform stays between rod end centers")
    check(absf(art.global_position.x-support.global_position.x)<.01,"Vertical platform stays centered on rod")
   else:
    check(a.x>=lo.x-.05 and b.x<=hi.x+.05,"Whole horizontal platform stays between rod end centers")
    check(a.y<support.global_position.y and b.y>support.global_position.y,"Horizontal rod stays behind platform")
  print("TRACK_ALIGNMENT ",platform.name," travel=",platform.travel)
 print("HELL_PLATFORM_TRACK_FAILURES=",failures)
 quit(failures)
