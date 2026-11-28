extends RefCounted
## Worker owns this detached image. Scene nodes and textures stay on the main thread.
var image: Image
var jpeg := PackedByteArray()

func _init(frame: Image) -> void:
    image = frame

func encode() -> void:
    jpeg = image.save_jpg_to_buffer(.76)
    image = null
