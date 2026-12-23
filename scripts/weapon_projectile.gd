extends Area2D
## Spinning Naruto Weapon Projectile!
## Used for Player's Mana Skill (K / Right-Click) and Boss ranged weapon throws.

var direction: float = 1.0
var speed: float = 340.0
var damage: float = 30.0
var from_player: bool = true
var weapon_texture_path: String = "res://assets/naruto/weapons/dark_blade.png"
var lifetime: float = 1.15
var tint: Color = Color.WHITE

var _elapsed: float = 0.0
var _sprite: Sprite2D
var _hit_list: Array = []


func _ready() -> void:
	z_index = 14
	collision_layer = 0
	collision_mask = 4 if from_player else 2

	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 16.0 if from_player else 13.0
	col.shape = shape
	add_child(col)

	_sprite = Sprite2D.new()
	var tex: Texture2D = load(weapon_texture_path)
	_sprite.texture = tex
	_sprite.modulate = tint
	if tex:
		var max_dim := float(maxi(tex.get_width(), tex.get_height()))
		var target_px := 36.0 if from_player else 30.0
		var sc := target_px / maxf(1.0, max_dim)
		_sprite.scale = Vector2(sc, sc)
	add_child(_sprite)

	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	position.x += direction * speed * delta
	if _sprite:
		_sprite.rotation += direction * 18.0 * delta
	if _elapsed >= lifetime:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if _hit_list.has(body):
		return
	if from_player and body.is_in_group("enemy"):
		_hit_list.append(body)
		if body.has_method("take_hit"):
			var crit := randf() < GameState.get_crit_chance()
			var final_dmg := damage * (1.5 if crit else 1.0)
			body.take_hit(final_dmg, global_position.x, crit)
			var ls := GameState.get_lifesteal()
			if ls > 0.0:
				GameState.heal(final_dmg * ls)
	elif not from_player and body.is_in_group("player"):
		_hit_list.append(body)
		if body.has_method("take_hit"):
			body.take_hit(damage, global_position.x)
		queue_free()
