extends CharacterBody2D
## 2D Side-scroller playable RPG hero (Pack 2 layered sprites, 80x64 frames, 10x7 grid).
## Note: Pack 2 sprites natively face LEFT, so scale.x = -1 faces RIGHT and scale.x = 1 faces LEFT.

const FloatingText := preload("res://scripts/floating_text.gd")
const ProjectileScript := preload("res://scripts/weapon_projectile.gd")

const WALK_SPEED := 135.0
const RUN_SPEED := 225.0
const JUMP_VELOCITY := -410.0
const GRAVITY := 920.0
const COYOTE_TIME := 0.12
const SKILL_MANA_COST := 25.0
const DASH_SPEED := 420.0
const DASH_DURATION := 0.16
const DASH_COOLDOWN := 0.65
const DASH_STAMINA_COST := 20.0
const SHIFT_TAP_WINDOW := 0.18

const ANIM_DATA := {
	"idle":   { "row": 0, "count": 5, "fps": 6.0,  "loop": true },
	"walk":   { "row": 1, "count": 8, "fps": 10.0, "loop": true },
	"run":    { "row": 2, "count": 8, "fps": 13.0, "loop": true },
	"jump":   { "row": 3, "count": 4, "fps": 10.0, "loop": false },
	"fall":   { "row": 4, "count": 4, "fps": 10.0, "loop": true },
	"attack": { "row": 5, "count": 6, "fps": 15.0, "loop": false },
}

@onready var visuals: Node2D = $Visuals
@onready var attack_area: Area2D = $Visuals/AttackArea
@onready var attack_shape: CollisionShape2D = $Visuals/AttackArea/CollisionShape2D
@onready var weapon_pivot: Node2D = $Visuals/WeaponPivot
@onready var weapon_sprite: Sprite2D = $Visuals/WeaponPivot/WeaponSprite
@onready var slash_arc: Polygon2D = $Visuals/SlashArc
@onready var camera: Camera2D = $Camera2D
@onready var sprite_layers: Array[Sprite2D] = [
	$Visuals/Skin,
	$Visuals/Pants,
	$Visuals/Boots,
	$Visuals/Shirt,
	$Visuals/Hair,
	$Visuals/Sword,
]

# Data-driven weapon anchors (in Visuals local space, hero natively faces LEFT).
# Any future player character only needs to tune these anchors — no per-frame tables!
@export var show_when_sheathed: bool = false
@export var back_anchor: Vector2 = Vector2(6.0, -37.0)
@export var back_angle: float = -0.45
@export var back_scale: float = 0.82
@export var hand_anchor: Vector2 = Vector2(-5.0, -21.0)

# Relative swing keyframes from hand_anchor: [offset_from_hand, angle_rad, z_index]
const ATTACK_OFFSETS: Array = [
	[Vector2(4, 2), 0.25, 1],       # 0: draw ready
	[Vector2(14, -22), 2.30, -1],   # 1: raise back behind shoulder
	[Vector2(20, -21), 2.65, -1],   # 2: wind-up
	[Vector2(21, -21), 2.85, -1],   # 3: peak wind-up
	[Vector2(-5, -3), 0.42, 1],     # 4: forward slash!
	[Vector2(-3, 3), -0.35, 1],     # 5: follow-through
]

var _current_anim := "idle"
var _anim_time := 0.0
var _is_attacking := false
var _hit_enemies_this_swing: Array = []
var _coyote_timer := 0.0
var _invuln_timer := 0.0
var _skill_cooldown := 0.0
var _shake_strength := 0.0
var _respawn_pos := Vector2(180.0, 280.0)
var _last_weapon_id: String = ""
var _attack_speed_mult: float = 1.0
var _slash_color: Color = Color(0.9, 0.95, 1.0, 0.85)
var _slash_flashed_this_swing: bool = false
var _sheath_timer: float = 0.0
var _dash_timer: float = 0.0
var _dash_cooldown: float = 0.0
var _dash_dir: float = 1.0
var _ghost_timer: float = 0.0
var _shift_hold_time: float = 0.0
var _hit_stop_token: int = 0


func _ready() -> void:
	add_to_group("player")
	_respawn_pos = global_position
	visuals.scale.x = -1.0 # Face RIGHT by default
	_apply_frame(0)
	_apply_equipped_weapon()
	GameState.stats_changed.connect(_on_stats_changed)
	GameState.leveled_up.connect(_on_leveled_up)
	GameState.stats_changed.emit()


func _on_stats_changed() -> void:
	if _last_weapon_id != GameState.equipped_weapon:
		_apply_equipped_weapon()


