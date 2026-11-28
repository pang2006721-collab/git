extends SceneTree
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,message:String):
 if not ok:
  failures+=1
  push_error(message)
func run():
 root.content_scale_size=Vector2i(1920,1080)
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
 for mode in [Window.MODE_WINDOWED,Window.MODE_FULLSCREEN]:
  root.mode=mode
  if mode==Window.MODE_WINDOWED:root.size=Vector2i(1280,720)
  var menu=load("res://scenes/ui/main_menu.tscn").instantiate()
  root.add_child(menu)
  current_scene=menu
  await process_frame
  var camera=menu.get_node("DescentCamera")
  var before:Vector2=camera.position
  menu._start_game()
  await create_timer(1.1).timeout
  var overlay=menu.get_node("LoadingOverlay")
  check(is_equal_approx(overlay.dim_strength,.42),"Homepage start retains original dim level")
  check(overlay.visible and overlay._actors.size()==5,"Five loading characters still play over the descent")
  check(absf(overlay.get_node("Layout/Dim").color.a-.42)<.01,"Start never hides the animation behind a fully black curtain")
  check(camera.position.y>before.y+30,"Original downward camera transition remains visible and moving")
  if DisplayServer.get_name()!="headless":
   await RenderingServer.frame_post_draw
   var frame=root.get_texture().get_image()
   var visible_samples:=0
   for y in [0.25,0.5,0.75]:
    for x in [0.25,0.5,0.75]:
     var pixel=frame.get_pixel(int(frame.get_width()*x),int(frame.get_height()*y))
     if maxf(pixel.r,maxf(pixel.g,pixel.b))>.08:visible_samples+=1
   check(visible_samples>=4,"Actual center screen retains scene colors in both display modes")
  print("START_VISIBLE_MODE=",mode)
  # Do not tear down the engine while Start's background scene load is still running.
  var handoff=menu.get_node("GameHandoff")
  if handoff._scene_requested:
   while ResourceLoader.load_threaded_get_status(handoff.gameplay_scene_path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
    await process_frame
   check(ResourceLoader.load_threaded_get_status(handoff.gameplay_scene_path)==ResourceLoader.THREAD_LOAD_LOADED,"Start preloads the gameplay scene successfully")
   var prepared=ResourceLoader.load_threaded_get(handoff.gameplay_scene_path)
   check(prepared!=null,"Background preload finishes before test teardown")
  menu.queue_free()
  await process_frame
 root.mode=Window.MODE_WINDOWED
 print("MAIN_MENU_START_VISIBLE_FAILURES=",failures)
 quit(failures)
