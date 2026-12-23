extends Area2D
## Summoning Altar [E] for Bosstohop Epic Bosses (Witch & Knight).
## Tracks kills inside the current map (and/or optional Gold cost) and summons with a Thunderstrike VFX!

const EpicBossScene := preload("res://scenes/enemies/epic_boss.tscn")
const VfxBurst := preload("res://scripts/vfx_burst.gd")
const FloatingText := preload("res://scripts/floating_text.gd")

@export_enum("witch", "knight", "robot") var boss_type: String = "witch"
@export var boss_difficulty: float = 1.0
@export var required_kills: int = 2
@export var gold_cost: int = 0
@export var altar_title: String = "BOSS PHU THUY"

@onready var status_label: Label = $StatusLabel
@onready var portal_sprite: Sprite2D = $PortalSprite

var _kills_at_enter: int = 0
var _player_near: bool = false
var _boss_alive: bool = false
var _time: float = 0.0


func _ready() -> void:
	_kills_at_enter = GameState.kills
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_update_label()


func _process(delta: float) -> void:
	_time += delta
	if portal_sprite:
		portal_sprite.frame = int(floor(_time * 10.0)) % 10

	if _boss_alive:
		return

	_update_label()
	if _player_near and not GameState.is_shop_open and not GameState.is_paused:
		if Input.is_action_just_pressed("interact"):
			_try_summon()


func _get_map_kills() -> int:
	return maxi(0, GameState.kills - _kills_at_enter)


func _is_unlocked() -> bool:
	return _get_map_kills() >= required_kills and GameState.gold >= gold_cost


func _update_label() -> void:
	if _boss_alive:
		status_label.visible = false
		return
	status_label.visible = true
	var cur_k: int = _get_map_kills()
	if cur_k < required_kills:
		status_label.text = "%s\nPhong an: %d/%d quai" % [altar_title, cur_k, required_kills]
		status_label.add_theme_color_override("font_color", Color(0.9, 0.72, 1.0))
		portal_sprite.modulate = Color(0.55, 0.45, 0.7, 0.65)
	elif GameState.gold < gold_cost:
		status_label.text = "%s\nCan %d Vang de trieu hoi" % [altar_title, gold_cost]
		status_label.add_theme_color_override("font_color", Color(1.0, 0.6, 0.5))
		portal_sprite.modulate = Color(0.85, 0.6, 0.6, 0.8)
	else:
		var cost_txt: String = " (-%d Vang)" % gold_cost if gold_cost > 0 else ""
		status_label.text = "[E] Trieu hoi %s%s" % [altar_title, cost_txt]
		status_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.3))
		portal_sprite.modulate = Color(1.2, 1.0, 1.35, 1.0)


func _try_summon() -> void:
	var world: Node = get_tree().current_scene
	if not _is_unlocked():
		FloatingText.spawn(world, global_position + Vector2(0, -64), "Chua du dieu kien!", Color(1.0, 0.45, 0.45), 10)
		return

	if gold_cost > 0:
		GameState.gold -= gold_cost
		GameState.stats_changed.emit()

	_boss_alive = true
	portal_sprite.visible = false
	status_label.visible = false

	VfxBurst.spawn_thunder(world, global_position + Vector2(0, 16), 2.3)
	VfxBurst.spawn_explosion(world, global_position, 1.8)
	var player: Node = get_tree().get_first_node_in_group("player")
	if player and player.has_method("shake_camera"):
		player.shake_camera(5.5)

	var boss: Node2D = EpicBossScene.instantiate()
	boss.set("boss_type", boss_type)
	boss.set("difficulty_scale", boss_difficulty)
	boss.global_position = global_position
	boss.connect("boss_defeated", _on_boss_defeated)
	world.add_child(boss)


func _on_boss_defeated() -> void:
	_boss_alive = false
	portal_sprite.visible = true
	_kills_at_enter = GameState.kills # Reset for easy re-summon/farming
	_update_label()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_near = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_near = false