func _apply_equipped_weapon() -> void:
	_last_weapon_id = GameState.equipped_weapon
	var w: Dictionary = GameState.get_weapon_data()
	var icon_path: String = str(w["icon"])
	var tex: Texture2D = load(icon_path)
	weapon_sprite.texture = tex
	if tex:
		var tw: float = float(tex.get_width())
		var th: float = float(tex.get_height())
		var max_dim: float = maxf(tw, th)
		var target_px: float = float(w.get("weapon_px", 32.0))
		var sc: float = target_px / maxf(1.0, max_dim)
		weapon_sprite.scale = Vector2(sc, sc)
		# Place the weapon handle right at WeaponPivot (0, 0) using data from GameState.WEAPONS.
		var handle_norm: Vector2 = w.get("handle_norm", Vector2(0.12, 0.22))
		var flipped_hx: float = (1.0 - handle_norm.x) * tw * sc
		var flipped_hy: float = handle_norm.y * th * sc
		weapon_sprite.position = Vector2(-flipped_hx, -flipped_hy)

	_attack_speed_mult = float(w.get("attack_speed", 1.0))
	_slash_color = w.get("slash_color", Color(0.9, 0.95, 1.0, 0.85))

	var reach: float = float(w.get("attack_reach", 36.0))
	var rect: RectangleShape2D = attack_shape.shape as RectangleShape2D
	if rect:
		rect.size = Vector2(reach, 30.0)
	attack_area.position = Vector2(-6.0 - reach * 0.5, -20.0)
	slash_arc.color = _slash_color
	slash_arc.scale = Vector2(reach / 36.0, 1.0)
	weapon_pivot.position = back_anchor
	weapon_pivot.rotation = back_angle
	weapon_pivot.scale = Vector2(back_scale, back_scale)
	weapon_pivot.z_index = -1
	weapon_pivot.visible = show_when_sheathed
	weapon_pivot.modulate = Color(1.0, 1.0, 1.0, 1.0 if show_when_sheathed else 0.0)


func _sync_weapon_pose(frame_idx: int, delta: float) -> void:
	if _current_anim == "attack":
		_sheath_timer = 0.22
		var kf: Array = ATTACK_OFFSETS[clampi(frame_idx, 0, ATTACK_OFFSETS.size() - 1)]
		var target_pos: Vector2 = hand_anchor + (kf[0] as Vector2)
		var target_rot: float = float(kf[1])
		if not weapon_pivot.visible:
			weapon_pivot.visible = true
			weapon_pivot.position = target_pos
			weapon_pivot.rotation = target_rot
			weapon_pivot.scale = Vector2(1.08, 1.08)
			weapon_pivot.modulate = Color(1.35, 1.35, 1.35, 1.0)
		else:
			weapon_pivot.position = weapon_pivot.position.lerp(target_pos, clampf(28.0 * delta, 0.0, 1.0))
			weapon_pivot.rotation = lerp_angle(weapon_pivot.rotation, target_rot, clampf(28.0 * delta, 0.0, 1.0))
			weapon_pivot.scale = weapon_pivot.scale.lerp(Vector2.ONE, clampf(20.0 * delta, 0.0, 1.0))
			weapon_pivot.modulate = weapon_pivot.modulate.lerp(Color.WHITE, clampf(16.0 * delta, 0.0, 1.0))
		weapon_pivot.z_index = int(kf[2])
		return

	if not show_when_sheathed:
		if _sheath_timer > 0.0:
			_sheath_timer = maxf(0.0, _sheath_timer - delta)
			var fade_a: float = clampf(_sheath_timer / 0.22, 0.0, 1.0)
			weapon_pivot.modulate = Color(1.0, 1.0, 1.0, fade_a)
			weapon_pivot.scale = weapon_pivot.scale.lerp(Vector2(0.88, 0.88), clampf(12.0 * delta, 0.0, 1.0))
		else:
			weapon_pivot.visible = false
		return

	if _sheath_timer > 0.0:
		_sheath_timer = maxf(0.0, _sheath_timer - delta)
		# Hold briefly in ready stance between rapid combo swings
		var ready_pos: Vector2 = hand_anchor + Vector2(3.0, 2.0)
		weapon_pivot.position = weapon_pivot.position.lerp(ready_pos, clampf(16.0 * delta, 0.0, 1.0))
		weapon_pivot.rotation = lerp_angle(weapon_pivot.rotation, 0.18, clampf(16.0 * delta, 0.0, 1.0))
		weapon_pivot.scale = weapon_pivot.scale.lerp(Vector2.ONE, clampf(18.0 * delta, 0.0, 1.0))
		weapon_pivot.z_index = 1
		return

	# Sheathed smoothly behind the back during idle/walk/run/jump/fall — zero jitter!
	weapon_pivot.visible = true
	weapon_pivot.modulate = Color.WHITE
	var bob_speed: float = 9.0 if _current_anim == "run" else (5.5 if _current_anim == "walk" else 2.2)
	var bob_amp: float = 1.2 if _current_anim == "run" else 0.7
	var rest_pos: Vector2 = back_anchor + Vector2(0.0, sin(_anim_time * bob_speed) * bob_amp)
	var rest_rot: float = back_angle + (-0.08 if _current_anim == "run" else 0.0)
	weapon_pivot.position = weapon_pivot.position.lerp(rest_pos, clampf(14.0 * delta, 0.0, 1.0))
	weapon_pivot.rotation = lerp_angle(weapon_pivot.rotation, rest_rot, clampf(14.0 * delta, 0.0, 1.0))
	weapon_pivot.scale = weapon_pivot.scale.lerp(Vector2(back_scale, back_scale), clampf(14.0 * delta, 0.0, 1.0))
	weapon_pivot.z_index = -1


