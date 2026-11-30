extends CanvasLayer
## 局内文字提示共用的中心回弹、语言显示和安全时机；子类判断何时需要教学。
@export_node_path("CharacterBody2D")
var body_path: NodePath = ^"OceanLink/FishStage/JungleLayout/Squirrel"
@export var retry_delay: float = .5
@export var enter_seconds: float = .38
@export var hold_seconds: float = 5.0
@export var exit_seconds: float = .28
var pending: bool = false
var age: float = -1.0
var _delay: float = 0.0
var art: Sprite2D
@onready var level: Node2D = get_parent()
@onready var flow: Node = level.get_node("DeathFlow")
@onready var body: CharacterBody2D = level.get_node(body_path)


func _ready() -> void:
	layer = 80
	art = Sprite2D.new()
	var outline := ShaderMaterial.new()
	outline.shader = preload("res://shaders/bee_hint_outline.gdshader")
	art.material = outline
	add_child(art)
	GameSettings.changed.connect(_update_language)
	_update_language()
	hide()


func _textures() -> Dictionary:
	return {}


func _update_language() -> void:
	var locale: String = GameSettings.LANGUAGES[GameSettings.language_index]
	var textures: Dictionary = _textures()
	art.texture = textures.get(locale, textures.en)
	# 本批中文、韩文原画左右镜像，使用显示翻转保留源图。
	art.flip_h = locale in ["zh", "ko"]
	var uv_rect := Vector4(0, 0, 1, 1)
	if art.texture is AtlasTexture:
		var atlas := art.texture as AtlasTexture
		var atlas_size := atlas.atlas.get_size()
		uv_rect = Vector4(atlas.region.position.x / atlas_size.x, atlas.region.position.y / atlas_size.y, atlas.region.size.x / atlas_size.x, atlas.region.size.y / atlas_size.y)
	art.material.set_shader_parameter("art_uv_rect", uv_rect)


func cancel_notice() -> void:
	pending = false
	age = -1.0
	hide()


func _can_begin() -> bool:
	return _eligible()


func _on_presented() -> void:
	pass


func _eligible() -> bool:
	return (
		is_instance_valid(flow)
		and level.visible
		and not level.dead
		and not level.exit_in_progress
		and level.player == body
		and body.get_node("Host").claimed
		and flow.state == flow.State.PLAYING
	)


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	if pending:
		if not _can_begin():
			return
		_delay = maxf(0.0, _delay - delta)
		if _delay > 0:
			return
		pending = false
		_on_presented()
		age = 0.0
		show()
	if age < 0:
		return
	if not _eligible():
		age = -1.0
		hide()
		return
	age += delta
	sample(age)


func sample(time: float) -> void:
	var size: Vector2 = get_viewport().get_visible_rect().size
	art.position = Vector2(size.x * .5, size.y * .12)
	var fit: float = minf(1220.0, size.x * .72) / art.texture.get_width()
	fit = minf(fit, size.y * .15 / art.texture.get_height())
	var pop: float = 1.0
	if time < enter_seconds:
		var u: float = clampf(time / enter_seconds, 0.0, 1.0)
		pop = 1.0 + 3.2 * pow(u - 1.0, 3) + 2.2 * pow(u - 1.0, 2)
	elif time >= enter_seconds + hold_seconds:
		var u: float = clampf((time - enter_seconds - hold_seconds) / exit_seconds, 0.0, 1.0)
		pop = lerpf(1.0, 1.12, u / .25) if u < .25 else 1.12 * (1.0 - pow((u - .25) / .75, 2))
		if u >= 1:
			age = -1.0
			hide()
	art.scale = Vector2.ONE * fit * maxf(.001, pop)
