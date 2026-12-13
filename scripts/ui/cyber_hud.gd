class_name CyberHud
extends CanvasLayer
## 賽博風戰鬥 HUD（AAA-Indie 視覺重構：Hades × Dead Cells × Cyberpunk 2077）。
##
## 版面配置（原生 1920 x 1080，全控制項 MOUSE_FILTER_IGNORE 不擋滑鼠瞄準）：
##   - 左上：整合式道體遙測板（角色像素肖像徽章 ＋ 分段陽壽／護體 ＋ 內嵌擦彈微條 ＋ 靈力 ＋ 4 枚符陣菱印）＋ 動態啟用卦象切角條。
##   - 中上：懸浮征途切角緞帶（斬妖 · 大關主題 · 層數碼 · 古錢）＋ 無框儀式感 Boss 血條（50% 狂暴刻度）。
##   - 右上：極簡戰術切角雷達（`Minimap`）＋ 下緣 FPS 疊層。
##   - 左下：無外框切角底座（常規雙武器並排卡＋技能鍵帽槽 ／ 煉器模式 3 部件卡＋天尊神威充能槽）。
##   - 中央：*Hades* 式水平漸層朱曜儀式橫幅（帶縮放淡入動畫）。
##   - 右下：極簡低干擾鍵位提示細條。

const COLOR_HP: Color = CyberUI.CRIMSON
const COLOR_SHIELD: Color = CyberUI.GOLD
const COLOR_MP: Color = CyberUI.CYAN
const COLOR_COIN: Color = CyberUI.GOLD
const COLOR_GRAZE: Color = CyberUI.MINT
const COLOR_EDGE: Color = CyberUI.CYAN
const COLOR_TEXT: Color = CyberUI.TEXT
const COLOR_DIM: Color = CyberUI.TEXT_DIM

# 1080p 戰術版面幾何（無厚重圓角外框，保留寬廣彈幕視野）
const VITALS_PANEL: Rect2 = Rect2(24.0, 20.0, 456.0, 192.0)
const HEX_PANEL_POS: Vector2 = Vector2(24.0, 220.0)
const TOP_BAR_PANEL: Rect2 = Rect2(620.0, 18.0, 680.0, 50.0)
const BOSS_PANEL: Rect2 = Rect2(490.0, 82.0, 940.0, 76.0)
const MINIMAP_PANEL: Rect2 = Rect2(1624.0, 20.0, 272.0, 198.0)
const WEAPON_DOCK: Rect2 = Rect2(24.0, 882.0, 516.0, 174.0)
const ARTIFACT_DOCK: Rect2 = Rect2(24.0, 868.0, 548.0, 188.0)
const HELP_STRIP: Rect2 = Rect2(1060.0, 1034.0, 836.0, 30.0)

const BANNER_TIME: float = 1.6
const FALLBACK_RESONANCE_TOTAL: float = 6.0

# 右下角操作提示條文案（依 GameManager.is_artifact_mode() 切換）。
const HELP_TEXT_STANDARD: String = "WASD 移動 · 左鍵開火 · F 投釘 / X 成陣 · Q 切武 · Space 技能 · E 互動 · ESC 暫停"
const HELP_TEXT_ARTIFACT: String = "WASD 移動 · 左鍵開火 · F 投釘 / X 成陣 · Q / 右鍵 神威 · Space 技能 · E 互動 · ESC 暫停"

var _root: Control
var _portrait_frame: Control = null
var _portrait_tex: TextureRect = null
var _portrait_fallback: Control = null
var _portrait_tag: Label = null
var _hp_bar: Dictionary = {}
var _shield_bar: Dictionary = {}
var _mp_bar: Dictionary = {}
var _graze_bar: Dictionary = {}
var _hp_value: Label
var _shield_value: Label
var _mp_value: Label
var _graze_value: Label
var _pin_pips: Array[Polygon2D] = []
var _pin_outlines: Array[Line2D] = []
var _pin_status: Label
var _pin_ready_pill: Panel

var _hex_panel: Control
var _hex_label: Label
var _active_hexes: Array[String] = []

var _world_pill: Panel
var _floor_pill: Panel
var _kills_label: Label
var _coin_label: Label
var _minimap: Minimap

var _boss_root: Control
var _boss_name: Label
var _boss_bar: Dictionary = {}
var _boss_hp_text: Label
var _current_boss_name: String = ""

var _slot_cards: Array[Control] = []
var _slot_bars: Array[ColorRect] = []
var _slot_icons: Array[TextureRect] = []
var _slot_fallback_dots: Array[ColorRect] = []
var _slot_name: Array[Label] = []
var _slot_element_pills: Array[Panel] = []
var _slot_accents: Array[Color] = [COLOR_EDGE, COLOR_COIN]

# --- Phase 11.3：煉器模式左下角「太古電子法器面板」 ---
var _weapon_panel: Control = null
var _artifact_panel: Control = null
var _artifact_slot_cards: Array[Control] = []
var _artifact_slot_names: Array[Label] = []
var _artifact_slot_pills: Array[Panel] = []
var _artifact_slot_bars: Array[ColorRect] = []
var _artifact_slot_rarities: Array[Label] = []
var _divine_name_label: Label = null
var _divine_charge_bar: Dictionary = {}
var _divine_charge_text: Label = null
var _divine_ready_pill: Panel = null
var _divine_pulse: float = 0.0
var _divine_charge_value: float = 0.0

var _resonance_bar: Dictionary = {}
var _resonance_label: Label
var _resonance_card: Control
var _dash_bar: Dictionary = {}
var _dash_label: Label
var _dash_card: Control

var _banner_root: Control
var _banner: Label
var _banner_left: float = 0.0
var _help_label: Label = null

var _floor_number: int = 1
var _kills: int = 0
var _ready_pulse: float = 0.0
var _dash_ready_pulse: float = 0.0
var _pin_pulse: float = 0.0
var _pin_count: int = 0
var _active_slot: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.name = "Root"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = CyberUI.build_theme()
	add_child(_root)

	_floor_number = GameManager.current_floor
	_build_vitals_panel()
	_build_top_bar()
	_build_minimap()
	_build_boss_bar()
	_build_weapon_panel()
	_build_artifact_panel()
	_build_banner()
	_build_help()
	_build_fps_overlay()
	_refresh_world_header(_floor_number)
	_refresh_hero_portrait(GameManager.selected_character_id)
	_connect_signals()
	call_deferred("_sync_from_player")

## Phase 10：FPS 幀率疊層（貼在右上小地圖下緣之下，避免重疊）。
func _build_fps_overlay() -> void:
	var fps_overlay: FpsOverlay = FpsOverlay.new()
	fps_overlay.name = "FpsOverlay"
	fps_overlay.setup(MINIMAP_PANEL.position.y + MINIMAP_PANEL.size.y + 10.0)
	_root.add_child(fps_overlay)

func _process(delta: float) -> void:
	_update_banner(delta)
	_update_resonance(delta)
	_update_dash(delta)
	_update_pin_pulse(delta)
	_update_divine_pulse(delta)