func _flash_slash_arc() -> void:
	var reach_scale: float = float(GameState.get_weapon_data().get("attack_reach", 36.0)) / 36.0
	slash_arc.visible = true
	slash_arc.modulate = Color(1.35, 1.35, 1.35, 1.0)
	slash_arc.scale = Vector2(reach_scale * 0.72, 0.65)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(slash_arc, "scale", Vector2(reach_scale * 1.18, 1.15), 0.11).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(slash_arc, "modulate:a", 0.0, 0.17).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func(): slash_arc.visible = false)


func _exit_tree() -> void:
	if Engine.time_scale < 1.0:
		Engine.time_scale = 1.0


func _trigger_hit_stop(duration: float, slow_scale: float = 0.08) -> void:
	_hit_stop_token += 1
	var my_token: int = _hit_stop_token
	Engine.time_scale = slow_scale
	var timer: SceneTreeTimer = get_tree().create_timer(duration, true, false, true)
	timer.timeout.connect(func():
		if my_token == _hit_stop_token:
			Engine.time_scale = 1.0
	)


func _try_dash(direction: float) -> void:
	if _dash_timer > 0.0 or _dash_cooldown > 0.0:
		return
	if GameState.stamina < DASH_STAMINA_COST:
		FloatingText.spawn(get_tree().current_scene, global_position + Vector2(0, -44), "Khong du Stamina!", Color(1.0, 0.85, 0.35), 9)
		return
	_is_attacking = false
	_dash_timer = DASH_DURATION
	_dash_cooldown = DASH_COOLDOWN
	_invuln_timer = maxf(_invuln_timer, DASH_DURATION + 0.08)
	_ghost_timer = 0.0
	if absf(direction) > 0.05:
		_dash_dir = signf(direction)
		visuals.scale.x = -1.0 if _dash_dir > 0.0 else 1.0
	else:
		_dash_dir = 1.0 if visuals.scale.x < 0.0 else -1.0
	GameState.stamina = maxf(0.0, GameState.stamina - DASH_STAMINA_COST)
	GameState.stats_changed.emit()
	_spawn_dash_ghost()


func _spawn_dash_ghost() -> void:
	var parent: Node = get_tree().current_scene
	if not parent:
		return
	var ghost := Node2D.new()
	ghost.global_position = visuals.global_position
	ghost.scale = visuals.scale
	ghost.z_index = z_index - 1
	ghost.modulate = Color(0.55, 0.85, 1.0, 0.55)
	for s: Sprite2D in sprite_layers:
		var gs := Sprite2D.new()
		gs.texture = s.texture
		gs.hframes = s.hframes
		gs.vframes = s.vframes
		gs.frame = s.frame
		gs.position = s.position
		ghost.add_child(gs)
	parent.add_child(ghost)
	var tw: Tween = ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.22)
	tw.tween_callback(ghost.queue_free)


func set_facing_right(face_right: bool) -> void:
	visuals.scale.x = -1.0 if face_right else 1.0


func set_respawn_point(pos: Vector2) -> void:
	_respawn_pos = pos


func shake_camera(amount: float) -> void:
	_shake_strength = maxf(_shake_strength, amount)


