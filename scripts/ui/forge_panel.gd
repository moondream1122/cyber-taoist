class_name ForgePanel
extends CanvasLayer
## Phase 11：層間「太上煉器爐」（Hades × Cyberpunk 建築風三欄鍛造介面）。
##
## 保持既有契約：
##   - 群組 `"forge_panel"`、`PROCESS_MODE_ALWAYS`、`layer = 22`、`signal forge_completed`
##   - 常數 `REFORGE_PER_FLOOR`、`FINAL_REFORGE_COUNT`、`UPGRADE_COSTS` 等維持不變
##   - 所有操作即時呼叫 `player.recompile_artifact()`，數值與神威預覽立即刷新。

signal forge_completed

const REFORGE_PER_FLOOR: int = 5
const FINAL_REFORGE_COUNT: int = 8
## 進階品質費用（index = 目前品質 0..5；橙色以上不可再進階）。
const UPGRADE_COSTS: Array[int] = [6, 10, 16, 24, 0, 0]
## 詞條升級費用公式（配合 12 層長征平滑成長：T1→T2=11, T2→T3=16, T3→T4=21, T4→T5=26）。
const AFFIX_UPGRADE_BASE_COST: int = 6
const AFFIX_UPGRADE_STEP_COST: int = 5
const REFORGE_BASE_COST: int = 4

const FRAME_RECT: Rect2 = Rect2(160.0, 62.0, 1600.0, 956.0)
const SLOT_CARD_POS: Vector2 = Vector2(40.0, 220.0)
const SLOT_CARD_SIZE: Vector2 = Vector2(480.0, 154.0)
const SLOT_CARD_GAP: float = 16.0
const AFFIX_PANEL_RECT: Rect2 = Rect2(544.0, 220.0, 488.0, 586.0)
const DIVINE_PANEL_RECT: Rect2 = Rect2(1056.0, 220.0, 504.0, 316.0)

var _root: Control
var _frame: Panel
var _player: Node = null
var _parts: Array = []
var _selected_slot: int = 0
var _selected_affix: int = -1
var _currency: int = 0
var _reforges_left: int = REFORGE_PER_FLOOR
var _floor_reforge_cap: int = REFORGE_PER_FLOOR
var _recycle_count: int = 0
var _recycle_coins: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _subtitle_label: Label
var _footer_label: Label
var _recycle_label: Label
var _coin_label: Label
var _slot_buttons: Array[Button] = []
var _slot_top_bars: Array[ColorRect] = []
var _slot_titles: Array[Label] = []
var _slot_details: Array[Label] = []
var _affix_buttons: Array[Button] = []
var _affix_header: Label
var _red_label: Label
var _divine_name: Label
var _divine_elements: Label
var _divine_desc: Label
var _upgrade_button: Button
var _affix_button: Button
var _reforge_button: Button
var _next_button: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if layer == 1:
		layer = 22
	add_to_group("forge_panel")
	_rng.randomize()
	_build()
	visible = false

func is_open() -> bool:
	return visible

## 開啟煉器爐；`player_ref` 為目前 `Player`，recycle_* 為本層回收統計。
func open(player_ref: Node, recycle_count: int, recycle_coins: int) -> void:
	_player = player_ref
	_recycle_count = recycle_count
	_recycle_coins = recycle_coins
	_selected_slot = 0
	_selected_affix = -1
	var initial_reforges: int = REFORGE_PER_FLOOR
	if player_ref != null and is_instance_valid(player_ref):
		initial_reforges = int(player_ref.get("forge_reforges_left"))
	_floor_reforge_cap = maxi(initial_reforges, REFORGE_PER_FLOOR)
	visible = true
	if _frame != null:
		_frame.pivot_offset = _frame.size * 0.5
		_frame.scale = Vector2(0.95, 0.95)
		_frame.modulate.a = 0.0
		var tween: Tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(_frame, "scale", Vector2.ONE, 0.2) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(_frame, "modulate:a", 1.0, 0.18)
	_refresh()
	AudioManager.play_sfx("divine_cast", 1.0, -8.0)
	if not _slot_buttons.is_empty():
		_slot_buttons[0].grab_focus()

