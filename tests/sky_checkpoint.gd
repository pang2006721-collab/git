extends SceneTree
var failures:Array[String]=[]
func _initialize():run.call_deferred()
func check(ok:bool,message:String):
 if not ok:failures.append(message);push_error(message)
func until(predicate:Callable,seconds:float=8.0)->bool:
 var deadline:=Time.get_ticks_msec()+int(seconds*1000)
 while Time.get_ticks_msec()<deadline:
  if predicate.call():return true
  await process_frame
 return false
func shot(label:String):
 if DisplayServer.get_name()=="headless":return
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("C:/Users/14930/Documents/Codex/2026-11-18/m/sky-checkpoint-"+label+".png")
func run():
 root.size=Vector2i(1280,720)
 root.content_scale_size=Vector2i(1920,1080)
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
 var game=load("res://scenes/levels/formal_hell_entry.tscn").instantiate()
 root.add_child(game)
 current_scene=game
 for node in game.find_children("*","Node",true,false)+[game]:
  node.set_process(false)
  node.set_physics_process(false)
 game.get_node("WallEntry").reset_for_replay()
 var point=game.get_node("SkyCheckpoint")
 var bird=point.bird
 point.restore_player()
 bird.get_node("Movement").set_physics_process(false)
 bird.get_node("Input").set_physics_process(false)
 point.set_process(true)
 point.set_physics_process(true)
 point.visual.set_process(true)
 game.get_node("TextureStreamer").set_process(true)
 game.camera.set_process(false)
 game.camera.adopt_view(point.global_position+Vector2(-170,-90),Vector2.ONE*1.25)
 game.camera.make_current()
 check(point.global_position.distance_to(point.layout.to_global(point.layout.get_node("CanopyBirdStage")._spawn))<400,"Checkpoint is near the actual start of sky flight")
 check(not point.active and point.visual.parachute.visible and not point.visual.wings.visible,"Untriggered diamond floats beneath the supplied parachute")
 bird.global_position=point.global_position+Vector2(-280,0)
 var before:Vector2=point.visual.rig.position
 game.exit_in_progress=true
 await create_timer(.45).timeout
 check(point.visual.rig.position.distance_to(before)>10 and point.visual.rig.position.length()<110,"Parachute and diamond drift widely even during the transition")
 check(not point.active,"Transition drift does not activate the checkpoint")
 game.exit_in_progress=false
 check(point.visual.diamond.z_index>point.visual.parachute.z_index,"Diamond remains in front of the parachute")
 await shot("inactive")
 game.player=game.soul
 bird.global_position=point.global_position
 point._physics_process(0)
 check(not point.active,"A different controlled character cannot activate the sky save")
 game.player=bird
 bird.global_position=point.visual.rig.global_position+Vector2(30,-40)
 check(await until(func():return point.active,1),"Real bird contact activates the sky checkpoint")
 await create_timer(.17).timeout
 check(point.visual.parachute.visible and point.visual.parachute.scale.x<1,"Parachute shrinks inward before disappearing")
 check(point.visual.parachute.position.y> -70,"Parachute gathers down into the diamond")
 await shot("fold")
 await create_timer(.24).timeout
 check(not point.visual.parachute.visible and point.visual.wings.visible,"Wings pop out after the parachute is gathered")
 await shot("wing-pop")
 await create_timer(.4).timeout
 check(point.visual.wings.is_playing() and not point.visual.diamond.visible,"Activated checkpoint uses the original two wing poses")
 var observed:Dictionary={}
 for tick in 30:
  await create_timer(.02).timeout
  observed[point.visual.wings.frame]=true
 check(observed.size()==2,"Both authored flap poses animate while hovering")
 for frame in [0,1]:
  point.visual.wings.frame=frame
  var anchor:=Vector2(67,37) if frame==0 else Vector2(62,31)
  var texture:Texture2D=point.visual.wings.sprite_frames.get_frame_texture(&"flap",frame)
  var diamond_center:Vector2=point.visual.wings.to_global(anchor-texture.get_size()*.5+point.visual.wings.offset)
  check(diamond_center.distance_to(point.visual.rig.global_position)<.1,"Changing wing pose keeps the diamond center fixed")
 await shot("active")
 game.get_node("Checkpoint").active=true
 game.get_node("OceanCheckpoint").active=true
 game.get_node("JungleCheckpoint").active=true
 check(game.get_active_checkpoint()==point,"Sky save takes priority over all earlier stages")
 var flow=game.get_node("DeathFlow")
 for attempt in 2:
  point.grace_remaining=0
  bird.global_position+=Vector2(40,-150)
  game.die(&"hail")
  check(await until(func():return flow.overlay.state==flow.overlay.State.OPEN),"Sky death animation reaches the retry screen")
  flow.overlay.retry.pressed.emit()
  check(await until(func():return flow.state==flow.State.PLAYING),"Sky checkpoint retry finishes")
  game.camera.set_process(false)
  bird.get_node("Movement").set_physics_process(false)
  check(game.player==bird and bird.get_node("Host").claimed and bird.visible,"Retry restores the controlled bird")
  check(bird.global_position.distance_to(point.global_position+point.respawn_offset)<5,"Bird respawns beside the flying diamond")
  check(bird.get_node("Movement").enabled and bird.get_node("Input").enabled,"Flight and input are restored")
  check(not game.soul.visible and not game.demon.visible and not point.stage.fish.visible and not point.layout.get_node("Squirrel").visible,"Earlier characters remain hidden")
  check(point.active and point.visual.wings.visible and not point.visual.parachute.visible,"Checkpoint remains activated through retries")
  game.die(&"hail")
  check(not game.dead,"Short return protection prevents instant repeat death")
 await shot("respawn")
 print("SKY_CHECKPOINT_FAILURES=",failures.size())
 quit(0 if failures.is_empty() else 1)