func _physics_process(delta: float) -> void:
	if GameState.is_transitioning or GameState.is_shop_open:
		velocity.x = 0.0
		if not is_on_floor():
			velocity.y += GRAVITY * delta
		move_and_slide()
		_set_anim("idle")
		_update_animation(delta, 0.0, false)
		return

	_skill_cooldown = maxf(0.0, _skill_cooldown - delta)
	_dash_cooldown = maxf(0.0, _dash_cooldown - delta)

	# Invulnerability blink timer
	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)
		visuals.modulate.a = 0.72 if _dash_timer > 0.0 else (0.45 if int(_invuln_timer * 18.0) % 2 == 0 else 1.0)
	else:
		visuals.modulate.a = 1.0

	# Camera shake decay
	if _shake_strength > 0.05:
		camera.offset = Vector2(randf_range(-_shake_strength, _shake_strength), randf_range(-_shake_strength, _shake_strength))
		_shake_strength = lerpf(_shake_strength, 0.0, 14.0 * delta)
	else:
		camera.offset = Vector2.ZERO

	# Gravity & coyote time
	if is_on_floor():
		_coyote_timer = COYOTE_TIME
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
		velocity.y += GRAVITY * delta

	# Jump
	if Input.is_action_just_pressed("jump") and _coyote_timer > 0.0 and not _is_attacking:
		velocity.y = JUMP_VELOCITY
		_coyote_timer = 0.0

	# Drink Health Potion (Q)
	if Input.is_action_just_pressed("potion"):
		if GameState.use_potion():
			FloatingText.spawn(get_tree().current_scene, global_position + Vector2(0, -44), "+%d HP" % int(GameState.max_health * 0.5), Color(0.3, 1.0, 0.45), 11)

	# Melee Sword Attack (J / Left Click)
	if Input.is_action_just_pressed("attack") and not _is_attacking and GameState.stamina >= 12.0:
		_is_attacking = true
		_slash_flashed_this_swing = false
		_hit_enemies_this_swing.clear()
		_set_anim("attack")
		GameState.stamina = maxf(0.0, GameState.stamina - 12.0)
		GameState.stats_changed.emit()

	# Ninja Weapon Throw Skill (K / Right Click) - uses Blue Mana Bar!
	if Input.is_action_just_pressed("skill") and _skill_cooldown <= 0.0:
		if GameState.mana >= SKILL_MANA_COST:
			_cast_weapon_throw()
		else:
			FloatingText.spawn(get_tree().current_scene, global_position + Vector2(0, -44), "Khong du Mana!", Color(0.45, 0.75, 1.0), 9)

	# Horizontal movement
	var direction: float = Input.get_axis("move_left", "move_right")

	# Dash input: L/C key, or quick tap of Shift (run)
	if Input.is_action_pressed("run"):
		_shift_hold_time += delta
	elif Input.is_action_just_released("run"):
		if _shift_hold_time > 0.0 and _shift_hold_time <= SHIFT_TAP_WINDOW:
			_try_dash(direction)
		_shift_hold_time = 0.0
	else:
		_shift_hold_time = 0.0

	if Input.is_action_just_pressed("dash"):
		_try_dash(direction)

	var is_running: bool = Input.is_action_pressed("run") and _dash_timer <= 0.0 and GameState.stamina > 2.0 and absf(direction) > 0.1
	var target_speed: float = RUN_SPEED if is_running else WALK_SPEED

	if _dash_timer > 0.0:
		_dash_timer = maxf(0.0, _dash_timer - delta)
		velocity.x = _dash_dir * DASH_SPEED
		velocity.y = 0.0
		_ghost_timer -= delta
		if _ghost_timer <= 0.0:
			_ghost_timer = 0.045
			_spawn_dash_ghost()
	elif _is_attacking:
		velocity.x = move_toward(velocity.x, 0.0, 750.0 * delta)
	elif absf(direction) > 0.05:
		velocity.x = direction * target_speed
		visuals.scale.x = -1.0 if direction > 0.0 else 1.0
	else:
		velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)

	# Stamina & Mana regen
	var stats_dirty := false
	if is_running and is_on_floor():
		GameState.stamina = maxf(0.0, GameState.stamina - 22.0 * delta)
		stats_dirty = true
	elif not _is_attacking and GameState.stamina < GameState.max_stamina:
		GameState.stamina = minf(GameState.max_stamina, GameState.stamina + 24.0 * delta)
		stats_dirty = true

	if GameState.mana < GameState.max_mana:
		GameState.mana = minf(GameState.max_mana, GameState.mana + 14.0 * delta)
		stats_dirty = true

	if stats_dirty:
		GameState.stats_changed.emit()

	move_and_slide()

	if global_position.y > 460.0:
		global_position = _respawn_pos
		velocity = Vector2.ZERO

	_update_animation(delta, direction, is_running)


