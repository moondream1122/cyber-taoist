extends Node2D
## 主場景（Phase 4）：關卡導演。
##
## 職責：
##   1. 建立 `DungeonGenerator`（掛在 Main/Arena 底下）並生成第 1 層。
##   2. 相機跟隨玩家並限制在地牢範圍內。
##   3. 換層流程：踏入傳送門 → 暫停 → 三選一天賦 → 套用 → 生成下一層。
##   4. 死亡流程：陽壽歸零 → 暫停 → 結算畫面 → 按 R 乾淨重開。
##   5. 除錯快捷鍵：F1 清空當前房間、F2 直接跳下一層。
##
## 所有視覺仍由程式生成，不引用任何外部圖檔。

const HUD_SCENE: PackedScene = preload("res://scenes/ui/CyberHud.tscn")
const PAUSE_SCENE: PackedScene = preload("res://scenes/ui/PauseMenu.tscn")
const TITLE_SCENE: String = "res://scenes/ui/TitleScreen.tscn"
const LOBBY_SCENE: String = "res://scenes/Lobby.tscn"
const COLOR_CLEAR: Color = Color("#07060C")
const CAMERA_SMOOTHING: float = 9.0

@onready var arena: Node2D = $Arena
@onready var world_environment: WorldEnvironment = $WorldEnvironment
@onready var camera: Camera2D = $Camera2D
@onready var player: Player = $Player

var dungeon: DungeonGenerator
var _hud: CyberHud
var _perk_panel: PerkCardPanel
var _game_over: GameOverPanel
var _pause_menu: PauseMenu
var _transitioning: bool = false
## Phase 11：煉器模式開局原型三選一與層間煉器爐。
var _artifact_panel: ArtifactStarterPanel
var _forge_panel: ForgePanel
var _awaiting_starter: bool = false
var _forge_recycle_count: int = 0
var _forge_recycle_coins: int = 0
## 換層後的保護窗：避免關卡重生瞬間殘留的重疊立刻再次觸發傳送門。
var _portal_guard_left: float = 0.0
const PORTAL_GUARD_SECONDS: float = 0.25

func _ready() -> void:
	# Phase 7.1：未經大廳出征就直接進到地牢（例如編輯器仍快取舊 main_scene）→ 轉回大廳。
	if not GameManager.run_active:
		get_tree().change_scene_to_file.call_deferred(LOBBY_SCENE)
		return
	SettingsManager.ensure_loaded()
	RenderingServer.set_default_clear_color(COLOR_CLEAR)
	_setup_environment()
	_setup_camera()
	_build_level()
	_build_ui()
	_connect_signals()
	# Phase 7.1：由大廳傳送陣進入時 `run_active` 已是 true（保留第 1 層）；
	# 直接 F5 開 Main 時則自動開一局。
	if not GameManager.run_active:
		GameManager.start_run()
	player.call("reset_for_run")
	_start_floor()

func _process(delta: float) -> void:
	if _portal_guard_left > 0.0:
		_portal_guard_left = maxf(_portal_guard_left - delta, 0.0)
	if _transitioning or player == null:
		return
	camera.global_position = player.global_position

func _unhandled_input(_event: InputEvent) -> void:
	if dungeon == null:
		return
	if Input.is_action_just_pressed("debug_clear_room"):
		dungeon.debug_force_clear()
	if Input.is_action_just_pressed("debug_next_floor") and not _transitioning:
		_request_floor_transition()
	if Input.is_action_just_pressed("debug_boss_floor"):
		_debug_jump_to_boss()

# ---------------------------------------------------------------------------
# 建立
# ---------------------------------------------------------------------------
func _setup_environment() -> void:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = COLOR_CLEAR
	# Phase 10：霓虹輝光受系統設定控制（關閉可提升低階顯卡效能）。
	env.glow_enabled = SettingsManager.get_glow_enabled()
	env.glow_intensity = 0.55
	env.glow_strength = 1.0
	# AGENTS.md §1：原生 1080p 下 Bloom 需 <= 0.05，避免整片畫面發糊。
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	world_environment.environment = env

