extends Node2D
## 備戰道觀大廳（Phase 7.1）— 遊戲入口場景（F5 起始）。
##
## 內容全部程式生成（無任何圖檔）：
##   - 2600 x 1400 賽博道觀基地：深色地板＋格線、四面霓虹牆（`Layer 1`）。
##   - 中央巨型賽博八卦陣（緩慢旋轉的青金雙色環＋八根卦象刻度）。
##   - 三清道脈傳承台 x3（`Layer 6`）：靠近顯示資訊卡，按 `E` 切換職業。
##   - 賽博練功木樁 x2（`"enemies"` 群組，自動回血的靶樁）。
##   - 深淵地牢傳送陣（正上方，按 `E` 進入第 1 層）。
##   - 極簡大廳 HUD：職業名稱／三維數值／主動技冷卻／操作提示。
##   - 戰術暫停選單（`Esc` 開關）：大廳版面提供「繼續備戰／返回標題畫面」。

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/Player.tscn")
const PAUSE_SCENE: PackedScene = preload("res://scenes/ui/PauseMenu.tscn")
const TITLE_SCENE: String = "res://scenes/ui/TitleScreen.tscn"

const ROOM_SIZE: Vector2 = Vector2(2600.0, 1400.0)
const WALL_THICKNESS: float = 64.0
const GRID_STEP: int = 128

const COLOR_FLOOR: Color = Color("#0D0B14")
const COLOR_GRID: Color = Color("#161327")
const COLOR_WALL: Color = Color("#1E243B")
const COLOR_EDGE: Color = Color("#00F0FF")
const COLOR_GOLD: Color = Color("#FFD700")

const PLAYER_SPAWN: Vector2 = Vector2(1300.0, 1080.0)
const PORTAL_POS: Vector2 = Vector2(1300.0, 300.0)
## Phase 11：出征模式切換台（與三座傳承台、木樁、傳送陣保持淨空距離）。
const MODE_STAND_POS: Vector2 = Vector2(1700.0, 1180.0)
## 新手入道教學碑（與出征模式切換台左右對稱，避開傳承台卡片區、出生點與木樁射線）。
const TUTORIAL_STAND_POS: Vector2 = Vector2(900.0, 1180.0)
const STAND_POSITIONS: Array[Vector2] = [
	Vector2(430.0, 560.0),
	Vector2(430.0, 760.0),
	Vector2(430.0, 960.0),
]
const DUMMY_POSITIONS: Array[Vector2] = [
	Vector2(2040.0, 620.0),
	Vector2(2040.0, 840.0),
]

var player: Player
var camera: Camera2D
var _stands: Array[ClassStand] = []
var _dummies: Array[TrainingDummy] = []
var _portal: LobbyPortal = null
var _mode_stand: ModeStand = null
var _tutorial_stand: TutorialStand = null
var _tutorial: LobbyTutorial = null
var _mode_badge: Panel = null
var _pause_menu: PauseMenu = null
var _leaving: bool = false
var _floor_art_shown: bool = false

var _hud: CanvasLayer
var _portrait_frame: Control = null
var _portrait_tex: TextureRect = null
var _portrait_fallback: Control = null
var _portrait_class_id: String = ""
var _class_label: Label
var _hp_pill: Panel
var _shield_pill: Panel
var _mp_pill: Panel
var _speed_pill: Panel
var _skill_label: Label
var _skill_bar: Dictionary = {}
var _tip_panel: Control
var _tip_label: Label
var _bagua: Node2D

@onready var world_environment: WorldEnvironment = $WorldEnvironment

func _ready() -> void:
	SettingsManager.ensure_loaded()
	RenderingServer.set_default_clear_color(COLOR_FLOOR)
	_setup_environment()
	_build_tile_layer()
	_build_arena()
	_build_bagua()
	_build_stands()
	_build_dummies()
	_build_portal()
	_build_mode_stand()
	_build_tutorial_stand()
	_spawn_player()
	_build_camera()
	_build_hud()
	_build_pause_menu()
	_build_tutorial()
	_refresh_stand_states()
	EventBus.character_changed.connect(_on_character_changed)
	EventBus.settings_changed.connect(_on_settings_changed)
	EventBus.game_mode_changed.connect(_on_game_mode_changed)
	# 從地牢返回時不延續單局狀態。
	GameManager.leave_run()
	queue_redraw()
	call_deferred("_maybe_start_tutorial")