func _cast_weapon_throw() -> void:
	GameState.mana = maxf(0.0, GameState.mana - SKILL_MANA_COST)
	GameState.stats_changed.emit()
	_skill_cooldown = 0.55
	_is_attacking = true
	_hit_enemies_this_swing.clear()
	_set_anim("attack")
	shake_camera(2.5)

	var face_dir := 1.0 if visuals.scale.x < 0.0 else -1.0
	var proj := Area2D.new()
	proj.set_script(ProjectileScript)
	proj.global_position = global_position + Vector2(face_dir * 20.0, -22.0)
	proj.set("direction", face_dir)
	proj.set("speed", 360.0)
	proj.set("damage", GameState.get_total_attack() * 1.55)
	proj.set("from_player", true)
	proj.set("weapon_texture_path", GameState.get_weapon_data()["icon"])
	get_tree().current_scene.add_child(proj)


func take_hit(damage: float, attacker_x: float) -> void:
	if _invuln_timer > 0.0 or GameState.is_transitioning or GameState.is_shop_open:
		return
	_invuln_timer = 0.65
	var died: bool = GameState.take_damage(damage)
	shake_camera(4.5)
	_trigger_hit_stop(0.035, 0.12)

	var knock_dir := 1.0 if global_position.x >= attacker_x else -1.0
	velocity = Vector2(knock_dir * 165.0, -150.0)

	FloatingText.spawn(get_tree().current_scene, global_position + Vector2(0, -36), "-%d" % int(damage), Color(1.0, 0.25, 0.25), 11)
	visuals.modulate = Color(1.6, 0.45, 0.45)
	var tw := create_tween()
	tw.tween_property(visuals, "modulate", Color.WHITE, 0.18)

	if died:
		FloatingText.spawn(get_tree().current_scene, global_position + Vector2(0, -48), "HOI SINH!", Color(1.0, 0.85, 0.3), 12)
		GameState.restore_on_respawn()
		global_position = _respawn_pos
		velocity = Vector2.ZERO


func _check_attack_hits() -> void:
	for body in attack_area.get_overlapping_bodies():
		if body.is_in_group("enemy") and not _hit_enemies_this_swing.has(body):
			_hit_enemies_this_swing.append(body)
			if body.has_method("take_hit"):
				var crit := randf() < GameState.get_crit_chance()
				var dmg := GameState.get_total_attack() * (1.5 if crit else 1.0)
				body.take_hit(dmg, global_position.x, crit)
				var ls := GameState.get_lifesteal()
				if ls > 0.0:
					GameState.heal(dmg * ls)
				shake_camera(3.2 if crit else 2.0)
				_trigger_hit_stop(0.045 if crit else 0.025, 0.08)


func _on_leveled_up(new_level: int) -> void:
	FloatingText.spawn(get_tree().current_scene, global_position + Vector2(0, -52), "LEVEL UP! LV.%d" % new_level, Color(1.0, 0.95, 0.25), 13)
	shake_camera(3.5)


func _set_anim(anim_name: String) -> void:
	if _current_anim != anim_name:
		_current_anim = anim_name
		_anim_time = 0.0


func _update_animation(delta: float, direction: float, is_running: bool) -> void:
	if not _is_attacking:
		if not is_on_floor():
			_set_anim("jump" if velocity.y < 0.0 else "fall")
		elif absf(direction) > 0.05:
			_set_anim("run" if is_running else "walk")
		else:
			_set_anim("idle")

	var cfg: Dictionary = ANIM_DATA[_current_anim]
	var count: int = cfg["count"]
	var fps: float = cfg["fps"]
	if _current_anim == "attack":
		fps *= _attack_speed_mult
	var loop: bool = cfg["loop"]
	var row: int = cfg["row"]

	_anim_time += delta
	var frame_idx := int(floor(_anim_time * fps))

	if _is_attacking and frame_idx >= 3 and frame_idx <= 5:
		if not _slash_flashed_this_swing and frame_idx >= 4:
			_slash_flashed_this_swing = true
			_flash_slash_arc()
		_check_attack_hits()

	if loop:
		frame_idx = frame_idx % count
	else:
		if frame_idx >= count:
			frame_idx = count - 1
			if _is_attacking:
				_is_attacking = false

	_apply_frame(row * 10 + frame_idx)
	_sync_weapon_pose(frame_idx, delta)


func _apply_frame(sheet_frame: int) -> void:
	for s in sprite_layers:
		s.frame = sheet_frame
