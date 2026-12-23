extends Node
## Global persistent RPG state across all maps (Autoload: GameState).
## Tracks Level, EXP, Gold, HP, Stamina, Mana, Potions, Naruto Weapons, Quests, and Boss UI signals.

signal stats_changed
signal leveled_up(new_level: int)
signal transition_requested(target_scene: String, spawn_side: String)
signal boss_started(boss_name: String, current_hp: float, max_hp: float)
signal boss_hp_changed(current_hp: float, max_hp: float)
signal boss_ended
signal shop_requested

const SAVE_PATH: String = "user://save.json"
const DEFAULT_MAP_SCENE: String = "res://scenes/world/main_map.tscn"

const WEAPON_ORDER: Array[String] = [
	"dark_blade",
	"katana_kusanagi",
	"kubikiribocho",
	"gold_blade",
	"hiramekarei",
	"trident_staff",
	"black_fang",
	"hidan_scythe",
	"nunoboko_sword",
	"shakujo_staff",
	"samehada",
]

const WEAPONS := {
	"dark_blade": {
		"name": "Hac Dao Ninja",
		"tier": "Co Ban",
		"atk_bonus": 0.0,
		"crit_bonus": 0.0,
		"lifesteal": 0.0,
		"price": 0,
		"attack_speed": 1.0,
		"attack_reach": 36.0,
		"weapon_px": 30.0,
		"slash_color": Color(0.9, 0.95, 1.0, 0.8),
		"handle_norm": Vector2(0.10, 0.22),
		"icon": "res://assets/naruto/weapons/dark_blade.png",
	},
	"katana_kusanagi": {
		"name": "Katana Kusanagi",
		"tier": "Co Ban",
		"atk_bonus": 8.0,
		"crit_bonus": 0.05,
		"lifesteal": 0.0,
		"price": 35,
		"attack_speed": 1.18,
		"attack_reach": 42.0,
		"weapon_px": 35.0,
		"slash_color": Color(0.92, 0.98, 1.0, 0.85),
		"handle_norm": Vector2(0.16, 0.22),
		"icon": "res://assets/naruto/weapons/katana_kusanagi.png",
	},
	"kubikiribocho": {
		"name": "Dai Dao Kubikiribocho",
		"tier": "Hiem",
		"atk_bonus": 14.0,
		"crit_bonus": 0.06,
		"lifesteal": 0.0,
		"price": 60,
		"attack_speed": 0.85,
		"attack_reach": 48.0,
		"weapon_px": 38.0,
		"slash_color": Color(0.85, 0.92, 1.0, 0.85),
		"handle_norm": Vector2(0.10, 0.22),
		"icon": "res://assets/naruto/weapons/kubikiribocho.png",
	},
	"gold_blade": {
		"name": "Thanh Kiem Ngoc Bich",
		"tier": "Hiem",
		"atk_bonus": 20.0,
		"crit_bonus": 0.10,
		"lifesteal": 0.0,
		"price": 95,
		"attack_speed": 1.12,
		"attack_reach": 42.0,
		"weapon_px": 34.0,
		"slash_color": Color(1.0, 0.9, 0.35, 0.85),
		"handle_norm": Vector2(0.08, 0.15),
		"icon": "res://assets/naruto/weapons/gold_blade.png",
	},
	"hiramekarei": {
		"name": "Song Kiem Hiramekarei",
		"tier": "Su Thi",
		"atk_bonus": 26.0,
		"crit_bonus": 0.14,
		"lifesteal": 0.0,
		"price": 130,
		"attack_speed": 1.25,
		"attack_reach": 38.0,
		"weapon_px": 32.0,
		"slash_color": Color(0.45, 0.92, 1.0, 0.85),
		"handle_norm": Vector2(0.12, 0.24),
		"icon": "res://assets/naruto/weapons/hiramekarei.png",
	},
	"trident_staff": {
		"name": "Truong Tam Xoa",
		"tier": "Su Thi",
		"atk_bonus": 32.0,
		"crit_bonus": 0.12,
		"lifesteal": 0.0,
		"price": 175,
		"attack_speed": 0.95,
		"attack_reach": 52.0,
		"weapon_px": 42.0,
		"slash_color": Color(1.0, 0.65, 0.25, 0.85),
		"handle_norm": Vector2(0.42, 0.36),
		"icon": "res://assets/naruto/weapons/trident_staff.png",
	},
	"black_fang": {
		"name": "Hac Loi Kiem",
		"tier": "Su Thi",
		"atk_bonus": 38.0,
		"crit_bonus": 0.20,
		"lifesteal": 0.05,
		"price": 220,
		"attack_speed": 1.12,
		"attack_reach": 44.0,
		"weapon_px": 36.0,
		"slash_color": Color(0.76, 0.45, 1.0, 0.9),
		"handle_norm": Vector2(0.12, 0.20),
		"icon": "res://assets/naruto/weapons/black_fang.png",
	},
	"hidan_scythe": {
		"name": "Luoi Hai Tam Luoi",
		"tier": "Su Thi",
		"atk_bonus": 44.0,
		"crit_bonus": 0.18,
		"lifesteal": 0.10,
		"price": 270,
		"attack_speed": 0.9,
		"attack_reach": 52.0,
		"weapon_px": 42.0,
		"slash_color": Color(1.0, 0.22, 0.28, 0.9),
		"handle_norm": Vector2(0.42, 0.28),
		"icon": "res://assets/naruto/weapons/hidan_scythe.png",
	},
	"nunoboko_sword": {
		"name": "Than Kiem Nunoboko",
		"tier": "Huyen Thoai",
		"atk_bonus": 48.0,
		"crit_bonus": 0.24,
		"lifesteal": 0.08,
		"price": 320,
		"attack_speed": 1.08,
		"attack_reach": 46.0,
		"weapon_px": 38.0,
		"slash_color": Color(0.65, 0.35, 0.95, 0.9),
		"handle_norm": Vector2(0.07, 0.10),
		"icon": "res://assets/naruto/weapons/nunoboko_sword.png",
	},
	"shakujo_staff": {
		"name": "Tich Truong Luc Dao",
		"tier": "Huyen Thoai",
		"atk_bonus": 52.0,
		"crit_bonus": 0.22,
		"lifesteal": 0.12,
		"price": 350,
		"attack_speed": 1.0,
		"attack_reach": 54.0,
		"weapon_px": 44.0,
		"slash_color": Color(1.0, 0.88, 0.25, 0.92),
		"handle_norm": Vector2(0.41, 0.33),
		"icon": "res://assets/naruto/weapons/shakujo_staff.png",
	},
	"samehada": {
		"name": "Giao Co Samehada",
		"tier": "Huyen Thoai",
		"atk_bonus": 55.0,
		"crit_bonus": 0.25,
		"lifesteal": 0.15,
		"price": 380,
		"attack_speed": 0.92,
		"attack_reach": 50.0,
		"weapon_px": 40.0,
		"slash_color": Color(1.0, 0.4, 0.45, 0.9),
		"handle_norm": Vector2(0.12, 0.22),
		"icon": "res://assets/naruto/weapons/samehada.png",
	},
}

