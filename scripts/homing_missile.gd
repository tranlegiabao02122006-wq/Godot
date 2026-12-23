extends Area2D
## Robot Boss Homing Missile.
## Curves toward the player with a bounded turn rate; explodes with epic_boom on hit,
## hitting terrain/wall, or after 3.0 seconds.

const VfxBurst := preload("res://scripts/vfx_burst.gd")

var direction: Vector2 = Vector2.RIGHT
var speed: float = 175.0
var turn_speed: float = 3.2
var damage: float = 24.0
var lifetime: float = 3.0
var explosion_radius: float = 42.0

var _elapsed: float = 0.0
var _exploded: bool = false
var _player: Node2D = null
var _visual: Node2D


func _ready() -> void:
	z_index = 18
	collision_layer = 0
	collision_mask = 1 | 2 # Terrain (1) + Player (2)
	direction = direction.normalized()
	rotation = direction.angle()

	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 6.0
	col.shape = shape
	add_child(col)

	# Crisp pixel-art rocket visual
	_visual = Node2D.new()
	add_child(_visual)
	_add_rect(Vector2(-10, -3), Vector2(4, 6), Color(0.25, 0.9, 1.0))  # Thruster glow
	_add_rect(Vector2(-6, -4), Vector2(10, 8), Color(0.22, 0.28, 0.34)) # Metal body
	_add_rect(Vector2(4, -3), Vector2(5, 6), Color(1.0, 0.28, 0.25))    # Warhead tip
	_add_rect(Vector2(-4, -2), Vector2(6, 2), Color(0.65, 0.95, 1.0))   # Energy strip

	body_entered.connect(_on_body_entered)


func _add_rect(pos: Vector2, sz: Vector2, col: Color) -> void:
	var r := ColorRect.new()
	r.position = pos
	r.size = sz
	r.color = col
	_visual.add_child(r)


func _physics_process(delta: float) -> void:
	if _exploded:
		return
	_elapsed += delta
	if _elapsed >= lifetime:
		_explode()
		return

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")

	if _player:
		var target_pos: Vector2 = _player.global_position + Vector2(0.0, -20.0)
		var desired_angle: float = (target_pos - global_position).angle()
		var current_angle: float = direction.angle()
		var new_angle: float = lerp_angle(current_angle, desired_angle, clampf(turn_speed * delta, 0.0, 1.0))
		direction = Vector2.from_angle(new_angle)
		rotation = new_angle

	global_position += direction * speed * delta

	# Tiny flame flicker
	if _visual and _visual.get_child_count() > 0:
		var thruster: ColorRect = _visual.get_child(0) as ColorRect
		thruster.scale.x = 0.8 + sin(_elapsed * 40.0) * 0.35


func _on_body_entered(body: Node2D) -> void:
	if _exploded:
		return
	if body.is_in_group("enemy"):
		return
	_explode()


func _explode() -> void:
	if _exploded:
		return
	_exploded = true
	var world: Node = get_tree().current_scene
	VfxBurst.spawn_fx(world, "epic_boom", global_position + Vector2(0, 22), 1.45)

	if _player and is_instance_valid(_player):
		if _player.global_position.distance_to(global_position) <= explosion_radius:
			if _player.has_method("take_hit"):
				_player.take_hit(damage, global_position.x)
		if _player.has_method("shake_camera"):
			_player.shake_camera(3.2)

	queue_free()