func _process(delta: float) -> void:
	if player != null and camera != null:
		camera.global_position = player.global_position
	if _bagua != null:
		_bagua.rotation += delta * 0.12
	_refresh_stand_states()
	_update_hud()

# ---------------------------------------------------------------------------
# 場景建構
# ---------------------------------------------------------------------------
func _setup_environment() -> void:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = COLOR_FLOOR
	# Phase 10：霓虹輝光受系統設定控制。
	env.glow_enabled = SettingsManager.get_glow_enabled()
	env.glow_intensity = 0.55
	env.glow_strength = 1.0
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	world_environment.environment = env

func _build_arena() -> void:
	_add_wall(Rect2(0.0, 0.0, ROOM_SIZE.x, WALL_THICKNESS))
	_add_wall(Rect2(0.0, ROOM_SIZE.y - WALL_THICKNESS, ROOM_SIZE.x, WALL_THICKNESS))
	_add_wall(Rect2(0.0, 0.0, WALL_THICKNESS, ROOM_SIZE.y))
	_add_wall(Rect2(ROOM_SIZE.x - WALL_THICKNESS, 0.0, WALL_THICKNESS, ROOM_SIZE.y))

func _add_wall(rect: Rect2) -> void:
	var wall: StaticBody2D = StaticBody2D.new()
	wall.collision_layer = 1
	wall.collision_mask = 0

	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect_shape: RectangleShape2D = RectangleShape2D.new()
	rect_shape.size = rect.size
	shape.shape = rect_shape
	shape.position = rect.position + rect.size * 0.5
	wall.add_child(shape)
	add_child(wall)

func _build_bagua() -> void:
	_bagua = Node2D.new()
	_bagua.name = "GiantBagua"
	_bagua.position = ROOM_SIZE * 0.5
	add_child(_bagua)

	var radii: Array[float] = [620.0, 470.0, 320.0, 170.0]
	for i: int in range(radii.size()):
		var ring: Line2D = Line2D.new()
		ring.points = _circle_points(radii[i], 64)
		ring.width = 6.0 if i % 2 == 0 else 3.0
		ring.default_color = Color(COLOR_EDGE.r, COLOR_EDGE.g, COLOR_EDGE.b, 0.35 - 0.05 * float(i))
		_bagua.add_child(ring)

	for i: int in range(8):
		var angle: float = TAU * float(i) / 8.0
		var tick: Line2D = Line2D.new()
		tick.points = PackedVector2Array([
			Vector2(cos(angle), sin(angle)) * 320.0,
			Vector2(cos(angle), sin(angle)) * 620.0,
		])
		tick.width = 5.0
		tick.default_color = Color(COLOR_GOLD.r, COLOR_GOLD.g, COLOR_GOLD.b, 0.35)
		_bagua.add_child(tick)

	# 中央太極核心。
	var core: Polygon2D = Polygon2D.new()
	core.polygon = _circle_points(96.0, 40)
	core.color = Color(0.0, 0.94, 1.0, 0.18)
	_bagua.add_child(core)
	var core_ring: Line2D = Line2D.new()
	core_ring.points = _circle_points(96.0, 40)
	core_ring.width = 5.0
	core_ring.default_color = Color(1.0, 0.84, 0.0, 0.8)
	_bagua.add_child(core_ring)

func _build_stands() -> void:
	var characters: Array[CharacterData] = CharacterLibrary.build_all()
	for i: int in range(mini(characters.size(), STAND_POSITIONS.size())):
		var stand: ClassStand = ClassStand.new()
		stand.name = "ClassStand_%d" % i
		add_child(stand)
		stand.global_position = STAND_POSITIONS[i]
		stand.setup(characters[i])
		stand.chosen.connect(_on_stand_chosen)
		_stands.append(stand)

