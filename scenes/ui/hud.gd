extends CanvasLayer
## RPG HUD: Diablo HP orb, Stamina/Mana bars, Level/EXP/Gold, Equipped Weapon slot,
## Boss Health Bar, Hinata Ninja Shop & Quests modal, Map Banner, and Fade transition.

const TouchControlsScript := preload("res://scripts/touch_controls.gd")

@onready var hp_bar: TextureProgressBar = $Root/BarContainer/HPBar
@onready var stamina_bar: TextureProgressBar = $Root/BarContainer/StaminaBar
@onready var mana_bar: TextureProgressBar = $Root/BarContainer/ManaBar
@onready var level_label: Label = $Root/StatsPanel/LevelLabel
@onready var gold_label: Label = $Root/StatsPanel/GoldLabel
@onready var exp_bar: ProgressBar = $Root/StatsPanel/ExpBar
@onready var exp_label: Label = $Root/StatsPanel/ExpLabel
@onready var weapon_icon: TextureRect = $Root/WeaponBox/WeaponIcon
@onready var weapon_label: Label = $Root/WeaponBox/WeaponLabel
@onready var potion_label: Label = $Root/WeaponBox/PotionLabel
@onready var boss_box: Control = $Root/BossBox
@onready var boss_name_label: Label = $Root/BossBox/BossName
@onready var boss_hp_bar: ProgressBar = $Root/BossBox/BossHPBar
@onready var map_banner: Label = $Root/MapBanner
@onready var fade_rect: ColorRect = $Root/FadeRect
@onready var controls_hint: Label = $Root/ControlsHint
@onready var shop_overlay: ColorRect = $Root/ShopOverlay

var _shop_status_label: Label
var _shop_list_box: VBoxContainer
var _quest_box: VBoxContainer
var _pause_overlay: ColorRect
var _pause_status_label: Label
var _touch_controls: Control
var _touch_toggle_btn: Button
var _touch_enabled: bool = false
var _map_overlay: ColorRect
var _map_image: TextureRect
var _map_waypoints: Control
var _map_caption: Label
var _is_map_open: bool = false
var _map_realm_idx: int = 0

const WORLD_REALMS: Array = [
	{
		"name": "Luc Dia 1: Khoi Nguyen",
		"tex": "res://assets/map2/worldmap/map0.png",
		"unlocked": true,
		"desc": "Chon diem de dich chuyen nhanh:",
		"points": [
			{ "label": "1. Lang & Rung Xanh", "scene": "res://scenes/world/main_map.tscn", "pos": Vector2(0.68, 0.36) },
			{ "label": "2. Rung Mua Thu", "scene": "res://scenes/world/autumn_map.tscn", "pos": Vector2(0.38, 0.56) },
			{ "label": "3. Dinh Tuyet", "scene": "res://scenes/world/winter_map.tscn", "pos": Vector2(0.14, 0.14) },
			{ "label": "4. Cam Dia Tim", "scene": "res://scenes/world/forbidden_realm.tscn", "pos": Vector2(0.84, 0.66) },
		],
	},
	{
		"name": "Luc Dia 2: Hanh Tinh Xanh",
		"tex": "res://assets/map2/worldmap/map1.png",
		"unlocked": true,
		"desc": "Chon diem de dich chuyen nhanh (Map 5 - 7):",
		"points": [
			{ "label": "5. Thao Nguyen Nui Da", "scene": "res://scenes/world/map_5_meadow.tscn", "pos": Vector2(0.16, 0.24) },
			{ "label": "6. Doi Ngoc Bich", "scene": "res://scenes/world/map_6_emerald.tscn", "pos": Vector2(0.54, 0.48) },
			{ "label": "7. Lang Co Di Gioi", "scene": "res://scenes/world/map_7_ruins.tscn", "pos": Vector2(0.24, 0.72) },
		],
	},
	{
		"name": "Luc Dia 3: Hoang Mac & Thanh Dia",
		"tex": "res://assets/map2/worldmap/map2.png",
		"unlocked": true,
		"desc": "Chon diem de dich chuyen nhanh (Map 8 - 10):",
		"points": [
			{ "label": "8. Sa Mac Cat Vang", "scene": "res://scenes/world/map_8_desert.tscn", "pos": Vector2(0.20, 0.26) },
			{ "label": "9. Dinh Bang Hac Son", "scene": "res://scenes/world/map_9_frostpeak.tscn", "pos": Vector2(0.56, 0.46) },
			{ "label": "10. Thanh Dia Hoang Kim", "scene": "res://scenes/world/map_10_citadel.tscn", "pos": Vector2(0.62, 0.76) },
		],
	},
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.stats_changed.connect(_refresh)
	GameState.transition_requested.connect(_on_transition_requested)
	GameState.boss_started.connect(_on_boss_started)
	GameState.boss_hp_changed.connect(_on_boss_hp_changed)
	GameState.boss_ended.connect(_on_boss_ended)
	GameState.shop_requested.connect(_open_shop)

	boss_box.visible = false
	shop_overlay.visible = false
	_build_touch_controls()
	_build_shop_ui()
	_build_pause_ui()
	_build_world_map_ui()
	_apply_touch_mode(TouchControlsScript.is_touch_device())
	_refresh()

	# Fade in smoothly on map load
	fade_rect.color.a = 1.0
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 0.0, 0.35)
	tw.tween_callback(func(): GameState.is_transitioning = false)


