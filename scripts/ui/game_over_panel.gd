class_name GameOverPanel
extends CanvasLayer
## 死亡與飛升結算畫面（Hades / Sekiro 全幅寬儀式感橫幅結算）。
##
## 保持既有契約：
##   - 群組 `"game_over_panel"`、`PROCESS_MODE_ALWAYS`、`layer = 21`
##   - `signal restart_requested`、`signal title_requested`
##   - `open(floor_number: int, kills: int)` / `open_victory(...)` / `close()` / `restart_run` 快捷鍵。

signal restart_requested
signal title_requested

var _root: Control
var _modal: Panel
var _failure_dim: ColorRect
var _floor_value: Label
var _floor_world_label: Label
var _kills_value: Label
var _hint: Label
var _pulse: float = 0.0

# --- Phase 11.4：金色飛升勝利結算 ---
var _victory_root: Control
var _v_floor: Label
var _v_floor_sub: Label
var _v_kills: Label
var _v_archetype: Label
var _v_divine: Label
var _v_part_labels: Array[Label] = []
var _v_hint: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if layer == 1:
		layer = 21
	add_to_group("game_over_panel")
	_build()
	visible = false

func _process(delta: float) -> void:
	if not visible:
		return
	_pulse += delta
	if _hint != null and _hint.is_visible_in_tree():
		_hint.modulate.a = 0.55 + 0.45 * (0.5 + 0.5 * sin(_pulse * 4.2))
	if _v_hint != null and _v_hint.is_visible_in_tree():
		_v_hint.modulate.a = 0.55 + 0.45 * (0.5 + 0.5 * sin(_pulse * 4.2))
	if Input.is_action_just_pressed("restart_run"):
		_request_restart()

func open(floor_number: int, kills: int) -> void:
	# 失敗結算：還原赤紅主題並隱藏勝利區塊（契約不變）。
	_floor_value.text = "第 %d 層" % floor_number
	if _floor_world_label != null:
		var artifact: bool = GameManager.is_artifact_mode()
		var theme: Dictionary = WorldTheme.for_floor(floor_number, artifact)
		var raw_accent: Variant = theme.get("accent_color", CyberUI.GOLD)
		var accent: Color = raw_accent if raw_accent is Color else CyberUI.GOLD
		_floor_world_label.text = WorldTheme.format_full_title(floor_number, artifact)
		_floor_world_label.add_theme_color_override("font_color", accent.lightened(0.22))
	_kills_value.text = "%d 隻" % kills
	_pulse = 0.0
	if _victory_root != null:
		_victory_root.visible = false
	if _failure_dim != null:
		_failure_dim.visible = true
	if _modal != null:
		_modal.visible = true
	visible = true
	if _modal != null:
		_modal.scale = Vector2(1.0, 0.90)
		_modal.modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.set_parallel(true)
		tw.tween_property(_modal, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_modal, "modulate:a", 1.0, 0.20)

## Phase 11.4：煉器模式終局層（DungeonGenerator.FINAL_FLOOR）通關的「太古飛升・天道破譯」金色結算。
func open_victory(floor_number: int, kills: int, archetype: String, parts: Array,
		divine_name: String) -> void:
	_pulse = 0.0
	if _failure_dim != null:
		_failure_dim.visible = false
	if _modal != null:
		_modal.visible = false
	if _victory_root == null:
		return
	_victory_root.visible = true
	if _v_floor != null:
		_v_floor.text = "第 %d 層" % floor_number
	if _v_floor_sub != null:
		_v_floor_sub.text = "四大天關全破 · 太古天庭"
	if _v_kills != null:
		_v_kills.text = "%d 隻" % kills
	if _v_archetype != null:
		_v_archetype.text = _archetype_label(archetype)
	if _v_divine != null:
		_v_divine.text = "天尊法相・%s" % divine_name
	for i: int in range(_v_part_labels.size()):
		var label: Label = _v_part_labels[i]
		var part: ArtifactPartData = null
		if i < parts.size():
			part = parts[i] as ArtifactPartData
		if part == null:
			label.text = "%s　—　（空）" % ArtifactPartData.SLOT_NAMES[i]
			label.add_theme_color_override("font_color", CyberUI.TEXT_DIM)
			continue
		label.text = "【%s】%s　·　%s" % [
			part.rarity_name(), part.part_name, part.element_label()]
		label.add_theme_color_override("font_color", part.rarity_color().lightened(0.18))
	visible = true
	var tw: Tween = create_tween()
	_victory_root.modulate.a = 0.0
	tw.tween_property(_victory_root, "modulate:a", 1.0, 0.30)