func _build_dummies() -> void:
	for i: int in range(DUMMY_POSITIONS.size()):
		var dummy: TrainingDummy = TrainingDummy.new()
		dummy.name = "TrainingDummy_%d" % i
		add_child(dummy)
		dummy.global_position = DUMMY_POSITIONS[i]
		if i == 0:
			dummy.add_to_group("lobby_dummy")
		_dummies.append(dummy)

func _build_portal() -> void:
	_portal = LobbyPortal.new()
	_portal.name = "DungeonPortal"
	add_child(_portal)
	_portal.global_position = PORTAL_POS
	_portal.entered.connect(_on_portal_entered)

## Phase 11：出征模式切換台。
func _build_mode_stand() -> void:
	_mode_stand = ModeStand.new()
	_mode_stand.name = "ModeStand"
	add_child(_mode_stand)
	_mode_stand.global_position = MODE_STAND_POS
	_mode_stand.set_mode(GameManager.game_mode)
	_mode_stand.toggle_requested.connect(_on_mode_toggle_requested)

## 新手入道教學碑（與出征模式切換台左右對稱）。
func _build_tutorial_stand() -> void:
	_tutorial_stand = TutorialStand.new()
	_tutorial_stand.name = "TutorialStand"
	add_child(_tutorial_stand)
	_tutorial_stand.global_position = TUTORIAL_STAND_POS
	_tutorial_stand.start_requested.connect(_on_tutorial_stand_requested)

## 入道實戰教學控制器（7 步互動演練＋首進歡迎彈窗）。
func _build_tutorial() -> void:
	_tutorial = LobbyTutorial.new()
	_tutorial.name = "LobbyTutorial"
	add_child(_tutorial)
	_tutorial.setup(self, player, _dummies, _stands, _mode_stand, _portal, _tutorial_stand)
	_tutorial.tutorial_finished.connect(_on_tutorial_finished)

## 大廳戰術暫停選單（`Esc` 開關）：採大廳模式版面，並提供「返回標題畫面」。
func _build_pause_menu() -> void:
	_pause_menu = PAUSE_SCENE.instantiate() as PauseMenu
	if _pause_menu == null:
		return
	_pause_menu.name = "PauseMenu"
	_pause_menu.set_lobby_mode(true)
	_pause_menu.title_requested.connect(_on_return_to_title)
	add_child(_pause_menu)

func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate() as Player
	player.name = "Player"
	add_child(player)
	player.global_position = PLAYER_SPAWN

func _build_camera() -> void:
	camera = Camera2D.new()
	camera.name = "Camera2D"
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 9.0
	add_child(camera)
	camera.global_position = PLAYER_SPAWN
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(ROOM_SIZE.x)
	camera.limit_bottom = int(ROOM_SIZE.y)
	camera.enabled = true
	camera.make_current()
	camera.reset_smoothing()

# ---------------------------------------------------------------------------
# 互動
# ---------------------------------------------------------------------------
func _on_stand_chosen(class_id: String) -> void:
	GameManager.select_character(class_id)
	var data: CharacterData = CharacterLibrary.find(class_id)
	if player != null:
		player.apply_character(data)
	AudioManager.play_sfx("buy", 1.1, -2.0)
	AudioManager.play_sfx("chest", 0.9, -6.0)
	EventBus.screen_shake_requested.emit(6.0)
	_flash_tip("道脈轉換 ▸ %s" % data.class_label)
	_refresh_stand_states()

func _on_mode_toggle_requested() -> void:
	var next_mode: String = GameManager.MODE_STANDARD if GameManager.is_artifact_mode() else GameManager.MODE_ARTIFACT
	GameManager.set_game_mode(next_mode)
	if _mode_stand != null:
		_mode_stand.set_mode(next_mode)
	_update_mode_badge()
	var artifact: bool = next_mode == GameManager.MODE_ARTIFACT
	AudioManager.play_sfx("hexagram", 0.9, -3.0)
	AudioManager.play_sfx("buy", 1.05, -6.0)
	EventBus.screen_shake_requested.emit(6.0)
	_flash_tip("出征模式 ▸ %s" % ("賽博煉器（太古電子法器）" if artifact else "常規出征"))

## 供 `EventBus.game_mode_changed` 同步（例如其他系統改動模式）。
func _on_game_mode_changed(_mode: String) -> void:
	if _mode_stand != null:
		_mode_stand.set_mode(GameManager.game_mode)
	_update_mode_badge()

