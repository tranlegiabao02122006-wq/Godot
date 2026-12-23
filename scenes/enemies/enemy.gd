extends CharacterBody2D
## Versatile 4-type AI Enemy (goblin, mushroom, skeleton, flying_eye) from goiquai1.
## Supports Patrol -> Chase -> Attack -> Hit -> Death, mini HP bar, EXP grant, and bouncy Loot Drops.

enum State { PATROL, CHASE, ATTACK, HIT, DEAD }

const FloatingText := preload("res://scripts/floating_text.gd")
const LootScript := preload("res://scripts/loot_drop.gd")
const GRAVITY := 880.0

const CONFIGS := {
	"goblin": {
		"hp": 55.0, "dmg": 12.0, "speed": 78.0, "exp": 35, "gold": 14, "flying": false,
		"frames": { "idle": 4, "move": 8, "attack": 8, "hit": 4, "death": 4 },
		"attack_range": 36.0, "aggro_range": 200.0,
	},
	"mushroom": {
		"hp": 75.0, "dmg": 15.0, "speed": 58.0, "exp": 45, "gold": 18, "flying": false,
		"frames": { "idle": 4, "move": 8, "attack": 8, "hit": 4, "death": 4 },
		"attack_range": 34.0, "aggro_range": 185.0,
	},
	"skeleton": {
		"hp": 95.0, "dmg": 18.0, "speed": 68.0, "exp": 60, "gold": 25, "flying": false,
		"frames": { "idle": 4, "move": 4, "attack": 8, "hit": 4, "death": 4 },
		"attack_range": 42.0, "aggro_range": 220.0,
	},
	"flying_eye": {
		"hp": 65.0, "dmg": 14.0, "speed": 95.0, "exp": 50, "gold": 20, "flying": true,
		"frames": { "idle": 8, "move": 8, "attack": 8, "hit": 4, "death": 4 },
		"attack_range": 36.0, "aggro_range": 240.0,
	},
}

@export_enum("goblin", "mushroom", "skeleton", "flying_eye") var enemy_type: String = "goblin"
@export var difficulty_scale: float = 1.0
@export var patrol_distance: float = 80.0
@export var is_elite: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var hp_bg: ColorRect = $HPBarBG
@onready var hp_fill: ColorRect = $HPBarBG/HPBarFill

var _textures: Dictionary = {}
var _frames: Dictionary = {}
var _max_hp: float = 55.0
var _hp: float = 55.0
var _damage: float = 12.0
var _speed: float = 75.0
var _exp_reward: int = 35
var _gold_reward: int = 14
var _is_flying: bool = false
var _attack_range: float = 36.0
var _aggro_range: float = 200.0

var _state: State = State.PATROL
var _spawn_pos: Vector2
var _patrol_dir: float = 1.0
var _facing: float = 1.0
var _anim_name: String = "idle"
var _anim_time: float = 0.0
var _attack_cooldown: float = 0.0
var _jump_cooldown: float = 0.0
var _turn_cooldown: float = 0.0
var _did_attack_hit: bool = false
var _hover_time: float = 0.0
var _player: Node2D = null

const JUMP_VELOCITY: float = -355.0
const HORIZ_DEADZONE: float = 22.0


func _ready() -> void:
	add_to_group("enemy")
	_spawn_pos = global_position
	_hover_time = randf() * TAU

	var cfg: Dictionary = CONFIGS.get(enemy_type, CONFIGS["goblin"])
	var elite_mult := 1.55 if is_elite else 1.0
	_max_hp = roundf(cfg["hp"] * difficulty_scale * elite_mult)
	_hp = _max_hp
	_damage = roundf(cfg["dmg"] * difficulty_scale * (1.25 if is_elite else 1.0))
	_speed = cfg["speed"] * (1.1 if is_elite else 1.0)
	_exp_reward = int(round(cfg["exp"] * difficulty_scale * elite_mult))
	_gold_reward = int(round(cfg["gold"] * difficulty_scale * elite_mult))
	_is_flying = cfg["flying"]
	_attack_range = cfg["attack_range"]
	_aggro_range = cfg["aggro_range"]
	_frames = cfg["frames"]

	if is_elite:
		sprite.modulate = Color(1.0, 0.82, 0.82)
		sprite.scale = Vector2(1.15, 1.15)

	var base_path := "res://assets/enemies/%s/" % enemy_type
	for key in ["idle", "move", "attack", "hit", "death"]:
		_textures[key] = load(base_path + key + ".png")

	_set_anim("move")
	_update_hp_bar()