func _setup_camera() -> void:
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = CAMERA_SMOOTHING

func _build_level() -> void:
	dungeon = DungeonGenerator.new()
	dungeon.name = "Level"
	arena.add_child(dungeon)

func _build_ui() -> void:
	_hud = HUD_SCENE.instantiate() as CyberHud
	add_child(_hud)

	_perk_panel = PerkCardPanel.new()
	_perk_panel.name = "PerkCardPanel"
	_perk_panel.layer = 20
	add_child(_perk_panel)

	_game_over = GameOverPanel.new()
	_game_over.name = "GameOverPanel"
	_game_over.layer = 21
	add_child(_game_over)

	_pause_menu = PAUSE_SCENE.instantiate() as PauseMenu
	_pause_menu.name = "PauseMenu"
	add_child(_pause_menu)

	# Phase 11：煉器模式專用面板（原型三選一＋太上煉器爐）。
	_artifact_panel = ArtifactStarterPanel.new()
	_artifact_panel.name = "ArtifactStarterPanel"
	add_child(_artifact_panel)

	_forge_panel = ForgePanel.new()
	_forge_panel.name = "ForgePanel"
	add_child(_forge_panel)

func _connect_signals() -> void:
	dungeon.exit_reached.connect(_on_exit_reached)
	_perk_panel.perk_chosen.connect(_on_perk_chosen)
	_game_over.restart_requested.connect(_on_restart_requested)
	_game_over.title_requested.connect(_on_title_requested)
	_pause_menu.restart_requested.connect(_on_restart_requested)
	_pause_menu.title_requested.connect(_on_title_requested)
	_artifact_panel.archetype_chosen.connect(_on_archetype_chosen)
	_forge_panel.forge_completed.connect(_on_forge_completed)
	EventBus.player_died.connect(_on_player_died)
	EventBus.room_entered.connect(_on_room_entered)
	EventBus.room_cleared.connect(_on_room_cleared)
	EventBus.settings_changed.connect(_on_settings_changed)

## Phase 10：系統設定變更（霓虹輝光開關）即時同步到目前場景的 WorldEnvironment。
func _on_settings_changed() -> void:
	if world_environment == null or world_environment.environment == null:
		return
	world_environment.environment.glow_enabled = SettingsManager.get_glow_enabled()

# ---------------------------------------------------------------------------
# 層數
# ---------------------------------------------------------------------------
func _start_floor() -> void:
	_transitioning = false
	if player != null and player.has_method("clear_talisman_array"):
		player.call("clear_talisman_array")
	var theme: Dictionary = WorldTheme.for_floor(GameManager.current_floor, GameManager.is_artifact_mode())
	var void_raw: Variant = theme.get("void_color", COLOR_CLEAR)
	var clear_color: Color = void_raw as Color if void_raw is Color else COLOR_CLEAR
	RenderingServer.set_default_clear_color(clear_color)
	if world_environment != null and world_environment.environment != null:
		world_environment.environment.background_color = clear_color
	dungeon.generate(GameManager.current_floor)

	var start: Vector2 = dungeon.start_pos()
	player.global_position = start
	player.velocity = Vector2.ZERO
	player.set_physics_process(true)

	camera.global_position = start
	camera.reset_smoothing()
	_apply_camera_limits()
	_portal_guard_left = PORTAL_GUARD_SECONDS
	# Phase 11：煉器模式第 1 層先做「法器原型三選一」。
	_maybe_open_artifact_starter()
	# 全模式大關進場、守門 Boss 與終局橫幅。
	_maybe_flash_world_banner(theme)

func _apply_camera_limits() -> void:
	var bounds: Rect2 = dungeon.dungeon_bounds()
	camera.limit_left = int(bounds.position.x)
	camera.limit_top = int(bounds.position.y)
	camera.limit_right = int(bounds.position.x + bounds.size.x)
	camera.limit_bottom = int(bounds.position.y + bounds.size.y)

