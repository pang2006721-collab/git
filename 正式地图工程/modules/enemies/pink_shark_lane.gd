extends Node2D
## 固定高度的鲨鱼队列：玩家抵达前从地图侧墙后起游，死亡不重置。
signal player_hit(direction: Vector2)
var single_pass: bool = false
@export var swim_speed: float = 450.0
@export var approach_distance: float = 1400.0
@export var following_gap: float = 340.0
@export var map_horizontal_bounds := Vector2(0,1920)
@export var entrance_padding: float = 140.0
@export_enum("从左到右:1","从右到左:-1") var direction: int = 1
@export var bob_amplitude: float = 14.0
@export var bob_period: float = 3.6
var running: bool = false
var damage_enabled: bool = false
var started: bool = false
var target: CharacterBody2D
var camera: Camera2D
var distance: float = 0.0
var left_edge: float = -260.0
var right_edge: float = 2180.0
var _clock: float = 0.0
var _anchors: Array
var _contacts: Dictionary = {}
@onready var sharks: Array[Node] = get_children()
@onready var lead: Area2D = $Lead
@onready var follower: Area2D = $Follower

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    _anchors = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/ocean/pink_shark/anchors.json"))
    for shark in sharks:
        var sprite: AnimatedSprite2D = shark.get_node("Art")
        sprite.frame_changed.connect(_register_frame.bind(sprite))
    reset()

func configure(player: CharacterBody2D, view: Camera2D) -> void:
    target = player
    camera = view

func _physics_process(delta: float) -> void:
    if not running: return
    if not started:
        if not damage_enabled or not is_instance_valid(camera): return
        if not is_instance_valid(target): return
        var ahead := target.global_position.y-global_position.y
        if ahead<0 or ahead>approach_distance: return
        # 使用固定地图边界，镜头横移、缩放不会把入口带到水域中间。
        var edges: Vector2=map_horizontal_bounds
        if camera is FollowCamera:
            edges=Vector2(camera.world_bounds.position.x,camera.world_bounds.end.x)
        left_edge = edges.x-global_position.x-entrance_padding
        right_edge = edges.y-global_position.x+entrance_padding
        started = true
        distance = 0.0
        _clock = 0.0
        _place_pair()
        for shark in sharks: shark.show()
        return
    distance += swim_speed*delta
    _clock += delta
    _place_pair()
    if single_pass and distance>right_edge-left_edge+following_gap*(sharks.size()-1):
        running=false
        for shark in sharks:shark.hide()
        return
    if not damage_enabled or not is_instance_valid(target): return
    var teleport := target.get_node_or_null("Teleport")
    if teleport != null and teleport.is_invulnerable(): return
    for shark in sharks:
        var id: int = shark.get_instance_id()
        if shark.overlaps_body(target):
            if not _contacts.has(id):
                _contacts[id] = true
                player_hit.emit(Vector2(float(direction),0))
        else:
            _contacts.erase(id)

func _place_pair() -> void:
    var loop_length := right_edge-left_edge+following_gap*(sharks.size()-1)
    for i in sharks.size():
        var travel := distance-i*following_gap if single_pass else fposmod(distance-i*following_gap,loop_length)
        if single_pass:sharks[i].visible=running and travel>=0 and travel<=right_edge-left_edge
        var x := left_edge+travel if direction>0 else right_edge-travel
        sharks[i].position = Vector2(x,sin(TAU*(_clock/bob_period+i*.17))*bob_amplitude)
        sharks[i].scale.x = absf(sharks[i].scale.x)*direction

func _register_frame(sprite: AnimatedSprite2D) -> void:
    var pivot: Array = _anchors[sprite.frame]
    sprite.offset = Vector2(256,256)-Vector2(pivot[0],pivot[1])

func reset() -> void:
    _contacts.clear()
    running = false
    damage_enabled = false
    started = false
    distance = 0.0
    _clock = 0.0
    _place_pair()
    for i in sharks.size():
        sharks[i].hide()
        var sprite: AnimatedSprite2D = sharks[i].get_node("Art")
        sprite.play(&"mouth")
        sprite.frame = (i*2)%6
        _register_frame(sprite)

func start_pass(at: Vector2, travel_direction: int) -> void:
    reset()
    single_pass=true
    global_position=at
    direction=travel_direction
    var edges:Vector2=map_horizontal_bounds
    if camera is FollowCamera:edges=Vector2(camera.world_bounds.position.x,camera.world_bounds.end.x)
    left_edge=edges.x-global_position.x-entrance_padding
    right_edge=edges.y-global_position.x+entrance_padding
    running=true
    started=true
    _place_pair()