func close() -> void:
	visible = false

# ---------------------------------------------------------------------------
# 版面
# ---------------------------------------------------------------------------
func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.theme = CyberUI.build_theme()
	add_child(_root)

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.018, 0.020, 0.036, 0.88)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	_frame = CyberUI.add_panel(_root, FRAME_RECT, CyberUI.GOLD, CyberUI.BG_VOID, 20.0, 2, true)
	_frame.mouse_filter = Control.MOUSE_FILTER_STOP

	var left_bar: ColorRect = ColorRect.new()
	left_bar.position = Vector2(0.0, 0.0)
	left_bar.size = Vector2(4.0, 170.0)
	left_bar.color = CyberUI.VERMILION
	left_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(left_bar)

	# 儀式感置中標題頭 + 右上朱印「煉器」
	var header: Control = CyberUI.add_ceremonial_header(
		_frame, "太 上 煉 器 爐", "ARTIFACT FORGE  //  回收 × 起卦 × 鍛造 × 下一層",
		1180.0, 20.0, CyberUI.GOLD, 42)
	_subtitle_label = header.get_node("SubtitleLabel") as Label

	CyberUI.make_seal_stamp(
		_frame, "煉器", Vector2(FRAME_RECT.size.x - 102.0, 22.0),
		Vector2(62.0, 62.0), 21, CyberUI.VERMILION)

	# 狀態帶：回收統計 ＋ 賽博銅錢餘額（上下 1px 細線）
	var status_bar: Panel = Panel.new()
	status_bar.position = Vector2(40.0, 134.0)
	status_bar.size = Vector2(FRAME_RECT.size.x - 80.0, 42.0)
	status_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var status_style: StyleBoxFlat = StyleBoxFlat.new()
	status_style.bg_color = Color(0.044, 0.052, 0.086, 0.72)
	status_style.border_color = CyberUI.HAIRLINE
	status_style.border_width_left = 0
	status_style.border_width_right = 0
	status_style.border_width_top = 1
	status_style.border_width_bottom = 1
	status_bar.add_theme_stylebox_override("panel", status_style)
	_frame.add_child(status_bar)

	_recycle_label = CyberUI.make_label(status_bar, "", 20, CyberUI.MINT,
		Vector2(18.0, 6.0), Vector2(960.0, 30.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())
	_coin_label = CyberUI.make_label(status_bar, "", 22, CyberUI.GOLD,
		Vector2(1010.0, 5.0), Vector2(492.0, 32.0), HORIZONTAL_ALIGNMENT_RIGHT, 0, CyberUI.mono_font())

	# 三欄欄頭標記
	CyberUI.make_label(_frame, "01  //  法器三部件", 15, CyberUI.TEXT_DIM,
		Vector2(40.0, 190.0), Vector2(480.0, 24.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.cyber_latin_font())
	CyberUI.make_label(_frame, "02  //  詞條銘文與紅詞條", 15, CyberUI.TEXT_DIM,
		Vector2(544.0, 190.0), Vector2(488.0, 24.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.cyber_latin_font())
	CyberUI.make_label(_frame, "03  //  神威共鳴與鍛造操作", 15, CyberUI.TEXT_DIM,
		Vector2(1056.0, 190.0), Vector2(504.0, 24.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.cyber_latin_font())

	# 欄一：三個槽位卡
	for i: int in range(3):
		_build_slot_card(i)

	# 欄一底部輔助說明塊
	var tip_panel: Panel = Panel.new()
	tip_panel.position = Vector2(40.0, 732.0)
	tip_panel.size = Vector2(480.0, 74.0)
	tip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tip_style: StyleBoxFlat = StyleBoxFlat.new()
	tip_style.bg_color = Color(0.036, 0.042, 0.072, 0.72)
	tip_style.border_color = CyberUI.HAIRLINE
	tip_style.set_border_width_all(1)
	tip_panel.add_theme_stylebox_override("panel", tip_style)
	_frame.add_child(tip_panel)
	var tip_lbl: Label = CyberUI.make_label(
		tip_panel, "先點選上方部件槽，再於中欄選取欲強化或重鑄的詞條。\n所有鍛造改動皆會即時重新編譯法器數值。",
		16, CyberUI.TEXT_DIM, Vector2(16.0, 10.0), Vector2(448.0, 54.0), HORIZONTAL_ALIGNMENT_LEFT)
	tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	# 欄二：詞條清單
	var affix_panel: Panel = CyberUI.add_panel(_frame, AFFIX_PANEL_RECT, CyberUI.CYAN,
		Color(0.032, 0.038, 0.066, 0.90), 12.0, 2, false)
	_affix_header = CyberUI.make_label(affix_panel, "◈ 詞條（點選後操作）", 22, CyberUI.CYAN,
		Vector2(20.0, 14.0), Vector2(AFFIX_PANEL_RECT.size.x - 40.0, 30.0),
		HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())

	var affix_rule: ColorRect = ColorRect.new()
	affix_rule.position = Vector2(20.0, 50.0)
	affix_rule.size = Vector2(AFFIX_PANEL_RECT.size.x - 40.0, 1.0)
	affix_rule.color = CyberUI.HAIRLINE
	affix_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	affix_panel.add_child(affix_rule)

	for i: int in range(5):
		var button: Button = Button.new()
		button.name = "AffixRow_%d" % i
		button.position = Vector2(18.0, 62.0 + float(i) * 62.0)
		button.size = Vector2(AFFIX_PANEL_RECT.size.x - 36.0, 54.0)
		button.process_mode = Node.PROCESS_MODE_ALWAYS
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.visible = false
		CyberUI.style_button(button, CyberUI.CYAN, 19, false)
		button.pressed.connect(_on_affix_row_pressed.bind(i))
		affix_panel.add_child(button)
		_affix_buttons.append(button)

	var red_rule: ColorRect = ColorRect.new()
	red_rule.position = Vector2(20.0, 384.0)
	red_rule.size = Vector2(AFFIX_PANEL_RECT.size.x - 40.0, 1.0)
	red_rule.color = CyberUI.HAIRLINE
	red_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	affix_panel.add_child(red_rule)

	_red_label = CyberUI.make_label(affix_panel, "", 19, CyberUI.VERMILION.lightened(0.18),
		Vector2(20.0, 398.0), Vector2(AFFIX_PANEL_RECT.size.x - 40.0, 172.0),
		HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())
	_red_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_red_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	# 欄三：神威預覽卡
	var divine_panel: Panel = CyberUI.add_panel(_frame, DIVINE_PANEL_RECT, CyberUI.GOLD,
		CyberUI.BG_CARD_HEX, 16.0, 2, true)
	var divine_blade: ColorRect = ColorRect.new()
	divine_blade.position = Vector2(1.0, 1.0)
	divine_blade.size = Vector2(DIVINE_PANEL_RECT.size.x - 2.0, 4.0)
	divine_blade.color = CyberUI.VERMILION
	divine_blade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divine_panel.add_child(divine_blade)

	var bg_emblem: Node2D = CyberUI.add_bagua_emblem(
		divine_panel, Vector2(DIVINE_PANEL_RECT.size.x - 66.0, 74.0), 42.0, CyberUI.GOLD, 1.5)
	bg_emblem.modulate.a = 0.24

	CyberUI.make_label(divine_panel, "◈ 天尊法相・神威", 22, CyberUI.GOLD,
		Vector2(24.0, 18.0), Vector2(DIVINE_PANEL_RECT.size.x - 120.0, 30.0),
		HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())
	_divine_elements = CyberUI.make_label(divine_panel, "", 18, CyberUI.TEXT_DIM,
		Vector2(24.0, 52.0), Vector2(DIVINE_PANEL_RECT.size.x - 120.0, 26.0),
		HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.mono_font())
	_divine_name = CyberUI.make_label(divine_panel, "—", 34, Color("#FFE8A3"),
		Vector2(24.0, 84.0), Vector2(DIVINE_PANEL_RECT.size.x - 48.0, 46.0),
		HORIZONTAL_ALIGNMENT_LEFT, 6, CyberUI.title_font())
	CyberUI.add_divider(divine_panel, Vector2(24.0, 138.0), DIVINE_PANEL_RECT.size.x - 48.0, CyberUI.GOLD)
	_divine_desc = CyberUI.make_label(divine_panel, "", 19, CyberUI.TEXT_SOFT,
		Vector2(24.0, 152.0), Vector2(DIVINE_PANEL_RECT.size.x - 48.0, 148.0),
		HORIZONTAL_ALIGNMENT_LEFT)
	_divine_desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_divine_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	# 欄三：三顆主鍛造按鈕（底部與欄二 806px 齊平）
	_upgrade_button = _make_action_button(Vector2(1056.0, 556.0), CyberUI.GOLD, _on_upgrade_pressed)
	_affix_button = _make_action_button(Vector2(1056.0, 644.0), CyberUI.CYAN, _on_affix_upgrade_pressed)
	_reforge_button = _make_action_button(Vector2(1056.0, 732.0), CyberUI.AMBER, _on_reforge_pressed)

	# 底部收尾細線 ＋ 說明 ＋ 金朱主 CTA「鑄畢・踏入下層」
	var foot_line: ColorRect = ColorRect.new()
	foot_line.position = Vector2(40.0, 828.0)
	foot_line.size = Vector2(FRAME_RECT.size.x - 80.0, 1.0)
	foot_line.color = CyberUI.HAIRLINE
	foot_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(foot_line)

	_footer_label = CyberUI.make_label(_frame, "操作即時套用至法器並存檔；重鑄次數每層重置 %d 次。" % REFORGE_PER_FLOOR, 19,
		CyberUI.TEXT_DIM, Vector2(40.0, 864.0), Vector2(980.0, 32.0), HORIZONTAL_ALIGNMENT_LEFT)

	_next_button = Button.new()
	_next_button.name = "NextFloorButton"
	_next_button.text = "▸  鑄畢・踏入下層"
	_next_button.position = Vector2(1056.0, 846.0)
	_next_button.size = Vector2(504.0, 74.0)
	_next_button.process_mode = Node.PROCESS_MODE_ALWAYS
	_next_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_style_primary_cta(_next_button)
	_next_button.pressed.connect(_on_next_floor_pressed)
	_frame.add_child(_next_button)

func _style_primary_cta(button: Button) -> void:
	button.add_theme_font_override("font", CyberUI.title_font())
	button.add_theme_font_size_override("font_size", 26)
	button.add_theme_color_override("font_color", Color("#FFE8A3"))
	button.add_theme_color_override("font_hover_color", Color("#FFF8E0"))
	button.add_theme_color_override("font_focus_color", Color("#FFF8E0"))
	button.add_theme_color_override("font_pressed_color", CyberUI.INK)

	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = Color(0.18, 0.055, 0.068, 0.94)
	normal.border_color = Color(CyberUI.GOLD.r, CyberUI.GOLD.g, CyberUI.GOLD.b, 0.82)
	normal.set_border_width_all(2)
	normal.border_width_left = 6
	normal.corner_radius_top_left = 2
	normal.corner_radius_top_right = 2
	normal.corner_radius_bottom_left = 2
	normal.corner_radius_bottom_right = 2
	normal.shadow_color = Color(CyberUI.VERMILION.r, CyberUI.VERMILION.g, CyberUI.VERMILION.b, 0.30)
	normal.shadow_offset = Vector2(0.0, 3.0)
	normal.shadow_size = 16

	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.28, 0.085, 0.095, 0.98)
	hover.border_color = CyberUI.GOLD
	hover.shadow_color = Color(CyberUI.GOLD.r, CyberUI.GOLD.g, CyberUI.GOLD.b, 0.36)
	hover.shadow_size = 22

	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = CyberUI.GOLD
	pressed.border_color = Color("#FFF4CC")

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_stylebox_override("pressed", pressed)

func _make_action_button(pos: Vector2, accent: Color, handler: Callable) -> Button:
	var button: Button = Button.new()
	button.position = pos
	button.size = Vector2(504.0, 74.0)
	button.process_mode = Node.PROCESS_MODE_ALWAYS
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	CyberUI.style_button(button, accent, 20, true)
	button.pressed.connect(handler)
	_frame.add_child(button)
	return button

func _build_slot_card(index: int) -> void:
	var button: Button = Button.new()
	button.name = "SlotCard_%d" % index
	button.position = SLOT_CARD_POS + Vector2(0.0, float(index) * (SLOT_CARD_SIZE.y + SLOT_CARD_GAP))
	button.size = SLOT_CARD_SIZE
	button.process_mode = Node.PROCESS_MODE_ALWAYS
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	CyberUI.style_button(button, CyberUI.CYAN, 22, true)
	button.pressed.connect(_on_slot_pressed.bind(index))
	_frame.add_child(button)
	_slot_buttons.append(button)

	# 槽位卡頂部 4px 品質色刃條
	var top_bar: ColorRect = ColorRect.new()
	top_bar.position = Vector2(4.0, 1.0)
	top_bar.size = Vector2(SLOT_CARD_SIZE.x - 5.0, 4.0)
	top_bar.color = CyberUI.CYAN
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(top_bar)
	_slot_top_bars.append(top_bar)

	var title: Label = CyberUI.make_label(button, "陣核", 24, CyberUI.TEXT,
		Vector2(22.0, 18.0), Vector2(SLOT_CARD_SIZE.x - 44.0, 32.0),
		HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())
	_slot_titles.append(title)

	var details: Label = CyberUI.make_label(button, "", 18, CyberUI.TEXT_SOFT,
		Vector2(22.0, 56.0), Vector2(SLOT_CARD_SIZE.x - 44.0, 86.0),
		HORIZONTAL_ALIGNMENT_LEFT)
	details.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_slot_details.append(details)

# ---------------------------------------------------------------------------
# 狀態刷新
# ---------------------------------------------------------------------------
func _current_part() -> ArtifactPartData:
	if _selected_slot < 0 or _selected_slot >= _parts.size():
		return null
	return _parts[_selected_slot] as ArtifactPartData

func _refresh() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	_parts = _player.get("artifact_parts") as Array
	_currency = int(_player.get("currency"))
	_reforges_left = int(_player.get("forge_reforges_left"))
	_floor_reforge_cap = maxi(_floor_reforge_cap, _reforges_left)
	_selected_slot = clampi(_selected_slot, 0, 2)
	if _selected_affix >= 5:
		_selected_affix = -1

	var next_floor: int = GameManager.current_floor + 1
	var is_pre_final: bool = GameManager.current_floor == DungeonGenerator.FINAL_FLOOR - 1
	if is_pre_final:
		_subtitle_label.text = "FINAL FORGE  //  終局前最終鍛造 · 踏入第 %d 層太古天庭（額外重鑄次數）" % DungeonGenerator.FINAL_FLOOR
		_subtitle_label.add_theme_color_override("font_color", CyberUI.GOLD)
		_next_button.text = "▸  鑄畢・踏入終局（第 %d/%d 層）" % [DungeonGenerator.FINAL_FLOOR, DungeonGenerator.FINAL_FLOOR]
		_footer_label.text = "操作即時套用至法器並存檔；終局前最終鍛造提供 %d 次重鑄。" % _floor_reforge_cap
	else:
		_subtitle_label.text = "ARTIFACT FORGE  //  回收 × 起卦 × 鍛造 × 第 %d/%d 層" % [next_floor, DungeonGenerator.FINAL_FLOOR]
		_subtitle_label.add_theme_color_override("font_color", CyberUI.TEXT_SOFT)
		_next_button.text = "▸  鑄畢・踏入下層（第 %d/%d 層）" % [next_floor, DungeonGenerator.FINAL_FLOOR]
		_footer_label.text = "操作即時套用至法器並存檔；重鑄次數每層重置 %d 次。" % _floor_reforge_cap

	if _recycle_count <= 0:
		_recycle_label.text = "太上爐：本層無殘餘部件可回收"
		_recycle_label.add_theme_color_override("font_color", CyberUI.TEXT_DIM)
	else:
		_recycle_label.text = "太上爐回收了 %d 件殘餘部件，折算 +%d 銅錢" % [_recycle_count, _recycle_coins]
		_recycle_label.add_theme_color_override("font_color", CyberUI.MINT)
	_coin_label.text = "賽博銅錢：%d" % _currency

	_refresh_slot_cards()
	_refresh_affix_list()
	_refresh_divine()
	_refresh_action_buttons()

func _refresh_slot_cards() -> void:
	for i: int in range(3):
		var part: ArtifactPartData = null
		if i < _parts.size():
			part = _parts[i] as ArtifactPartData
		var selected: bool = i == _selected_slot
		var accent: Color = part.rarity_color() if part != null else CyberUI.TEXT_DIM
		CyberUI.style_button(_slot_buttons[i], CyberUI.GOLD if selected else accent, 22, true)
		_slot_buttons[i].add_theme_color_override("font_color", CyberUI.GOLD if selected else CyberUI.TEXT)
		_slot_buttons[i].modulate = Color.WHITE if selected else Color(0.84, 0.86, 0.92, 0.92)
		if i < _slot_top_bars.size():
			_slot_top_bars[i].color = accent
		if part == null:
			_slot_titles[i].text = "◈ %s（空）" % ArtifactPartData.SLOT_NAMES[i]
			_slot_titles[i].add_theme_color_override("font_color", CyberUI.TEXT_DIM)
			_slot_details[i].text = "此槽位尚未安裝部件"
			continue
		_slot_titles[i].text = "◈ %s　%s" % [part.slot_name(), part.part_name]
		_slot_titles[i].add_theme_color_override("font_color", accent.lightened(0.18))
		_slot_details[i].text = "%s・%s　詞條 %d/%d%s" % [
			part.rarity_name(), part.element_label(), part.affixes.size(), part.max_affix_slots(),
			("\n【紅】" + ArtifactAffixLibrary.red_effect_name(part.red_effect_id)) if part.red_effect_id != "" else ""]

func _refresh_affix_list() -> void:
	var part: ArtifactPartData = _current_part()
	var count: int = 0 if part == null else part.affixes.size()
	_affix_header.text = "◈ %s 的詞條（點選後操作）" % (
		part.slot_name() if part != null else "未選擇部件")
	for i: int in range(_affix_buttons.size()):
		var button: Button = _affix_buttons[i]
		if i >= count:
			button.visible = false
			continue
		var affix: Dictionary = part.affixes[i]
		button.visible = true
		var selected: bool = i == _selected_affix
		var accent: Color = CyberUI.GOLD if selected else CyberUI.CYAN
		CyberUI.style_button(button, accent, 19, selected)
		button.add_theme_color_override("font_color", CyberUI.GOLD if selected else CyberUI.TEXT_SOFT)
		button.text = "%s%s　T%d" % [
			"▸ " if selected else "· ",
			ArtifactAffixLibrary.describe_affix(affix),
			int(affix.get("tier", 1)),
		]
	if part != null and part.red_effect_id != "":
		_red_label.text = "【紅詞條】%s\n%s" % [
			ArtifactAffixLibrary.red_effect_name(part.red_effect_id),
			ArtifactAffixLibrary.describe_red_effect(part.red_effect_id)]
	else:
		_red_label.text = ""

func _refresh_divine() -> void:
	var raw: Variant = _player.get("divine_skill")
	var divine: Dictionary = {}
	if raw is Dictionary:
		divine = raw as Dictionary
	_source_current_divine()
	if divine.is_empty():
		_divine_name.text = "—"
		_divine_elements.text = "元素組合：—"
		_divine_desc.text = "尚未安裝 3 件部件"
		return
	_divine_name.text = String(divine.get("name", "—"))
	_divine_name.add_theme_color_override("font_color", Color("#FFE8A3"))
	var elements: Array[String] = []
	for part_variant: Variant in _parts:
		var part: ArtifactPartData = part_variant as ArtifactPartData
		if part != null:
			elements.append(part.element_label())
	_divine_elements.text = "元素組合：" + " ＋ ".join(elements)
	_divine_desc.text = String(divine.get("desc", ""))

## 佔位：目前神威直接讀玩家編譯結果（保留擴充掛鉤）。
func _source_current_divine() -> void:
	pass

func _refresh_action_buttons() -> void:
	var part: ArtifactPartData = _current_part()
	# 進階品質
	if part == null:
		_set_button(_upgrade_button, "【進階品質】　請先選擇部件", true)
	elif part.rarity >= ArtifactPartData.Rarity.ORANGE:
		_set_button(_upgrade_button, "【進階品質】　已達橙色上限（紅裝不可再進階）", true)
	else:
		var cost: int = UPGRADE_COSTS[clampi(part.rarity, 0, 4)]
		_set_button(_upgrade_button, "【進階品質】%s → %s　花費 %d 銅錢" % [
			part.rarity_name(), ArtifactPartData.RARITY_NAMES[part.rarity + 1], cost],
			_currency < cost)
	# 升級詞條
	if part == null or _selected_affix < 0 or _selected_affix >= part.affixes.size():
		_set_button(_affix_button, "【升級選定詞條】　請先選一條詞條", true)
	else:
		var affix: Dictionary = part.affixes[_selected_affix]
		var tier: int = int(affix.get("tier", 1))
		var cap: int = clampi(part.rarity, 1, 5)
		if tier >= cap:
			_set_button(_affix_button, "【升級選定詞條】　已達品質上限 T%d" % cap, true)
		else:
			var cost: int = _affix_upgrade_cost(tier)
			_set_button(_affix_button, "【升級選定詞條】T%d → T%d（%s）　花費 %d 銅錢" % [
				tier, tier + 1, ArtifactAffixLibrary.affix_name(String(affix.get("id", ""))), cost],
				_currency < cost)
	# 重鑄詞條
	if part == null or _selected_affix < 0 or _selected_affix >= part.affixes.size():
		_set_button(_reforge_button, "【重鑄選定詞條】（剩餘 %d/%d）　請先選詞條" % [
			_reforges_left, _floor_reforge_cap], true)
	elif _reforges_left <= 0:
		_set_button(_reforge_button, "【重鑄選定詞條】　本層重鑄次數已用盡", true)
	else:
		var cost: int = _reforge_cost()
		_set_button(_reforge_button, "【重鑄選定詞條】（剩餘 %d/%d）　花費 %d 銅錢" % [
			_reforges_left, _floor_reforge_cap, cost], _currency < cost)

func _affix_upgrade_cost(tier: int) -> int:
	return AFFIX_UPGRADE_BASE_COST + tier * AFFIX_UPGRADE_STEP_COST

func _reforge_cost() -> int:
	var used: int = maxi(_floor_reforge_cap - _reforges_left, 0)
	return REFORGE_BASE_COST + used * 2

func _set_button(button: Button, text: String, disabled: bool) -> void:
	button.text = text
	button.disabled = disabled

# ---------------------------------------------------------------------------
# 操作
# ---------------------------------------------------------------------------
func _on_slot_pressed(index: int) -> void:
	_selected_slot = clampi(index, 0, 2)
	_selected_affix = -1
	AudioManager.play_sfx("orb", 1.15, -10.0)
	_refresh()

func _on_affix_row_pressed(index: int) -> void:
	_selected_affix = index
	AudioManager.play_sfx("orb", 1.15, -10.0)
	_refresh()

func _on_upgrade_pressed() -> void:
	var part: ArtifactPartData = _current_part()
	if part == null or part.rarity >= ArtifactPartData.Rarity.ORANGE:
		return
	var cost: int = UPGRADE_COSTS[clampi(part.rarity, 0, 4)]
	if not bool(_player.call("spend_currency", cost)):
		return
	part.rarity = clampi(part.rarity + 1, 0, ArtifactPartData.Rarity.ORANGE)
	# 進階解鎖並隨機生成 1 條新詞條。
	if part.affixes.size() < part.max_affix_slots():
		var existing: Array[String] = []
		for affix: Dictionary in part.affixes:
			existing.append(String(affix.get("id", "")))
		var new_affix: Dictionary = ArtifactAffixLibrary.roll_new_affix(
			part.archetype, part.rarity, existing, _rng)
		if not new_affix.is_empty():
			part.affixes.append(new_affix)
	_apply_player_recompile()
	AudioManager.play_sfx("forge_upgrade", 1.0, -3.0)

func _on_affix_upgrade_pressed() -> void:
	var part: ArtifactPartData = _current_part()
	if part == null or _selected_affix < 0 or _selected_affix >= part.affixes.size():
		return
	var affix: Dictionary = part.affixes[_selected_affix]
	var tier: int = int(affix.get("tier", 1))
	var cap: int = clampi(part.rarity, 1, 5)
	if tier >= cap:
		return
	var cost: int = _affix_upgrade_cost(tier)
	if not bool(_player.call("spend_currency", cost)):
		return
	affix["tier"] = tier + 1
	_apply_player_recompile()
	AudioManager.play_sfx("forge_upgrade", 1.05, -3.0)

func _on_reforge_pressed() -> void:
	var part: ArtifactPartData = _current_part()
	if part == null or _selected_affix < 0 or _selected_affix >= part.affixes.size():
		return
	if _reforges_left <= 0:
		return
	var cost: int = _reforge_cost()
	if not bool(_player.call("spend_currency", cost)):
		return
	var old_affix: Dictionary = part.affixes[_selected_affix]
	var old_tier: int = int(old_affix.get("tier", 1))
	var existing: Array[String] = []
	for i: int in range(part.affixes.size()):
		if i != _selected_affix:
			existing.append(String((part.affixes[i] as Dictionary).get("id", "")))
	var new_affix: Dictionary = ArtifactAffixLibrary.roll_new_affix(
		part.archetype, part.rarity, existing, _rng, old_tier)
	if new_affix.is_empty():
		return
	part.affixes[_selected_affix] = new_affix
	_player.set("forge_reforges_left", maxi(_reforges_left - 1, 0))
	_apply_player_recompile()
	AudioManager.play_sfx("forge_reforge", 1.0, -4.0)

## 重新編譯玩家法器並刷新整個面板。
func _apply_player_recompile() -> void:
	_player.call("recompile_artifact")
	_refresh()

func _on_next_floor_pressed() -> void:
	AudioManager.play_sfx("chest", 0.95, -4.0)
	visible = false
	forge_completed.emit()