func _unhandled_input(event: InputEvent) -> void:
	if _is_map_open and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("world_map")):
		_toggle_world_map()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("world_map") and not GameState.is_shop_open and not GameState.is_paused and not GameState.is_transitioning:
		_toggle_world_map()
		get_viewport().set_input_as_handled()
	elif GameState.is_shop_open and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact")):
		_close_shop()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and not GameState.is_transitioning:
		_toggle_pause()
		get_viewport().set_input_as_handled()


func show_map_banner(title: String) -> void:
	map_banner.text = title
	map_banner.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(map_banner, "modulate:a", 0.0, 0.8)


func _refresh() -> void:
	hp_bar.max_value = GameState.max_health
	hp_bar.value = GameState.health
	stamina_bar.max_value = GameState.max_stamina
	stamina_bar.value = GameState.stamina
	mana_bar.max_value = GameState.max_mana
	mana_bar.value = GameState.mana

	level_label.text = "LV.%d  |  ATK: %d  |  HP: %d/%d" % [
		GameState.level,
		int(GameState.get_total_attack()),
		int(GameState.health),
		int(GameState.max_health),
	]
	gold_label.text = "VANG: %d  |  QUAI HA: %d" % [GameState.gold, GameState.kills]
	exp_bar.max_value = GameState.exp_to_next
	exp_bar.value = GameState.exp
	exp_label.text = "EXP: %d / %d" % [GameState.exp, GameState.exp_to_next]

	var w: Dictionary = GameState.get_weapon_data()
	weapon_icon.texture = load(w["icon"])
	weapon_label.text = w["name"]
	potion_label.text = "[Q] Binh Mau: x%d" % GameState.potions

	if GameState.is_shop_open:
		_refresh_shop_contents()


func _on_boss_started(boss_title: String, cur_hp: float, max_hp: float) -> void:
	boss_name_label.text = boss_title
	boss_hp_bar.max_value = max_hp
	boss_hp_bar.value = cur_hp
	boss_box.visible = true


func _on_boss_hp_changed(cur_hp: float, max_hp: float) -> void:
	boss_hp_bar.max_value = max_hp
	boss_hp_bar.value = cur_hp


func _on_boss_ended() -> void:
	boss_box.visible = false


func _open_shop() -> void:
	GameState.is_shop_open = true
	shop_overlay.visible = true
	if _shop_status_label:
		_shop_status_label.text = "Chao mung den Shop Ninja cua Hinata! Vang hien co: %d" % GameState.gold
	_refresh_shop_contents()


func _close_shop() -> void:
	GameState.is_shop_open = false
	shop_overlay.visible = false


