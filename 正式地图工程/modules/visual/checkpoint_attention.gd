extends Sprite2D
## 未激活时靠近钻石提示：先中心弹出，再隔一阵连续轻弹两下。
@export var repeat_seconds: float = 2.8
@export var entrance_seconds: float = .38
@export var first_bounce_delay: float = 1.2
@export var hop_height: float = 7.0
@export var show_distance: float = 1100.0
var _clock: float = 0.0
var _shown: bool = false
var _rest_position: Vector2
var _rest_scale: Vector2
@onready var checkpoint: Node2D = get_parent()
func _ready() -> void:
    _rest_position = position
    _rest_scale = scale
    checkpoint.activated.connect(hide)
    hide()
func _can_show()->bool:
    var stage:Node2D=checkpoint.stage
    return not checkpoint.active and stage.active and stage.host.claimed and stage.level.player==stage.fish and not stage.level.dead and stage.fish.global_position.distance_to(checkpoint.global_position)<show_distance
func _process(delta: float) -> void:
    var wanted:=_can_show()
    if not wanted:
        _shown=false
        _clock=0.0
        position=_rest_position
        scale=_rest_scale
        hide()
        return
    if not _shown:
        _shown=true
        _clock=0.0
    _clock+=delta
    show()
    var u:=clampf(_clock/maxf(entrance_seconds,.01),0.0,1.0)
    var pop:=1.0+2.70158*pow(u-1.0,3)+1.70158*pow(u-1.0,2)
    var stretch:=1.0
    var hop:=0.0
    var repeats_at:=entrance_seconds+first_bounce_delay
    if _clock>=repeats_at:
        var phase:=fmod(_clock-repeats_at,maxf(repeat_seconds,.8))
        var beat:float=-1.0
        if phase<.28:beat=phase/.28
        elif phase>=.36 and phase<.64:beat=(phase-.36)/.28
        if beat>=0:
            stretch=1.0-.18*sin(beat*TAU)*exp(-beat*2.0)
            hop=sin(beat*PI)*hop_height
    position=_rest_position+Vector2(0,-hop)
    scale=_rest_scale*maxf(.01,pop)*Vector2(1.0/sqrt(stretch),stretch)
