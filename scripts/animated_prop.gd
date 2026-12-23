@tool
extends Sprite2D
## Lightweight spritesheet animator for map props (Campfire, Furnace, Sawmill, Boat, Portal, Torch, Water).

@export var start_frame: int = 0
@export var end_frame: int = 5
@export var fps: float = 8.0

var _elapsed: float = 0.0


func _ready() -> void:
	frame = start_frame


func _process(delta: float) -> void:
	if fps <= 0.0 or end_frame < start_frame:
		return
	var total_frames := end_frame - start_frame + 1
	if total_frames <= 1:
		frame = start_frame
		return
	_elapsed += delta
	var idx := int(floor(_elapsed * fps)) % total_frames
	frame = start_frame + idx
