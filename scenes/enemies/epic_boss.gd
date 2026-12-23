extends CharacterBody2D
## Bosstohop Epic Boss AI ("witch" = Phap Su Hac Am, "knight" = Hiep Si Bong Toi).
## Uses Thunderstrike & Explosion VFX, anti-jitter deadzone, obstacle jumping, and Boss HP bar.

signal boss_defeated

enum State { IDLE, CHASE, MELEE, SPECIAL, HIT, DEAD }

const FloatingText := preload("res://scripts/floating_text.gd")
const LootScript := preload("res://scripts/loot_drop.gd")
const VfxBurst := preload("res://scripts/vfx_burst.gd")
const ProjectileScript := preload("res://scripts/weapon_projectile.gd")
const MissileScript := preload("res://scripts/homing_missile.gd")
const BeamScript := preload("res://scripts/death_beam.gd")
const GRAVITY: float = 880.0

const CONFIGS := {
	"witch": {
		"title": "BOSS: PHU THUY HAC AM",
		"hp": 420.0,
		"dmg": 24.0,
		"speed": 88.0,
		"exp": 320,
		"gold": 140,
		"scale": 0.9,
		"sprite_offset_y": -32.0,
		"reward_weapon": "black_fang",
		"anims": {
			"idle":    { "path": "res://assets/bosstohop/witch/idle.png",    "h": 8, "v": 1, "count": 8, "fps": 8.0 },
			"move":    { "path": "res://assets/bosstohop/witch/run.png",     "h": 8, "v": 1, "count": 8, "fps": 10.0 },
			"melee":   { "path": "res://assets/bosstohop/witch/attack1.png", "h": 8, "v": 1, "count": 8, "fps": 11.0 },
			"special": { "path": "res://assets/bosstohop/witch/attack2.png", "h": 8, "v": 1, "count": 8, "fps": 10.0 },
			"hit":     { "path": "res://assets/bosstohop/witch/hit.png",     "h": 3, "v": 1, "count": 3, "fps": 10.0 },
			"death":   { "path": "res://assets/bosstohop/witch/death.png",   "h": 7, "v": 1, "count": 7, "fps": 8.0 },
		},
	},
	"knight": {
		"title": "BOSS: HIEP SI BONG TOI",
		"hp": 640.0,
		"dmg": 32.0,
		"speed": 118.0,
		"exp": 520,
		"gold": 220,
		"scale": 1.3,
		"sprite_offset_y": -40.0,
		"reward_weapon": "shakujo_staff",
		"anims": {
			"idle":    { "path": "res://assets/bosstohop/knight/idle.png",   "h": 2, "v": 4, "count": 8, "fps": 7.0 },
			"move":    { "path": "res://assets/bosstohop/knight/run.png",    "h": 2, "v": 4, "count": 8, "fps": 11.0 },
			"melee":   { "path": "res://assets/bosstohop/knight/attack.png", "h": 8, "v": 5, "count": 8, "fps": 13.0 },
			"special": { "path": "res://assets/bosstohop/knight/attack.png", "h": 8, "v": 5, "count": 8, "fps": 11.0 },
			"hit":     { "path": "res://assets/bosstohop/knight/hit.png",    "h": 2, "v": 2, "count": 4, "fps": 11.0 },
			"death":   { "path": "res://assets/bosstohop/knight/death.png",  "h": 2, "v": 2, "count": 4, "fps": 7.0 },
		},
	},
	"robot": {
		"title": "BOSS: ROBOT QUAN SU",
		"hp": 540.0,
		"dmg": 28.0,
		"speed": 96.0,
		"exp": 440,
		"gold": 180,
		"scale": 0.95,
		"sprite_offset_y": -38.0,
		"reward_weapon": "nunoboko_sword",
		"anims": {
			"idle":    { "path": "res://assets/bosstohop/robot/bot_sheet.png", "h": 10, "v": 8, "row": 0, "count": 2,  "fps": 5.0 },
			"move":    { "path": "res://assets/bosstohop/robot/bot_sheet.png", "h": 10, "v": 8, "row": 1, "count": 4,  "fps": 8.0 },
			"melee":   { "path": "res://assets/bosstohop/robot/bot_sheet.png", "h": 10, "v": 8, "row": 2, "count": 8,  "fps": 12.0 },
			"special": { "path": "res://assets/bosstohop/robot/bot_sheet.png", "h": 10, "v": 8, "row": 3, "count": 10, "fps": 10.0 },
			"hit":     { "path": "res://assets/bosstohop/robot/bot_sheet.png", "h": 10, "v": 8, "row": 5, "count": 5,  "fps": 12.0 },
			"death":   { "path": "res://assets/bosstohop/robot/bot_sheet.png", "h": 10, "v": 8, "row": 6, "count": 10, "fps": 8.0 },
		},
	},
}

