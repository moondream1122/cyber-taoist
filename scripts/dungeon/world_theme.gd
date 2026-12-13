class_name WorldTheme
extends RefCounted
## 四大主題大關（World 1–4）＋ 煉器模式第 13 層「太古天庭」終局的唯一資料真相來源。
##
## 供地牢生成、主流程、HUD、結算畫面、敵人詞綴與 Boss 變體統一查表：
## - 大關 1（F1–3）：壹・霓虹城隍（neon_chenghuang）
## - 大關 2（F4–6）：貳・赤霄煉爐（crimson_forge）
## - 大關 3（F7–9）：參・九幽機房（nether_server）
## - 大關 4（F10–12）：肆・太虛天網（astral_net）
## - 終局（煉器 F13+）：終・太古天庭（primordial_core）

const FLOORS_PER_WORLD: int = 3
const TOTAL_WORLDS: int = 4
const ARTIFACT_FINAL_FLOOR: int = 13

static var _themes_cache: Array[Dictionary] = []


static func _themes() -> Array[Dictionary]:
	if not _themes_cache.is_empty():
		return _themes_cache
	_themes_cache = [
		{
			"id": "neon_chenghuang",
			"world_number": 1,
			"name": "壹・霓虹城隍",
			"short_name": "霓虹城隍",
			"subtitle": "霓虹陰司 · 城隍數據結界",
			"is_final": false,
			"void_color": Color("#07060C"),
			"floor_color": Color("#0D0B14"),
			"grid_color": Color("#161327"),
			"wall_color": Color("#1E243B"),
			"accent_color": Color("#00F0FF"),
			"door_open_color": Color("#00F0FF"),
			"pillar_body": Color("#1E243B"),
			"pillar_edge": Color("#00F0FF"),
			"pillar_tint": Color.WHITE,
			"portal_ring": Color("#B44BFF"),
			"portal_core": Color("#00F0FF"),
			"portal_tint": Color.WHITE,
			"tileset_path": "res://assets/sprites/tilesets/dungeon_tileset.png",
			"tile_tint": Color.WHITE,
			"extra_pillars": 0,
			"extra_barrels": 0,
			"enemy_weights": {
				"zombie": 0.40,
				"doll": 0.35,
				"wraith": 0.25,
			},
			"enemy_mods": {
				"hp_mult": 1.0,
				"speed_mult": 1.0,
				"bullet_speed_mult": 1.0,
				"extra_bullets": 0,
				"coin_bonus": 0,
				"sprite_tint": Color.WHITE,
			},
			"boss_variant": {
				"boss_name": "城隍機判・崔珏",
				"color_gold": Color("#D4AF37"),
				"color_red": Color("#FF0033"),
				"color_dark": Color("#2A1608"),
				"sprite_tint": Color.WHITE,
				"spin_rounds": 2,
				"spin_per_round": 12,
				"spin_step_deg": 17.0,
				"spin_speed": 260.0,
				"attack_interval": 1.6,
				"laser_warn_time": 1.0,
			},
			"boss_min_rarity": 3,
		},
		{
			"id": "crimson_forge",
			"world_number": 2,
			"name": "貳・赤霄煉爐",
			"short_name": "赤霄煉爐",
			"subtitle": "熔岩過載 · 高爆電池連鎖",
			"is_final": false,
			"void_color": Color("#120608"),
			"floor_color": Color("#1A0C10"),
			"grid_color": Color("#2E1418"),
			"wall_color": Color("#38181D"),
			"accent_color": Color("#FF5A1F"),
			"door_open_color": Color("#FF7A2F"),
			"pillar_body": Color("#3A1A1E"),
			"pillar_edge": Color("#FF5A1F"),
			"pillar_tint": Color(1.15, 0.72, 0.62),
			"portal_ring": Color("#FF5A1F"),
			"portal_core": Color("#FFE600"),
			"portal_tint": Color(1.15, 0.72, 0.55),
			"tileset_path": "res://assets/sprites/tilesets/dungeon_tileset_forge.png",
			"tile_tint": Color.WHITE,
			"extra_pillars": 0,
			"extra_barrels": 1,
			"enemy_weights": {
				"zombie": 0.45,
				"doll": 0.35,
				"wraith": 0.20,
			},
			"enemy_mods": {
				"hp_mult": 1.04,
				"speed_mult": 1.08,
				"bullet_speed_mult": 1.06,
				"extra_bullets": 0,
				"coin_bonus": 0,
				"sprite_tint": Color(1.15, 0.80, 0.72),
			},
			"boss_variant": {
				"boss_name": "赤霄爐主・炎煞判官",
				"color_gold": Color("#FF7A2F"),
				"color_red": Color("#FFE600"),
				"color_dark": Color("#32100A"),
				"sprite_tint": Color(1.22, 0.72, 0.58),
				"spin_rounds": 2,
				"spin_per_round": 14,
				"spin_step_deg": 19.0,
				"spin_speed": 285.0,
				"attack_interval": 1.48,
				"laser_warn_time": 0.95,
			},
			"boss_min_rarity": 4,
		},
		{
			"id": "nether_server",
			"world_number": 3,
			"name": "參・九幽機房",
			"short_name": "九幽機房",
			"subtitle": "陰冥彈幕矩陣 · 掩體轉彈試煉",
			"is_final": false,
			"void_color": Color("#050E0C"),
			"floor_color": Color("#091815"),
			"grid_color": Color("#122B25"),
			"wall_color": Color("#13302B"),
			"accent_color": Color("#2EF2B2"),
			"door_open_color": Color("#2EF2B2"),
			"pillar_body": Color("#14332D"),
			"pillar_edge": Color("#2EF2B2"),
			"pillar_tint": Color(0.72, 1.15, 0.96),
			"portal_ring": Color("#2EF2B2"),
			"portal_core": Color("#B44BFF"),
			"portal_tint": Color(0.68, 1.15, 0.96),
			"tileset_path": "res://assets/sprites/tilesets/dungeon_tileset_nether.png",
			"tile_tint": Color.WHITE,
			"extra_pillars": 1,
			"extra_barrels": 0,
			"enemy_weights": {
				"zombie": 0.20,
				"doll": 0.45,
				"wraith": 0.35,
			},
			"enemy_mods": {
				"hp_mult": 1.06,
				"speed_mult": 1.02,
				"bullet_speed_mult": 1.04,
				"extra_bullets": 2,
				"coin_bonus": 0,
				"sprite_tint": Color(0.76, 1.12, 0.96),
			},
			"boss_variant": {
				"boss_name": "九幽總控・幽冥判官",
				"color_gold": Color("#2EF2B2"),
				"color_red": Color("#B44BFF"),
				"color_dark": Color("#0B241E"),
				"sprite_tint": Color(0.72, 1.18, 0.95),
				"spin_rounds": 3,
				"spin_per_round": 12,
				"spin_step_deg": 15.0,
				"spin_speed": 255.0,
				"attack_interval": 1.45,
				"laser_warn_time": 0.92,
			},
			"boss_min_rarity": 5,
		},
		{
			"id": "astral_net",
			"world_number": 4,
			"name": "肆・太虛天網",
			"short_name": "太虛天網",
			"subtitle": "星淵紫禁 · 天道精英審判",
			"is_final": false,
			"void_color": Color("#090616"),
			"floor_color": Color("#110B24"),
			"grid_color": Color("#231845"),
			"wall_color": Color("#261A4A"),
			"accent_color": Color("#D67BFF"),
			"door_open_color": Color("#FFD700"),
			"pillar_body": Color("#2A1D52"),
			"pillar_edge": Color("#FFD700"),
			"pillar_tint": Color(1.06, 0.84, 1.22),
			"portal_ring": Color("#D67BFF"),
			"portal_core": Color("#FFD700"),
			"portal_tint": Color(1.08, 0.86, 1.22),
			"tileset_path": "res://assets/sprites/tilesets/dungeon_tileset_astral.png",
			"tile_tint": Color.WHITE,
			"extra_pillars": 1,
			"extra_barrels": 1,
			"enemy_weights": {
				"zombie": 0.30,
				"doll": 0.35,
				"wraith": 0.35,
			},
			"enemy_mods": {
				"hp_mult": 1.12,
				"speed_mult": 1.06,
				"bullet_speed_mult": 1.10,
				"extra_bullets": 1,
				"coin_bonus": 1,
				"sprite_tint": Color(1.08, 0.88, 1.18),
			},
			"boss_variant": {
				"boss_name": "太虛審判・天網判官",
				"color_gold": Color("#FFD700"),
				"color_red": Color("#D67BFF"),
				"color_dark": Color("#1E1038"),
				"sprite_tint": Color(1.12, 0.86, 1.22),
				"spin_rounds": 3,
				"spin_per_round": 14,
				"spin_step_deg": 14.0,
				"spin_speed": 280.0,
				"attack_interval": 1.35,
				"laser_warn_time": 0.86,
			},
			"boss_min_rarity": 5,
		},
		{
			"id": "primordial_core",
			"world_number": 5,
			"name": "終・太古天庭",
			"short_name": "太古天庭",
			"subtitle": "太古飛升終戰 · 天道核心超頻",
			"is_final": true,
			"void_color": Color("#0E0A06"),
			"floor_color": Color("#18120B"),
			"grid_color": Color("#332614"),
			"wall_color": Color("#3B2D18"),
			"accent_color": Color("#FFD700"),
			"door_open_color": Color("#FFD700"),
			"pillar_body": Color("#3B2D18"),
			"pillar_edge": Color("#FFD700"),
			"pillar_tint": Color(1.22, 1.06, 0.68),
			"portal_ring": Color("#FFD700"),
			"portal_core": Color("#FFF4B8"),
			"portal_tint": Color(1.20, 1.08, 0.72),
			"tileset_path": "res://assets/sprites/tilesets/dungeon_tileset_astral.png",
			"tile_tint": Color(1.18, 1.02, 0.72),
			"extra_pillars": 0,
			"extra_barrels": 0,
			"enemy_weights": {
				"zombie": 0.34,
				"doll": 0.33,
				"wraith": 0.33,
			},
			"enemy_mods": {
				"hp_mult": 1.0,
				"speed_mult": 1.0,
				"bullet_speed_mult": 1.0,
				"extra_bullets": 0,
				"coin_bonus": 0,
				"sprite_tint": Color.WHITE,
			},
			"boss_variant": {
				"boss_name": "超頻天道・太古判官",
				"color_gold": Color("#FFD700"),
				"color_red": Color("#FFF4B8"),
				"color_dark": Color("#2E210C"),
				"sprite_tint": Color(1.22, 1.06, 0.68),
				"spin_rounds": 3,
				"spin_per_round": 14,
				"spin_step_deg": 14.0,
				"spin_speed": 280.0,
				"attack_interval": 1.35,
				"laser_warn_time": 0.86,
			},
			"boss_min_rarity": 5,
		},
	]
	return _themes_cache


