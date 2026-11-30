extends SceneTree
var failures:Array[String]=[]
func _initialize():run.call_deferred()
func check(ok:bool,message:String):
    if not ok:failures.append(message);push_error(message)
func run():
    root.size=Vector2i(1280,720)
    root.content_scale_size=Vector2i(1920,1080)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    var settings=root.get_node("GameSettings")
    var old_language:int=settings.language_index
    settings.language_index=1
    var preview=load("res://scenes/previews/settlement_descent.tscn").instantiate()
    preview.auto_play=false
    preview.interactive=false
    root.add_child(preview)
    current_scene=preview
    var footer=preview.footer
    var source_path="C:/Users/14930/Documents/Codex/2026-11-18/m/sky-checkpoint-inactive.png"
    var clips:Dictionary={}
    if FileAccess.file_exists(source_path):
        var source=Image.load_from_file(source_path)
        clips[&"sky"]=[source.save_jpg_to_buffer()]
    preview.set_history({"deaths":{&"sky":2},"clips":clips,"fps":8})
    preview.sample(50)
    check(footer.get_parent()==preview.world,"Footer scrolls with original ending artwork")
    var bottom:float=footer.logo.position.y+footer.logo.texture.get_height()*footer.logo.scale.y*.5
    check(bottom<preview.scroll_at(50)+1080,"Logo fits within final visible area")
    check(footer.thanks.position.y>10710,"Thanks remain below all stage captions")
    check(footer.thanks.position.y+60<footer.logo.position.y-63,"Thanks and logo have breathing room")
    var regions:Array[Rect2]=[]
    for i in 4:
        settings.language_index=i
        settings.changed.emit()
        check(footer.locale==settings.LANGUAGES[i],"Footer language follows settings")
        regions.append(footer.thanks.texture.region)
        check(footer.thanks.scale.x==footer.thanks.scale.y,"Authored writing keeps its proportions")
    check(regions[0]!=regions[1] and regions[1]!=regions[2] and regions[2]!=regions[3],"All four language rows are distinct")
    settings.language_index=1
    settings.changed.emit()
    if DisplayServer.get_name()!="headless":
        await create_timer(.5).timeout
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("C:/Users/14930/Documents/Codex/2026-11-18/m/ending-thanks-zh.png")
    settings.language_index=old_language
    settings.changed.emit()
    print("SETTLEMENT_FOOTER_FAILURES=",failures.size())
    quit(0 if failures.is_empty() else 1)
