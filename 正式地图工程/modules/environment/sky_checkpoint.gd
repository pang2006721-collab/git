extends Node2D
## 天空开场附近的降落伞存档：接触收伞长翅，本局死亡后保留激活。
signal activated
@export var spawn_offset:=Vector2(220,-220)
@export var trigger_radius: float=70.0
@export var respawn_offset:=Vector2(-120,65)
@export var respawn_grace_seconds: float=1.5
var active: bool=false
var grace_remaining: float=0.0
@onready var level: Node2D=get_parent()
@onready var stage: Node2D=level.get_node("OceanLink/FishStage")
@onready var layout: Node2D=stage.get_node("JungleLayout")
@onready var bird: CharacterBody2D=layout.get_node("Bird")
@onready var visual: Node2D=$Visual
func _ready() -> void:
    global_position=layout.to_global(layout.get_node("CanopyBirdStage")._spawn+spawn_offset)
func _physics_process(_delta: float) -> void:
    if active or not stage.active or level.dead or level.exit_in_progress or level.player!=bird or not bird.get_node("Host").claimed:return
    var center:Vector2=bird.get_node("Collision").global_position
    var diamond_center:Vector2=visual.rig.global_position
    var nearby:Vector2=Geometry2D.get_closest_point_to_segment(center,diamond_center+Vector2(0,-130),diamond_center)
    if center.distance_to(nearby)<=trigger_radius:activate()
func activate() -> void:
    if active:return
    active=true
    visual.activate()
    Sfx.play(&"orange_eat")
    activated.emit()
func _process(delta: float) -> void:
    grace_remaining=maxf(0.0,grace_remaining-delta)
func restore_player() -> void:
    # 复用正式海底分段初始化，恢复同一只小鸟，不重播附身及树冠动画。
    level.get_node("OceanCheckpoint").restore_player()
    stage.host.reset()
    stage.fish.get_node("Patrol").stop()
    stage.fish.get_node("Input").enabled=false
    stage.fish.get_node("Movement").enabled=false
    stage.fish.get_node("Teleport").enabled=false
    stage.fish.hide()
    stage.get_node("ShoreExit").state=stage.get_node("ShoreExit").State.DEAD
    var squirrel:Node2D=layout.get_node("Squirrel")
    squirrel.get_node("VineClimber").reset()
    squirrel.get_node("Host").reset()
    squirrel.hide()
    squirrel.set_active(false)
    var possession:Node=layout.get_node("CanopyPossession")
    possession.enabled=false
    possession.state=PossessionController.State.POSSESSED
    possession.clear_selection()
    bird.get_node("Host").take_control()
    bird.get_node("Boost").reset()
    bird.global_position=global_position+respawn_offset
    bird.velocity=Vector2(0,-120)
    bird.reset_physics_interpolation()
    bird.show()
    bird.get_node("Visual").show()
    layout.get_node("CanopyBirdStage")._finished(bird.get_node("Host"))
    level.camera.zoom=Vector2.ONE*1.35
    level.camera.framing_bias=Vector2.ZERO
    level.camera.set_follow_target(bird,true)
    layout._update_nearby()
    Bgm.play_track(Bgm.Track.SKY)
func finish_return() -> void:
    grace_remaining=respawn_grace_seconds