func _physics_process(delta: float) -> void:
	if _state == State.DEAD:
		if not _is_flying and not is_on_floor():
			velocity.y += GRAVITY * delta
		else:
			velocity = Vector2.ZERO
		move_and_slide()
		_tick_animation(delta)
		return

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")

	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_jump_cooldown = maxf(0.0, _jump_cooldown - delta)
	_turn_cooldown = maxf(0.0, _turn_cooldown - delta)
	_hover_time += delta

	if not _is_flying and not is_on_floor():
		velocity.y += GRAVITY * delta

	var dist_to_player := INF
	var to_player := Vector2.ZERO
	if _player:
		to_player = _player.global_position - global_position
		dist_to_player = to_player.length()

	match _state:
		State.PATROL:
			if dist_to_player <= _aggro_range:
				_state = State.CHASE
			else:
				if _is_flying:
					velocity.x = _patrol_dir * (_speed * 0.65)
					velocity.y = sin(_hover_time * 3.0) * 28.0
				else:
					velocity.x = _patrol_dir * (_speed * 0.6)
					# Turn around cleanly at walls or ledges to stay in patrol zone
					if _turn_cooldown <= 0.0:
						var hit_wall: bool = is_on_wall()
						var has_floor_ahead: bool = true
						if is_on_floor():
							has_floor_ahead = test_move(global_transform.translated(Vector2(_patrol_dir * 16.0, 0.0)), Vector2(0.0, 22.0))
						if hit_wall or not has_floor_ahead:
							_patrol_dir = -_patrol_dir
							_turn_cooldown = 0.35
				if absf(global_position.x - _spawn_pos.x) > patrol_distance:
					_patrol_dir = -signf(global_position.x - _spawn_pos.x)
				_facing = _patrol_dir
				_set_anim("move")

		State.CHASE:
			if dist_to_player > _aggro_range * 1.45:
				_state = State.PATROL
			elif dist_to_player <= _attack_range and absf(to_player.y) <= 34.0 and _attack_cooldown <= 0.0:
				_state = State.ATTACK
				_did_attack_hit = false
				if absf(to_player.x) > 8.0:
					_facing = 1.0 if to_player.x >= 0.0 else -1.0
				velocity.x = 0.0
				if _is_flying:
					velocity.y = 0.0
				_set_anim("attack", true)
			else:
				if _is_flying:
					if absf(to_player.x) > 14.0:
						_facing = 1.0 if to_player.x >= 0.0 else -1.0
					var desired := to_player.normalized() * _speed
					velocity = velocity.lerp(desired, 5.0 * delta)
					_set_anim("move")
				else:
					# Prevent jittering left-right when player stands directly above or overlapping
					if absf(to_player.x) < HORIZ_DEADZONE:
						velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
						if to_player.y < -30.0 and to_player.y > -140.0 and is_on_floor() and _jump_cooldown <= 0.0:
							velocity.y = JUMP_VELOCITY
							_jump_cooldown = 0.9
						_set_anim("idle")
					else:
						var dir_x: float = 1.0 if to_player.x >= 0.0 else -1.0
						_facing = dir_x
						velocity.x = dir_x * _speed
						# Jump over obstacles/steps while chasing!
						if is_on_floor() and _jump_cooldown <= 0.0:
							var blocked_ahead: bool = is_on_wall() or test_move(global_transform, Vector2(dir_x * 12.0, 0.0))
							var player_higher_nearby: bool = (to_player.y < -36.0 and to_player.y > -140.0 and absf(to_player.x) < 95.0)
							if blocked_ahead or player_higher_nearby:
								velocity.y = JUMP_VELOCITY
								_jump_cooldown = 0.75
						_set_anim("move")

		State.ATTACK:
			velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
			if _is_flying:
				velocity.y = move_toward(velocity.y, 0.0, 400.0 * delta)

		State.HIT:
			velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)
			if _is_flying:
				velocity.y = move_toward(velocity.y, 0.0, 350.0 * delta)

	sprite.flip_h = (_facing < 0.0)
	move_and_slide()
	_tick_animation(delta)


func take_hit(damage: float, attacker_x: float, is_crit: bool = false) -> void:
	if _state == State.DEAD:
		return
	_hp = maxf(0.0, _hp - damage)
	_update_hp_bar()

	var knock_dir := 1.0 if global_position.x >= attacker_x else -1.0
	velocity = Vector2(knock_dir * 130.0, -90.0 if not _is_flying else -40.0)

	var popup_color := Color(1.0, 0.85, 0.2) if is_crit else Color(1.0, 1.0, 1.0)
	var popup_text := "%d!" % int(damage) if is_crit else "%d" % int(damage)
	FloatingText.spawn(get_tree().current_scene, global_position + Vector2(0, -34), popup_text, popup_color, 12 if is_crit else 10)

	# Brief white flash
	var base_mod := Color(1.0, 0.82, 0.82) if is_elite else Color.WHITE
	sprite.modulate = Color(2.0, 2.0, 2.0)
	var tw := create_tween()
	tw.tween_property(sprite, "modulate", base_mod, 0.14)

	if _hp <= 0.0:
		_die()
	else:
		_state = State.HIT
		_set_anim("hit", true)


