extends CharacterBody2D
## Naruto Boss AI (Hinata Shadow Clone Mini-Boss & Orochimaru Final Boss).
## Features Boss HP Bar on HUD, melee dash combo, ranged spinning weapon throws, and legendary weapon drops!

enum State { IDLE, CHASE, MELEE, RANGED, DEAD }

const FloatingText := preload("res://scripts/floating_text.gd")
const LootScript := preload("res://scripts/loot_drop.gd")
const ProjectileScript := preload("res://scripts/weapon_projectile.gd")
const GRAVITY := 880.0

const BOSS_CONFIG := {
	"hinata": {
		"title": "MINI-BOSS: ANH PHAN THAN HINATA",
		"hp": 320.0,
		"dmg": 22.0,
		"speed": 105.0,
		"exp": 220,
		"gold": 90,
		"scale": 0.56,
		"reward_weapon": "hiramekarei",
		"proj_weapon": "res://assets/naruto/weapons/hiramekarei.png",
		"tint": Color(0.85, 0.85, 1.0),
	},
	"orochi": {
		"title": "BOSS CUOI: OROCHIMARU",
		"hp": 580.0,
		"dmg": 30.0,
		"speed": 115.0,
		"exp": 450,
		"gold": 180,
		"scale": 0.62,
		"reward_weapon": "samehada",
		"proj_weapon": "res://assets/naruto/weapons/black_fang.png",
		"tint": Color(1.0, 1.0, 1.0),
	},
}

@export_enum("hinata", "orochi") var boss_id: String = "orochi"

@onready var sprite: Sprite2D = $Sprite2D

var _cfg: Dictionary = {}
var _idle_tex: Array[Texture2D] = []
var _run_tex: Array[Texture2D] = []
var _atk_tex: Array[Texture2D] = []

var _max_hp := 500.0
var _hp := 500.0
var _damage := 25.0
var _speed := 110.0
var _state: State = State.IDLE
var _facing := -1.0
var _anim_time := 0.0
var _attack_cd := 0.0
var _ranged_cd := 2.4
var _jump_cd := 0.0
var _did_hit := false
var _boss_bar_active := false
var _player: Node2D = null


func _ready() -> void:
	add_to_group("enemy")
	_cfg = BOSS_CONFIG.get(boss_id, BOSS_CONFIG["orochi"])
	_max_hp = _cfg["hp"]
	_hp = _max_hp
	_damage = _cfg["dmg"]
	_speed = _cfg["speed"]

	var sc: float = _cfg["scale"]
	sprite.scale = Vector2(sc, sc)
	sprite.modulate = _cfg["tint"]

	var folder := "res://assets/naruto/%s/" % boss_id
	for i in [0, 1]:
		_idle_tex.append(load(folder + ("%02d.png" % i)))
	for i in range(2, 8):
		_run_tex.append(load(folder + ("%02d.png" % i)))
	for i in range(19, 25):
		_atk_tex.append(load(folder + ("%02d.png" % i)))

	if _idle_tex.size() > 0:
		sprite.texture = _idle_tex[0]


func _physics_process(delta: float) -> void:
	if _state == State.DEAD:
		return

	if not is_on_floor():
		velocity.y += GRAVITY * delta

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")

	_attack_cd = maxf(0.0, _attack_cd - delta)
	_ranged_cd = maxf(0.0, _ranged_cd - delta)
	_jump_cd = maxf(0.0, _jump_cd - delta)

	var dist := INF
	var to_player := Vector2.ZERO
	if _player:
		to_player = _player.global_position - global_position
		dist = to_player.length()

	if not _boss_bar_active and dist <= 320.0:
		_boss_bar_active = true
		GameState.boss_started.emit(_cfg["title"], _hp, _max_hp)
		_state = State.CHASE

	match _state:
		State.IDLE:
			velocity.x = 0.0
			_play_frames(_idle_tex, 3.0, delta, true)

		State.CHASE:
			if dist > 480.0:
				_state = State.IDLE
			else:
				if absf(to_player.x) > 22.0:
					_facing = 1.0 if to_player.x >= 0.0 else -1.0
				if dist <= 52.0 and absf(to_player.y) <= 38.0 and _attack_cd <= 0.0:
					_state = State.MELEE
					_anim_time = 0.0
					_did_hit = false
					velocity.x = _facing * 180.0
				elif dist >= 110.0 and dist <= 320.0 and _ranged_cd <= 0.0:
					_state = State.RANGED
					_anim_time = 0.0
					_did_hit = false
					velocity.x = 0.0
				elif absf(to_player.x) < 22.0:
					# Player standing right above boss: stop jittering and jump up if reachable
					velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
					if to_player.y < -32.0 and to_player.y > -145.0 and is_on_floor() and _jump_cd <= 0.0:
						velocity.y = -370.0
						_jump_cd = 0.85
					_play_frames(_idle_tex, 3.0, delta, true)
				else:
					velocity.x = _facing * _speed
					if is_on_floor() and _jump_cd <= 0.0:
						var blocked: bool = is_on_wall() or test_move(global_transform, Vector2(_facing * 14.0, 0.0))
						var player_above: bool = (to_player.y < -36.0 and to_player.y > -145.0 and absf(to_player.x) < 100.0)
						if blocked or player_above:
							velocity.y = -370.0
							_jump_cd = 0.8
					_play_frames(_run_tex, 10.0, delta, true)

		State.MELEE:
			velocity.x = move_toward(velocity.x, 0.0, 520.0 * delta)
			var done := _play_frames(_atk_tex, 11.0, delta, false)
			if not _did_hit and _anim_time >= 0.22:
				_did_hit = true
				if _player and _player.global_position.distance_to(global_position) <= 64.0:
					if _player.has_method("take_hit"):
						_player.take_hit(_damage, global_position.x)
			if done:
				_attack_cd = 1.1
				_state = State.CHASE

		State.RANGED:
			velocity.x = 0.0
			var done := _play_frames(_atk_tex, 10.0, delta, false)
			if not _did_hit and _anim_time >= 0.25:
				_did_hit = true
				_fire_boss_projectile()
			if done:
				_ranged_cd = 3.2
				_state = State.CHASE

	sprite.flip_h = (_facing < 0.0)
	move_and_slide()


