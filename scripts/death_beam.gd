extends Node2D
## Robot Boss Horizontal Death Beam.
## Combines death_beam_spawn.png (64x832, 13 vertical frames) and death_beam.png (32x832, 13 vertical frames)
## into one seamless horizontal beam running top-to-bottom (frame 0 -> 12).

const SPAWN_TEX := preload("res://assets/bosstohop/robot/death_beam_spawn.png")
const BEAM_TEX := preload("res://assets/bosstohop/robot/death_beam.png")
const TOTAL_FRAMES: int = 13
const FRAME_SIZE_SPAWN_W: float = 64.0
const FRAME_SIZE_BEAM_W: float = 32.0
const FRAME_HEIGHT: float = 64.0

var facing: float = 1.0
var damage: float = 28.0
var beam_length: float = 352.0
var fps: float = 12.0

var _elapsed: float = 0.0
var _last_frame: int = -1
var _shook: bool = false
var _hit_player: bool = false
var _warn_line: ColorRect
var _spawn_sprite: Sprite2D
var _beam_tiles: Array[Sprite2D] = []
var _player: Node2D = null


func _ready() -> void:
	z_index = 22
	var flip: bool = (facing < 0.0)

	# Thin red warning line shown only during charge frames (0..4)
	_warn_line = ColorRect.new()
	_warn_line.color = Color(1.0, 0.22, 0.18, 0.55)
	_warn_line.position = Vector2(0.0 if not flip else -beam_length, -1.5)
	_warn_line.size = Vector2(beam_length, 3.0)
	add_child(_warn_line)

	# Origin orb / muzzle sprite (64x64 per frame, 13 vertical frames)
	_spawn_sprite = Sprite2D.new()
	_spawn_sprite.texture = SPAWN_TEX
	_spawn_sprite.hframes = 1
	_spawn_sprite.vframes = TOTAL_FRAMES
	_spawn_sprite.frame = 0
	_spawn_sprite.centered = false
	_spawn_sprite.flip_h = flip
	_spawn_sprite.position = Vector2(0.0 if not flip else -FRAME_SIZE_SPAWN_W, -FRAME_HEIGHT * 0.5)
	add_child(_spawn_sprite)

	# Seamless horizontal body tiles extending from the edge of spawn_sprite
	var rem: float = maxf(0.0, beam_length - FRAME_SIZE_SPAWN_W)
	var tile_count: int = int(ceil(rem / FRAME_SIZE_BEAM_W))
	for i in range(tile_count):
		var tile := Sprite2D.new()
		tile.texture = BEAM_TEX
		tile.hframes = 1
		tile.vframes = TOTAL_FRAMES
		tile.frame = 0
		tile.centered = false
		tile.flip_h = flip
		var x_pos: float = (FRAME_SIZE_SPAWN_W + float(i) * FRAME_SIZE_BEAM_W) if not flip else -(FRAME_SIZE_SPAWN_W + float(i + 1) * FRAME_SIZE_BEAM_W)
		tile.position = Vector2(x_pos, -FRAME_HEIGHT * 0.5)
		add_child(tile)
		_beam_tiles.append(tile)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")

	var idx: int = int(floor(_elapsed * fps))
	if idx >= TOTAL_FRAMES:
		queue_free()
		return

	if idx != _last_frame:
		_last_frame = idx
		_spawn_sprite.frame = idx
		for tile: Sprite2D in _beam_tiles:
			tile.frame = idx

	# Pulse warning line while charging (frames 0..4), hide once beam fires (frame >= 5)
	if idx < 5:
		_warn_line.visible = true
		_warn_line.modulate.a = 0.35 + 0.55 * absf(sin(_elapsed * 24.0))
	else:
		_warn_line.visible = false

	# Camera shake at full beam power
	if not _shook and idx >= 7:
		_shook = true
		if _player and _player.has_method("shake_camera"):
			_player.shake_camera(4.5)

	# Active damage window while the thick beam is firing (frames 6..9)
	if not _hit_player and idx >= 6 and idx <= 9 and _player and is_instance_valid(_player):
		var p: Vector2 = _player.global_position + Vector2(0.0, -18.0)
		var dx: float = (p.x - global_position.x) * facing
		var dy: float = absf(p.y - global_position.y)
		if dx >= -8.0 and dx <= beam_length and dy <= 24.0:
			_hit_player = true
			if _player.has_method("take_hit"):
				_player.take_hit(damage, global_position.x)