func _die() -> void:
	_state = State.DEAD
	collision_layer = 0
	hp_bg.visible = false
	_set_anim("death", true)

	# Grant EXP & drop loot
	GameState.kills += 1
	GameState.add_exp(_exp_reward)
	FloatingText.spawn(get_tree().current_scene, global_position + Vector2(0, -48), "+%d EXP" % _exp_reward, Color(0.45, 0.9, 1.0), 10)
	_spawn_loot()


func _spawn_loot() -> void:
	var world := get_tree().current_scene
	if not world:
		return

	# Spawn 1-2 Gold Coins
	var coin_count := 2 if is_elite else 1
	for i in range(coin_count):
		var coin := CharacterBody2D.new()
		coin.set_script(LootScript)
		coin.global_position = global_position + Vector2(0, -14)
		coin.set("loot_type", 0) # GOLD
		coin.set("amount", int(round(_gold_reward / float(coin_count))))
		world.call_deferred("add_child", coin)

	# 35% chance to drop a Health Potion
	if randf() < 0.35:
		var potion := CharacterBody2D.new()
		potion.set_script(LootScript)
		potion.global_position = global_position + Vector2(0, -16)
		potion.set("loot_type", 1) # POTION
		potion.set("amount", int(round(GameState.max_health * 0.3)))
		world.call_deferred("add_child", potion)

	# 20% chance for Elite enemies to unlock a random unowned rare weapon
	if is_elite and randf() < 0.2:
		var pool: Array[String] = ["katana_kusanagi", "gold_blade", "trident_staff", "hidan_scythe", "nunoboko_sword"]
		var locked: Array[String] = []
		for wid in pool:
			if not GameState.owned_weapons.has(wid):
				locked.append(wid)
		if not locked.is_empty():
			var drop_id: String = locked[randi() % locked.size()]
			GameState.unlock_weapon(drop_id)
			var drop_data: Dictionary = GameState.WEAPONS[drop_id]
			FloatingText.spawn(world, global_position + Vector2(0, -64), "ROI VU KHI: " + str(drop_data["name"]) + "!", Color(1.0, 0.75, 0.25), 11)


func _set_anim(anim: String, force_restart: bool = false) -> void:
	if _anim_name == anim and not force_restart:
		return
	_anim_name = anim
	_anim_time = 0.0
	sprite.texture = _textures[anim]
	sprite.hframes = _frames[anim]
	sprite.vframes = 1
	sprite.frame = 0


func _tick_animation(delta: float) -> void:
	var total: int = _frames.get(_anim_name, 4)
	var fps := 10.0 if _anim_name == "attack" else 8.0
	_anim_time += delta
	var idx := int(floor(_anim_time * fps))

	# Deal melee damage on active strike frames (frames 5..6 of 8-frame attack)
	if _state == State.ATTACK and not _did_attack_hit and idx >= 5 and idx <= 6:
		_did_attack_hit = true
		if _player and is_instance_valid(_player):
			var dist := _player.global_position.distance_to(global_position)
			if dist <= _attack_range + 12.0 and _player.has_method("take_hit"):
				_player.take_hit(_damage, global_position.x)

	if _anim_name == "idle" or _anim_name == "move":
		sprite.frame = idx % total
	else:
		if idx >= total:
			sprite.frame = total - 1
			if _state == State.ATTACK:
				_attack_cooldown = 0.85
				_state = State.CHASE
			elif _state == State.HIT:
				_state = State.CHASE
			elif _state == State.DEAD:
				# Fade out corpse after death animation finishes
				var tw := create_tween()
				tw.tween_interval(0.7)
				tw.tween_property(self, "modulate:a", 0.0, 0.45)
				tw.tween_callback(queue_free)
				set_physics_process(false)
		else:
			sprite.frame = idx


func _update_hp_bar() -> void:
	var ratio := clampf(_hp / maxf(1.0, _max_hp), 0.0, 1.0)
	hp_fill.size.x = 28.0 * ratio
	hp_bg.visible = (_hp < _max_hp and _hp > 0.0) or is_elite