func _build_shop_ui() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -250
	panel.offset_top = -150
	panel.offset_right = 250
	panel.offset_bottom = 150
	shop_overlay.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 6)
	margin.add_child(root_vbox)

	# Header
	var header := HBoxContainer.new()
	root_vbox.add_child(header)

	var title := Label.new()
	title.text = "SHOP VU KHI NARUTO & NHIEM VU (HINATA)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4))
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "Dong [ESC]"
	close_btn.add_theme_font_size_override("font_size", 9)
	close_btn.pressed.connect(_close_shop)
	header.add_child(close_btn)

	_shop_status_label = Label.new()
	_shop_status_label.add_theme_font_size_override("font_size", 9)
	_shop_status_label.add_theme_color_override("font_color", Color(0.75, 0.95, 1.0))
	root_vbox.add_child(_shop_status_label)

	# Split body: Weapons on left, Quests + Potion on right
	var hbox := HBoxContainer.new()
	hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 10)
	root_vbox.add_child(hbox)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hbox.add_child(scroll)

	_shop_list_box = VBoxContainer.new()
	_shop_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_list_box.add_theme_constant_override("separation", 4)
	scroll.add_child(_shop_list_box)

	_quest_box = VBoxContainer.new()
	_quest_box.custom_minimum_size = Vector2(185, 0)
	_quest_box.add_theme_constant_override("separation", 6)
	hbox.add_child(_quest_box)


func _refresh_shop_contents() -> void:
	for c in _shop_list_box.get_children():
		c.queue_free()
	for c in _quest_box.get_children():
		c.queue_free()

	# Weapon rows
	for wid in GameState.WEAPON_ORDER:
		var w: Dictionary = GameState.WEAPONS[wid]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_shop_list_box.add_child(row)

		var icon := TextureRect.new()
		icon.texture = load(w["icon"])
		icon.custom_minimum_size = Vector2(28, 22)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)

		var info := Label.new()
		var ls_txt := " | Hut mau %d%%" % int(w["lifesteal"] * 100) if w["lifesteal"] > 0.0 else ""
		info.text = "%s (+%d ATK, +%d%% Crit%s)" % [w["name"], int(w["atk_bonus"]), int(w["crit_bonus"] * 100), ls_txt]
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_font_size_override("font_size", 8)
		row.add_child(info)

		var btn := Button.new()
		btn.add_theme_font_size_override("font_size", 8)
		if GameState.equipped_weapon == wid:
			btn.text = "Dang dung"
			btn.disabled = true
		elif GameState.owned_weapons.has(wid):
			btn.text = "Trang bi"
		else:
			btn.text = "%d Vang" % w["price"]
		var captured_id: String = str(wid)
		btn.pressed.connect(func():
			_shop_status_label.text = GameState.buy_or_equip_weapon(captured_id) + (" | Vang: %d" % GameState.gold)
			_refresh_shop_contents()
		)
		row.add_child(btn)

	# Right column: Potion + Quests
	var pot_btn := Button.new()
	pot_btn.text = "Mua Binh Mau (+50% HP) - 30 Vang"
	pot_btn.add_theme_font_size_override("font_size", 8)
	pot_btn.pressed.connect(func():
		_shop_status_label.text = GameState.buy_potion() + (" | Vang: %d" % GameState.gold)
		_refresh_shop_contents()
	)
	_quest_box.add_child(pot_btn)

	var q_title := Label.new()
	q_title.text = "--- NHIEM VU ---"
	q_title.add_theme_font_size_override("font_size", 9)
	q_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	_quest_box.add_child(q_title)

	# Quest 1: Kill 5 enemies
	var q1_lbl := Label.new()
	q1_lbl.text = "1. San 5 Quai vat (%d/5)\nThuong: 100 Vang + 120 EXP" % mini(GameState.kills, 5)
	q1_lbl.add_theme_font_size_override("font_size", 8)
	_quest_box.add_child(q1_lbl)

	var q1_btn := Button.new()
	q1_btn.add_theme_font_size_override("font_size", 8)
	if GameState.quest1_claimed:
		q1_btn.text = "Da nhan thuong"
		q1_btn.disabled = true
	elif GameState.kills >= 5:
		q1_btn.text = "Nhan thuong Q1!"
		q1_btn.pressed.connect(func():
			GameState.quest1_claimed = true
			GameState.add_gold(100)
			GameState.add_exp(120)
			GameState.save_game()
			_shop_status_label.text = "Hoan thanh Q1! +100 Vang, +120 EXP!"
			_refresh_shop_contents()
		)
	else:
		q1_btn.text = "Chua xong"
		q1_btn.disabled = true
	_quest_box.add_child(q1_btn)

	# Quest 2: Defeat Boss Orochimaru
	var q2_lbl := Label.new()
	q2_lbl.text = "2. Ha Boss Orochimaru (Map 3)\nThuong: 350 Vang + 400 EXP + Samehada"
	q2_lbl.add_theme_font_size_override("font_size", 8)
	_quest_box.add_child(q2_lbl)

	var q2_btn := Button.new()
	q2_btn.add_theme_font_size_override("font_size", 8)
	if GameState.quest2_claimed:
		q2_btn.text = "Da nhan thuong"
		q2_btn.disabled = true
	elif GameState.orochi_defeated:
		q2_btn.text = "Nhan thuong Q2!"
		q2_btn.pressed.connect(func():
			GameState.quest2_claimed = true
			GameState.add_gold(350)
			GameState.add_exp(400)
			GameState.unlock_weapon("samehada")
			GameState.save_game()
			_shop_status_label.text = "HOAN THANH Q2! +350 Vang + Samehada!"
			_refresh_shop_contents()
		)
	else:
		q2_btn.text = "Chua ha Orochimaru"
		q2_btn.disabled = true
	_quest_box.add_child(q2_btn)