var level: int = 1
var exp: int = 0
var exp_to_next: int = 100
var gold: int = 40
var kills: int = 0
var potions: int = 2

var max_health: float = 100.0
var health: float = 100.0
var max_stamina: float = 100.0
var stamina: float = 100.0
var max_mana: float = 100.0
var mana: float = 100.0
var base_attack_damage: float = 22.0

var owned_weapons: Array[String] = ["dark_blade"]
var equipped_weapon: String = "dark_blade"

# Quests & Boss flags
var quest1_claimed: bool = false
var quest2_claimed: bool = false
var hinata_boss_defeated: bool = false
var orochi_defeated: bool = false

var current_scene: String = DEFAULT_MAP_SCENE
var spawn_side: String = "left"
var is_transitioning: bool = false
var is_shop_open: bool = false
var is_paused: bool = false


func get_weapon_data(weapon_id: String = "") -> Dictionary:
	var id := equipped_weapon if weapon_id.is_empty() else weapon_id
	return WEAPONS.get(id, WEAPONS["dark_blade"])


func get_total_attack() -> float:
	return base_attack_damage + float(get_weapon_data()["atk_bonus"])


func get_crit_chance() -> float:
	return 0.20 + float(get_weapon_data()["crit_bonus"])


func get_lifesteal() -> float:
	return float(get_weapon_data()["lifesteal"])


func buy_or_equip_weapon(weapon_id: String) -> String:
	if not WEAPONS.has(weapon_id):
		return "Khong ton tai!"
	if owned_weapons.has(weapon_id):
		equipped_weapon = weapon_id
		stats_changed.emit()
		return "Da trang bi " + WEAPONS[weapon_id]["name"]
	var price: int = WEAPONS[weapon_id]["price"]
	if gold < price:
		return "Khong du Vang!"
	gold -= price
	owned_weapons.append(weapon_id)
	equipped_weapon = weapon_id
	stats_changed.emit()
	save_game()
	return "Da mua & trang bi " + WEAPONS[weapon_id]["name"] + "!"


func unlock_weapon(weapon_id: String) -> void:
	if WEAPONS.has(weapon_id) and not owned_weapons.has(weapon_id):
		owned_weapons.append(weapon_id)
		equipped_weapon = weapon_id
		stats_changed.emit()
		save_game()


func buy_potion() -> String:
	if gold < 30:
		return "Can 30 Vang!"
	gold -= 30
	potions += 1
	stats_changed.emit()
	save_game()
	return "Da mua 1 Binh Mau!"