## Phase 11：大廳 HUD 的出征模式徽章。
func _update_mode_badge() -> void:
	if _mode_badge == null:
		return
	var artifact: bool = GameManager.is_artifact_mode()
	CyberUI.update_pill(_mode_badge,
		"出征模式 ▸ %s" % ("賽博煉器" if artifact else "常規出征"),
		CyberUI.PURPLE if artifact else CyberUI.CYAN, true)

func _maybe_start_tutorial() -> void:
	if _leaving or _tutorial == null:
		return
	if GameManager.consume_tutorial_auto_start():
		_tutorial.start_tutorial()
	elif not SettingsManager.is_tutorial_completed():
		_tutorial.open_welcome_prompt()

func _on_tutorial_stand_requested() -> void:
	if _leaving or _tutorial == null:
		return
	if _tutorial.is_active():
		if AudioManager.has_sfx("orb"):
			AudioManager.play_sfx("orb", 1.0, -4.0)
		_flash_tip("入道教學進行中 ▸ 依右上任務卡演練")
	else:
		if AudioManager.has_sfx("hexagram"):
			AudioManager.play_sfx("hexagram", 1.0, -4.0)
		_tutorial.start_tutorial()

func _on_tutorial_finished(_completed: bool) -> void:
	if _tutorial_stand != null:
		_tutorial_stand.refresh_status()

func _on_portal_entered() -> void:
	if _leaving:
		return
	_leaving = true
	if _tutorial != null and _tutorial.is_active():
		_tutorial.stop_tutorial(false)
	AudioManager.play_sfx("dash", 0.8, 0.0)
	GameManager.start_run()
	get_tree().change_scene_to_file("res://scenes/Main.tscn")

## 由大廳暫停選單「返回標題畫面」：解除暫停、關閉選單並切回主選單。
func _on_return_to_title() -> void:
	if _leaving:
		return
	_leaving = true
	if _tutorial != null and _tutorial.is_active():
		_tutorial.stop_tutorial(false)
	get_tree().paused = false
	if _pause_menu != null:
		_pause_menu.close()
	GameManager.leave_run()
	AudioManager.play_sfx("buy", 0.9, -4.0)
	get_tree().change_scene_to_file(TITLE_SCENE)

func _on_character_changed(class_id: String, _label: String) -> void:
	_refresh_stand_states()
	_refresh_portrait(class_id)

## Phase 10：系統設定變更（霓虹輝光開關）即時同步到道觀的 WorldEnvironment。
func _on_settings_changed() -> void:
	if world_environment == null or world_environment.environment == null:
		return
	world_environment.environment.glow_enabled = SettingsManager.get_glow_enabled()

func _refresh_stand_states() -> void:
	for stand: ClassStand in _stands:
		if stand != null and stand.data != null:
			stand.set_active(stand.data.class_id == GameManager.selected_character_id)

func _flash_tip(text: String) -> void:
	if _tip_label == null or _tip_panel == null:
		return
	_tip_label.text = text
	_tip_panel.visible = true
	_tip_panel.modulate.a = 1.0
	var tween: Tween = create_tween()
	tween.tween_interval(1.4)
	tween.tween_property(_tip_panel, "modulate:a", 0.0, 0.45)
	tween.tween_callback(func() -> void:
		if is_instance_valid(_tip_panel):
			_tip_panel.visible = false
	)

