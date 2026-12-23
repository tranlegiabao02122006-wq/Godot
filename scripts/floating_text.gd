extends Node2D
## Floating damage / EXP / Gold / LEVEL UP popup text.

var text_value: String = ""
var text_color: Color = Color.WHITE
var font_size: int = 10
var velocity := Vector2(0, -34.0)
var lifetime := 0.85
var _elapsed := 0.0
var _label: Label


func _ready() -> void:
	z_index = 50
	_label = Label.new()
	_label.text = text_value
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.position = Vector2(-40, -10)
	_label.size = Vector2(80, 20)
	_label.add_theme_font_size_override("font_size", font_size)
	_label.add_theme_color_override("font_color", text_color)
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_label.add_theme_constant_override("outline_size", 3)
	add_child(_label)


func _process(delta: float) -> void:
	_elapsed += delta
	position += velocity * delta
	velocity.y = lerpf(velocity.y, -8.0, 4.0 * delta)
	var t := clampf(_elapsed / lifetime, 0.0, 1.0)
	modulate.a = 1.0 - t * t
	if _elapsed >= lifetime:
		queue_free()


static func spawn(parent: Node, world_pos: Vector2, msg: String, color: Color = Color.WHITE, size: int = 10) -> void:
	var popup := Node2D.new()
	popup.set_script(load("res://scripts/floating_text.gd"))
	popup.global_position = world_pos + Vector2(randf_range(-6, 6), -8)
	popup.set("text_value", msg)
	popup.set("text_color", color)
	popup.set("font_size", size)
	parent.add_child(popup)