static func is_final_floor(floor_number: int, artifact_mode: bool) -> bool:
	return artifact_mode and floor_number >= ARTIFACT_FINAL_FLOOR


static func world_index_for_floor(floor_number: int, artifact_mode: bool) -> int:
	if is_final_floor(floor_number, artifact_mode):
		return 4
	var clamped: int = maxi(floor_number, 1)
	return floori(float(clamped - 1) / float(FLOORS_PER_WORLD)) % TOTAL_WORLDS


static func world_number_for_floor(floor_number: int, artifact_mode: bool) -> int:
	return world_index_for_floor(floor_number, artifact_mode) + 1


static func stage_in_world(floor_number: int) -> int:
	var clamped: int = maxi(floor_number, 1)
	return ((clamped - 1) % FLOORS_PER_WORLD) + 1


static func cycle_for_floor(floor_number: int) -> int:
	var clamped: int = maxi(floor_number, 1)
	var floors_per_cycle: int = TOTAL_WORLDS * FLOORS_PER_WORLD
	return 1 + floori(float(clamped - 1) / float(floors_per_cycle))


static func is_boss_floor(floor_number: int, artifact_mode: bool) -> bool:
	if is_final_floor(floor_number, artifact_mode):
		return true
	return maxi(floor_number, 1) % FLOORS_PER_WORLD == 0