const WITCH_PHASE2_ANIMS := {
	"idle":    { "path": "res://assets/bosstohop/witch/phase2.png", "h": 17, "v": 7, "row": 0, "count": 8,  "fps": 8.0 },
	"move":    { "path": "res://assets/bosstohop/witch/phase2.png", "h": 17, "v": 7, "row": 1, "count": 8,  "fps": 11.0 },
	"melee":   { "path": "res://assets/bosstohop/witch/phase2.png", "h": 17, "v": 7, "row": 4, "count": 9,  "fps": 12.0 },
	"special": { "path": "res://assets/bosstohop/witch/phase2.png", "h": 17, "v": 7, "row": 2, "count": 13, "fps": 12.0 },
	"hit":     { "path": "res://assets/bosstohop/witch/phase2.png", "h": 17, "v": 7, "row": 5, "count": 5,  "fps": 11.0 },
	"death":   { "path": "res://assets/bosstohop/witch/phase2.png", "h": 17, "v": 7, "row": 6, "count": 9,  "fps": 9.0 },
}

@export_enum("witch", "knight", "robot") var boss_type: String = "witch"
@export var difficulty_scale: float = 1.0

@onready var sprite: Sprite2D = $Sprite2D

var _cfg: Dictionary = {}
var _anims: Dictionary = {}
var _max_hp: float = 420.0
var _hp: float = 420.0
var _damage: float = 24.0
var _speed: float = 90.0
var _state: State = State.CHASE
var _facing: float = -1.0
var _anim_name: String = "idle"
var _anim_time: float = 0.0
var _attack_cd: float = 0.6
var _special_cd: float = 2.6
var _jump_cd: float = 0.0
var _did_hit: bool = false
var _phase: int = 1
var _enraged: bool = false
var _chosen_skill: int = 0
var _last_skill: int = -1
var _player: Node2D = null


func _ready() -> void:
	add_to_group("enemy")
	_cfg = CONFIGS.get(boss_type, CONFIGS["witch"])
	_max_hp = roundf(float(_cfg["hp"]) * difficulty_scale)
	_hp = _max_hp
	_damage = roundf(float(_cfg["dmg"]) * difficulty_scale)
	_speed = float(_cfg["speed"])
	_anims = _cfg["anims"]

	var sc: float = float(_cfg["scale"])
	sprite.scale = Vector2(sc, sc)
	sprite.position = Vector2(0.0, float(_cfg["sprite_offset_y"]))
	_set_anim("idle", true)

	# Announce boss immediately on summon
	GameState.boss_started.emit(str(_cfg["title"]), _hp, _max_hp)