# ---------------------------------------------------------------------------
# 大廳 HUD（AAA-Indie 切角戰術儀表板：Hades × Dead Cells × Cyberpunk 2077）
# ---------------------------------------------------------------------------
func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.name = "LobbyHud"
	_hud.layer = 10
	add_child(_hud)

	var root: Control = Control.new()
	root.name = "Root"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = CyberUI.build_theme()
	_hud.add_child(root)

	var panel_rect: Rect2 = Rect2(24.0, 20.0, 520.0, 194.0)
	var panel: Control = CyberUI.add_chamfer_frame(
		root, panel_rect, CyberUI.VERMILION, Color(0.036, 0.042, 0.072, 0.86), 14.0, true)

	# 左側角色像素肖像徽章（Zero-Crash Fallback 至八卦紋章）
	_portrait_frame = CyberUI.add_chamfer_frame(
		panel, Rect2(16.0, 16.0, 64.0, 64.0), CyberUI.CYAN, Color(0.022, 0.026, 0.048, 0.94), 8.0, true)

	_portrait_tex = TextureRect.new()
	_portrait_tex.position = Vector2(5.0, 5.0)
	_portrait_tex.size = Vector2(54.0, 54.0)
	_portrait_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_tex.visible = false
	_portrait_frame.add_child(_portrait_tex)

	_portrait_fallback = Control.new()
	_portrait_fallback.size = Vector2(64.0, 64.0)
	_portrait_fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_frame.add_child(_portrait_fallback)
	CyberUI.add_bagua_emblem(_portrait_fallback, Vector2(32.0, 32.0), 20.0, CyberUI.CYAN, 1.8)

	# 右側朱印落款＋副標＋職業主名
	CyberUI.make_seal_stamp(panel, "備戰道觀", Vector2(92.0, 14.0), Vector2(96.0, 28.0), 15, CyberUI.VERMILION)
	CyberUI.make_label(panel, "三清道脈 · 自由選職與練功", 16, CyberUI.TEXT_DIM,
		Vector2(198.0, 15.0), Vector2(304.0, 26.0))

	_class_label = CyberUI.make_label(panel, "外勤道士・阿玄", 30, COLOR_EDGE,
		Vector2(92.0, 44.0), Vector2(412.0, 38.0), HORIZONTAL_ALIGNMENT_LEFT, 4, CyberUI.title_font())

	# 四枚銳角數值膠囊
	_hp_pill = CyberUI.make_pill(panel, "陽壽 6/6", CyberUI.CRIMSON, Vector2(16.0, 92.0), Vector2(116.0, 28.0), 16, false, CyberUI.mono_font())
	_shield_pill = CyberUI.make_pill(panel, "護體 5/5", CyberUI.GOLD, Vector2(140.0, 92.0), Vector2(116.0, 28.0), 16, false, CyberUI.mono_font())
	_mp_pill = CyberUI.make_pill(panel, "靈力 150", CyberUI.CYAN, Vector2(264.0, 92.0), Vector2(116.0, 28.0), 16, false, CyberUI.mono_font())
	_speed_pill = CyberUI.make_pill(panel, "移速 360", CyberUI.MINT, Vector2(388.0, 92.0), Vector2(116.0, 28.0), 16, false, CyberUI.mono_font())

	# 1px 精密細分隔線
	var div: ColorRect = ColorRect.new()
	div.position = Vector2(16.0, 130.0)
	div.size = Vector2(panel_rect.size.x - 32.0, 1.0)
	div.color = CyberUI.HAIRLINE
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(div)

	# 主動技鍵帽＋冷卻進度條
	CyberUI.make_keycap(panel, "SPC", Vector2(16.0, 140.0), CyberUI.CYAN, 13)
	_skill_label = CyberUI.make_label(panel, "主動技：賽博縮地術 · 就緒", 17, CyberUI.TEXT,
		Vector2(72.0, 139.0), Vector2(432.0, 26.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())
	_skill_bar = CyberUI.create_bar(panel, Vector2(16.0, 172.0), Vector2(panel_rect.size.x - 32.0, 10.0), CyberUI.CYAN, false)

	# 頂部居中道脈／模式切換切角金緞提示條
	_tip_panel = CyberUI.add_chamfer_frame(
		root, Rect2(640.0, 22.0, 640.0, 52.0),
		CyberUI.GOLD, Color(0.036, 0.042, 0.072, 0.88), 12.0, true)
	_tip_panel.visible = false
	_tip_label = CyberUI.make_label(_tip_panel, "", 24, CyberUI.GOLD,
		Vector2(18.0, 6.0), Vector2(604.0, 40.0), HORIZONTAL_ALIGNMENT_CENTER, 4, CyberUI.title_font())

	# 底部無框半透明操作提示條（1px 頂部細線，無厚重圓角框）
	var hint_bar: Control = Control.new()
	hint_bar.position = Vector2(260.0, 1026.0)
	hint_bar.size = Vector2(1400.0, 38.0)
	hint_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hint_bar)

	var hint_bg: ColorRect = ColorRect.new()
	hint_bg.size = hint_bar.size
	hint_bg.color = Color(0.024, 0.028, 0.050, 0.66)
	hint_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_bar.add_child(hint_bg)

	var hint_line: ColorRect = ColorRect.new()
	hint_line.size = Vector2(hint_bar.size.x, 1.0)
	hint_line.color = CyberUI.HAIRLINE
	hint_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_bar.add_child(hint_line)

	var hint_accent: ColorRect = ColorRect.new()
	hint_accent.position = Vector2(560.0, 0.0)
	hint_accent.size = Vector2(280.0, 1.0)
	hint_accent.color = Color(CyberUI.GOLD.r, CyberUI.GOLD.g, CyberUI.GOLD.b, 0.55)
	hint_accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_bar.add_child(hint_accent)

	CyberUI.make_label(hint_bar,
		"WASD 移動 · 左鍵射擊 · F 落釘 / X 成陣 · Q 切武 · Space 主動技 · E 傳承台 / 教學碑 / 傳送陣 · Esc 暫停 / 返回標題",
		17, CyberUI.TEXT_SOFT, Vector2(16.0, 4.0), Vector2(1368.0, 30.0),
		HORIZONTAL_ALIGNMENT_CENTER, 0, CyberUI.mono_font())

	# Phase 10：FPS 幀率疊層（右上角空白區，不與左上儀表板／底部提示條重疊）。
	var fps_overlay: FpsOverlay = FpsOverlay.new()
	fps_overlay.name = "FpsOverlay"
	fps_overlay.setup(20.0)
	root.add_child(fps_overlay)

	# Phase 11：出征模式徽章（常規／賽博煉器）。
	_mode_badge = CyberUI.make_pill(root, "出征模式 ▸ 常規出征", CyberUI.CYAN,
		Vector2(24.0, 224.0), Vector2(316.0, 34.0), 17, true, CyberUI.heading_font())
	_update_mode_badge()
	_refresh_portrait(GameManager.selected_character_id)