## 全模式大關進場、守門 Boss 與終局橫幅：
## 使用 `call_deferred` 延後於 `CyberHud._on_floor_changed`，避免被預設樓層提示覆蓋。
func _maybe_flash_world_banner(theme: Dictionary = {}) -> void:
	if _hud == null:
		return
	var floor_num: int = GameManager.current_floor
	var artifact_mode: bool = GameManager.is_artifact_mode()
	var active_theme: Dictionary = theme if not theme.is_empty() else WorldTheme.for_floor(floor_num, artifact_mode)
	var message: String = ""
	if WorldTheme.is_final_floor(floor_num, artifact_mode):
		message = "終局・太古天庭 ▸ 天道核心超頻 · 決戰飛升！"
	elif WorldTheme.is_world_start_floor(floor_num, artifact_mode):
		var world_num: int = WorldTheme.world_number_for_floor(floor_num, artifact_mode)
		var cycle_num: int = WorldTheme.cycle_for_floor(floor_num)
		var world_name: String = String(active_theme.get("name", ""))
		var subtitle: String = String(active_theme.get("subtitle", ""))
		if cycle_num >= 2:
			message = "【輪迴 %d・大關 %d】%s ▸ %s" % [cycle_num, world_num, world_name, subtitle]
		else:
			message = "【大關 %d】%s ▸ %s" % [world_num, world_name, subtitle]
	elif WorldTheme.is_boss_floor(floor_num, artifact_mode):
		var world_name: String = String(active_theme.get("name", ""))
		var variant_raw: Variant = active_theme.get("boss_variant", {})
		var variant: Dictionary = variant_raw as Dictionary if variant_raw is Dictionary else {}
		var boss_name: String = String(variant.get("boss_name", MechanicalJudge.BOSS_NAME))
		message = "%s ▸ 守門強敵「%s」鎮守此層" % [world_name, boss_name]
	if not message.is_empty():
		_hud.call_deferred("flash_message", message)

func _request_floor_transition() -> void:
	if _transitioning:
		return
	if _awaiting_starter:
		return
	_transitioning = true
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	get_tree().paused = true
	# Phase 11：煉器模式走「回收 → 起卦／天賦 → 太上煉器爐 → 下一層」；
	# Phase 11.5：7 層征途——第 7 層（終局）踏門即觸發金色飛升結算，不再進入第 8 層。
	if GameManager.is_artifact_mode():
		if GameManager.current_floor >= DungeonGenerator.FINAL_FLOOR:
			_show_victory()
			return
		_begin_artifact_transition()
		return
	_perk_panel.show_choices(PerkLibrary.pick_three(player.perk_stacks), player.perk_stacks)

## Phase 11.5：煉器模式第 7 層（終局）通關 → 金色「太古飛升」結算。
func _show_victory() -> void:
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	get_tree().paused = true
	var parts: Array = []
	var raw_parts: Variant = player.get("artifact_parts")
	if raw_parts is Array:
		parts = raw_parts as Array
	var divine_name: String = ""
	var raw_skill: Variant = player.get("divine_skill")
	if raw_skill is Dictionary:
		divine_name = String((raw_skill as Dictionary).get("name", ""))
	_game_over.open_victory(GameManager.current_floor, GameManager.kills,
		GameManager.artifact_archetype, parts, divine_name)
	AudioManager.play_sfx("hexagram", 0.9, -2.0)

# ---------------------------------------------------------------------------
# Phase 11：煉器模式流程（原型三選一、回收、起卦、煉器爐）
# ---------------------------------------------------------------------------
func _maybe_open_artifact_starter() -> void:
	if not GameManager.is_artifact_mode():
		return
	if not GameManager.artifact_archetype.is_empty():
		return
	if GameManager.current_floor != 1:
		# 除錯跳層等非第 1 層情境：直接套用預設原型，確保身上有可用法器。
		GameManager.set_artifact_archetype(ArtifactAssembler.ARCHETYPE_SWORD)
		player.call("setup_artifact_run", GameManager.artifact_archetype)
		return
	_awaiting_starter = true
	get_tree().paused = true
	player.set_physics_process(false)
	_artifact_panel.open()