func _physics_process(delta: float) -> void:
	if _state == State.DEAD:
		_tick_anim(delta)
		return

	if not is_on_floor():
		velocity.y += GRAVITY * delta

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")

	_attack_cd = maxf(0.0, _attack_cd - delta)
	_special_cd = maxf(0.0, _special_cd - delta)
	_jump_cd = maxf(0.0, _jump_cd - delta)

	var dist: float = INF
	var to_player: Vector2 = Vector2.ZERO
	if _player:
		to_player = _player.global_position - global_position
		dist = to_player.length()

	match _state:
		State.IDLE:
			velocity.x = 0.0
			_set_anim("idle")
			if dist < 520.0:
				_state = State.CHASE

		State.CHASE:
			if absf(to_player.x) > 22.0:
				_facing = 1.0 if to_player.x >= 0.0 else -1.0
			if dist <= 62.0 and absf(to_player.y) <= 44.0 and _attack_cd <= 0.0:
				_state = State.MELEE
				_did_hit = false
				velocity.x = _facing * (210.0 if boss_type == "knight" else 90.0)
				_set_anim("melee", true)
			elif dist <= 360.0 and _special_cd <= 0.0:
				_state = State.SPECIAL
				_did_hit = false
				velocity.x = 0.0
				_chosen_skill = _pick_random_skill()
				_telegraph_skill(_chosen_skill)
				_set_anim("special", true)
			elif absf(to_player.x) < 22.0:
				velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
				if to_player.y < -34.0 and to_player.y > -145.0 and is_on_floor() and _jump_cd <= 0.0:
					velocity.y = -375.0
					_jump_cd = 0.85
				_set_anim("idle")
			else:
				velocity.x = _facing * _speed
				if is_on_floor() and _jump_cd <= 0.0:
					var blocked: bool = is_on_wall() or test_move(global_transform, Vector2(_facing * 14.0, 0.0))
					var player_above: bool = (to_player.y < -38.0 and to_player.y > -145.0 and absf(to_player.x) < 105.0)
					if blocked or player_above:
						velocity.y = -375.0
						_jump_cd = 0.8
				_set_anim("move")

		State.MELEE:
			velocity.x = move_toward(velocity.x, 0.0, 480.0 * delta)

		State.SPECIAL:
			velocity.x = 0.0

		State.HIT:
			velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)

	# Witch, Robot & Knight natively face RIGHT -> flip when facing LEFT
	sprite.flip_h = (_facing < 0.0)
	move_and_slide()
	_tick_anim(delta)


func _set_anim(anim: String, force: bool = false) -> void:
	if _anim_name == anim and not force:
		return
	_anim_name = anim
	_anim_time = 0.0
	var a: Dictionary = _anims[anim]
	sprite.texture = load(str(a["path"]))
	sprite.hframes = int(a["h"])
	sprite.vframes = int(a["v"])
	var row: int = int(a.get("row", 0))
	sprite.frame = row * int(a["h"])


func _tick_anim(delta: float) -> void:
	var a: Dictionary = _anims[_anim_name]
	var total: int = int(a["count"])
	var fps: float = float(a["fps"])
	var row_offset: int = int(a.get("row", 0)) * int(a["h"])
	_anim_time += delta
	var idx: int = int(floor(_anim_time * fps))

	# Active strike trigger
	if _state == State.MELEE and not _did_hit and idx >= 4:
		_did_hit = true
		if _player and _player.global_position.distance_to(global_position) <= 78.0:
			if _player.has_method("take_hit"):
				_player.take_hit(_damage, global_position.x)
		if boss_type == "witch":
			VfxBurst.spawn_fire(get_tree().current_scene, global_position + Vector2(_facing * 32.0, 0.0), "red" if _phase == 2 else "purple", 1.4)
		elif boss_type == "robot":
			VfxBurst.spawn_fx(get_tree().current_scene, "scifi_charge", global_position + Vector2(_facing * 30.0, 0.0), 1.0, _facing < 0.0)
		else:
			VfxBurst.spawn_fx(get_tree().current_scene, "slash_impact", global_position + Vector2(_facing * 32.0, 0.0), 1.3, _facing < 0.0)
	elif _state == State.SPECIAL and not _did_hit and idx >= 4:
		_did_hit = true
		_fire_special_skill()

	if _anim_name == "idle" or _anim_name == "move":
		sprite.frame = row_offset + (idx % total)
	else:
		if idx >= total:
			sprite.frame = row_offset + total - 1
			if _state == State.MELEE:
				_attack_cd = 0.85 if _phase == 2 else 1.05
				_state = State.CHASE
			elif _state == State.SPECIAL:
				_special_cd = 2.5 if _phase == 2 else 3.2
				_state = State.CHASE
			elif _state == State.HIT:
				_state = State.CHASE
			elif _state == State.DEAD:
				boss_defeated.emit()
				var tw: Tween = create_tween()
				tw.tween_property(self, "modulate:a", 0.0, 0.7)
				tw.tween_callback(queue_free)
				set_physics_process(false)
		else:
			sprite.frame = row_offset + idx


func _pick_random_skill() -> int:
	# Choose among 3 distinct skills, avoiding repeating the same skill twice in a row
	var options: Array[int] = [0, 1, 2]
	options.erase(_last_skill)
	var pick: int = options[randi() % options.size()]
	_last_skill = pick
	return pick


