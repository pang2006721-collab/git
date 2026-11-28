extends Node
## 本局记录；只听有效死亡信号，不在重试时清零。截图是实际游玩画面，非重演敌人 AI。
@export var recording_enabled: bool = true
@export_range(2, 12) var capture_fps: int = 8
@export var capture_delay_seconds: float = 10.0
@export var clip_seconds: float = 6.0
@export var capture_size := Vector2i(640, 360)
var deaths := {&"hell": 0, &"ocean": 0, &"jungle": 0, &"sky": 0}
var recent := {&"hell": [], &"ocean": [], &"jungle": [], &"sky": []}
var stage_seconds := {&"hell": 0.0, &"ocean": 0.0, &"jungle": 0.0, &"sky": 0.0}
var current_stage: StringName = &"hell"
var frozen: bool = false
var _clock: float = 0.0
var _capturing: bool = false
const ENCODER = preload("res://modules/cinematic/replay_frame_encoder.gd")
var _encode_job: RefCounted
var _encode_task: int = -1
var _encode_stage: StringName
var _encode_generation: int = 0
var _generation: int = 0
var _capture_view: SubViewport
var _capture_art: TextureRect
@onready var level: Node = get_parent()

func _ready() -> void:
    level.died.connect(_on_death)

func stage_for_player(body: Node) -> StringName:
    if body == null: return current_stage
    match str(body.name):
        "Demon": return &"hell"
        "Fish": return &"ocean"
        "Squirrel": return &"jungle"
        "Bird": return &"sky"
    # 附身途中使用同一个 Soul，仍归到离开的关卡。
    return current_stage

func _process(delta: float) -> void:
    _collect_encoded_frame()
    if frozen or not level.is_visible_in_tree() or level.dead or level.exit_in_progress: return
    var next_stage := stage_for_player(level.player)
    if next_stage != current_stage: _clock = 0.0
    current_stage = next_stage
    if not recording_enabled or DisplayServer.get_name() == "headless": return
    # Only controlled stage characters advance the window, not the shared transition soul.
    if level.player == null or str(level.player.name) not in ["Demon", "Fish", "Squirrel", "Bird"]: return
    var record_delta := advance_recording_window(current_stage, delta)
    if record_delta <= 0.0: return
    _clock += record_delta
    if _clock < 1.0 / capture_fps or _capturing or _encode_task != -1: return
    _clock = fmod(_clock, 1.0 / capture_fps)
    _capture(current_stage)

func advance_recording_window(stage: StringName, delta: float) -> float:
    ## Active play time persists through retries; each stage records once per run.
    var delay := maxf(0.0, capture_delay_seconds)
    var duration := maxf(0.0, clip_seconds)
    var before: float = stage_seconds[stage]
    var after := minf(before + maxf(0.0, delta), delay + duration)
    stage_seconds[stage] = after
    return clampf(after-delay, 0.0, duration)-clampf(before-delay, 0.0, duration)

func _capture(stage: StringName) -> void:
    _capturing = true
    var generation := _generation
    if not is_instance_valid(_capture_view):
        _capture_view = SubViewport.new()
        _capture_view.name = "ReplayDownsample"
        _capture_view.size = capture_size
        _capture_view.disable_3d = true
        _capture_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
        add_child(_capture_view)
        _capture_art = TextureRect.new()
        # Ignore the source minimum before assigning its texture or target size.
        # Otherwise Control clamps 640x360 to the full viewport texture size and crops it.
        _capture_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        _capture_art.stretch_mode = TextureRect.STRETCH_SCALE
        _capture_art.texture = get_viewport().get_texture()
        _capture_art.size = Vector2(capture_size)
        _capture_view.add_child(_capture_art)
    _capture_view.render_target_update_mode = SubViewport.UPDATE_ONCE
    await RenderingServer.frame_post_draw
    if generation == _generation and not frozen and level.is_visible_in_tree() and not level.dead and not level.exit_in_progress and stage == current_stage:
        var image: Image = _capture_view.get_texture().get_image()
        if not image.is_empty():
            _encode_job = ENCODER.new(image)
            _encode_stage = stage
            _encode_generation = generation
            _encode_task = WorkerThreadPool.add_task(_encode_job.encode)
    _capturing = false

func _collect_encoded_frame() -> void:
    if _encode_task == -1 or not WorkerThreadPool.is_task_completed(_encode_task): return
    WorkerThreadPool.wait_for_task_completion(_encode_task)
    if _encode_generation == _generation and not frozen and not level.dead and not level.exit_in_progress and _encode_stage == current_stage:
        append_frame(_encode_stage, _encode_job.jpeg)
    _encode_task = -1
    _encode_job = null

func _exit_tree() -> void:
    # Only teardown waits; normal frames poll completion without blocking.
    if _encode_task != -1:
        WorkerThreadPool.wait_for_task_completion(_encode_task)
        _encode_task = -1
        _encode_job = null

func append_frame(stage: StringName, jpeg: PackedByteArray) -> void:
    if not recent.has(stage) or jpeg.is_empty(): return
    var capacity: int = maxi(1, ceili(capture_fps * clip_seconds))
    if recent[stage].size() < capacity: recent[stage].append(jpeg)

func _on_death() -> void:
    _collect_encoded_frame()
    _generation += 1
    current_stage = stage_for_player(level.player)
    deaths[current_stage] += 1

func snapshot() -> Dictionary:
    var clips := {}
    for stage in deaths:
        clips[stage] = recent[stage].duplicate()
    return {"deaths": deaths.duplicate(), "clips": clips, "fps": capture_fps}
