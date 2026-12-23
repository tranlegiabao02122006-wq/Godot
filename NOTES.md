# DuAnGodot 2D RPG — Project Notes

## Specs
- **Engine**: Godot 4.7 (`GL Compatibility` renderer for PC/Web/Mobile), pixel art viewport `640x360` (window `1280x720`), Nearest filter (`default_texture_filter=0`).
- **Main scene**: `res://scenes/ui/main_menu.tscn` (loads/starts `res://scenes/world/main_map.tscn`)
- **Autoload**: `GameState` (`res://scripts/game_state.gd`)
- **Collision layers**: `1` = terrain/world, `2` = player, `4` = enemies/bosses.

## Maps (10 Maps across 3 Continents — 90×32px = 2880px wide, 1→10 edge chain + World Map `M`)
- **LD 1 (`map0`)**: `main_map.tscn` (1: Làng & Rừng Xanh, NPC Hinata, `MagicPortal` → Map 4), `autumn_map.tscn` (2: Rừng Mùa Thu, Boss `hinata`), `winter_map.tscn` (3: Đỉnh Tuyết, Boss `orochi`), `forbidden_realm.tscn` (4: Cấm Địa Tím, `b160–163`, Altar Boss `witch` [2 kills]).
- **LD 2 (`map1`)**: `map_5_meadow.tscn` (5: Thảo Nguyên Núi Đá, `b170–173`), `map_6_emerald.tscn` (6: Đồi Ngọc Bích, `b00–03-4`), `map_7_ruins.tscn` (7: Làng Cổ Dị Giới, `b180–183`, Altar Boss `witch` [2 kills]).
- **LD 3 (`map2`)**: `map_8_desert.tscn` (8: Sa Mạc Cát Vàng, `b00–03-2`, Altar Boss `robot` [20 Gold]), `map_9_frostpeak.tscn` (9: Đỉnh Băng Hắc Sơn, `b80–83-4`, snow), `map_10_citadel.tscn` (10: Thánh Địa Hoàng Kim, `b80–83-1`, Boss `orochi` + Altar Boss `knight` [30 Gold] → loops to Map 1).

## Key Files
- `res://scripts/game_state.gd` — Persistent RPG state (`level`, `exp`, `gold`, `kills`, `potions`, `health/stamina/mana`, `base_attack_damage`, `owned_weapons`, `equipped_weapon`, quest/boss flags, `current_scene`, `is_paused`), `WEAPONS` dict (11 weapons), signals (`stats_changed`, `leveled_up`, `transition_requested`, `boss_started/hp_changed/ended`, `shop_requested`), JSON Save/Load (`user://save.json` via `has_save/save_game/load_game/reset_new_game`, auto-saves on map change/level-up/buy/boss).
- `res://scripts/world_controller.gd` — Spawns player left/right, map banner, optional lake water & snowfall.
- `res://scripts/map_builder.gd` (`@tool`) — Builds `TileMapLayer` terrain (10 presets: `forest`, `autumn`, `winter`, `forbidden`, `meadow`, `emerald`, `ruins`, `desert`, `frostpeak`, `citadel`) from `res://resources/main_tileset.tres`.
- `res://scripts/map_portal.gd` (`require_interact` option for `[E]` portals), `animated_prop.gd`, `loot_drop.gd`, `floating_text.gd`, `weapon_projectile.gd`.
- `res://scenes/player/player.{tscn,gd}` — 6-layer Pack 2 hero, melee + weapon throw (25 Mana), dash (`Shift` tap/`L`/`C`, i-frames, 20 Stamina, afterimage), hit-stop, enhanced `SlashArc`, potion, coyote time, camera shake.
- `res://scenes/enemies/enemy.{tscn,gd}` — 4 types (`goblin`, `mushroom`, `skeleton`, `flying_eye`), AI `PATROL` (wall/ledge turnaround) / `CHASE` (obstacle & platform jump, 22px anti-jitter deadzone) / `ATTACK` / `HIT` / `DEAD`, mini HP bar, drops gold + 35% potion.
- `res://scenes/enemies/naruto_boss.{tscn,gd}` — Boss AI (`hinata`, `orochi`), melee dash + ranged throw + obstacle/platform jump + anti-jitter deadzone, unlocks weapon on defeat.
- `res://scenes/enemies/epic_boss.{tscn,gd}` — `Bosstohop` Boss AI with `!` warning telegraphs & distinct 3-skill pools (`witch`: 2-phase transform, chasing lightning, skull-smoke teleport + violet blast, poison/blood absorb; `robot`: Blue Shield + 2 Homing Missiles [3s/wall explode], horizontal Death Beam, sci-fi warp + missile; `knight`: dark wave, double dash slash, leap slam + <50% HP Crimson Rage).
- `res://scripts/homing_missile.gd`, `res://scripts/death_beam.gd` — Robot signature weapons (homing curve rocket with 3.0s/terrain/hit `epic_boom`, telegraphed horizontal energy beam).
- `res://scenes/world/boss_altar.{tscn,gd}` — `[E]` Summoning Altar (`witch`, `knight`, `robot`; checks map kills / optional gold cost, spawns Thunderstrike + Boss, resets for farming).
- `res://scripts/vfx_burst.gd` — One-shot spritesheet VFX (`thunder_strike`, `thunder_splash`, `fire_purple`, `fire_red`, `explosion`, plus 10 `hieuung` effects via `spawn_fx`).
- `res://scenes/npcs/hinata_npc.{tscn,gd}` — Village Shop & Quests NPC (`E`).
- `res://scenes/ui/hud.{tscn,gd}` — HP orb, stamina/mana, LV/ATK/EXP/gold, weapon slot, boss bar, Hinata shop/quest modal, World Map [`M`] (`map0/1/2` tabs + teleport waypoints), ESC pause menu (Resume/Save/Touch toggle/Menu/Quit), fade transitions.
- `res://scripts/touch_controls.gd` — Auto-shown cross-device `TouchScreenButton` overlay (mobile/tablet/Web touch; corner-anchored, multi-touch D-pad + skills + `BAN DO`/`MENU`).
- `res://scenes/ui/main_menu.{tscn,gd}` — Start screen (`TIEP TUC` / `CHOI MOI` / `THOAT`) using Normal BG layers.
- `res://assets/` — `tiles/`, `backgrounds/{autumn,winter}/`, `map2/{bg,worldmap}/`, `bosstohop/{witch,knight,robot,vfx}/`, `hieuung/`, `props/`, `animated/`, `character/`, `ui/`, `enemies/`, `naruto/{hinata,orochi,weapons}/`.

## Controls
- `A/D` or `←/→`: Move | `Shift` (hold): Run | `Shift` (tap) / `L` / `C`: Dash (20 Stamina, i-frames) | `Space/W/↑`: Jump
- `J` / Left-Click: Melee | `K` / Right-Click: Throw weapon (25 Mana)
- `Q`: Health Potion | `E`: Hinata Shop / Portal | `M`: World Map | `ESC`: Pause/Save Menu (or close UI)

## Gotchas
- Pack 2 player sprites natively face **LEFT** (`visuals.scale.x = -1.0` faces RIGHT).
- GDScript 4.7 strict `:=` fails on `Variant` values (e.g. from untyped `for` loops or dict lookups) — annotate explicit types like `var id: String = str(wid)`.
- When finishing a major feature, update this file briefly.