func _telegraph_skill(skill_id: int) -> void:
	var world: Node = get_tree().current_scene
	VfxBurst.spawn_fx(world, "warning", global_position, 0.9)
	if boss_type == "robot" and skill_id == 1:
		VfxBurst.spawn_fx(world, "scifi_charge", global_position, 1.4)
	elif boss_type == "witch" and skill_id == 1:
		VfxBurst.spawn_fx(world, "skull_smoke", global_position, 1.5)


func _fire_special_skill() -> void:
	var world: Node = get_tree().current_scene
	if boss_type == "witch" and _player:
		match _chosen_skill:
			0:
				# Skill 0: Chasing Lightning (1 strike P1, 3 staggered strikes P2!)
				var strikes: int = 3 if _phase == 2 else 1
				for i in range(strikes):
					var delay: float = i * 0.28
					var t: SceneTreeTimer = get_tree().create_timer(delay)
					t.timeout.connect(func():
						if not is_instance_valid(self) or _state == State.DEAD or not is_instance_valid(_player):
							return
						var pos: Vector2 = _player.global_position
						VfxBurst.spawn_thunder(world, pos, 1.8)
						if _phase == 2:
							VfxBurst.spawn_fire(world, pos, "red", 1.5)
						if _player.has_method("shake_camera"):
							_player.shake_camera(3.8)
						if _player.global_position.distance_to(pos) <= 46.0 and _player.has_method("take_hit"):
							_player.take_hit(_damage * 0.85, pos.x)
					)
			1:
				# Skill 1: Skull Smoke Teleport behind player + Violet Explosion!
				VfxBurst.spawn_fx(world, "skull_smoke", global_position, 1.6)
				var behind_dir: float = -1.0 if _player.global_position.x >= global_position.x else 1.0
				global_position.x = clampf(_player.global_position.x + behind_dir * 72.0, 48.0, 2832.0)
				_facing = 1.0 if _player.global_position.x >= global_position.x else -1.0
				VfxBurst.spawn_fx(world, "skull_smoke", global_position, 1.6)
				VfxBurst.spawn_fx(world, "violet_boom", global_position + Vector2(_facing * 26.0, 0.0), 1.4)
				if _player.global_position.distance_to(global_position) <= 88.0 and _player.has_method("take_hit"):
					_player.take_hit(_damage * 0.95, global_position.x)
			_:
				# Skill 2: Poison Nova (P1) or Blood Absorb Heal + Fire (P2)
				if _phase == 2:
					VfxBurst.spawn_fx(world, "absorb", global_position, 1.4)
					var heal_amt: float = roundf(_max_hp * 0.08)
					_hp = minf(_max_hp, _hp + heal_amt)
					GameState.boss_hp_changed.emit(_hp, _max_hp)
					FloatingText.spawn(world, global_position + Vector2(0, -68), "+%d HP" % int(heal_amt), Color(0.85, 0.35, 1.0), 10)
					VfxBurst.spawn_fire(world, _player.global_position, "red", 1.6)
				else:
					var ppos: Vector2 = _player.global_position
					VfxBurst.spawn_fx(world, "poison", ppos, 1.4)
					if _player.global_position.distance_to(ppos) <= 56.0 and _player.has_method("take_hit"):
						_player.take_hit(_damage * 0.85, ppos.x)

	elif boss_type == "robot":
		match _chosen_skill:
			0:
				# Signature Skill 0: Blue Shield + 2 Homing Missiles (explode on hit, wall, or 3.0s!)
				for i in range(2):
					var t: SceneTreeTimer = get_tree().create_timer(i * 0.35)
					t.timeout.connect(func():
						if not is_instance_valid(self) or _state == State.DEAD:
							return
						_spawn_homing_missile(Vector2(_facing, -0.45 + i * 0.25))
					)
			1:
				# Signature Skill 1: Combined Death Beam (spawn orb + tiled beam, 13 vertical frames!)
				var beam := Node2D.new()
				beam.set_script(BeamScript)
				beam.global_position = global_position + Vector2(_facing * 26.0, -28.0)
				beam.set("facing", _facing)
				beam.set("damage", _damage * 1.15)
				beam.set("beam_length", 352.0)
				world.add_child(beam)
			_:
				# Signature Skill 2: 3-Missile Fan Salvo (strictly Robot-only, no teleport overlap with Witch!)
				var angles: Array[float] = [-0.75, -0.35, -0.05]
				for i in range(angles.size()):
					var angle_y: float = angles[i]
					var t: SceneTreeTimer = get_tree().create_timer(i * 0.22)
					t.timeout.connect(func():
						if not is_instance_valid(self) or _state == State.DEAD:
							return
						_spawn_homing_missile(Vector2(_facing, angle_y))
					)

	else:
		# Knight multi-skill pool
		match _chosen_skill:
			0:
				# Skill 0: Dark Spinning Blade Wave
				var proj := Area2D.new()
				proj.set_script(ProjectileScript)
				proj.global_position = global_position + Vector2(_facing * 24.0, -24.0)
				proj.set("direction", _facing)
				proj.set("speed", 300.0)
				proj.set("damage", _damage * 0.85)
				proj.set("from_player", false)
				proj.set("weapon_texture_path", "res://assets/naruto/weapons/black_fang.png")
				proj.set("tint", Color(1.0, 0.45, 0.55))
				world.add_child(proj)
				VfxBurst.spawn_fx(world, "slash_impact", global_position + Vector2(_facing * 26.0, 0.0), 1.3, _facing < 0.0)
			1:
				# Skill 1: High-Speed Double Dash Slash through Player!
				velocity.x = _facing * 360.0
				VfxBurst.spawn_fx(world, "slash_impact", global_position + Vector2(_facing * 30.0, 0.0), 1.5, _facing < 0.0)
				if _player and _player.global_position.distance_to(global_position) <= 95.0 and _player.has_method("take_hit"):
					_player.take_hit(_damage * 1.05, global_position.x)
				var t: SceneTreeTimer = get_tree().create_timer(0.26)
				t.timeout.connect(func():
					if not is_instance_valid(self) or _state == State.DEAD or not is_instance_valid(_player):
						return
					_facing = 1.0 if _player.global_position.x >= global_position.x else -1.0
					velocity.x = _facing * 260.0
					VfxBurst.spawn_fx(world, "slash_impact", global_position + Vector2(_facing * 28.0, 0.0), 1.5, _facing < 0.0)
					if _player.global_position.distance_to(global_position) <= 85.0 and _player.has_method("take_hit"):
						_player.take_hit(_damage * 0.9, global_position.x)
				)
			_:
				# Skill 2: Crimson Leap Slam + Epic Shockwave!
				velocity.y = -290.0
				velocity.x = _facing * 220.0
				VfxBurst.spawn_fx(world, "epic_boom", global_position + Vector2(_facing * 42.0, 4.0), 1.4)
				if _player and _player.global_position.distance_to(global_position) <= 92.0 and _player.has_method("take_hit"):
					_player.take_hit(_damage * 1.0, global_position.x)


