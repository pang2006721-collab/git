extends Node2D
## 原画四语感谢与团队标记，跟随结算长图滚动，不参与回放和角色控制。
const THANKS = preload("res://assets/art/heaven/settlement/footer/thanks_languages.png")
const LOGO = preload("res://assets/art/heaven/settlement/footer/logo.png")
const REGIONS = {
	"zh": Rect2(17, 0, 689, 135),
	"en": Rect2(22, 152, 676, 132),
	"es": Rect2(16, 284, 667, 112),
	"ko": Rect2(0, 412, 800, 106),
}
@export var thanks_center := Vector2(960, 10800)
@export var logo_center := Vector2(960, 10970)
@export var thanks_box := Vector2(920, 120)
@export var logo_width: float = 320.0
var thanks: Sprite2D
var logo: Sprite2D
var locale: String = ""


func _ready() -> void:
	thanks = Sprite2D.new()
	thanks.name = "Thanks"
	thanks.position = thanks_center
	var white_ink := ShaderMaterial.new()
	white_ink.shader = preload("res://shaders/white_silhouette.gdshader")
	thanks.material = white_ink
	add_child(thanks)
	logo = Sprite2D.new()
	logo.name = "TeamLogo"
	logo.texture = LOGO
	logo.position = logo_center
	logo.scale = Vector2.ONE * logo_width / LOGO.get_width()
	add_child(logo)
	GameSettings.changed.connect(_update_language)
	_update_language()


func _update_language() -> void:
	var selected: String = GameSettings.LANGUAGES[GameSettings.language_index]
	if selected == locale:
		return
	locale = selected
	var art := AtlasTexture.new()
	art.atlas = THANKS
	art.region = REGIONS[locale]
	art.filter_clip = true
	thanks.texture = art
	var fit: float = minf(thanks_box.x / art.get_width(), thanks_box.y / art.get_height())
	thanks.scale = Vector2.ONE * fit
