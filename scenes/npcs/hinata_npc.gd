extends Area2D
## Village NPC Hinata: stands in Map 1 Village and opens the Ninja Weapon Shop & Quests when pressing [E].

@onready var sprite: Sprite2D = $Sprite2D
@onready var prompt_label: Label = $PromptLabel

var _idle_tex: Array[Texture2D] = []
var _time := 0.0
var _player_near := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	_idle_tex.append(load("res://assets/naruto/hinata/00.png"))
	_idle_tex.append(load("res://assets/naruto/hinata/01.png"))
	prompt_label.visible = false


func _process(delta: float) -> void:
	_time += delta
	if _idle_tex.size() >= 2:
		sprite.texture = _idle_tex[int(floor(_time * 2.5)) % _idle_tex.size()]

	if _player_near and Input.is_action_just_pressed("interact") and not GameState.is_shop_open:
		GameState.shop_requested.emit()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_near = true
		prompt_label.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_near = false
		prompt_label.visible = false