func _spawn_homing_missile(launch_dir: Vector2) -> void:
	var world: Node = get_tree().current_scene
	if not world:
		return
	var m := Area2D.new()
	m.set_script(MissileScript)
	m.global_position = global_position + Vector2(_facing * 26.0, -34.0)
	m.set("direction", launch_dir)
	m.set("damage", _damage * 0.85)
	m.set("lifetime", 3.0)
	world.add_child(m)
	VfxBurst.spawn_fx(world, "scifi_charge", global_position + Vector2(_facing * 26.0, -4.0), 0.75)


func take_hit(damage: float, attacker_x: float, is_crit: bool = false) -> void:
	if _state == State.DEAD:
		return
	var actual_dmg: float = damage
	# Robot reduces damage by 60% while its Blue Energy Shield (SPECIAL) is active!
	if boss_type == "robot" and _state == State.SPECIAL:
		actual_dmg = roundf(damage * 0.4)
		FloatingText.spawn(get_tree().current_scene, global_position + Vector2(0, -72), "KHIEN CHAN!", Color(0.4, 0.85, 1.0), 9)

	_hp = maxf(0.0, _hp - actual_dmg)
	GameState.boss_hp_changed.emit(_hp, _max_hp)

	var knock_dir: float = 1.0 if global_position.x >= attacker_x else -1.0
	velocity.x = knock_dir * 65.0

	var col: Color = Color(1.0, 0.88, 0.2) if is_crit else Color.WHITE
	FloatingText.spawn(get_tree().current_scene, global_position + Vector2(0, -56), ("%d!" if is_crit else "%d") % int(actual_dmg), col, 13 if is_crit else 11)

	var base_tint: Color = Color(1.15, 0.78, 0.78) if _enraged else Color.WHITE
	sprite.modulate = Color(2.0, 1.2, 1.2)
	var tw: Tween = create_tween()
	tw.tween_property(sprite, "modulate", base_tint, 0.14)

	# Knight Crimson Rage below 50% HP!
	if boss_type == "knight" and not _enraged and _hp > 0.0 and _hp <= _max_hp * 0.5:
		_enraged = true
		_damage = roundf(_damage * 1.25)
		_speed = _speed * 1.22
		var world: Node = get_tree().current_scene
		VfxBurst.spawn_fx(world, "attack_up", global_position, 1.5)
		FloatingText.spawn(world, global_position + Vector2(0, -76), "CUONG NO! +25% ATK", Color(1.0, 0.3, 0.3), 12)
		sprite.modulate = Color(1.15, 0.78, 0.78)

	if _hp <= 0.0:
		if boss_type == "witch" and _phase == 1:
			_enter_witch_phase2()
		else:
			_die()
	elif _state != State.MELEE and _state != State.SPECIAL:
		_state = State.HIT
		_set_anim("hit", true)


