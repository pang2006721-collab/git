extends SceneTree
var failures: Array[String] = []
func _initialize(): run.call_deferred()
func check(ok: bool, message: String):
    if not ok:
        failures.append(message)
        push_error(message)
func run():
    root.size = Vector2i(1280, 720)
    root.content_scale_size = Vector2i(1920, 1080)
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    var settings = root.get_node("GameSettings")
    var old: int = settings.language_index
    var game = load("res://scenes/levels/formal_hell_entry.tscn").instantiate()
    root.add_child(game)
    current_scene = game
    for node in game.find_children("*", "Node", true, false) + [game]:
        node.set_process(false)
        node.set_physics_process(false)
    var hints = [game.get_node("BeeDeathHint"), game.get_node("VinePositionHint"), game.get_node("OceanStagnationHint"), game.get_node("SkyAscentHint")]
    for locale_index in 4:
        settings.language_index = locale_index
        settings.changed.emit()
        var locale: String = settings.LANGUAGES[locale_index]
        for hint in hints:
            check(hint.art.texture.resource_path.ends_with("/" + locale + (".tres" if locale in ["zh", "ko"] else ".png")), "Correct supplied art for " + locale)
            check(hint.art.flip_h == (locale in ["zh", "ko"]), "Only mirrored source lettering is flipped")
            hint.sample(1.0)
            var displayed: Vector2 = hint.art.texture.get_size() * hint.art.scale
            check(displayed.x <= 1221 and displayed.y <= 163, "Localized text fits top area without stretching")
            check(is_equal_approx(hint.art.scale.x, hint.art.scale.y), "Aspect ratio retained")
        if locale in ["zh", "ko"] and DisplayServer.get_name() != "headless":
            var backdrop := ColorRect.new()
            backdrop.color = Color(.12, .17, .22)
            backdrop.size = Vector2(1920, 1080)
            var layer := CanvasLayer.new()
            layer.layer = 79
            root.add_child(layer)
            layer.add_child(backdrop)
            for i in hints.size():
                hints[i].show()
                hints[i].art.position = Vector2(960, 140 + i * 250)
            await process_frame
            await RenderingServer.frame_post_draw
            root.get_texture().get_image().save_png("C:/Users/14930/Documents/Codex/2026-11-18/m/gameplay-hints-" + locale + ".png")
            layer.queue_free()
    settings.language_index = old
    settings.changed.emit()
    game.queue_free()
    await process_frame
    print("LOCALIZED_GAMEPLAY_HINT_FAILURES=", failures.size())
    quit(0 if failures.is_empty() else 1)
