extends Sprite2D
## One-shot spritesheet VFX player supporting Bosstohop and Hieuung libraries.

const FX_LIB := {
	"warning":      { "path": "res://assets/hieuung/warning.png",      "frames": 60, "fps": 90.0, "off_y": -64.0 },
	"skull_smoke":  { "path": "res://assets/hieuung/skull_smoke.png",  "frames": 12, "fps": 18.0, "off_y": -28.0 },
	"poison":       { "path": "res://assets/hieuung/poison.png",       "frames": 17, "fps": 20.0, "off_y": -28.0 },
	"absorb":       { "path": "res://assets/hieuung/absorb.png",       "frames": 31, "fps": 26.0, "off_y": -32.0 },
	"violet_boom":  { "path": "res://assets/hieuung/violet_boom.png",  "frames": 10, "fps": 18.0, "off_y": -24.0 },
	"scifi_charge": { "path": "res://assets/hieuung/scifi_charge.png", "frames": 12, "fps": 18.0, "off_y": -30.0 },
	"scifi_warp":   { "path": "res://assets/hieuung/scifi_warp.png",   "frames": 10, "fps": 20.0, "off_y": -30.0 },
	"epic_boom":    { "path": "res://assets/hieuung/epic_boom.png",    "frames": 13, "fps": 20.0, "off_y": -28.0 },
	"attack_up":    { "path": "res://assets/hieuung/attack_up.png",    "frames": 18, "fps": 20.0, "off_y": -32.0 },
	"slash_impact": { "path": "res://assets/hieuung/slash_impact.png", "frames": 7,  "fps": 20.0, "off_y": -22.0 },
}

var _elapsed: float = 0.0
var _fps: float = 16.0
var _total_frames: int = 1


func _process(delta: float) -> void:
	_elapsed += delta
	var idx: int = int(floor(_elapsed * _fps))
	if idx >= _total_frames:
		queue_free()
		return
	frame = idx


static func spawn_fx(parent: Node, fx_name: String, world_pos: Vector2, scale_val: float = 1.2, do_flip_h: bool = false) -> void:
	if not parent or not FX_LIB.has(fx_name):
		return
	var cfg: Dictionary = FX_LIB[fx_name]
	var fx: Sprite2D = _spawn_sheet(
		parent,
		str(cfg["path"]),
		int(cfg["frames"]),
		world_pos + Vector2(0.0, float(cfg["off_y"])),
		float(cfg["fps"]),
		Vector2(scale_val, scale_val)
	)
	if fx:
		fx.flip_h = do_flip_h


static func spawn_thunder(parent: Node, world_pos: Vector2, scale_val: float = 2.0) -> void:
	_spawn_sheet(parent, "res://assets/bosstohop/vfx/thunder_strike.png", 13, world_pos + Vector2(0, -60), 18.0, Vector2(scale_val, scale_val * 1.15))
	spawn_thunder_splash(parent, world_pos, scale_val * 0.8)


static func spawn_thunder_splash(parent: Node, world_pos: Vector2, scale_val: float = 1.5) -> void:
	_spawn_sheet(parent, "res://assets/bosstohop/vfx/thunder_splash.png", 14, world_pos + Vector2(0, -16), 20.0, Vector2(scale_val, scale_val))


static func spawn_fire(parent: Node, world_pos: Vector2, color_name: String = "purple", scale_val: float = 1.5) -> void:
	var path: String = "res://assets/bosstohop/vfx/fire_red.png" if color_name == "red" else "res://assets/bosstohop/vfx/fire_purple.png"
	_spawn_sheet(parent, path, 8, world_pos + Vector2(0, -24), 14.0, Vector2(scale_val, scale_val))


static func spawn_explosion(parent: Node, world_pos: Vector2, scale_val: float = 1.8) -> void:
	_spawn_sheet(parent, "res://assets/bosstohop/vfx/explosion.png", 18, world_pos + Vector2(0, -24), 20.0, Vector2(scale_val, scale_val))


static func _spawn_sheet(parent: Node, tex_path: String, count: int, world_pos: Vector2, fps: float, sc: Vector2) -> Sprite2D:
	if not parent:
		return null
	var fx := Sprite2D.new()
	fx.set_script(load("res://scripts/vfx_burst.gd"))
	fx.texture = load(tex_path)
	fx.hframes = count
	fx.vframes = 1
	fx.frame = 0
	fx.global_position = world_pos
	fx.scale = sc
	fx.z_index = 30
	fx.set("_fps", fps)
	fx.set("_total_frames", count)
	parent.add_child(fx)
	return fx