func _enter_witch_phase2() -> void:
	_phase = 2
	_anims = WITCH_PHASE2_ANIMS
	_max_hp = roundf(_max_hp * 1.15)
	_hp = _max_hp
	_damage = roundf(_damage * 1.25)
	_speed = _speed * 1.25
	sprite.scale = Vector2(1.05, 1.05)
	sprite.position = Vector2(0.0, -44.0)
	_state = State.CHASE
	_set_anim("idle", true)

	var world: Node = get_tree().current_scene
	VfxBurst.spawn_explosion(world, global_position, 2.2)
	VfxBurst.spawn_thunder(world, global_position, 2.2)
	VfxBurst.spawn_fire(world, global_position + Vector2(-28.0, 0.0), "red", 1.6)
	VfxBurst.spawn_fire(world, global_position + Vector2(28.0, 0.0), "red", 1.6)
	FloatingText.spawn(world, global_position + Vector2(0, -76), "PHASE 2: PHU THUY HUYET HOA!", Color(1.0, 0.3, 0.35), 13)
	if _player and _player.has_method("shake_camera"):
		_player.shake_camera(6.0)
	GameState.boss_started.emit("BOSS PHASE 2: PHU THUY HUYET HOA", _hp, _max_hp)


func _die() -> void:
	_state = State.DEAD
	collision_layer = 0
	GameState.boss_ended.emit()
	GameState.kills += 1

	var world: Node = get_tree().current_scene
	VfxBurst.spawn_explosion(world, global_position, 2.2)
	var exp_val: int = int(round(float(_cfg["exp"]) * difficulty_scale))
	var gold_val: int = int(round(float(_cfg["gold"]) * difficulty_scale))
	GameState.add_exp(exp_val)
	FloatingText.spawn(world, global_position + Vector2(0, -68), "HA BOSS! +%d EXP" % exp_val, Color(1.0, 0.92, 0.25), 13)

	var rw: String = str(_cfg["reward_weapon"])
	if not GameState.owned_weapons.has(rw):
		GameState.unlock_weapon(rw)
		FloatingText.spawn(world, global_position + Vector2(0, -86), "MO KHOA: " + str(GameState.WEAPONS[rw]["name"]) + "!", Color(1.0, 0.65, 1.0), 12)

	for i in range(5):
		var coin := CharacterBody2D.new()
		coin.set_script(LootScript)
		coin.global_position = global_position + Vector2(0, -20)
		coin.set("loot_type", 0)
		coin.set("amount", int(gold_val / 5))
		world.call_deferred("add_child", coin)

	var potion := CharacterBody2D.new()
	potion.set_script(LootScript)
	potion.global_position = global_position + Vector2(0, -22)
	potion.set("loot_type", 1)
	potion.set("amount", int(GameState.max_health * 0.6))
	world.call_deferred("add_child", potion)

	GameState.save_game()
	_set_anim("death", true)
