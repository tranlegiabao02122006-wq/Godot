extends CharacterBody2D
## Collectible loot drop (Gold coin or Health Potion) that bounces out of defeated enemies.

enum LootType { GOLD, POTION }

const FloatingText := preload("res://scripts/floating_text.gd")
const GRAVITY := 780.0

@export var loot_type: LootType = LootType.GOLD
@export var amount: int = 10

var _age := 0.0
var _collected := false
var _bob_phase := 0.0
var _visual: Node2D


func _ready() -> void:
	z_index = 11
	collision_layer = 0
	collision_mask = 1 # Collide with world terrain only
	_bob_phase = randf() * TAU

	# Ground collision
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 5.0
	col.shape = shape
	add_child(col)

	# Pickup Area2D
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2 # Player layer
	var acol := CollisionShape2D.new()
	var ashape := CircleShape2D.new()
	ashape.radius = 16.0
	acol.shape = ashape
	area.add_child(acol)
	area.body_entered.connect(_on_body_entered)
	add_child(area)

	# Crisp pixel-art procedural visual (no missing textures)
	_visual = Node2D.new()
	add_child(_visual)
	_build_visual()

	# Initial pop velocity
	velocity = Vector2(randf_range(-75.0, 75.0), randf_range(-210.0, -140.0))


func _build_visual() -> void:
	if loot_type == LootType.GOLD:
		# Golden pixel coin with dark border & shine
		_add_rect(Vector2(-5, -5), Vector2(10, 10), Color(0.25, 0.14, 0.02))
		_add_rect(Vector2(-4, -4), Vector2(8, 8), Color(1.0, 0.82, 0.12))
		_add_rect(Vector2(-2, -3), Vector2(3, 2), Color(1.0, 0.97, 0.7))
	else:
		# Ruby health potion bottle
		_add_rect(Vector2(-2, -7), Vector2(4, 3), Color(0.75, 0.72, 0.65))
		_add_rect(Vector2(-5, -4), Vector2(10, 9), Color(0.25, 0.04, 0.08))
		_add_rect(Vector2(-4, -3), Vector2(8, 7), Color(0.95, 0.15, 0.25))
		_add_rect(Vector2(-2, -2), Vector2(2, 3), Color(1.0, 0.65, 0.7))


func _add_rect(pos: Vector2, sz: Vector2, col: Color) -> void:
	var r := ColorRect.new()
	r.position = pos
	r.size = sz
	r.color = col
	_visual.add_child(r)


func _physics_process(delta: float) -> void:
	_age += delta
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		if absf(velocity.y) > 40.0:
			velocity.y = -velocity.y * 0.35
		velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)
	move_and_slide()

	if _visual:
		_visual.position.y = sin(_age * 5.0 + _bob_phase) * 2.0

	if _age > 25.0:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if _collected or _age < 0.2:
		return
	if not body.is_in_group("player"):
		return
	_collected = true
	if loot_type == LootType.GOLD:
		GameState.add_gold(amount)
		FloatingText.spawn(get_tree().current_scene, global_position, "+%d Vang" % amount, Color(1.0, 0.88, 0.25), 10)
	else:
		GameState.heal(float(amount))
		FloatingText.spawn(get_tree().current_scene, global_position, "+%d HP" % amount, Color(0.35, 1.0, 0.45), 10)
	queue_free()