func _build_pause_ui() -> void:
	_pause_overlay = ColorRect.new()
	_pause_overlay.visible = false
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.color = Color(0.0, 0.0, 0.0, 0.6)
	$Root.add_child(_pause_overlay)
	$Root.move_child(_pause_overlay, fade_rect.get_index())

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)

	var panel := PanelContainer.new()
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "TAM DUNG"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45))
	vbox.add_child(title)

	var resume_btn := Button.new()
	resume_btn.text = "Tiep tuc [ESC]"
	resume_btn.custom_minimum_size = Vector2(150, 24)
	resume_btn.add_theme_font_size_override("font_size", 9)
	resume_btn.pressed.connect(_toggle_pause)
	vbox.add_child(resume_btn)

	var save_btn := Button.new()
	save_btn.text = "Luu game"
	save_btn.custom_minimum_size = Vector2(150, 24)
	save_btn.add_theme_font_size_override("font_size", 9)
	save_btn.pressed.connect(func():
		var ok: bool = GameState.save_game()
		_pause_status_label.text = "Da luu game!" if ok else "Luu that bai!"
	)
	vbox.add_child(save_btn)

	_touch_toggle_btn = Button.new()
	_touch_toggle_btn.text = "Nut cam ung: TAT"
	_touch_toggle_btn.custom_minimum_size = Vector2(150, 24)
	_touch_toggle_btn.add_theme_font_size_override("font_size", 9)
	_touch_toggle_btn.pressed.connect(func():
		_apply_touch_mode(not _touch_enabled)
		_pause_status_label.text = "Da bat nut cam ung!" if _touch_enabled else "Da tat nut cam ung!"
	)
	vbox.add_child(_touch_toggle_btn)

	var menu_btn := Button.new()
	menu_btn.text = "Ve Menu chinh"
	menu_btn.custom_minimum_size = Vector2(150, 24)
	menu_btn.add_theme_font_size_override("font_size", 9)
	menu_btn.pressed.connect(func():
		GameState.save_game()
		GameState.is_paused = false
		get_tree().paused = false
		Engine.time_scale = 1.0
		get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
	)
	vbox.add_child(menu_btn)

	var quit_btn := Button.new()
	quit_btn.text = "Thoat game"
	quit_btn.custom_minimum_size = Vector2(150, 24)
	quit_btn.add_theme_font_size_override("font_size", 9)
	quit_btn.pressed.connect(func():
		GameState.save_game()
		get_tree().quit()
	)
	vbox.add_child(quit_btn)

	_pause_status_label = Label.new()
	_pause_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_status_label.add_theme_font_size_override("font_size", 8)
	_pause_status_label.add_theme_color_override("font_color", Color(0.55, 1.0, 0.65))
	vbox.add_child(_pause_status_label)