func _archetype_label(archetype: String) -> String:
	match archetype:
		ArtifactAssembler.ARCHETYPE_GUN:
			return "鎮煞符槍"
		ArtifactAssembler.ARCHETYPE_BAGUA:
			return "八卦算器"
		_:
			return "雷擊飛劍"

func close() -> void:
	visible = false

func _request_restart() -> void:
	if not visible:
		return
	visible = false
	restart_requested.emit()

## 返回標題畫面：關閉結算卡後交由場景端切換到 `TitleScreen.tscn`。
func _request_title() -> void:
	if not visible:
		return
	visible = false
	title_requested.emit()

# ---------------------------------------------------------------------------
# 程式生成 UI
# ---------------------------------------------------------------------------
func _make_band_style(bg: Color, border: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.border_width_left = 0
	style.border_width_right = 0
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.72)
	style.shadow_offset = Vector2(0.0, 0.0)
	style.shadow_size = 24
	return style

func _add_full_hairline(parent: Control, y: float, color: Color) -> void:
	var line: ColorRect = ColorRect.new()
	line.position = Vector2(0.0, y)
	line.size = Vector2(1920.0, 1.0)
	line.color = color
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)

func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = CyberUI.build_theme()
	add_child(_root)

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.018, 0.008, 0.016, 0.86)
	dim.size = Vector2(1920.0, 1080.0)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	_failure_dim = dim

	# 全幅寬墨紅儀式感橫幅（Hades / Sekiro 風格）
	var band_rect: Rect2 = Rect2(0.0, 230.0, 1920.0, 620.0)
	_modal = Panel.new()
	_modal.name = "FailureBand"
	_modal.position = band_rect.position
	_modal.size = band_rect.size
	_modal.pivot_offset = band_rect.size * 0.5
	_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal.add_theme_stylebox_override(
		"panel", _make_band_style(Color(0.036, 0.016, 0.028, 0.94), CyberUI.VERMILION))
	_root.add_child(_modal)

	# 上下雙道 1px 淡金內細線
	_add_full_hairline(_modal, 8.0, Color(CyberUI.GOLD.r, CyberUI.GOLD.g, CyberUI.GOLD.b, 0.26))
	_add_full_hairline(_modal, band_rect.size.y - 9.0, Color(CyberUI.GOLD.r, CyberUI.GOLD.g, CyberUI.GOLD.b, 0.26))

	# 主標「道 體 潰 散」＋ 旁側朱印「身殞」＋ 英文副標
	CyberUI.make_label(_modal, "道 體 潰 散", 68, Color("#FFD6DC"),
		Vector2(0.0, 44.0), Vector2(1920.0, 88.0), HORIZONTAL_ALIGNMENT_CENTER, 10, CyberUI.title_font())
	CyberUI.make_seal_stamp(
		_modal, "身殞", Vector2(1172.0, 56.0), Vector2(64.0, 64.0), 22, CyberUI.VERMILION)
	CyberUI.make_label(_modal, "SYSTEM TERMINATED  //  NEURAL LINK SEVERED", 18, Color("#C98392"),
		Vector2(0.0, 138.0), Vector2(1920.0, 28.0), HORIZONTAL_ALIGNMENT_CENTER, 0, CyberUI.cyber_latin_font())

	CyberUI.add_divider(_modal, Vector2(560.0, 184.0), 800.0, CyberUI.VERMILION)

	# 雙欄極簡戰績區（中央 1px 細直線分隔）
	var stat_sep: ColorRect = ColorRect.new()
	stat_sep.position = Vector2(960.0, 218.0)
	stat_sep.size = Vector2(1.0, 144.0)
	stat_sep.color = CyberUI.HAIRLINE
	stat_sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal.add_child(stat_sep)

	# 左欄：到達樓層
	CyberUI.make_label(_modal, "到達樓層", 21, CyberUI.TEXT_DIM,
		Vector2(500.0, 212.0), Vector2(420.0, 30.0), HORIZONTAL_ALIGNMENT_CENTER, 0, CyberUI.heading_font())
	_floor_value = CyberUI.make_label(_modal, "第 1 層", 56, CyberUI.GOLD,
		Vector2(500.0, 246.0), Vector2(420.0, 70.0), HORIZONTAL_ALIGNMENT_CENTER, 4, CyberUI.mono_font())
	_floor_world_label = CyberUI.make_label(_modal, "壹・霓虹城隍 1-1", 20, CyberUI.CYAN.lightened(0.22),
		Vector2(500.0, 326.0), Vector2(420.0, 32.0), HORIZONTAL_ALIGNMENT_CENTER, 0, CyberUI.heading_font())

	# 右欄：斬除妖魔
	CyberUI.make_label(_modal, "斬除妖魔", 21, CyberUI.TEXT_DIM,
		Vector2(1000.0, 212.0), Vector2(420.0, 30.0), HORIZONTAL_ALIGNMENT_CENTER, 0, CyberUI.heading_font())
	_kills_value = CyberUI.make_label(_modal, "0 隻", 56, CyberUI.CYAN,
		Vector2(1000.0, 246.0), Vector2(420.0, 70.0), HORIZONTAL_ALIGNMENT_CENTER, 4, CyberUI.mono_font())
	CyberUI.make_label(_modal, "HOSTILES PURGED", 14, CyberUI.TEXT_DIM,
		Vector2(1000.0, 330.0), Vector2(420.0, 24.0), HORIZONTAL_ALIGNMENT_CENTER, 0, CyberUI.cyber_latin_font())

	# 操作按鈕
	var restart_button: Button = Button.new()
	restart_button.name = "RestartButton"
	restart_button.text = "▸  再入道觀"
	restart_button.size = Vector2(360.0, 72.0)
	restart_button.position = Vector2(590.0, 412.0)
	restart_button.process_mode = Node.PROCESS_MODE_ALWAYS
	restart_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	CyberUI.style_button(restart_button, CyberUI.GOLD, 26, true)
	restart_button.add_theme_color_override("font_color", CyberUI.GOLD)
	restart_button.pressed.connect(_request_restart)
	_modal.add_child(restart_button)

	var title_button: Button = Button.new()
	title_button.name = "TitleButton"
	title_button.text = "⌂  返回標題"
	title_button.size = Vector2(360.0, 72.0)
	title_button.position = Vector2(970.0, 412.0)
	title_button.process_mode = Node.PROCESS_MODE_ALWAYS
	title_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	CyberUI.style_button(title_button, CyberUI.VERMILION, 26, true)
	title_button.add_theme_color_override("font_color", Color("#FF9BB0"))
	title_button.pressed.connect(_request_title)
	_modal.add_child(title_button)

	_hint = CyberUI.make_label(_modal, "按 R 鍵 或點擊上方按鈕返回道觀重整道脈", 21, CyberUI.GOLD,
		Vector2(0.0, 514.0), Vector2(1920.0, 36.0), HORIZONTAL_ALIGNMENT_CENTER)

	_build_victory()