func use_potion() -> bool:
	if potions <= 0 or health >= max_health:
		return false
	potions -= 1
	heal(max_health * 0.5)
	return true


func add_exp(amount: int) -> bool:
	exp += amount
	var did_level := false
	while exp >= exp_to_next:
		exp -= exp_to_next
		level += 1
		exp_to_next = int(round(exp_to_next * 1.45))
		max_health += 20.0
		base_attack_damage += 6.0
		health = max_health
		mana = max_mana
		did_level = true
		leveled_up.emit(level)
	stats_changed.emit()
	if did_level:
		save_game()
	return did_level


func add_gold(amount: int) -> void:
	gold += amount
	stats_changed.emit()


func heal(amount: float) -> void:
	health = minf(max_health, health + amount)
	stats_changed.emit()


func take_damage(amount: float) -> bool:
	health = maxf(0.0, health - amount)
	stats_changed.emit()
	return health <= 0.0


func restore_on_respawn() -> void:
	health = max_health
	stamina = max_stamina
	mana = max_mana
	stats_changed.emit()


func change_map(target_scene: String, side: String = "left") -> void:
	if is_transitioning or target_scene.is_empty():
		return
	is_transitioning = true
	is_shop_open = false
	is_paused = false
	boss_ended.emit()
	current_scene = target_scene
	spawn_side = side
	save_game()
	transition_requested.emit(target_scene, side)


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game() -> bool:
	var data: Dictionary = {
		"level": level,
		"exp": exp,
		"exp_to_next": exp_to_next,
		"gold": gold,
		"kills": kills,
		"potions": potions,
		"max_health": max_health,
		"health": health,
		"max_stamina": max_stamina,
		"max_mana": max_mana,
		"base_attack_damage": base_attack_damage,
		"owned_weapons": owned_weapons,
		"equipped_weapon": equipped_weapon,
		"quest1_claimed": quest1_claimed,
		"quest2_claimed": quest2_claimed,
		"hinata_boss_defeated": hinata_boss_defeated,
		"orochi_defeated": orochi_defeated,
		"current_scene": current_scene,
		"spawn_side": spawn_side,
	}
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(data, "\t"))
	return true


func load_game() -> bool:
	if not has_save():
		return false
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = parsed as Dictionary
	level = int(d.get("level", 1))
	exp = int(d.get("exp", 0))
	exp_to_next = int(d.get("exp_to_next", 100))
	gold = int(d.get("gold", 40))
	kills = int(d.get("kills", 0))
	potions = int(d.get("potions", 2))
	max_health = float(d.get("max_health", 100.0))
	health = clampf(float(d.get("health", max_health)), 1.0, max_health)
	max_stamina = float(d.get("max_stamina", 100.0))
	stamina = max_stamina
	max_mana = float(d.get("max_mana", 100.0))
	mana = max_mana
	base_attack_damage = float(d.get("base_attack_damage", 22.0))

	owned_weapons.clear()
	var saved_weapons: Array = d.get("owned_weapons", ["dark_blade"])
	for w_item: Variant in saved_weapons:
		var wid: String = str(w_item)
		if WEAPONS.has(wid) and not owned_weapons.has(wid):
			owned_weapons.append(wid)
	if owned_weapons.is_empty():
		owned_weapons.append("dark_blade")

	var eq: String = str(d.get("equipped_weapon", "dark_blade"))
	equipped_weapon = eq if owned_weapons.has(eq) else owned_weapons[0]

	quest1_claimed = bool(d.get("quest1_claimed", false))
	quest2_claimed = bool(d.get("quest2_claimed", false))
	hinata_boss_defeated = bool(d.get("hinata_boss_defeated", false))
	orochi_defeated = bool(d.get("orochi_defeated", false))

	var saved_scene: String = str(d.get("current_scene", DEFAULT_MAP_SCENE))
	current_scene = saved_scene if ResourceLoader.exists(saved_scene) else DEFAULT_MAP_SCENE
	spawn_side = str(d.get("spawn_side", "left"))
	is_transitioning = false
	is_shop_open = false
	is_paused = false
	stats_changed.emit()
	return true


func reset_new_game() -> void:
	level = 1
	exp = 0
	exp_to_next = 100
	gold = 40
	kills = 0
	potions = 2
	max_health = 100.0
	health = 100.0
	max_stamina = 100.0
	stamina = 100.0
	max_mana = 100.0
	mana = 100.0
	base_attack_damage = 22.0
	owned_weapons = ["dark_blade"]
	equipped_weapon = "dark_blade"
	quest1_claimed = false
	quest2_claimed = false
	hinata_boss_defeated = false
	orochi_defeated = false
	current_scene = DEFAULT_MAP_SCENE
	spawn_side = "left"
	is_transitioning = false
	is_shop_open = false
	is_paused = false
	stats_changed.emit()
