extends Node2D
## 同一高度停留六秒后的双向粉鲨巡游；独立于普通分段队列。
const LANE=preload("res://scenes/enemies/pink_shark_lane.tscn")
const WARNING=preload("res://assets/art/ocean/jellyfish/warning.png")
@export var dwell_seconds:float=6.0
@export var height_tolerance:float=150.0
@export var warning_seconds:float=1.0
@export var lower_row_offset:float=240.0
@export var row_delay:float=.45
@export var rest_seconds:float=6.0
var elapsed:float=0.0
var anchor_y:float=0.0
var tracking:bool=false
var warning_remaining:float=0.0
var rest_remaining:float=0.0
var lower_remaining:float=0.0
var wave_active:bool=false
var _wave_origin:Vector2
var _direction:int=1
var rows:Array[Node2D]=[]
var warnings:Array[Sprite2D]=[]
@onready var stage:Node2D=get_parent()
@onready var fish:CharacterBody2D=stage.get_node("Fish")
@onready var camera:Camera2D=get_node("../../../Camera")
func _ready()->void:
    process_mode=Node.PROCESS_MODE_ALWAYS
    for i in 2:
        var row=LANE.instantiate()
        row.following_gap=460.0
        row.swim_speed=520.0
        row.single_pass=true
        add_child(row)
        row.configure(fish,camera)
        row.player_hit.connect(stage._on_pink_shark_hit)
        rows.append(row)
        var warning=Sprite2D.new()
        warning.texture=WARNING
        warning.z_as_relative=false
        warning.z_index=30
        warning.scale=Vector2.ONE*.6
        warning.hide()
        add_child(warning)
        warnings.append(warning)
func update(delta:float,eligible:bool)->void:
    rest_remaining=maxf(0.0,rest_remaining-delta)
    for row in rows:row.damage_enabled=stage.get_node("Pacing").damage_allowed()
    if wave_active:
        if lower_remaining>0:
            lower_remaining=maxf(0.0,lower_remaining-delta)
            if lower_remaining==0:
                rows[1].start_pass(_wave_origin+Vector2(0,lower_row_offset),-_direction)
                _direction=-_direction
        if lower_remaining==0 and not rows[0].running and not rows[1].running:
            wave_active=false
            rest_remaining=rest_seconds
        return
    if not eligible:
        _clear_tracking()
        return
    if warning_remaining>0:
        warning_remaining=maxf(0.0,warning_remaining-delta)
        for warning in warnings:
            warning.scale=Vector2.ONE*(.6+.09*sin(warning_remaining*TAU*3))
        if warning_remaining==0:
            for warning in warnings:warning.hide()
            wave_active=true
            lower_remaining=row_delay
            rows[0].start_pass(_wave_origin,_direction)
        return
    if rest_remaining>0:return
    if not tracking or absf(fish.global_position.y-anchor_y)>height_tolerance:
        tracking=true
        anchor_y=fish.global_position.y
        elapsed=0.0
    elapsed+=delta
    if elapsed<dwell_seconds:return
    elapsed=0.0
    tracking=false
    warning_remaining=warning_seconds
    _wave_origin=Vector2(stage.level.to_global(Vector2.ZERO).x,fish.global_position.y)
    var edges:Vector2=Vector2(camera.world_bounds.position.x,camera.world_bounds.end.x)
    var half_width:float=camera.get_viewport_rect().size.x*.5/camera.zoom.x
    var view_x:float=camera.get_screen_center_position().x
    var left_warning:float=maxf(edges.x+110,view_x-half_width+80)
    var right_warning:float=minf(edges.y-110,view_x+half_width-80)
    for i in 2:
        var dir:int=_direction if i==0 else -_direction
        warnings[i].global_position=Vector2(left_warning if dir>0 else right_warning,_wave_origin.y+i*lower_row_offset)
        warnings[i].show()
func _clear_tracking()->void:
    elapsed=0.0
    tracking=false
    warning_remaining=0.0
    for warning in warnings:warning.hide()
func finish_existing()->void:
    _clear_tracking()
    # 已经出手的鲨鱼继续游离画面，死亡不将攻击凭空消掉。
    if lower_remaining>0:
        lower_remaining=0.0
    for row in rows:row.damage_enabled=false
func reset()->void:
    _clear_tracking()
    rest_remaining=0.0
    lower_remaining=0.0
    wave_active=false
    for row in rows:row.reset()