func _update_hud() -> void:
	if player == null or _class_label == null:
		return
	_class_label.text = player.class_label()
	if player.character != null:
		_class_label.add_theme_color_override("font_color", player.character.primary_color.lightened(0.2))
		if player.character.class_id != _portrait_class_id:
			_refresh_portrait(player.character.class_id)
	CyberUI.update_pill(_hp_pill, "陽壽 %d/%d" % [player.hp, player.max_hp], CyberUI.CRIMSON, false)
	CyberUI.update_pill(_shield_pill, "護體 %d/%d" % [player.shield, player.max_shield], CyberUI.GOLD, false)
	CyberUI.update_pill(_mp_pill, "靈力 %d" % player.mp, CyberUI.CYAN, false)
	CyberUI.update_pill(_speed_pill, "移速 %d" % int(round(player.base_move_speed)), CyberUI.MINT, false)

	var total: float = player.skill_cooldown_total()
	var left: float = player.dash_cooldown_left()
	var ratio: float = 1.0 if total <= 0.0 else clampf(1.0 - left / total, 0.0, 1.0)
	if left <= 0.0:
		_skill_label.text = "主動技：%s · 就緒" % player.skill_display_name()
		_skill_label.add_theme_color_override("font_color", CyberUI.CYAN)
		CyberUI.set_bar_ratio(_skill_bar, 1.0, CyberUI.CYAN)
	else:
		_skill_label.text = "主動技：%s（冷卻 %.1fs）" % [player.skill_display_name(), left]
		_skill_label.add_theme_color_override("font_color", CyberUI.GOLD)
		CyberUI.set_bar_ratio(_skill_bar, ratio, CyberUI.GOLD)

