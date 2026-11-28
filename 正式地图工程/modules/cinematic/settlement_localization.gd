extends Node
## Only authored localized lettering and number-slot layout; playback and statistics stay in the ending.
const ROOT = "res://assets/art/heaven/settlement/localized/"
const STAGES = ["hell","ocean","jungle","sky"]
const TITLE_BOXES = [Rect2(330,5380,1340,620),Rect2(330,6100,1360,310)]
const CAPTION_CENTERS = [Vector2(1000,7555),Vector2(1000,8555),Vector2(1000,9570),Vector2(1000,10615)]
var ending: Node2D
var titles: Array[Sprite2D] = []
var captions: Array[Sprite2D] = []
var slots: Array[Rect2] = []
var locale: String = ""
var layout: Dictionary
func _ready() -> void:
    GameSettings.changed.connect(_on_settings_changed)
func configure(owner_ending: Node2D, title_sprites: Array[Sprite2D]) -> void:
    ending=owner_ending
    titles=title_sprites
    layout=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"layout.json"))
    for stage in STAGES:
        var caption:=Sprite2D.new()
        caption.name="LocalizedCaption_"+stage
        caption.centered=false
        ending.world.add_child(caption)
        captions.append(caption)
        slots.append(Rect2())
    _on_settings_changed()
func _on_settings_changed() -> void:
    if not is_instance_valid(ending):return
    var selected: String=GameSettings.LANGUAGES[GameSettings.language_index]
    if selected==locale:return
    locale=selected
    for i in 2:
        var key: String=["intro","look"][i]
        titles[i].texture=load(ROOT+locale+"/"+key+".png")
        _fit(titles[i],TITLE_BOXES[i])
    for i in 4:
        var caption:=captions[i]
        caption.texture=load(ROOT+locale+"/"+STAGES[i]+".png")
        _fit(caption,Rect2(CAPTION_CENTERS[i]-Vector2(660,75),Vector2(1320,150)))
        var line: Array=layout[locale][STAGES[i]].underline
        var underline:=Rect2(Vector2(line[0],line[1]),Vector2(line[2],line[3]))
        slots[i]=Rect2(caption.position+underline.position*caption.scale,underline.size*caption.scale)
        # Keep digits above the authored underline, centered in its language-specific blank.
        ending.numbers[i].position=Vector2(slots[i].get_center().x,slots[i].position.y-46.0)
        ending.numbers[i].set_meta(&"available_width",maxf(32.0,slots[i].size.x-12.0))
    ending.set_history(ending.data)
func _fit(sprite: Sprite2D, box: Rect2) -> void:
    var size:=sprite.texture.get_size()
    var factor:=minf(box.size.x/size.x,box.size.y/size.y)
    sprite.scale=Vector2.ONE*factor
    sprite.position=box.get_center()-size*factor*.5