static func is_world_start_floor(floor_number: int, artifact_mode: bool) -> bool:
	if is_final_floor(floor_number, artifact_mode):
		return true
	return stage_in_world(floor_number) == 1


static func for_floor(floor_number: int, artifact_mode: bool = false) -> Dictionary:
	var index: int = world_index_for_floor(floor_number, artifact_mode)
	var themes: Array[Dictionary] = _themes()
	return themes[clampi(index, 0, themes.size() - 1)]


static func format_stage_code(floor_number: int, artifact_mode: bool = false) -> String:
	if is_final_floor(floor_number, artifact_mode):
		return "終局"
	var world_num: int = world_number_for_floor(floor_number, artifact_mode)
	var stage_num: int = stage_in_world(floor_number)
	var cycle_num: int = cycle_for_floor(floor_number)
	if not artifact_mode and cycle_num >= 2:
		return "R%d·%d-%d" % [cycle_num, world_num, stage_num]
	return "%d-%d" % [world_num, stage_num]


static func format_full_title(floor_number: int, artifact_mode: bool = false) -> String:
	var theme: Dictionary = for_floor(floor_number, artifact_mode)
	var theme_name: String = str(theme.get("name", ""))
	if is_final_floor(floor_number, artifact_mode):
		return theme_name
	return "%s %s" % [theme_name, format_stage_code(floor_number, artifact_mode)]