# ---------------------------------------------------------------------------
# Phase 11.4：金色飛升勝利結算（「太古飛升・天道破譯」）
# ---------------------------------------------------------------------------
func _build_victory() -> void:
	_victory_root = Control.new()
	_victory_root.name = "VictoryRoot"
	_victory_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_victory_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_victory_root.theme = CyberUI.build_theme()
	_victory_root.visible = false
	_root.add_child(_victory_root)

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.024, 0.020, 0.010, 0.88)
	dim.size = Vector2(1920.0, 1080.0)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_victory_root.add_child(dim)

	# 全幅寬天庭暗金儀式橫幅
	var band_rect: Rect2 = Rect2(0.0, 140.0, 1920.0, 800.0)
	var band: Panel = Panel.new()
	band.name = "VictoryBand"
	band.position = band_rect.position
	band.size = band_rect.size
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.add_theme_stylebox_override(
		"panel", _make_band_style(Color(0.038, 0.034, 0.024, 0.95), CyberUI.GOLD))
	_victory_root.add_child(band)

	_add_full_hairline(band, 8.0, Color(1.0, 0.92, 0.68, 0.28))
	_add_full_hairline(band, band_rect.size.y - 9.0, Color(1.0, 0.92, 0.68, 0.28))

	# 儀式主標「太 古 飛 升」＋ 朱金落款印「天道破譯」＋ 英文副標
	CyberUI.make_label(band, "太 古 飛 升", 64, Color("#FFE8A3"),
		Vector2(0.0, 32.0), Vector2(1920.0, 84.0), HORIZONTAL_ALIGNMENT_CENTER, 10, CyberUI.title_font())
	CyberUI.make_seal_stamp(
		band, "天道破譯", Vector2(1156.0, 44.0), Vector2(124.0, 56.0), 20, CyberUI.VERMILION)
	CyberUI.make_label(band, "ASCENSION COMPLETE  //  天道核心已破譯 · 太古電子法器完成最終共鳴", 18,
		Color("#E6CFA0"), Vector2(0.0, 120.0), Vector2(1920.0, 28.0),
		HORIZONTAL_ALIGNMENT_CENTER, 0, CyberUI.cyber_latin_font())

	CyberUI.add_divider(band, Vector2(260.0, 164.0), 1400.0, CyberUI.GOLD)

	# 雙欄展示區（左：飛升戰績與神威 ｜ 右：太古法器三部件銘錄）
	var center_sep: ColorRect = ColorRect.new()
	center_sep.position = Vector2(960.0, 196.0)
	center_sep.size = Vector2(1.0, 382.0)
	center_sep.color = Color(CyberUI.GOLD.r, CyberUI.GOLD.g, CyberUI.GOLD.b, 0.26)
	center_sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.add_child(center_sep)

	# --- 左欄：飛升戰績 ---
	CyberUI.make_label(band, "◈ 飛升戰績", 19, CyberUI.GOLD,
		Vector2(260.0, 192.0), Vector2(320.0, 28.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())
	CyberUI.make_label(band, "RUN TELEMETRY", 14, CyberUI.TEXT_DIM,
		Vector2(600.0, 196.0), Vector2(316.0, 24.0), HORIZONTAL_ALIGNMENT_RIGHT, 0, CyberUI.cyber_latin_font())

	CyberUI.make_label(band, "最終層數", 18, CyberUI.TEXT_DIM,
		Vector2(260.0, 236.0), Vector2(316.0, 24.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())
	_v_floor = CyberUI.make_label(band, "第 %d 層" % WorldTheme.ARTIFACT_FINAL_FLOOR, 46, CyberUI.GOLD,
		Vector2(260.0, 262.0), Vector2(316.0, 58.0), HORIZONTAL_ALIGNMENT_LEFT, 4, CyberUI.mono_font())
	_v_floor_sub = CyberUI.make_label(band, "四大天關全破 · 太古天庭", 17, Color("#FFE9A8"),
		Vector2(260.0, 326.0), Vector2(340.0, 26.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())

	CyberUI.make_label(band, "斬殺妖魔", 18, CyberUI.TEXT_DIM,
		Vector2(616.0, 236.0), Vector2(300.0, 24.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())
	_v_kills = CyberUI.make_label(band, "0 隻", 46, CyberUI.CYAN,
		Vector2(616.0, 262.0), Vector2(300.0, 58.0), HORIZONTAL_ALIGNMENT_LEFT, 4, CyberUI.mono_font())

	var left_rule: ColorRect = ColorRect.new()
	left_rule.position = Vector2(260.0, 372.0)
	left_rule.size = Vector2(656.0, 1.0)
	left_rule.color = CyberUI.HAIRLINE
	left_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.add_child(left_rule)

	CyberUI.make_label(band, "法器原型", 19, CyberUI.TEXT_DIM,
		Vector2(260.0, 392.0), Vector2(120.0, 36.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())
	_v_archetype = CyberUI.make_label(band, "雷擊飛劍", 28, CyberUI.MINT,
		Vector2(384.0, 390.0), Vector2(532.0, 40.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())

	# 神威共鳴卡條
	var divine_strip: Panel = Panel.new()
	divine_strip.position = Vector2(260.0, 452.0)
	divine_strip.size = Vector2(656.0, 108.0)
	divine_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var d_style: StyleBoxFlat = StyleBoxFlat.new()
	d_style.bg_color = Color(0.072, 0.060, 0.036, 0.88)
	d_style.border_color = Color(CyberUI.GOLD.r, CyberUI.GOLD.g, CyberUI.GOLD.b, 0.38)
	d_style.set_border_width_all(1)
	d_style.border_width_left = 4
	d_style.corner_radius_top_left = 2
	d_style.corner_radius_top_right = 2
	d_style.corner_radius_bottom_left = 2
	d_style.corner_radius_bottom_right = 2
	divine_strip.add_theme_stylebox_override("panel", d_style)
	band.add_child(divine_strip)

	CyberUI.make_label(divine_strip, "DIVINE RESONANCE  //  最終神威", 14, Color("#D8C392"),
		Vector2(20.0, 14.0), Vector2(616.0, 22.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.cyber_latin_font())
	_v_divine = CyberUI.make_label(divine_strip, "天尊法相・—", 34, CyberUI.GOLD,
		Vector2(20.0, 42.0), Vector2(616.0, 52.0), HORIZONTAL_ALIGNMENT_LEFT, 6, CyberUI.title_font())

	# --- 右欄：太古電子法器三部件銘錄 ---
	CyberUI.make_label(band, "◈ 太古電子法器・三部件銘錄", 19, CyberUI.GOLD,
		Vector2(1004.0, 192.0), Vector2(420.0, 28.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())
	CyberUI.make_label(band, "RELIC MANIFEST", 14, CyberUI.TEXT_DIM,
		Vector2(1420.0, 196.0), Vector2(240.0, 24.0), HORIZONTAL_ALIGNMENT_RIGHT, 0, CyberUI.cyber_latin_font())

	for i: int in range(3):
		var strip: Panel = Panel.new()
		strip.position = Vector2(1004.0, 236.0 + float(i) * 112.0)
		strip.size = Vector2(656.0, 96.0)
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var s_style: StyleBoxFlat = StyleBoxFlat.new()
		s_style.bg_color = Color(0.058, 0.054, 0.044, 0.80)
		s_style.border_color = CyberUI.HAIRLINE
		s_style.border_width_left = 0
		s_style.border_width_top = 0
		s_style.border_width_right = 0
		s_style.border_width_bottom = 1
		strip.add_theme_stylebox_override("panel", s_style)
		band.add_child(strip)

		var bar: ColorRect = ColorRect.new()
		bar.position = Vector2(0.0, 0.0)
		bar.size = Vector2(3.0, 96.0)
		bar.color = CyberUI.GOLD
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.add_child(bar)

		CyberUI.make_label(strip, "0%d  //  %s" % [i + 1, ArtifactPartData.SLOT_NAMES[i]], 14, CyberUI.TEXT_DIM,
			Vector2(20.0, 12.0), Vector2(616.0, 22.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.mono_font())

		var row: Label = CyberUI.make_label(strip, "—", 23, CyberUI.TEXT,
			Vector2(20.0, 38.0), Vector2(616.0, 48.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_v_part_labels.append(row)

	CyberUI.add_divider(band, Vector2(260.0, 598.0), 1400.0, CyberUI.GOLD)

	# 勝利操作按鈕
	var victory_restart: Button = Button.new()
	victory_restart.name = "VictoryRestartButton"
	victory_restart.text = "▸  再啟飛升"
	victory_restart.size = Vector2(360.0, 72.0)
	victory_restart.position = Vector2(590.0, 628.0)
	victory_restart.process_mode = Node.PROCESS_MODE_ALWAYS
	victory_restart.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	CyberUI.style_button(victory_restart, CyberUI.GOLD, 26, true)
	victory_restart.add_theme_color_override("font_color", CyberUI.GOLD)
	victory_restart.pressed.connect(_request_restart)
	band.add_child(victory_restart)

	var victory_title: Button = Button.new()
	victory_title.name = "VictoryTitleButton"
	victory_title.text = "⌂  返回標題"
	victory_title.size = Vector2(360.0, 72.0)
	victory_title.position = Vector2(970.0, 628.0)
	victory_title.process_mode = Node.PROCESS_MODE_ALWAYS
	victory_title.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	CyberUI.style_button(victory_title, CyberUI.CYAN, 26, true)
	victory_title.add_theme_color_override("font_color", CyberUI.CYAN.lightened(0.25))
	victory_title.pressed.connect(_request_title)
	band.add_child(victory_title)

	_v_hint = CyberUI.make_label(band, "按 R 鍵 或點擊上方按鈕返回道觀再啟新程", 21, CyberUI.GOLD,
		Vector2(0.0, 722.0), Vector2(1920.0, 36.0), HORIZONTAL_ALIGNMENT_CENTER)