func _on_archetype_chosen(archetype: String) -> void:
	if not _awaiting_starter:
		return
	GameManager.set_artifact_archetype(archetype)
	player.call("setup_artifact_run", archetype)
	_artifact_panel.close()
	_awaiting_starter = false
	get_tree().paused = false
	player.set_physics_process(true)
	var labels: Dictionary = {
		ArtifactAssembler.ARCHETYPE_SWORD: "雷擊飛劍",
		ArtifactAssembler.ARCHETYPE_GUN: "鎮煞符槍",
		ArtifactAssembler.ARCHETYPE_BAGUA: "八卦算器",
	}
	_hud.flash_message("法器原型 ▸ %s · 三才本源" % String(labels.get(archetype, "太古法器")))

## 掃描並回收本層殘餘的法器部件掉落物（排除待刪節點）。
func _collect_artifact_pickups() -> Dictionary:
	var count: int = 0
	var coins: int = 0
	for node: Node in get_tree().get_nodes_in_group("artifact_pickups"):
		var pickup: Node2D = node as Node2D
		if pickup == null or not is_instance_valid(pickup):
			continue
		if pickup.is_queued_for_deletion():
			continue
		var part: ArtifactPartData = pickup.get("part") as ArtifactPartData
		if part != null:
			coins += part.recycle_value()
		count += 1
		pickup.queue_free()
	return {"count": count, "coins": coins}

## 煉器模式過關：回收 → 起卦（可選；卦象取滿改抽普通天賦）→ 煉器爐。
## Phase 11.5：
##   - 第 6 層→第 7 層（終局前備戰）重鑄次數提升為 `ForgePanel.FINAL_REFORGE_COUNT`（8 次）；
##     其餘樓層維持 `ForgePanel.REFORGE_PER_FLOOR`（6 次）。
##   - 5 卦全數取滿後（例如第 6 層過關），改以普通道術天賦三選一接續成長曲線；
##     僅當普通天賦池亦為空時才直進煉器爐。
func _begin_artifact_transition() -> void:
	var recycled: Dictionary = _collect_artifact_pickups()
	_forge_recycle_count = int(recycled.get("count", 0))
	_forge_recycle_coins = int(recycled.get("coins", 0))
	if _forge_recycle_coins > 0:
		player.add_currency(_forge_recycle_coins)
	var reforge_count: int = ForgePanel.REFORGE_PER_FLOOR
	if GameManager.current_floor == DungeonGenerator.FINAL_FLOOR - 1:
		reforge_count = ForgePanel.FINAL_REFORGE_COUNT
	player.set("forge_reforges_left", reforge_count)
	var hexes: Array[PerkData] = PerkLibrary.pick_three_hexagrams(player.perk_stacks)
	if not hexes.is_empty():
		_perk_panel.show_choices(hexes, player.perk_stacks)
		return
	var perks: Array[PerkData] = PerkLibrary.pick_three(player.perk_stacks)
	if not perks.is_empty():
		_perk_panel.show_choices(perks, player.perk_stacks)
		return
	_open_forge_panel()

func _open_forge_panel() -> void:
	_forge_panel.open(player, _forge_recycle_count, _forge_recycle_coins)

func _on_forge_completed() -> void:
	_forge_panel.close()
	GameManager.advance_floor()
	get_tree().paused = false
	_start_floor()

# ---------------------------------------------------------------------------
# 訊號
# ---------------------------------------------------------------------------
func _on_exit_reached() -> void:
	if _portal_guard_left > 0.0:
		return
	_request_floor_transition()

func _on_perk_chosen(data: PerkData) -> void:
	player.call("apply_perk", data)
	# Phase 11：煉器模式的起卦後接著開「太上煉器爐」，完成才進下一層。
	if GameManager.is_artifact_mode():
		_open_forge_panel()
		return
	GameManager.advance_floor()
	get_tree().paused = false
	_start_floor()

func _on_player_died() -> void:
	if _transitioning:
		return
	_transitioning = true
	get_tree().paused = true
	_game_over.open(GameManager.current_floor, GameManager.kills)