func _build_world_map_ui() -> void:
	_map_overlay = ColorRect.new()
	_map_overlay.visible = false
	_map_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map_overlay.color = Color(0.0, 0.0, 0.0, 0.7)
	$Root.add_child(_map_overlay)
	$Root.move_child(_map_overlay, fade_rect.get_index())

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map_overlay.add_child(center)

	var panel := PanelContainer.new()
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	margin.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	var title := Label.new()
	title.text = "BAN DO THE GIOI [M]"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 10)
	title.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4))
	header.add_child(title)

	for i in range(WORLD_REALMS.size()):
		var realm: Dictionary = WORLD_REALMS[i]
		var tab_btn := Button.new()
		tab_btn.text = "LD %d" % (i + 1)
		tab_btn.tooltip_text = str(realm["name"])
		tab_btn.add_theme_font_size_override("font_size", 8)
		var cap_i: int = i
		tab_btn.pressed.connect(func(): _show_world_realm(cap_i))
		header.add_child(tab_btn)

	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.add_theme_font_size_override("font_size", 8)
	close_btn.pressed.connect(_toggle_world_map)
	header.add_child(close_btn)

	_map_caption = Label.new()
	_map_caption.add_theme_font_size_override("font_size", 8)
	_map_caption.add_theme_color_override("font_color", Color(0.75, 0.95, 1.0))
	vbox.add_child(_map_caption)

	var map_frame := Control.new()
	map_frame.custom_minimum_size = Vector2(360, 260)
	vbox.add_child(map_frame)

	_map_image = TextureRect.new()
	_map_image.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	map_frame.add_child(_map_image)

	_map_waypoints = Control.new()
	_map_waypoints.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_frame.add_child(_map_waypoints)


func _show_world_realm(idx: int) -> void:
	_map_realm_idx = clampi(idx, 0, WORLD_REALMS.size() - 1)
	var realm: Dictionary = WORLD_REALMS[_map_realm_idx]
	var tex_path: String = str(realm["tex"])
	_map_image.texture = load(tex_path)
	var unlocked: bool = bool(realm["unlocked"])
	_map_image.modulate = Color.WHITE if unlocked else Color(0.55, 0.55, 0.62, 0.9)
	_map_caption.text = "%s — %s" % [str(realm["name"]), str(realm["desc"])]

	for c: Node in _map_waypoints.get_children():
		c.queue_free()

	var pts: Array = realm["points"]
	for pt_var: Variant in pts:
		var pt: Dictionary = pt_var as Dictionary
		var btn := Button.new()
		btn.text = str(pt["label"])
		btn.add_theme_font_size_override("font_size", 7)
		var norm: Vector2 = pt["pos"] as Vector2
		btn.position = Vector2(norm.x * 260.0 + 12.0, norm.y * 230.0)
		var target_path: String = str(pt["scene"])
		btn.pressed.connect(func():
			_is_map_open = false
			GameState.is_paused = false
			get_tree().paused = false
			_map_overlay.visible = false
			GameState.change_map(target_path, "left")
		)
		_map_waypoints.add_child(btn)


func _toggle_world_map() -> void:
	_is_map_open = not _is_map_open
	GameState.is_paused = _is_map_open
	get_tree().paused = _is_map_open
	_map_overlay.visible = _is_map_open
	if _is_map_open:
		Engine.time_scale = 1.0
		_show_world_realm(_map_realm_idx)


func _build_touch_controls() -> void:
	_touch_controls = Control.new()
	_touch_controls.set_script(TouchControlsScript)
	$Root.add_child(_touch_controls)
	_touch_controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	$Root.move_child(_touch_controls, shop_overlay.get_index())
	_touch_controls.connect("map_pressed", func():
		if not GameState.is_shop_open and not GameState.is_paused and not GameState.is_transitioning:
			_toggle_world_map()
	)
	_touch_controls.connect("pause_pressed", func():
		if GameState.is_shop_open:
			_close_shop()
		elif _is_map_open:
			_toggle_world_map()
		elif not GameState.is_transitioning:
			_toggle_pause()
	)


func _apply_touch_mode(enabled: bool) -> void:
	_touch_enabled = enabled
	if _touch_controls:
		_touch_controls.visible = enabled
	if controls_hint:
		controls_hint.visible = not enabled
	if _touch_toggle_btn:
		_touch_toggle_btn.text = "Nut cam ung: BAT" if enabled else "Nut cam ung: TAT"


func _toggle_pause() -> void:
	GameState.is_paused = not GameState.is_paused
	get_tree().paused = GameState.is_paused
	_pause_overlay.visible = GameState.is_paused
	if GameState.is_paused:
		Engine.time_scale = 1.0
		_pause_status_label.text = ""


func _on_transition_requested(target_scene: String, _spawn_side: String) -> void:
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 1.0, 0.3)
	tw.tween_callback(func(): get_tree().change_scene_to_file(target_scene))
