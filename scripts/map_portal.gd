extends Area2D
## Map edge teleport zone. Walk into it to transition smoothly to the next or previous map.

@export var target_scene: String = ""
@export var spawn_side: String = "left"
@export var label_text: String = "MAP TIEP THEO ->"
@export var require_interact: bool = false

var _player_inside: bool = false
var _lbl: Label


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 # Player layer
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	# Visual floating signpost arrow
	_lbl = Label.new()
	_lbl.text = label_text
	_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl.position = Vector2(-70, -56)
	_lbl.size = Vector2(140, 20)
	_lbl.add_theme_font_size_override("font_size", 8)
	_lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.6))
	_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_lbl.add_theme_constant_override("outline_size", 3)
	_lbl.visible = not require_interact
	add_child(_lbl)


func _process(_delta: float) -> void:
	if require_interact and _player_inside and not GameState.is_shop_open and not GameState.is_paused:
		if Input.is_action_just_pressed("interact") and not target_scene.is_empty():
			GameState.change_map(target_scene, spawn_side)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player") or target_scene.is_empty():
		return
	if require_interact:
		_player_inside = true
		if _lbl:
			_lbl.visible = true
	else:
		GameState.change_map(target_scene, spawn_side)


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player") and require_interact:
		_player_inside = false
		if _lbl:
			_lbl.visible = false