func _on_restart_requested() -> void:
	_return_to_lobby()

func _on_title_requested() -> void:
	_return_to_title()

## Phase 7.1：清空單局（層數／擊殺／天賦）並回到備戰道觀大廳。
func _return_to_lobby() -> void:
	_leave_run_to_scene(LOBBY_SCENE)

## 清空單局並回到主選單標題畫面（`TitleScreen.tscn`）。
func _return_to_title() -> void:
	_leave_run_to_scene(TITLE_SCENE)

## 共用離場清理：解除暫停、關閉所有彈出面板、清空單局並切換場景。
func _leave_run_to_scene(scene_path: String) -> void:
	get_tree().paused = false
	_game_over.close()
	_perk_panel.close()
	if _artifact_panel != null:
		_artifact_panel.close()
	if _forge_panel != null:
		_forge_panel.close()
	_awaiting_starter = false
	if _pause_menu != null:
		_pause_menu.close()
	GameManager.leave_run()
	player.call("reset_for_run")
	AudioManager.play_sfx("buy", 0.9, -4.0)
	get_tree().change_scene_to_file(scene_path)

## F3 除錯：
## - 煉器模式：依序巡檢四大關守門 Boss（3 → 6 → 9 → 12）與終局（13），保留法器與部件。
## - 常規模式：跳至下一個 3 的倍數層（3 → 6 → 9 → 12 → 15...）並傳送至 Boss 房中央。
func _debug_jump_to_boss() -> void:
	get_tree().paused = false
	_perk_panel.close()
	_game_over.close()
	if _artifact_panel != null:
		_artifact_panel.close()
	if _forge_panel != null:
		_forge_panel.close()
	_awaiting_starter = false
	if _pause_menu != null:
		_pause_menu.close()

	var current: int = GameManager.current_floor
	var artifact_mode: bool = GameManager.is_artifact_mode()
	var target: int = current
	if artifact_mode:
		if current < 3:
			target = 3
		elif current < 6:
			target = 6
		elif current < 9:
			target = 9
		elif current < 12:
			target = 12
		else:
			target = DungeonGenerator.FINAL_FLOOR
	else:
		target = (floori(float(current) / 3.0) + 1) * 3

	GameManager.set_floor(target)
	if not artifact_mode:
		player.call("reset_for_run")
	_start_floor()

	if artifact_mode and WorldTheme.is_final_floor(target, true):
		player.global_position = dungeon.start_position
		camera.global_position = player.global_position
		camera.reset_smoothing()
		return

	var boss_rooms: Array[DungeonRoom] = dungeon.rooms_of_kind(DungeonRoom.Kind.BOSS)
	if boss_rooms.is_empty():
		return
	player.global_position = boss_rooms[0].center()
	camera.global_position = player.global_position
	camera.reset_smoothing()

## 依房間索引取回房間資料（找不到時回傳 null）。
## `DungeonGenerator.rooms[i].index == i`，換層時整份重建，因此索引只在同一層內有效。
func _room_by_index(room_index: int) -> DungeonRoom:
	if dungeon == null:
		return null
	for room: DungeonRoom in dungeon.rooms:
		if room.index == room_index:
			return room
	return null

func _on_room_entered(room_index: int, room_kind: String) -> void:
	var room: DungeonRoom = _room_by_index(room_index)
	match room_kind:
		"COMBAT":
			# 已通關的戰鬥房再次進入時不再提示「電子柵欄封鎖」。
			# 注意：`room.active` 在首次進入時仍為 false（`room_entered` 先於
			# `_start_encounter` 發出），因此只能依 `room.cleared` 判斷。
			if room != null and room.cleared:
				return
			_hud.flash_message("戰鬥房 ▸ 電子柵欄封鎖")
		"TREASURE":
			_hud.flash_message("寶箱房 ▸ 按 E 開啟寶箱")
		"SHOP":
			_hud.flash_message("賽博黑市 ▸ 按 E 購買")

func _on_room_cleared(_room_index: int) -> void:
	_hud.flash_message("妖魔已淨化 ▸ 房門開啟")