func _fire_boss_projectile() -> void:
	var proj := Area2D.new()
	proj.set_script(ProjectileScript)
	proj.global_position = global_position + Vector2(_facing * 22.0, -24.0)
	proj.set("direction", _facing)
	proj.set("speed", 250.0)
	proj.set("damage", _damage * 0.85)
	proj.set("from_player", false)
	proj.set("weapon_texture_path", _cfg["proj_weapon"])
	proj.set("tint", Color(1.0, 0.65, 1.0))
	get_tree().current_scene.add_child(proj)


func _play_frames(list: Array[Texture2D], fps: float, delta: float, loop: bool) -> bool:
	if list.is_empty():
		return true
	_anim_time += delta
	var idx := int(floor(_anim_time * fps))
	if loop:
		sprite.texture = list[idx % list.size()]
		return false
	else:
		if idx >= list.size():
			sprite.texture = list[list.size() - 1]
			return true
		sprite.texture = list[idx]
		return false


func take_hit(damage: float, attacker_x: float, is_crit: bool = false) -> void:
	if _state == State.DEAD:
		return
	if not _boss_bar_active:
		_boss_bar_active = true
		GameState.boss_started.emit(_cfg["title"], _hp, _max_hp)
		_state = State.CHASE

	_hp = maxf(0.0, _hp - damage)
	GameState.boss_hp_changed.emit(_hp, _max_hp)

	var knock_dir := 1.0 if global_position.x >= attacker_x else -1.0
	velocity.x = knock_dir * 75.0

	var col := Color(1.0, 0.88, 0.2) if is_crit else Color.WHITE
	FloatingText.spawn(get_tree().current_scene, global_position + Vector2(0, -48), ("%d!" if is_crit else "%d") % int(damage), col, 13 if is_crit else 11)

	sprite.modulate = Color(2.2, 1.2, 1.2)
	var tw := create_tween()
	tw.tween_property(sprite, "modulate", _cfg["tint"], 0.14)

	if _hp <= 0.0:
		_die()


func _die() -> void:
	_state = State.DEAD
	collision_layer = 0
	GameState.boss_ended.emit()
	GameState.kills += 1

	if boss_id == "orochi":
		GameState.orochi_defeated = true
	else:
		GameState.hinata_boss_defeated = true
	GameState.save_game()

	var world := get_tree().current_scene
	GameState.add_exp(_cfg["exp"])
	FloatingText.spawn(world, global_position + Vector2(0, -64), "HA BOSS! +%d EXP" % _cfg["exp"], Color(1.0, 0.92, 0.25), 13)

	# Unlock legendary weapon reward if not yet owned
	var rw: String = _cfg["reward_weapon"]
	if not GameState.owned_weapons.has(rw):
		GameState.unlock_weapon(rw)
		FloatingText.spawn(world, global_position + Vector2(0, -82), "MO KHOA: " + GameState.WEAPONS[rw]["name"] + "!", Color(1.0, 0.6, 1.0), 12)

	# Burst 4 Gold coins + 1 Health Potion
	for i in range(4):
		var coin := CharacterBody2D.new()
		coin.set_script(LootScript)
		coin.global_position = global_position + Vector2(0, -18)
		coin.set("loot_type", 0)
		coin.set("amount", int(_cfg["gold"] / 4))
		world.call_deferred("add_child", coin)

	var potion := CharacterBody2D.new()
	potion.set_script(LootScript)
	potion.global_position = global_position + Vector2(0, -22)
	potion.set("loot_type", 1)
	potion.set("amount", int(GameState.max_health * 0.5))
	world.call_deferred("add_child", potion)

	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.9)
	tw.tween_callback(queue_free)
