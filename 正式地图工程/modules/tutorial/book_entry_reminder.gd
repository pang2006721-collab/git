extends Node
## Periodic double-pulse uses the book's shared visual spring, never its clickable area.
@export var first_delay: float = 3.0
@export var rest_seconds: float = 7.0
@export var second_pulse_delay: float = .34
@export var strength: float = .16
var _wait: float = 3.0
var _second: float = -1.0
@onready var book: CanvasLayer=get_parent()
func _ready() -> void:
    _wait=first_delay
func _process(delta: float) -> void:
    var menu: Node=book.get_parent()
    if not is_instance_valid(book.entry) or not book.entry.is_visible_in_tree() or book.entry.disabled or book.is_open() or menu._starting or menu._settings_popup.is_open():
        _wait=first_delay
        _second=-1.0
        return
    if _second>=0.0:
        _second-=delta
        if _second<=0.0:
            book._feedback.pulse(book.entry_art,strength)
            _second=-1.0
            _wait=rest_seconds
        return
    _wait-=delta
    if _wait<=0.0:
        book._feedback.pulse(book.entry_art,strength)
        _second=second_pulse_delay
