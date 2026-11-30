extends Node
## 编辑器保存真实地图节点与轻量预览；运行时后台载入相机附近的原分辨率切片。
## 高清尚未完成载入时保留预览，避免黑块；离开后释放高清纹理。
@export var camera_path: NodePath = ^"../Camera"
@export var map_root_path: NodePath = ^"../Map"
@export var preload_margin: float = 1800.0
@export var retention_margin: float = 800.0
@export var scan_interval: float = 0.1
var _scan_clock: float = 0.1
var _last_view := Vector3(INF, INF, INF)
var _camera: Camera2D
var _chunks: Array[Sprite2D] = []
var _preview: Dictionary = {}
var _resident: Dictionary = {}
var _pending: Dictionary = {}


func _ready() -> void:
	_camera = get_node(camera_path)
	_collect(get_node(map_root_path))


func _collect(node: Node) -> void:
	if node is Sprite2D and node.has_meta("full_texture"):
		_chunks.append(node)
		_preview[node] = {"texture": node.texture, "scale": node.scale}
	for child in node.get_children():
		_collect(child)


func _near(chunk: Sprite2D, extra_margin: float = 0.0) -> bool:
	var half := _camera.get_viewport_rect().size.y * 0.5 / _camera.zoom.y
	var top := chunk.global_position.y
	var height := float(chunk.get_meta("pixel_height"))
	return (
		top < _camera.global_position.y + half + preload_margin + extra_margin
		and top + height > _camera.global_position.y - half - preload_margin - extra_margin
	)


func _process(delta: float) -> void:
	_scan_clock += delta
	var view := Vector3(
		_camera.global_position.y, _camera.zoom.y, _camera.get_viewport_rect().size.y
	)
	# A teleport/zoom scans immediately. Ordinary movement scans at 10 Hz;
	# existing 1800px prefetch margin covers travel between scans.
	if (
		_scan_clock >= scan_interval
		or absf(view.x - _last_view.x) > preload_margin * .5
		or view.y != _last_view.y
		or view.z != _last_view.z
	):
		_scan_clock = 0.0
		_last_view = view
		_scan_chunks()
	_poll_pending()


func _scan_chunks() -> void:
	for chunk in _chunks:
		if _near(chunk):
			if not _resident.has(chunk) and not _pending.has(chunk):
				var path: String = chunk.get_meta("runtime_texture", chunk.get_meta("full_texture"))
				var error := ResourceLoader.load_threaded_request(path, "Texture2D")
				if error == OK:
					_pending[chunk] = path
		elif _resident.has(chunk) and not _near(chunk, retention_margin):
			# Hysteresis prevents repeatedly releasing/reloading a tile at a boundary.
			chunk.texture = _preview[chunk].texture
			chunk.scale = _preview[chunk].scale
			chunk.region_enabled = false
			_resident.erase(chunk)


func _poll_pending() -> void:
	for chunk in _pending.keys():
		var path: String = _pending[chunk]
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var texture := ResourceLoader.load_threaded_get(path) as Texture2D
			if _near(chunk):
				chunk.texture = texture
				chunk.scale = Vector2.ONE
				chunk.region_enabled = true
				chunk.region_rect = Rect2(0, 1, 1920, float(chunk.get_meta("pixel_height")))
				chunk.region_filter_clip_enabled = true
				_resident[chunk] = true
			_pending.erase(chunk)
		elif (
			status == ResourceLoader.THREAD_LOAD_FAILED
			or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
		):
			push_error("地图高清切片载入失败：" + path)
			_pending.erase(chunk)


func is_view_ready() -> bool:
	## 只有镜头附近高清切片都已驻留，才允许过场揭示地图。
	for chunk in _chunks:
		if _near(chunk) and not _resident.has(chunk):
			return false
	return true