# ---------------------------------------------------------------------------
# 1. 左上：整合式道體遙測板（英雄肖像徽章 ＋ 分段條 ＋ 擦彈微條 ＋ 符陣 ＋ 卦象）
# ---------------------------------------------------------------------------
func _build_vitals_panel() -> void:
	var panel: Control = CyberUI.add_chamfer_frame(
		_root, VITALS_PANEL, CyberUI.VERMILION, Color(0.036, 0.042, 0.072, 0.84), 14.0, true)

	# 左側英雄肖像徽章（66×66 切角曜石徽章 ＋ 56×56 像素 Idle 首幀，缺圖回退八卦紋章）
	_portrait_frame = CyberUI.add_chamfer_frame(
		panel, Rect2(14.0, 16.0, 66.0, 66.0), CyberUI.CYAN, Color(0.022, 0.026, 0.048, 0.94), 8.0, true)

	_portrait_tex = TextureRect.new()
	_portrait_tex.position = Vector2(5.0, 5.0)
	_portrait_tex.size = Vector2(56.0, 56.0)
	_portrait_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_tex.visible = false
	_portrait_frame.add_child(_portrait_tex)

	_portrait_fallback = Control.new()
	_portrait_fallback.size = Vector2(66.0, 66.0)
	_portrait_fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_frame.add_child(_portrait_fallback)
	CyberUI.add_bagua_emblem(_portrait_fallback, Vector2(33.0, 33.0), 21.0, CyberUI.CYAN, 1.8)

	# 肖像下方極簡道號短標
	_portrait_tag = CyberUI.make_label(panel, "阿玄", 15, CyberUI.TEXT_SOFT,
		Vector2(14.0, 88.0), Vector2(66.0, 22.0), HORIZONTAL_ALIGNMENT_CENTER, 0, CyberUI.heading_font())

	# 右側階層式核心計量條（x = 92..442）
	# HP（主條：20px 高、6 分段刻槽）
	CyberUI.make_label(panel, "陽壽", 18, CyberUI.CRIMSON.lightened(0.28),
		Vector2(92.0, 15.0), Vector2(46.0, 26.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())
	_hp_bar = CyberUI.create_bar(panel, Vector2(142.0, 18.0), Vector2(214.0, 20.0), CyberUI.CRIMSON, true, 6)
	_hp_value = CyberUI.make_label(panel, "6/6", 21, COLOR_TEXT,
		Vector2(358.0, 14.0), Vector2(84.0, 28.0), HORIZONTAL_ALIGNMENT_RIGHT, 0, CyberUI.mono_font())

	# Shield（次條：13px 高、5 分段刻槽）
	CyberUI.make_label(panel, "護體", 17, CyberUI.GOLD.lightened(0.22),
		Vector2(92.0, 47.0), Vector2(46.0, 22.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())
	_shield_bar = CyberUI.create_bar(panel, Vector2(142.0, 52.0), Vector2(214.0, 13.0), CyberUI.GOLD, true, 5)
	_shield_value = CyberUI.make_label(panel, "5/5", 18, CyberUI.GOLD.lightened(0.25),
		Vector2(358.0, 47.0), Vector2(84.0, 22.0), HORIZONTAL_ALIGNMENT_RIGHT, 0, CyberUI.mono_font())

	# Graze Charge（緊貼護體條下的 6px 薄荷發光神威微條）
	_graze_bar = CyberUI.create_bar(panel, Vector2(142.0, 73.0), Vector2(214.0, 6.0), CyberUI.MINT, false)
	CyberUI.set_bar_ratio(_graze_bar, 0.0)
	_graze_value = CyberUI.make_label(panel, "擦彈 0%", 15, CyberUI.MINT,
		Vector2(358.0, 67.0), Vector2(84.0, 20.0), HORIZONTAL_ALIGNMENT_RIGHT, 0, CyberUI.mono_font())

	# MP（緊湊靈力條：10px 高）
	CyberUI.make_label(panel, "靈力", 17, CyberUI.CYAN.lightened(0.22),
		Vector2(92.0, 99.0), Vector2(46.0, 24.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())
	_mp_bar = CyberUI.create_bar(panel, Vector2(142.0, 106.0), Vector2(214.0, 10.0), CyberUI.CYAN, false)
	_mp_value = CyberUI.make_label(panel, "150/150", 18, CyberUI.CYAN.lightened(0.25),
		Vector2(358.0, 99.0), Vector2(84.0, 24.0), HORIZONTAL_ALIGNMENT_RIGHT, 0, CyberUI.mono_font())

	# y = 140 精密 1px 水平分隔細線
	var div: ColorRect = ColorRect.new()
	div.position = Vector2(14.0, 140.0)
	div.size = Vector2(VITALS_PANEL.size.x - 28.0, 1.0)
	div.color = CyberUI.HAIRLINE
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(div)

	# 電子符釘列（y = 150，4 枚菱形發光符印 ＋ 就緒朱金引爆膠囊）
	CyberUI.make_label(panel, "符陣", 18, CyberUI.GOLD,
		Vector2(16.0, 150.0), Vector2(48.0, 28.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())
	for i: int in range(4):
		var holder: Node2D = Node2D.new()
		holder.position = Vector2(86.0 + float(i) * 30.0, 164.0)
		panel.add_child(holder)

		var outline: Line2D = Line2D.new()
		outline.points = PackedVector2Array([
			Vector2(0.0, -9.5), Vector2(9.5, 0.0), Vector2(0.0, 9.5),
			Vector2(-9.5, 0.0), Vector2(0.0, -9.5),
		])
		outline.width = 1.6
		outline.default_color = Color(CyberUI.GOLD.r, CyberUI.GOLD.g, CyberUI.GOLD.b, 0.34)
		holder.add_child(outline)
		_pin_outlines.append(outline)

		var pip: Polygon2D = Polygon2D.new()
		pip.polygon = PackedVector2Array([
			Vector2(0.0, -6.8), Vector2(6.8, 0.0), Vector2(0.0, 6.8), Vector2(-6.8, 0.0),
		])
		pip.color = Color(1.0, 1.0, 1.0, 0.10)
		holder.add_child(pip)
		_pin_pips.append(pip)

	_pin_status = CyberUI.make_label(panel, "0/4 · F 投釘", 16, COLOR_DIM,
		Vector2(212.0, 151.0), Vector2(230.0, 26.0), HORIZONTAL_ALIGNMENT_RIGHT, 0, CyberUI.mono_font())
	_pin_ready_pill = CyberUI.make_pill(panel, "X 收陣引爆", CyberUI.VERMILION,
		Vector2(292.0, 150.0), Vector2(150.0, 28.0), 16, true, CyberUI.heading_font())
	_style_vermilion_gold_pill(_pin_ready_pill, "X 收陣引爆")
	_pin_ready_pill.visible = false

	# 啟用卦象條（y = 220，朱曜切角細條，僅於取得卦象時顯示）
	_hex_panel = CyberUI.add_chamfer_frame(
		_root, Rect2(HEX_PANEL_POS, Vector2(VITALS_PANEL.size.x, 38.0)),
		CyberUI.VERMILION, Color(0.11, 0.038, 0.068, 0.90), 8.0, true)
	_hex_panel.visible = false
	_hex_label = CyberUI.make_label(_hex_panel, "", 17, CyberUI.GOLD,
		Vector2(14.0, 3.0), Vector2(VITALS_PANEL.size.x - 28.0, 32.0),
		HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())
	_hex_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_hex_label.visible = false

# ---------------------------------------------------------------------------
# 2. 頂部中央：懸浮征途切角緞帶（斬妖 · 大關主題 ◈ 層數碼 · 古錢）
# ---------------------------------------------------------------------------
func _build_top_bar() -> void:
	var panel: Control = CyberUI.add_chamfer_frame(
		_root, TOP_BAR_PANEL, CyberUI.GOLD, Color(0.036, 0.042, 0.072, 0.82), 12.0, true)

	# 左區（x = 18..148）：斬妖計數
	CyberUI.make_label(panel, "斬妖", 16, COLOR_DIM,
		Vector2(18.0, 11.0), Vector2(40.0, 28.0))
	_kills_label = CyberUI.make_label(panel, "0", 24, COLOR_TEXT,
		Vector2(60.0, 8.0), Vector2(88.0, 34.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.mono_font())

	var sep_left: ColorRect = ColorRect.new()
	sep_left.position = Vector2(152.0, 12.0)
	sep_left.size = Vector2(1.0, 26.0)
	sep_left.color = CyberUI.HAIRLINE
	sep_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(sep_left)

	# 中區（x = 160..514）：大關主題徽章 ＋ 金菱分隔 ＋ 層數碼
	_world_pill = CyberUI.make_pill(panel, "壹・霓虹城隍", COLOR_EDGE,
		Vector2(162.0, 9.0), Vector2(174.0, 32.0), 18, false, CyberUI.heading_font())

	var diamond: Polygon2D = Polygon2D.new()
	diamond.position = Vector2(347.0, 25.0)
	diamond.polygon = PackedVector2Array([
		Vector2(0.0, -4.0), Vector2(4.0, 0.0), Vector2(0.0, 4.0), Vector2(-4.0, 0.0),
	])
	diamond.color = CyberUI.GOLD
	panel.add_child(diamond)

	_floor_pill = CyberUI.make_pill(panel, _format_floor_text(_floor_number), CyberUI.GOLD,
		Vector2(358.0, 9.0), Vector2(154.0, 32.0), 18, false, CyberUI.mono_font())

	var sep_right: ColorRect = ColorRect.new()
	sep_right.position = Vector2(520.0, 12.0)
	sep_right.size = Vector2(1.0, 26.0)
	sep_right.color = CyberUI.HAIRLINE
	sep_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(sep_right)

	# 右區（x = 528..662）：古銅錢圖示（圓環 ＋ 方孔）＋ 銅錢讀數
	var icon_pos: Vector2 = Vector2(544.0, 25.0)
	var ring: Line2D = Line2D.new()
	ring.points = _circle_points(11.0, 18)
	ring.width = 2.4
	ring.default_color = CyberUI.GOLD
	ring.position = icon_pos
	panel.add_child(ring)

	var hole: Line2D = Line2D.new()
	hole.points = PackedVector2Array([
		Vector2(-3.6, -3.6), Vector2(3.6, -3.6), Vector2(3.6, 3.6),
		Vector2(-3.6, 3.6), Vector2(-3.6, -3.6),
	])
	hole.width = 1.8
	hole.default_color = CyberUI.GOLD.lightened(0.45)
	hole.position = icon_pos
	panel.add_child(hole)

	_coin_label = CyberUI.make_label(panel, "×0", 23, CyberUI.GOLD,
		Vector2(564.0, 8.0), Vector2(98.0, 34.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.mono_font())
	_coin_label.pivot_offset = Vector2(49.0, 17.0)

# ---------------------------------------------------------------------------
# 3. 頂部中央：儀式感 Boss 大血條（Hades × Elden Ring 無框暗幕風格）
# ---------------------------------------------------------------------------
func _build_boss_bar() -> void:
	_boss_root = Control.new()
	_boss_root.name = "BossBar"
	_boss_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_root.position = BOSS_PANEL.position
	_boss_root.size = BOSS_PANEL.size
	_boss_root.visible = false
	_root.add_child(_boss_root)

	# 無框水平漸層暗幕（兩端柔和消散，絕無厚重圓角框）
	var veil: TextureRect = TextureRect.new()
	veil.size = BOSS_PANEL.size
	veil.texture = _make_horizontal_fade_texture(Color(0.032, 0.014, 0.030, 0.78), 0.14)
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.stretch_mode = TextureRect.STRETCH_SCALE
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_root.add_child(veil)

	# 標題兩側漸細金線與朱砂小菱飾
	var line_y: float = 21.0
	var left_wing: Polygon2D = Polygon2D.new()
	left_wing.polygon = PackedVector2Array([
		Vector2(142.0, line_y), Vector2(246.0, line_y - 1.0), Vector2(246.0, line_y + 1.0),
	])
	left_wing.color = Color(CyberUI.GOLD.r, CyberUI.GOLD.g, CyberUI.GOLD.b, 0.68)
	_boss_root.add_child(left_wing)

	var right_wing: Polygon2D = Polygon2D.new()
	right_wing.polygon = PackedVector2Array([
		Vector2(798.0, line_y), Vector2(694.0, line_y - 1.0), Vector2(694.0, line_y + 1.0),
	])
	right_wing.color = Color(CyberUI.GOLD.r, CyberUI.GOLD.g, CyberUI.GOLD.b, 0.68)
	_boss_root.add_child(right_wing)

	for dx: float in [254.0, 686.0]:
		var orn: Polygon2D = Polygon2D.new()
		orn.position = Vector2(dx, line_y)
		orn.polygon = PackedVector2Array([
			Vector2(0.0, -4.2), Vector2(4.2, 0.0), Vector2(0.0, 4.2), Vector2(-4.2, 0.0),
		])
		orn.color = CyberUI.VERMILION
		_boss_root.add_child(orn)

	_boss_name = CyberUI.make_label(_boss_root, "機械判官・崔珏", 28, Color("#FFE8A3"),
		Vector2(264.0, 2.0), Vector2(412.0, 38.0),
		HORIZONTAL_ALIGNMENT_CENTER, 4, CyberUI.title_font())

	_boss_hp_text = CyberUI.make_label(_boss_root, "", 16, Color("#FFB8C6"),
		Vector2(800.0, 9.0), Vector2(114.0, 24.0),
		HORIZONTAL_ALIGNMENT_RIGHT, 0, CyberUI.mono_font())

	# 切角血槽外框 ＋ 880×18 鮮紅主血條 ＋ 50% 狂暴階段中線刻度
	var bar_housing: Control = CyberUI.add_chamfer_frame(
		_boss_root, Rect2(22.0, 42.0, 896.0, 28.0),
		CyberUI.CRIMSON, Color(0.028, 0.014, 0.028, 0.90), 6.0, false)

	_boss_bar = CyberUI.create_bar(bar_housing, Vector2(8.0, 5.0), Vector2(880.0, 18.0), CyberUI.CRIMSON, true)

	var mid_mark: ColorRect = ColorRect.new()
	mid_mark.position = Vector2(447.0, 2.0)
	mid_mark.size = Vector2(2.0, 24.0)
	mid_mark.color = Color(CyberUI.GOLD.r, CyberUI.GOLD.g, CyberUI.GOLD.b, 0.88)
	mid_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_housing.add_child(mid_mark)

func _on_boss_spawned(boss_name: String, max_hp: int) -> void:
	_current_boss_name = boss_name
	if _boss_root == null:
		return
	_boss_name.text = boss_name
	_boss_root.visible = true
	_on_boss_hp_changed(max_hp, max_hp)
	flash_message("警告 ▸ %s 降臨" % boss_name)

func _on_boss_hp_changed(hp: int, max_hp: int) -> void:
	if _boss_bar.is_empty():
		return
	var ratio: float = clampf(float(hp) / float(maxi(max_hp, 1)), 0.0, 1.0)
	var col: Color = Color("#FF6A00") if ratio < 0.5 else CyberUI.CRIMSON
	CyberUI.set_bar_ratio(_boss_bar, ratio, col)
	if _boss_hp_text != null:
		_boss_hp_text.text = "%d / %d" % [maxi(hp, 0), max_hp]

func _on_boss_defeated() -> void:
	if _boss_root != null:
		_boss_root.visible = false
	var defeated_name: String = _current_boss_name if _current_boss_name != "" else "守門判官"
	flash_message("%s 已伏誅 ▸ 傳送門開啟" % defeated_name)

# ---------------------------------------------------------------------------
# 4. 右上：極簡戰術雷達（Minimap）
# ---------------------------------------------------------------------------
func _build_minimap() -> void:
	var panel: Control = CyberUI.add_chamfer_frame(
		_root, MINIMAP_PANEL, CyberUI.CYAN, Color(0.032, 0.038, 0.066, 0.84), 10.0, true)

	var dot: ColorRect = ColorRect.new()
	dot.position = Vector2(12.0, 13.0)
	dot.size = Vector2(5.0, 5.0)
	dot.color = CyberUI.CYAN
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(dot)

	CyberUI.make_label(panel, "地牢探勘", 16, CyberUI.TEXT_SOFT,
		Vector2(22.0, 5.0), Vector2(140.0, 22.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())
	CyberUI.make_label(panel, "MAP", 13, CyberUI.CYAN,
		Vector2(204.0, 6.0), Vector2(56.0, 20.0), HORIZONTAL_ALIGNMENT_RIGHT, 0, CyberUI.cyber_latin_font())

	_minimap = Minimap.new()
	_minimap.name = "Minimap"
	_minimap.position = Vector2(10.0, 32.0)
	_minimap.size = Vector2(252.0, 156.0)
	panel.add_child(_minimap)

func _on_minimap_updated(level: Node) -> void:
	if _minimap != null:
		_minimap.set_level(level)

func _on_room_explored(_room_index: int, _room_kind: String) -> void:
	if _minimap != null:
		_minimap.queue_redraw()

# ---------------------------------------------------------------------------
# 5A. 左下（常規模式）：無外框並排切角武器卡 ＋ 技能鍵帽儀表（Dead Cells × Hades）
# ---------------------------------------------------------------------------
func _build_weapon_panel() -> void:
	var dock: Control = Control.new()
	dock.name = "WeaponDock"
	dock.position = WEAPON_DOCK.position
	dock.size = WEAPON_DOCK.size
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dock)
	_weapon_panel = dock

	# 上排：2 張 252×94 並排切角武器卡（間距 12px）
	for i: int in range(2):
		var slot_card: Control = CyberUI.add_chamfer_frame(
			dock, Rect2(float(i) * 264.0, 0.0, 252.0, 94.0),
			COLOR_EDGE, Color(0.036, 0.042, 0.072, 0.86), 10.0, true)
		_slot_cards.append(slot_card)

		# 編號 "01" / "02"
		CyberUI.make_label(slot_card, "0%d" % (i + 1), 13, COLOR_DIM,
			Vector2(12.0, 6.0), Vector2(30.0, 18.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.mono_font())

		# 元素短標徽章
		var elem_pill: Panel = CyberUI.make_pill(slot_card, "無相", CyberUI.GOLD,
			Vector2(186.0, 7.0), Vector2(54.0, 22.0), 13, false, CyberUI.mono_font())
		_slot_element_pills.append(elem_pill)

		# 52×52 像素武器縮圖（Zero-Crash Fallback）
		var icon: TextureRect = TextureRect.new()
		icon.position = Vector2(12.0, 28.0)
		icon.size = Vector2(52.0, 52.0)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.visible = false
		slot_card.add_child(icon)
		_slot_icons.append(icon)

		var dot: ColorRect = ColorRect.new()
		dot.position = Vector2(28.0, 44.0)
		dot.size = Vector2(20.0, 20.0)
		dot.color = CyberUI.GOLD
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_card.add_child(dot)
		_slot_fallback_dots.append(dot)

		# 武器主名（20px 宋體 Bold，不溢出）
		var name_label: Label = CyberUI.make_label(slot_card, "—", 20, COLOR_TEXT,
			Vector2(72.0, 32.0), Vector2(168.0, 46.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_slot_name.append(name_label)

		# 底部 3px 元素發光鋒刃線
		var blade: ColorRect = ColorRect.new()
		blade.position = Vector2(10.0, 89.0)
		blade.size = Vector2(232.0, 3.0)
		blade.color = COLOR_EDGE
		blade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_card.add_child(blade)
		_slot_bars.append(blade)

	# 下排（y = 104）：左＝職業主動技鍵帽槽，右＝雙武結印鍵帽槽（各 252×62）
	_dash_card = CyberUI.add_chamfer_frame(
		dock, Rect2(0.0, 104.0, 252.0, 62.0),
		CyberUI.CYAN, Color(0.036, 0.042, 0.072, 0.84), 8.0, true)
	CyberUI.make_keycap(_dash_card, "SPC", Vector2(10.0, 8.0), CyberUI.CYAN, 13)
	_dash_label = CyberUI.make_label(_dash_card, "主動技・就緒", 17, CyberUI.CYAN,
		Vector2(66.0, 7.0), Vector2(176.0, 26.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())
	_dash_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_dash_bar = CyberUI.create_bar(_dash_card, Vector2(10.0, 42.0), Vector2(232.0, 8.0), CyberUI.CYAN, false)

	_resonance_card = CyberUI.add_chamfer_frame(
		dock, Rect2(264.0, 104.0, 252.0, 62.0),
		CyberUI.GOLD, Color(0.036, 0.042, 0.072, 0.84), 8.0, true)
	CyberUI.make_keycap(_resonance_card, "Q", Vector2(10.0, 8.0), CyberUI.GOLD, 13)
	_resonance_label = CyberUI.make_label(_resonance_card, "雙武結印・就緒", 17, CyberUI.GOLD,
		Vector2(48.0, 7.0), Vector2(194.0, 26.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())
	_resonance_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_resonance_bar = CyberUI.create_bar(_resonance_card, Vector2(10.0, 42.0), Vector2(232.0, 8.0), CyberUI.GOLD, false)

# ---------------------------------------------------------------------------
# 5B. 左下（煉器模式）：無外框 3 部件切角卡 ＋ 天尊神威充能槽
# ---------------------------------------------------------------------------
func _build_artifact_panel() -> void:
	var dock: Control = Control.new()
	dock.name = "ArtifactDock"
	dock.position = ARTIFACT_DOCK.position
	dock.size = ARTIFACT_DOCK.size
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock.visible = false
	_root.add_child(dock)
	_artifact_panel = dock

	# 上排：3 張 176×96 切角部件卡（間距 10px，總寬 548px）
	for i: int in range(3):
		var card: Control = CyberUI.add_chamfer_frame(
			dock, Rect2(float(i) * 186.0, 0.0, 176.0, 96.0),
			COLOR_EDGE, Color(0.036, 0.042, 0.072, 0.86), 8.0, false)
		_artifact_slot_cards.append(card)

		# 頂緣 3px 品質光帶
		var bar: ColorRect = ColorRect.new()
		bar.position = Vector2(8.0, 1.0)
		bar.size = Vector2(160.0, 3.0)
		bar.color = COLOR_EDGE
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(bar)
		_artifact_slot_bars.append(bar)

		CyberUI.make_label(card, ArtifactPartData.SLOT_NAMES[i], 14, COLOR_DIM,
			Vector2(10.0, 8.0), Vector2(72.0, 20.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.mono_font())

		var rarity_label: Label = CyberUI.make_label(card, "", 14, COLOR_DIM,
			Vector2(82.0, 8.0), Vector2(84.0, 20.0), HORIZONTAL_ALIGNMENT_RIGHT, 0, CyberUI.mono_font())
		_artifact_slot_rarities.append(rarity_label)

		var name_label: Label = CyberUI.make_label(card, "—", 17, COLOR_TEXT,
			Vector2(10.0, 32.0), Vector2(156.0, 28.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())
		name_label.clip_text = true
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_artifact_slot_names.append(name_label)

		var pill: Panel = CyberUI.make_pill(card, "無", CyberUI.GOLD,
			Vector2(10.0, 66.0), Vector2(64.0, 22.0), 13, false, CyberUI.mono_font())
		_artifact_slot_pills.append(pill)

	# 下排（y = 106，548×76）：Hades 神威充能主槽
	var divine_card: Control = CyberUI.add_chamfer_frame(
		dock, Rect2(0.0, 106.0, 548.0, 76.0),
		CyberUI.GOLD, Color(0.042, 0.044, 0.078, 0.88), 10.0, true)

	CyberUI.make_pill(divine_card, "神威", CyberUI.GOLD,
		Vector2(12.0, 10.0), Vector2(52.0, 24.0), 14, true, CyberUI.heading_font())
	_divine_name_label = CyberUI.make_label(divine_card, "天尊法相・—", 20, CyberUI.GOLD,
		Vector2(72.0, 8.0), Vector2(262.0, 28.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())
	_divine_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

	_divine_ready_pill = CyberUI.make_pill(divine_card, "Q / 右鍵 · 釋放神威", CyberUI.VERMILION,
		Vector2(338.0, 9.0), Vector2(198.0, 26.0), 14, true, CyberUI.heading_font())
	_style_vermilion_gold_pill(_divine_ready_pill, "Q / 右鍵 · 釋放神威")
	_divine_ready_pill.visible = false

	_divine_charge_bar = CyberUI.create_bar(divine_card, Vector2(12.0, 48.0), Vector2(452.0, 14.0), CyberUI.GOLD, true)
	_divine_charge_text = CyberUI.make_label(divine_card, "0%", 18, CyberUI.GOLD,
		Vector2(470.0, 43.0), Vector2(66.0, 24.0), HORIZONTAL_ALIGNMENT_RIGHT, 0, CyberUI.mono_font())

func _update_divine_pulse(delta: float) -> void:
	if _artifact_panel == null or not _artifact_panel.visible or _divine_ready_pill == null:
		return
	if not _divine_ready_pill.visible:
		return
	_divine_pulse += delta
	_divine_ready_pill.modulate.a = 0.65 + 0.35 * (0.5 + 0.5 * sin(_divine_pulse * 5.5))

func _apply_hud_mode_visibility() -> void:
	var artifact_mode: bool = GameManager.is_artifact_mode()
	if _weapon_panel != null:
		_weapon_panel.visible = not artifact_mode
	if _artifact_panel != null:
		_artifact_panel.visible = artifact_mode
	# 右下角操作提示條同步：煉器模式把「Q 切武」改標成「Q / 右鍵 神威」。
	if _help_label != null:
		_help_label.text = HELP_TEXT_ARTIFACT if artifact_mode else HELP_TEXT_STANDARD
	if artifact_mode:
		_refresh_artifact_panel()

func _refresh_artifact_panel() -> void:
	var player: Node = _find_player()
	if _artifact_panel == null:
		return
	var parts: Array = []
	if player != null:
		var raw: Variant = player.get("artifact_parts")
		if raw is Array:
			parts = raw as Array
	for i: int in range(3):
		var part: ArtifactPartData = null
		if i < parts.size():
			part = parts[i] as ArtifactPartData
		var accent: Color = part.rarity_color() if part != null else COLOR_DIM
		_style_chamfer_frame(
			_artifact_slot_cards[i],
			accent,
			Color(0.036, 0.042, 0.072, 0.88),
			Color(accent.r, accent.g, accent.b, 0.42 if part != null else 0.16))
		_artifact_slot_bars[i].color = accent
		if i < _artifact_slot_rarities.size():
			if part == null:
				_artifact_slot_rarities[i].text = ""
			else:
				_artifact_slot_rarities[i].text = part.rarity_name()
				_artifact_slot_rarities[i].add_theme_color_override("font_color", accent.lightened(0.22))
		if part == null:
			_artifact_slot_names[i].text = "—"
			_artifact_slot_names[i].add_theme_color_override("font_color", COLOR_DIM)
			CyberUI.update_pill(_artifact_slot_pills[i], "無", COLOR_DIM, false)
			continue
		_artifact_slot_names[i].text = part.part_name
		_artifact_slot_names[i].add_theme_color_override("font_color", accent.lightened(0.25))
		CyberUI.update_pill(_artifact_slot_pills[i], part.element_label(), part.element_color(), true)

	var skill_name: String = "—"
	if player != null:
		var raw_skill: Variant = player.get("divine_skill")
		if raw_skill is Dictionary:
			skill_name = String((raw_skill as Dictionary).get("name", "—"))
	if _divine_name_label != null:
		_divine_name_label.text = "天尊法相・%s" % skill_name
	_refresh_divine_only()

## 只刷新神威充能條／文字／就緒徽章（充能事件高頻呼叫，避免重建部件卡樣式）。
func _refresh_divine_only() -> void:
	var ratio: float = clampf(_divine_charge_value / 100.0, 0.0, 1.0)
	var ready: bool = _divine_charge_value >= 99.5
	var bar_color: Color = CyberUI.GOLD.lightened(0.18) if ready else CyberUI.GOLD
	CyberUI.set_bar_ratio(_divine_charge_bar, ratio, bar_color)
	if _divine_charge_text != null:
		_divine_charge_text.text = "100%" if ready else "%d%%" % int(round(_divine_charge_value))
		_divine_charge_text.add_theme_color_override("font_color", Color("#FFE8A3") if ready else CyberUI.GOLD)
	if _divine_ready_pill != null:
		_divine_ready_pill.visible = ready

# ---------------------------------------------------------------------------
# 6. 中央事件橫幅（Hades 風格水平漸層朱曜緞帶 ＋ 上下金線）
# ---------------------------------------------------------------------------
func _build_banner() -> void:
	_banner_root = Control.new()
	_banner_root.name = "EventBanner"
	_banner_root.position = Vector2(410.0, 210.0)
	_banner_root.size = Vector2(1100.0, 68.0)
	_banner_root.pivot_offset = Vector2(550.0, 34.0)
	_banner_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_root.visible = false
	_root.add_child(_banner_root)

	var bg: TextureRect = TextureRect.new()
	bg.size = _banner_root.size
	bg.texture = _make_horizontal_fade_texture(Color(0.082, 0.022, 0.044, 0.88), 0.16)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_root.add_child(bg)

	CyberUI.add_divider(_banner_root, Vector2(90.0, 0.0), 920.0, CyberUI.GOLD)
	CyberUI.add_divider(_banner_root, Vector2(90.0, 67.0), 920.0, CyberUI.GOLD)

	_banner = CyberUI.make_label(_banner_root, "", 34, Color("#FFE8A3"),
		Vector2(48.0, 6.0), Vector2(1004.0, 56.0),
		HORIZONTAL_ALIGNMENT_CENTER, 6, CyberUI.title_font())

# ---------------------------------------------------------------------------
# 7. 右下：極簡低干擾鍵位提示細條
# ---------------------------------------------------------------------------
func _build_help() -> void:
	var strip: Control = Control.new()
	strip.name = "HelpStrip"
	strip.position = HELP_STRIP.position
	strip.size = HELP_STRIP.size
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(strip)

	var bg: ColorRect = ColorRect.new()
	bg.size = HELP_STRIP.size
	bg.color = Color(0.024, 0.028, 0.050, 0.62)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(bg)

	var top_line: ColorRect = ColorRect.new()
	top_line.size = Vector2(HELP_STRIP.size.x, 1.0)
	top_line.color = CyberUI.HAIRLINE
	top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(top_line)

	var accent_tick: ColorRect = ColorRect.new()
	accent_tick.size = Vector2(56.0, 1.0)
	accent_tick.color = Color(CyberUI.CYAN.r, CyberUI.CYAN.g, CyberUI.CYAN.b, 0.65)
	accent_tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(accent_tick)

	_help_label = CyberUI.make_label(strip,
		HELP_TEXT_ARTIFACT if GameManager.is_artifact_mode() else HELP_TEXT_STANDARD,
		15, COLOR_DIM, Vector2(10.0, 2.0), Vector2(HELP_STRIP.size.x - 20.0, 26.0),
		HORIZONTAL_ALIGNMENT_CENTER, 0, CyberUI.mono_font())

# ---------------------------------------------------------------------------
# 訊號
# ---------------------------------------------------------------------------
func _connect_signals() -> void:
	EventBus.player_health_changed.connect(_on_health_changed)
	EventBus.player_shield_changed.connect(_on_shield_changed)
	EventBus.player_mp_changed.connect(_on_mp_changed)
	EventBus.weapon_changed.connect(_on_weapon_changed)
	EventBus.resonance_triggered.connect(_on_resonance_triggered)
	EventBus.resonance_cooldown_changed.connect(_on_resonance_cooldown_changed)
	EventBus.currency_changed.connect(_on_currency_changed)
	EventBus.floor_changed.connect(_on_floor_changed)
	EventBus.kills_changed.connect(_on_kills_changed)
	EventBus.minimap_updated.connect(_on_minimap_updated)
	EventBus.room_explored.connect(_on_room_explored)
	EventBus.boss_spawned.connect(_on_boss_spawned)
	EventBus.boss_hp_changed.connect(_on_boss_hp_changed)
	EventBus.boss_defeated.connect(_on_boss_defeated)
	EventBus.talisman_pins_changed.connect(_on_talisman_pins_changed)
	EventBus.talisman_array_triggered.connect(_on_talisman_array_triggered)
	EventBus.graze_charge_changed.connect(_on_graze_charge_changed)
	EventBus.graze_shield_restored.connect(_on_graze_shield_restored)
	EventBus.hexagram_activated.connect(_on_hexagram_activated)
	EventBus.run_started.connect(_on_run_started)
	EventBus.character_changed.connect(_on_character_changed)
	EventBus.game_mode_changed.connect(_on_mode_changed)
	EventBus.artifact_parts_changed.connect(_on_artifact_parts_changed)
	EventBus.divine_charge_changed.connect(_on_divine_charge_changed)
	EventBus.divine_triggered.connect(_on_divine_triggered)

func _on_character_changed(class_id: String, _class_label: String) -> void:
	_refresh_hero_portrait(class_id)

func _on_mode_changed(_mode: String) -> void:
	_apply_hud_mode_visibility()
	_refresh_world_header(_floor_number)

func _on_artifact_parts_changed(_parts: Array) -> void:
	_refresh_artifact_panel()

func _on_divine_charge_changed(charge: float, max_charge: float) -> void:
	_divine_charge_value = clampf(charge, 0.0, maxf(max_charge, 1.0))
	_refresh_divine_only()

func _on_divine_triggered(_skill_id: String, skill_name: String) -> void:
	flash_message("天尊法相 ▸ %s" % skill_name)
	AudioManager.play_sfx("hexagram", 0.9, -4.0)

func _on_health_changed(hp: int, hp_max: int) -> void:
	_hp_value.text = "%d/%d" % [hp, hp_max]
	var ratio: float = float(hp) / float(maxi(hp_max, 1))
	CyberUI.set_bar_ratio(_hp_bar, ratio)

func _on_shield_changed(shield: int, shield_max: int) -> void:
	_shield_value.text = "%d/%d" % [shield, shield_max]
	var ratio: float = float(shield) / float(maxi(shield_max, 1))
	CyberUI.set_bar_ratio(_shield_bar, ratio)

func _on_mp_changed(mp: int, mp_max: int) -> void:
	_mp_value.text = "%d/%d" % [mp, mp_max]
	var ratio: float = float(mp) / float(maxi(mp_max, 1))
	CyberUI.set_bar_ratio(_mp_bar, ratio)

func _on_currency_changed(total: int, _delta: int) -> void:
	_coin_label.text = "×%d" % total
	var tween: Tween = create_tween()
	tween.tween_property(_coin_label, "scale", Vector2(1.18, 1.18), 0.06)
	tween.tween_property(_coin_label, "scale", Vector2.ONE, 0.14)

func _on_floor_changed(floor_number: int) -> void:
	_floor_number = floor_number
	_current_boss_name = ""
	_refresh_world_header(floor_number)
	if _boss_root != null:
		_boss_root.visible = false
	var artifact: bool = GameManager.is_artifact_mode()
	if artifact:
		# 防禦性同步：換層後（含煉器爐暫停流恢復）保證法器面板狀態與玩家一致。
		_refresh_artifact_panel()
	if not WorldTheme.is_world_start_floor(floor_number, artifact) \
			and not WorldTheme.is_boss_floor(floor_number, artifact):
		flash_message("深入 %s" % WorldTheme.format_full_title(floor_number, artifact))

func _on_kills_changed(total: int) -> void:
	_kills = total
	if _kills_label != null:
		_kills_label.text = str(_kills)

func _format_floor_text(floor_number: int) -> String:
	if GameManager.is_artifact_mode():
		if WorldTheme.is_final_floor(floor_number, true):
			return "終局 · %d/%d" % [floor_number, DungeonGenerator.FINAL_FLOOR]
		return "%s · %d/%d" % [
			WorldTheme.format_stage_code(floor_number, true),
			floor_number,
			DungeonGenerator.FINAL_FLOOR,
		]
	return "第 %s 層" % WorldTheme.format_stage_code(floor_number, false)

func _refresh_world_header(floor_number: int) -> void:
	var artifact: bool = GameManager.is_artifact_mode()
	var theme: Dictionary = WorldTheme.for_floor(floor_number, artifact)
	var world_name: String = str(theme.get("name", "壹・霓虹城隍"))
	var raw_accent: Variant = theme.get("accent_color", COLOR_EDGE)
	var accent: Color = raw_accent if raw_accent is Color else COLOR_EDGE
	if _world_pill != null:
		CyberUI.update_pill(_world_pill, world_name, accent, false)
	if _floor_pill != null:
		CyberUI.update_pill(_floor_pill, _format_floor_text(floor_number), CyberUI.GOLD, false)

func _update_run_label() -> void:
	_refresh_world_header(_floor_number)
	if _kills_label != null:
		_kills_label.text = str(_kills)

## 對外：在畫面中上方顯示帶縮放進場動畫的儀式符籙橫幅。
func flash_message(text: String) -> void:
	if _banner == null or _banner_root == null:
		return
	_banner.text = text
	_banner_root.visible = true
	_banner_root.modulate.a = 1.0
	_banner_root.scale = Vector2(0.92, 0.92)
	_banner_left = BANNER_TIME
	var tw: Tween = create_tween()
	tw.tween_property(_banner_root, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_weapon_changed(slot: int, weapon_name: String, element_name: String) -> void:
	if slot < 0 or slot >= _slot_name.size():
		return
	var color: Color = CyberUI.element_color(element_name)
	_slot_accents[slot] = color
	_slot_name[slot].text = weapon_name
	_slot_bars[slot].color = color
	_active_slot = slot
	CyberUI.update_pill(_slot_element_pills[slot], CyberUI.element_label(element_name), color, true)
	_set_weapon_icon(slot, weapon_name, color)
	_highlight_active_slot()

func _set_weapon_icon(slot: int, weapon_name: String, fallback_color: Color) -> void:
	var key: String = ArtLibrary.weapon_key(weapon_name)
	var tex: Texture2D = null
	if key != "":
		var path: String = ArtLibrary.path_for_key(key)
		if ArtLibrary.exists(path):
			tex = load(path) as Texture2D
	if tex != null:
		_slot_icons[slot].texture = tex
		_slot_icons[slot].visible = true
		_slot_fallback_dots[slot].visible = false
	else:
		_slot_icons[slot].visible = false
		_slot_fallback_dots[slot].color = fallback_color
		_slot_fallback_dots[slot].visible = true

func _on_resonance_triggered(seal_name: String) -> void:
	flash_message("雙武結印 ▸ " + seal_name)

func _on_talisman_pins_changed(count: int, max_count: int) -> void:
	_pin_count = count
	var can_detonate: bool = count >= 3
	for i: int in range(_pin_pips.size()):
		if i < count:
			_pin_pips[i].color = CyberUI.GOLD if can_detonate else CyberUI.CYAN
			if i < _pin_outlines.size():
				_pin_outlines[i].default_color = CyberUI.VERMILION if can_detonate else Color(CyberUI.CYAN.r, CyberUI.CYAN.g, CyberUI.CYAN.b, 0.72)
		else:
			_pin_pips[i].color = Color(1.0, 1.0, 1.0, 0.10)
			if i < _pin_outlines.size():
				_pin_outlines[i].default_color = Color(CyberUI.GOLD.r, CyberUI.GOLD.g, CyberUI.GOLD.b, 0.30)
	if _pin_ready_pill != null:
		_pin_ready_pill.visible = can_detonate
	if _pin_status != null:
		_pin_status.visible = not can_detonate
		if count <= 0:
			_pin_status.text = "0/%d · F 投釘" % max_count
		elif count == 1:
			_pin_status.text = "1/%d · 增幅靈樞" % max_count
		elif count == 2:
			_pin_status.text = "2/%d · 雷索截彈" % max_count
		else:
			_pin_status.text = "%d/%d · X 收陣" % [count, max_count]

func _on_talisman_array_triggered(form_name: String, enemies_hit: int, bullets_converted: int) -> void:
	if bullets_converted > 0:
		flash_message("%s ▸ 傷敵 %d · 化彈 %d" % [form_name, enemies_hit, bullets_converted])
	else:
		flash_message("%s ▸ 傷敵 %d" % [form_name, enemies_hit])

func _on_graze_charge_changed(charge: float, max_charge: float) -> void:
	if _graze_bar.is_empty() or _graze_value == null:
		return
	var ratio: float = clampf(charge / maxf(max_charge, 0.01), 0.0, 1.0)
	CyberUI.set_bar_ratio(_graze_bar, ratio, CyberUI.MINT.lerp(CyberUI.GOLD, ratio))
	_graze_value.text = "擦彈 %d%%" % int(round(ratio * 100.0))

func _on_graze_shield_restored() -> void:
	if _graze_value != null:
		_graze_value.text = "護體 +1！"
		_graze_value.add_theme_color_override("font_color", CyberUI.GOLD)
		var tween: Tween = create_tween()
		tween.tween_interval(0.55)
		tween.tween_callback(func() -> void:
			if is_instance_valid(_graze_value):
				_graze_value.add_theme_color_override("font_color", CyberUI.MINT)
		)

func _on_hexagram_activated(_hex_id: String, hex_name: String) -> void:
	var short_name: String = hex_name.split("・")[0]
	if not _active_hexes.has(short_name):
		_active_hexes.append(short_name)
	_refresh_hex_label()
	flash_message("天機起卦 ▸ " + hex_name)

func _on_run_started() -> void:
	_current_boss_name = ""
	_active_hexes.clear()
	_refresh_hex_label()
	_on_talisman_pins_changed(0, TalismanArray.MAX_PINS)
	_on_graze_charge_changed(0.0, 1.0)
	_refresh_hero_portrait(GameManager.selected_character_id)

func _refresh_hex_label() -> void:
	if _hex_label == null or _hex_panel == null:
		return
	if _active_hexes.is_empty():
		_hex_label.visible = false
		_hex_panel.visible = false
		return
	_hex_label.text = "◈ 卦象改寫：" + " · ".join(_active_hexes)
	_hex_label.visible = true
	_hex_panel.visible = true

func _on_resonance_cooldown_changed(left: float, _total: float) -> void:
	if left <= 0.0 and _resonance_label != null:
		var tween: Tween = create_tween()
		tween.tween_property(_resonance_label, "scale", Vector2(1.12, 1.12), 0.08)
		tween.tween_property(_resonance_label, "scale", Vector2.ONE, 0.14)

# ---------------------------------------------------------------------------
# 每幀更新
# ---------------------------------------------------------------------------
func _update_banner(delta: float) -> void:
	if _banner_left <= 0.0 or _banner_root == null:
		return
	_banner_left -= delta
	if _banner_left <= 0.0:
		_banner_root.visible = false
		return
	_banner_root.modulate.a = clampf(_banner_left / 0.35, 0.0, 1.0)

func _update_pin_pulse(delta: float) -> void:
	if _pin_ready_pill == null or not _pin_ready_pill.visible:
		return
	_pin_pulse += delta
	_pin_ready_pill.modulate.a = 0.72 + 0.28 * (0.5 + 0.5 * sin(_pin_pulse * 7.0))

func _update_resonance(delta: float) -> void:
	var player: Node = _find_player()
	var left: float = 0.0
	var total: float = FALLBACK_RESONANCE_TOTAL
	if player != null:
		left = float(player.call("resonance_cooldown_left"))
		total = float(player.call("resonance_cooldown_total"))

	var ratio: float = 1.0 if total <= 0.0 else clampf(1.0 - left / total, 0.0, 1.0)
	if left <= 0.0:
		_ready_pulse += delta
		var pulse: float = 0.5 + 0.5 * sin(_ready_pulse * 5.5)
		CyberUI.set_bar_ratio(_resonance_bar, 1.0, CyberUI.GOLD.lerp(Color.WHITE, 0.25 * pulse))
		_resonance_label.text = "雙武結印・就緒"
		_resonance_label.add_theme_color_override("font_color", CyberUI.GOLD)
	else:
		_ready_pulse = 0.0
		CyberUI.set_bar_ratio(_resonance_bar, ratio, CyberUI.CYAN)
		_resonance_label.text = "結印 %.1fs" % left
		_resonance_label.add_theme_color_override("font_color", CyberUI.TEXT_SOFT)

func _update_dash(delta: float) -> void:
	var player: Node = _find_player()
	var left: float = 0.0
	var total: float = 4.5
	var skill_name: String = "技能"
	if player != null:
		left = float(player.call("dash_cooldown_left"))
		total = float(player.call("dash_cooldown_total"))
		skill_name = String(player.call("skill_display_name"))

	var short_skill: String = skill_name.split("・")[0]
	var ratio: float = 1.0 if total <= 0.0 else clampf(1.0 - left / total, 0.0, 1.0)
	if left <= 0.0:
		_dash_ready_pulse += delta
		var pulse: float = 0.5 + 0.5 * sin(_dash_ready_pulse * 5.5)
		CyberUI.set_bar_ratio(_dash_bar, 1.0, CyberUI.CYAN.lerp(Color.WHITE, 0.24 * pulse))
		_dash_label.text = "%s・就緒" % short_skill
		_dash_label.add_theme_color_override("font_color", CyberUI.CYAN)
	else:
		_dash_ready_pulse = 0.0
		CyberUI.set_bar_ratio(_dash_bar, ratio, CyberUI.GOLD)
		_dash_label.text = "%s %.1fs" % [short_skill, left]
		_dash_label.add_theme_color_override("font_color", CyberUI.TEXT_SOFT)

# ---------------------------------------------------------------------------
# 初始同步與英雄肖像
# ---------------------------------------------------------------------------
func _sync_from_player() -> void:
	var player: Node = _find_player()
	if player == null:
		return

	var char_data: CharacterData = player.get("character") as CharacterData
	var class_id: String = char_data.class_id if char_data != null else GameManager.selected_character_id
	_refresh_hero_portrait(class_id)

	_on_health_changed(int(player.get("hp")), maxi(int(player.get("max_hp")), 1))
	_on_shield_changed(int(player.get("shield")), maxi(int(player.get("max_shield")), 1))
	_on_mp_changed(int(player.get("mp")), maxi(int(player.get("max_mp")), 1))
	_on_currency_changed(int(player.get("currency")), 0)
	_on_graze_charge_changed(float(player.call("graze_charge")), 1.0)
	_on_talisman_pins_changed(int(player.call("talisman_pin_count")), TalismanArray.MAX_PINS)

	_active_hexes.clear()
	var stacks: Variant = player.get("perk_stacks")
	if stacks is Dictionary:
		for perk_id: String in (stacks as Dictionary).keys():
			if PerkLibrary.is_hexagram(perk_id):
				var perk: PerkData = PerkLibrary.find_by_id(perk_id)
				if perk != null:
					_active_hexes.append(perk.perk_name.split("・")[0])
	_refresh_hex_label()

	var slots: Array = player.get("slots")
	for i: int in range(mini(slots.size(), 2)):
		var weapon: WeaponData = slots[i] as WeaponData
		if weapon != null:
			_on_weapon_changed(i, weapon.weapon_name, weapon.element_name())

	_active_slot = int(player.get("active_slot"))
	_highlight_active_slot()
	_update_resonance(0.0)
	_update_dash(0.0)
	# Phase 11.3：依模式切換左下角面板並同步神威充能。
	_apply_hud_mode_visibility()
	_divine_charge_value = float(player.get("divine_charge"))
	_refresh_divine_only()

	_floor_number = GameManager.current_floor
	_kills = GameManager.kills
	_update_run_label()

func _refresh_hero_portrait(class_id: String) -> void:
	if _portrait_tex == null or _portrait_fallback == null:
		return
	var resolved_id: String = class_id if class_id != "" else GameManager.selected_character_id
	var data: CharacterData = CharacterLibrary.find(resolved_id)
	var accent: Color = data.primary_color if data != null else CyberUI.CYAN

	_style_chamfer_frame(
		_portrait_frame, accent, Color(0.022, 0.026, 0.048, 0.94),
		Color(accent.r, accent.g, accent.b, 0.32), 0.96, 0.24)

	if _portrait_tag != null and data != null:
		var parts: PackedStringArray = data.class_label.split("・")
		_portrait_tag.text = parts[parts.size() - 1] if parts.size() > 1 else data.class_label.left(2)
		_portrait_tag.add_theme_color_override("font_color", accent.lightened(0.28))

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

func _highlight_active_slot() -> void:
	for i: int in range(_slot_name.size()):
		var active: bool = i == _active_slot
		var accent: Color = _slot_accents[i] if i < _slot_accents.size() else COLOR_EDGE
		_slot_name[i].add_theme_color_override("font_color", COLOR_TEXT if active else COLOR_DIM)
		_slot_cards[i].modulate = Color(1.0, 1.0, 1.0, 1.0) if active else Color(0.76, 0.80, 0.88, 0.72)
		_style_chamfer_frame(
			_slot_cards[i],
			accent,
			Color(0.048, 0.058, 0.102, 0.94) if active else Color(0.030, 0.035, 0.060, 0.82),
			Color(accent.r, accent.g, accent.b, 0.45) if active else CyberUI.HAIRLINE,
			0.96 if active else 0.25,
			0.26 if active else 0.06)
		_slot_bars[i].color = accent if active else Color(accent.r, accent.g, accent.b, 0.25)

# ---------------------------------------------------------------------------
# 繪製與樣式輔助
# ---------------------------------------------------------------------------
func _style_chamfer_frame(frame: Control, accent: Color, bg: Color,
		perimeter_color: Color, edge_alpha: float = 0.96, glow_alpha: float = 0.22) -> void:
	if frame == null or frame.get_child_count() < 2:
		return
	var body: Polygon2D = frame.get_child(0) as Polygon2D
	if body != null:
		body.color = bg
	var perimeter: Line2D = frame.get_child(1) as Line2D
	if perimeter != null:
		perimeter.default_color = perimeter_color
	if frame.get_child_count() >= 4:
		var glow: Line2D = frame.get_child(2) as Line2D
		if glow != null:
			glow.default_color = Color(accent.r, accent.g, accent.b, glow_alpha)
		var edge: Line2D = frame.get_child(3) as Line2D
		if edge != null:
			edge.default_color = Color(accent.r, accent.g, accent.b, edge_alpha)

func _style_vermilion_gold_pill(pill: Panel, text: String) -> void:
	if pill == null:
		return
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(CyberUI.VERMILION.r, CyberUI.VERMILION.g, CyberUI.VERMILION.b, 0.38)
	style.border_color = CyberUI.GOLD
	style.set_border_width_all(1)
	style.corner_radius_top_left = 2
	style.corner_radius_top_right = 2
	style.corner_radius_bottom_left = 2
	style.corner_radius_bottom_right = 2
	style.shadow_color = Color(CyberUI.VERMILION.r, CyberUI.VERMILION.g, CyberUI.VERMILION.b, 0.35)
	style.shadow_size = 6
	pill.add_theme_stylebox_override("panel", style)
	var label: Label = pill.get_node_or_null("Label") as Label
	if label != null:
		label.text = text
		label.add_theme_color_override("font_color", Color("#FFE8A3"))

func _make_horizontal_fade_texture(center_color: Color, edge_stop: float = 0.14) -> GradientTexture1D:
	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, edge_stop, 1.0 - edge_stop, 1.0])
	var transparent: Color = Color(center_color.r, center_color.g, center_color.b, 0.0)
	grad.colors = PackedColorArray([transparent, center_color, center_color, transparent])
	var tex: GradientTexture1D = GradientTexture1D.new()
	tex.gradient = grad
	tex.width = 256
	return tex

func _find_player() -> Node:
	return get_tree().get_first_node_in_group("player")

func _circle_points(radius: float, segments: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(segments + 1):
		var a: float = TAU * float(i) / float(segments)
		points.append(Vector2(cos(a), sin(a)) * radius)
	return points
