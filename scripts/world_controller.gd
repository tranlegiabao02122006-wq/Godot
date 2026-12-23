@tool
extends Node2D
## Shared controller for all 3 RPG maps (Forest, Autumn, Winter).
## Handles player spawn side (left/right entry), HUD banner, optional animated lake water, and snow particles.

const WATER_TEXTURE := preload("res://assets/animated/water_tiles_sheet.png")
const ANIMATED_PROP_SCRIPT := preload("res://scripts/animated_prop.gd")

@export var map_title: String = "MAP 1: LANG & RUNG XANH"
@export var left_spawn: Vector2 = Vector2(180, 300)
@export var right_spawn: Vector2 = Vector2(2760, 300)
@export var has_lake: bool = false
@export var has_snow: bool = false

var _time := 0.0
var _balloon: Sprite2D = null
var _balloon_base_y := 72.0


func _ready() -> void:
	_balloon = get_node_or_null("ParallaxBackground/SkyPropsLayer/HotAirBalloon")
	if _balloon:
		_balloon_base_y = _balloon.position.y

	if has_lake:
		_build_lake_water()

	if not Engine.is_editor_hint():
		if has_snow:
			_spawn_snow_effect()

		var player := get_node_or_null("Player")
		if player:
			if GameState.spawn_side == "right":
				player.global_position = right_spawn
				player.set_facing_right(false)
			else:
				player.global_position = left_spawn
				player.set_facing_right(true)
			player.set_respawn_point(left_spawn)

		var hud := get_node_or_null("HUD")
		if hud and hud.has_method("show_map_banner"):
			hud.show_map_banner(map_title)


func _process(delta: float) -> void:
	_time += delta
	if _balloon:
		_balloon.position.y = _balloon_base_y + sin(_time * 1.4) * 5.0


func _build_lake_water() -> void:
	var water_container := get_node_or_null("LakeWater")
	if not water_container:
		return
	for child in water_container.get_children():
		child.queue_free()

	for i in range(11):
		var s := Sprite2D.new()
		s.name = "Water_%d" % i
		s.texture = WATER_TEXTURE
		s.hframes = 5
		s.vframes = 3
		s.centered = false
		s.position = Vector2(2368 + i * 32, 352)
		s.modulate = Color(1.0, 1.0, 1.0, 0.88)
		s.set_script(ANIMATED_PROP_SCRIPT)
		s.set("start_frame", 0)
		s.set("end_frame", 4)
		s.set("fps", 6.0)
		water_container.add_child(s)


func _spawn_snow_effect() -> void:
	var snow := CPUParticles2D.new()
	snow.name = "Snowfall"
	snow.position = Vector2(1440, -60)
	snow.z_index = 25
	snow.amount = 180
	snow.lifetime = 6.5
	snow.preprocess = 4.0
	snow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	snow.emission_rect_extents = Vector2(1500, 10)
	snow.direction = Vector2(-0.25, 1.0)
	snow.spread = 15.0
	snow.gravity = Vector2(0, 18)
	snow.initial_velocity_min = 35.0
	snow.initial_velocity_max = 65.0
	snow.scale_amount_min = 1.5
	snow.scale_amount_max = 3.0
	snow.color = Color(0.92, 0.96, 1.0, 0.85)
	add_child(snow)
