extends SceneTree
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,message:String):
 if not ok:
  failures+=1
  push_error(message)
func run():
 root.size=Vector2i(1280,720)
 root.content_scale_size=Vector2i(1920,1080)
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
 var settings=root.get_node("GameSettings")
 var previous_path:String=settings.save_path
 var previous_index:int=settings.language_index
 settings.save_path="user://test_settlement_languages.cfg"
 settings.language_index=0
 settings._apply()
 var preview=load("res://scenes/previews/settlement_descent.tscn").instantiate()
 preview.auto_play=false
 preview.interactive=false
 root.add_child(preview)
 current_scene=preview
 var image=Image.create(640,360,false,Image.FORMAT_RGB8)
 image.fill(Color("547a9e"))
 var clip=image.save_jpg_to_buffer()
 var history={"deaths":{&"hell":0,&"ocean":1,&"jungle":9,&"sky":11},"clips":{&"hell":[clip],&"ocean":[clip],&"jungle":[clip],&"sky":[clip]},"fps":8}
 preview.set_history(history)
 var counts=["1","2","10","12"]
 for step in 4:
  var locale:String=settings.LANGUAGES[settings.language_index]
  check(preview.localization.locale==locale,"Ending follows the actual settings language")
  for i in 2:
   check(preview._titles[i].texture.resource_path.contains("/"+locale+"/"),"Congratulations and look-back artwork match settings")
  for i in 4:
   var caption:Sprite2D=preview.localization.captions[i]
   check(caption.texture.resource_path.ends_with("/"+locale+"/"+preview.STAGES[i]+".png"),"Every stage uses its matching language")
   var digits=preview.numbers[i].get_children()
   check(digits.size()==counts[i].length(),"Language changes retain each stage's attempt count")
   var slot:Rect2=preview.localization.slots[i]
   var group=preview.numbers[i]
   check(absf(group.position.x-slot.get_center().x)<.01,"Number follows language-specific blank center")
   for digit in digits:
    check(digit.position.x>=-slot.size.x*.5 and digit.position.x+digit.texture.get_width()*digit.scale.x<=slot.size.x*.5,"Number fits without covering adjacent words")
   preview.sample([22,29,36,43][i])
   check(preview.screens[i].visible,"Recorded footage remains visible with localized captions")
   if DisplayServer.get_name()!="headless":
    await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("C:/Users/14930/Documents/Codex/2026-11-18/m/settlement_languages/"+locale+"_"+str(preview.STAGES[i])+".png")
  preview.sample(14.5)
  if DisplayServer.get_name()!="headless":
   await process_frame
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png("C:/Users/14930/Documents/Codex/2026-11-18/m/settlement_languages/"+locale+"_intro.png")
  var old_texture=preview.localization.captions[0].texture
  settings.changed.emit()
  check(preview.localization.captions[0].texture==old_texture,"Unchanged-language notifications do not replace artwork")
  check(history.deaths[&"jungle"]==9,"Localization never edits statistics")
  settings.cycle_language(1)
 print("LOCALIZED_SETTLEMENT_FAILURES=",failures)
 settings.language_index=previous_index
 settings.save_path=previous_path
 settings._apply()
 quit(failures)
