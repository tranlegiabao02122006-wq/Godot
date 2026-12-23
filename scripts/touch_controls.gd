extends Control
## Cross-device TouchControls overlay (Android, iOS, Web mobile, and optional PC test).
## Uses native TouchScreenButton mapped to existing Input actions for true multi-touch.

signal map_pressed
signal pause_pressed

var _left_anchor: Control
var _right_anchor: Control
var _top_anchor: Control
var _circle_tex_cache: Dictionary = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_anchors()
	_build_dpad()
	_build_action_buttons()
	_build_utility_buttons()


static func is_touch_device() -> bool:
	if OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"):
		return true
	if DisplayServer.is_touchscreen_available():
		return true
	if OS.has_feature("web") and ClassDB.class_exists("JavaScriptBridge"):
		var res: Variant = JavaScriptBridge.eval("('ontouchstart' in window) || (navigator.maxTouchPoints > 0)", true)
		if bool(res):
			return true
	return false


func _build_anchors() -> void:
	# Bottom-left anchor for movement D-pad
	_left_anchor = Control.new()
	_left_anchor.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_left_anchor.offset_left = 14.0
	_left_anchor.offset_top = -96.0
	_left_anchor.offset_right = 156.0
	_left_anchor.offset_bottom = -14.0
	_left_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_left_anchor)

	# Bottom-right anchor for combat & movement skills
	_right_anchor = Control.new()
	_right_anchor.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_right_anchor.offset_left = -210.0
	_right_anchor.offset_top = -132.0
	_right_anchor.offset_right = -12.0
	_right_anchor.offset_bottom = -12.0
	_right_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_right_anchor)

	# Top-right anchor under WeaponBox for Map / Menu tap buttons
	_top_anchor = Control.new()
	_top_anchor.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_top_anchor.offset_left = -155.0
	_top_anchor.offset_top = 64.0
	_top_anchor.offset_right = -8.0
	_top_anchor.offset_bottom = 94.0
	_top_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_top_anchor)


func _build_dpad() -> void:
	_add_touch_btn(_left_anchor, "<", "move_left", Vector2(0.0, 20.0), 28, Color(0.14, 0.16, 0.22, 0.62), true)
	_add_touch_btn(_left_anchor, ">", "move_right", Vector2(72.0, 20.0), 28, Color(0.14, 0.16, 0.22, 0.62), true)


func _build_action_buttons() -> void:
	# Primary attack (large, right corner)
	_add_touch_btn(_right_anchor, "CHEM", "attack", Vector2(130.0, 56.0), 30, Color(0.82, 0.22, 0.22, 0.66))
	# Jump
	_add_touch_btn(_right_anchor, "NHAY", "jump", Vector2(136.0, 0.0), 25, Color(0.2, 0.56, 0.86, 0.64))
	# Dash
	_add_touch_btn(_right_anchor, "DASH", "dash", Vector2(74.0, 68.0), 24, Color(0.88, 0.65, 0.14, 0.64))
	# Weapon throw skill (Mana)
	_add_touch_btn(_right_anchor, "SKILL", "skill", Vector2(76.0, 10.0), 24, Color(0.58, 0.24, 0.86, 0.64))
	# Potion & Interact (smaller utility buttons on left side of cluster)
	_add_touch_btn(_right_anchor, "MAU", "potion", Vector2(18.0, 72.0), 21, Color(0.18, 0.68, 0.34, 0.66))
	_add_touch_btn(_right_anchor, "E", "interact", Vector2(18.0, 18.0), 21, Color(0.24, 0.72, 0.74, 0.66))


func _build_utility_buttons() -> void:
	var hbox := HBoxContainer.new()
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.alignment = BoxContainer.ALIGNMENT_END
	hbox.add_theme_constant_override("separation", 6)
	_top_anchor.add_child(hbox)

	var map_btn := Button.new()
	map_btn.text = "BAN DO"
	map_btn.custom_minimum_size = Vector2(58, 24)
	map_btn.add_theme_font_size_override("font_size", 8)
	map_btn.pressed.connect(func(): map_pressed.emit())
	hbox.add_child(map_btn)

	var menu_btn := Button.new()
	menu_btn.text = "MENU"
	menu_btn.custom_minimum_size = Vector2(50, 24)
	menu_btn.add_theme_font_size_override("font_size", 8)
	menu_btn.pressed.connect(func(): pause_pressed.emit())
	hbox.add_child(menu_btn)


func _add_touch_btn(parent: Node, label_text: String, action_name: String, pos: Vector2, radius: int, col: Color, passby: bool = false) -> void:
	var holder := Control.new()
	holder.position = pos
	holder.size = Vector2(radius * 2, radius * 2)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(holder)

	var btn := TouchScreenButton.new()
	btn.texture_normal = _get_circle_tex(radius, col, Color(1, 1, 1, 0.45))
	btn.texture_pressed = _get_circle_tex(radius, col.lightened(0.28), Color(1, 1, 1, 0.9))
	btn.action = action_name
	btn.passby_press = passby
	holder.add_child(btn)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 9 if radius >= 24 else 8)
	lbl.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	lbl.add_theme_constant_override("outline_size", 2)
	holder.add_child(lbl)


func _get_circle_tex(radius: int, fill: Color, border: Color) -> ImageTexture:
	var key: String = "%d_%s_%s" % [radius, fill.to_html(true), border.to_html(true)]
	if _circle_tex_cache.has(key):
		return _circle_tex_cache[key] as ImageTexture

	var d: int = radius * 2
	var img := Image.create(d, d, false, Image.FORMAT_RGBA8)
	var center := Vector2(radius - 0.5, radius - 0.5)
	var outer_r: float = float(radius) - 0.5
	var inner_r: float = outer_r - 2.0

	for y in range(d):
		for x in range(d):
			var dist: float = center.distance_to(Vector2(x, y))
			if dist <= inner_r:
				img.set_pixel(x, y, fill)
			elif dist <= outer_r:
				img.set_pixel(x, y, border)
			else:
				img.set_pixel(x, y, Color(0, 0, 0, 0))

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_circle_tex_cache[key] = tex
	return tex