func _refresh_portrait(class_id: String) -> void:
	if _portrait_tex == null or _portrait_fallback == null:
		return
	var resolved_id: String = class_id if class_id != "" else GameManager.selected_character_id
	_portrait_class_id = resolved_id
	var data: CharacterData = CharacterLibrary.find(resolved_id)
	var accent: Color = data.primary_color if data != null else CyberUI.CYAN
	if _portrait_frame != null and _portrait_frame.get_child_count() >= 4:
		var glow: Line2D = _portrait_frame.get_child(2) as Line2D
		var edge: Line2D = _portrait_frame.get_child(3) as Line2D
		if glow != null:
			glow.default_color = Color(accent.r, accent.g, accent.b, 0.24)
		if edge != null:
			edge.default_color = Color(accent.r, accent.g, accent.b, 0.96)

	var sheet_name: String = "taoist_aoxuan"
	match resolved_id:
		CharacterLibrary.SWORD_SAINT:
			sheet_name = "sword_zixiao"
		CharacterLibrary.TALISMAN_MASTER:
			sheet_name = "talisman_danqing"

	var path: String = ArtLibrary.path_for("characters", sheet_name)
	var sheet: Texture2D = load(path) as Texture2D if ArtLibrary.exists(path) else null
	if sheet != null:
		var atlas: AtlasTexture = AtlasTexture.new()
		atlas.atlas = sheet
		var w: float = minf(32.0, float(sheet.get_width()))
		var h: float = minf(32.0, float(sheet.get_height()))
		atlas.region = Rect2(0.0, 0.0, maxf(w, 1.0), maxf(h, 1.0))
		_portrait_tex.texture = atlas
		_portrait_tex.visible = true
		_portrait_fallback.visible = false
	else:
		_portrait_tex.texture = null
		_portrait_tex.visible = false
		_portrait_fallback.visible = true

# ---------------------------------------------------------------------------
# 地板與網格（一個 CanvasItem 畫完，成本低）
# ---------------------------------------------------------------------------
func _draw() -> void:
	# 有像素地磚時略過純色地板（地磚層 z=-5 之上只留牆與中央八卦陣）。
	if not _floor_art_shown:
		draw_rect(Rect2(Vector2.ZERO, ROOM_SIZE), COLOR_FLOOR, true)

	var x: int = GRID_STEP
	while x < int(ROOM_SIZE.x):
		draw_line(Vector2(float(x), 0.0), Vector2(float(x), ROOM_SIZE.y), COLOR_GRID, 3.0)
		x += GRID_STEP
	var y: int = GRID_STEP
	while y < int(ROOM_SIZE.y):
		draw_line(Vector2(0.0, float(y)), Vector2(ROOM_SIZE.x, float(y)), COLOR_GRID, 3.0)
		y += GRID_STEP

	# 四面霓虹牆。
	var walls: Array[Rect2] = [
		Rect2(0.0, 0.0, ROOM_SIZE.x, WALL_THICKNESS),
		Rect2(0.0, ROOM_SIZE.y - WALL_THICKNESS, ROOM_SIZE.x, WALL_THICKNESS),
		Rect2(0.0, 0.0, WALL_THICKNESS, ROOM_SIZE.y),
		Rect2(ROOM_SIZE.x - WALL_THICKNESS, 0.0, WALL_THICKNESS, ROOM_SIZE.y),
	]
	for rect: Rect2 in walls:
		draw_rect(rect, COLOR_WALL, true)
		draw_rect(rect, Color(COLOR_EDGE.r, COLOR_EDGE.g, COLOR_EDGE.b, 0.65), false, 4.0)

func _circle_points(radius: float, segments: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(segments + 1):
		var a: float = TAU * float(i) / float(segments)
		points.append(Vector2(cos(a), sin(a)) * radius)
	return points

# ---------------------------------------------------------------------------
# Phase 7.2：道觀地磚視覺層（純視覺，牆 t 碰撞體不動）
# ---------------------------------------------------------------------------
func _build_tile_layer() -> void:
	var layer: TileVisualLayer = TileVisualLayer.new()
	layer.name = "TileFloor"
	add_child(layer)
	if not layer.setup("res://assets/sprites/tilesets/lobby_tileset.png", 2):
		layer.queue_free()
		return
	var floor_rect: Rect2 = Rect2(Vector2(WALL_THICKNESS, WALL_THICKNESS),
		ROOM_SIZE - Vector2(WALL_THICKNESS * 2.0, WALL_THICKNESS * 2.0))
	layer.paint_floor_rect(floor_rect, 7)
	_floor_art_shown = true
	queue_redraw()
