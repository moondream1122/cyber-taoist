class_name TitleStatusBar
extends Control
## 開局主選單底部無框停靠式「賽博終端狀態列」（AAA-Indie 視覺升級）。
##
## 視覺契約：全寬深墨無框底列（1920 × 52，頂緣 1px 細光線 ＋ 左上朱紅／符金雙段點火條）。
## 內部採三段式自適應排版（單一 `HBoxContainer`）：
##   左側立體鍵帽操作導覽 → 直向分隔細光線 → 4 枚無框互動式系統狀態模組（道途／顯示／音訊／瞄準）
##   → 彈性伸縮間隔 → 直向分隔細光線 → 右側終端連線脈衝與版本號。
##
## 關鍵設計：
##   - 根節點固定 `BAR_RECT`（原生 1920 × 1080 座標）並設 `PROCESS_MODE_ALWAYS`（標題頁／暫停時可操作）。
##   - 4 枚狀態模組皆為 `Button`，但 `focus_mode = FOCUS_NONE`，**絕不干擾主選單 `↑↓` 鍵盤焦點循環**。
##   - `refresh()` 依 `GameManager` / `SettingsManager` 現況刷新文字、語意色與 LED 燈色，
##     並以 `Font.get_string_size()` 精準量測文字寬度後更新 `custom_minimum_size.x`，確保零截字、零多餘空洞。
##   - 對外只暴露 `settings_requested` / `mode_toggled` 訊號與 `refresh()` / `play_entrance()` / `get_chip()`，
##     由 `TitleScreen` 決定 `SettingsPanel.open(tab_index)` 等後續流程（Signal Up, Call Down）。

signal settings_requested(tab_index: int)
signal mode_toggled(mode: String)

## 狀態列固定幾何（原生 1920 × 1080 全寬底部終端列）。
const BAR_RECT: Rect2 = Rect2(0.0, 1028.0, 1920.0, 52.0)

## 狀態模組尺寸與內距。
const CHIP_HEIGHT: float = 34.0
const CHIP_PAD_X: float = 11.0
const CHIP_SEP: int = 7
const LED_SIZE: float = 7.0
const CHIP_FONT_PREFIX: int = 13
const CHIP_FONT_VALUE: int = 15

## 鍵帽導覽字級。
const KEYCAP_FONT_SIZE: int = 13
const GUIDE_FONT_SIZE: int = 14

## 右側終端版本號字級。
const VERSION_FONT_SIZE: int = 14

var _bar_frame: Panel
var _chips_row: HBoxContainer
var _online_led: Panel
var _version_label: Label
## key -> { "button": Button, "led": Panel, "prefix": Label, "value": Label }
var _chips: Dictionary = {}

var _pulse_tween: Tween
var _entrance_tween: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = CyberUI.build_theme()
	position = BAR_RECT.position
	size = BAR_RECT.size
	mouse_filter = Control.MOUSE_FILTER_PASS
	_build()
	EventBus.settings_changed.connect(_on_settings_changed)
	EventBus.game_mode_changed.connect(_on_game_mode_changed)
	refresh()

# ---------------------------------------------------------------------------
# 版面建構
# ---------------------------------------------------------------------------
func _build() -> void:
	_bar_frame = Panel.new()
	_bar_frame.name = "BarFrame"
	_bar_frame.position = Vector2.ZERO
	_bar_frame.size = BAR_RECT.size
	_bar_frame.mouse_filter = Control.MOUSE_FILTER_PASS
	_bar_frame.add_theme_stylebox_override("panel", _bar_style())
	add_child(_bar_frame)

	# 頂緣左側朱紅＋符金雙段點火飾條（無四邊重框、無角飾）。
	var sheen: ColorRect = ColorRect.new()
	sheen.name = "TopSheen"
	sheen.position = Vector2.ZERO
	sheen.size = Vector2(180.0, 2.0)
	sheen.color = CyberUI.VERMILION
	sheen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_frame.add_child(sheen)

	var sheen_gold: ColorRect = ColorRect.new()
	sheen_gold.name = "TopSheenGold"
	sheen_gold.position = Vector2(180.0, 0.0)
	sheen_gold.size = Vector2(120.0, 2.0)
	sheen_gold.color = CyberUI.GOLD
	sheen_gold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_frame.add_child(sheen_gold)

	# 主排版列：左右留白 36px，垂直置中。
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "ContentRow"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 18)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 36.0
	row.offset_right = -36.0
	_bar_frame.add_child(row)

	row.add_child(_build_key_guide())
	row.add_child(_build_divider("DividerLeft"))
	row.add_child(_build_chips_row())
	row.add_child(_build_spacer())
	row.add_child(_build_divider("DividerRight"))
	row.add_child(_build_terminal_group())

# --- 左側：立體鍵帽操作導覽 ---
func _build_key_guide() -> HBoxContainer:
	var guide: HBoxContainer = HBoxContainer.new()
	guide.name = "KeyGuide"
	guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guide.add_theme_constant_override("separation", 8)
	guide.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var entries: Array[Array] = [
		["↑↓", "選擇"],
		["ENTER", "確認"],
		["ESC", "關閉"],
	]
	for i: int in range(entries.size()):
		if i > 0:
			var gap: Control = Control.new()
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gap.custom_minimum_size = Vector2(8.0, 0.0)
			guide.add_child(gap)
		guide.add_child(_build_keycap(entries[i][0] as String))
		var desc: Label = _make_label(entries[i][1] as String, GUIDE_FONT_SIZE, CyberUI.TEXT_SOFT)
		desc.name = "Guide%d" % i
		desc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		guide.add_child(desc)
	return guide

func _build_keycap(text: String) -> PanelContainer:
	var keycap: PanelContainer = PanelContainer.new()
	keycap.name = "Keycap"
	keycap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	keycap.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("#121726")
	style.border_color = Color(0.42, 0.50, 0.66, 0.36)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 2
	style.corner_radius_top_left = 3
	style.corner_radius_top_right = 3
	style.corner_radius_bottom_left = 3
	style.corner_radius_bottom_right = 3
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 2.0
	style.content_margin_bottom = 2.0
	style.shadow_color = Color(0.012, 0.016, 0.032, 0.92)
	style.shadow_offset = Vector2(0.0, 1.5)
	style.shadow_size = 1
	keycap.add_theme_stylebox_override("panel", style)

	var label: Label = _make_label(text, KEYCAP_FONT_SIZE, Color("#DCE8F8"))
	label.add_theme_font_override("font", CyberUI.mono_font())
	label.name = "Text"
	keycap.add_child(label)
	return keycap

# --- 直向分隔細光線 ---
func _build_divider(node_name: String) -> ColorRect:
	var divider: ColorRect = ColorRect.new()
	divider.name = node_name
	divider.custom_minimum_size = Vector2(1.0, 22.0)
	divider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	divider.color = CyberUI.HAIRLINE
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return divider

func _build_spacer() -> Control:
	var spacer: Control = Control.new()
	spacer.name = "Spacer"
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return spacer

# --- 中段：4 枚無框互動式狀態模組 ---
func _build_chips_row() -> HBoxContainer:
	_chips_row = HBoxContainer.new()
	_chips_row.name = "ChipsRow"
	_chips_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chips_row.add_theme_constant_override("separation", 8)
	_chips_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_make_chip("mode", "ModeChip", "道途", "點擊切換出征模式（常規地牢 ↔ 賽博煉器）")
	_make_chip("display", "DisplayChip", "顯示", "點擊開啟「影音顯示」系統設定")
	_make_chip("audio", "AudioChip", "音訊", "點擊快速靜音 / 恢復音量")
	_make_chip("aim", "AimChip", "瞄準", "點擊循環切換瞄準模式（混合 → 鎖敵 → 僅滑鼠）")
	return _chips_row

func _make_chip(key: String, node_name: String, prefix_text: String, tooltip: String) -> void:
	var button: Button = Button.new()
	button.name = node_name
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.tooltip_text = tooltip
	button.custom_minimum_size = Vector2(84.0, CHIP_HEIGHT)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_chips_row.add_child(button)

	var content: HBoxContainer = HBoxContainer.new()
	content.name = "Content"
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", CHIP_SEP)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = CHIP_PAD_X
	content.offset_right = -CHIP_PAD_X
	button.add_child(content)

	# 精緻發光 LED 圓點。
	var led: Panel = Panel.new()
	led.name = "Led"
	led.custom_minimum_size = Vector2(LED_SIZE, LED_SIZE)
	led.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	led.mouse_filter = Control.MOUSE_FILTER_IGNORE
	led.add_theme_stylebox_override("panel", _dot_style(CyberUI.CYAN))
	content.add_child(led)

	# 類別微標。
	var prefix: Label = _make_label(prefix_text, CHIP_FONT_PREFIX, CyberUI.TEXT_DIM)
	prefix.name = "Prefix"
	prefix.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	content.add_child(prefix)

	# 數值。
	var value: Label = _make_label("—", CHIP_FONT_VALUE, CyberUI.CYAN)
	value.add_theme_font_override("font", CyberUI.mono_font())
	value.name = "Value"
	value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	content.add_child(value)

	_chips[key] = {
		"button": button,
		"led": led,
		"prefix": prefix,
		"value": value,
	}

	button.mouse_entered.connect(_play_hover)
	button.pressed.connect(_on_chip_pressed.bind(key))

# --- 右側：終端連線脈衝與版本號 ---
func _build_terminal_group() -> HBoxContainer:
	var group: HBoxContainer = HBoxContainer.new()
	group.name = "TerminalGroup"
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_theme_constant_override("separation", 9)
	group.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	_online_led = Panel.new()
	_online_led.name = "OnlineLed"
	_online_led.custom_minimum_size = Vector2(LED_SIZE, LED_SIZE)
	_online_led.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_online_led.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_online_led.add_theme_stylebox_override("panel", _dot_style(CyberUI.MINT))
	group.add_child(_online_led)

	_version_label = _make_label("SYS // ONLINE  ·  v1.2", VERSION_FONT_SIZE, Color("#7CE8C8"))
	_version_label.add_theme_font_override("font", CyberUI.mono_font())
	_version_label.name = "VersionLabel"
	_version_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	group.add_child(_version_label)

	_start_pulse()
	return group

## 呼吸脈動：薄荷綠狀態燈 `modulate.a` 0.35 ↔ 1.0 無限循環。
func _start_pulse() -> void:
	if _online_led == null:
		return
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	_online_led.modulate.a = 1.0
	_pulse_tween = create_tween()
	_pulse_tween.set_loops()
	_pulse_tween.tween_property(_online_led, "modulate:a", 0.35, 1.05) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_pulse_tween.tween_property(_online_led, "modulate:a", 1.0, 1.05) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

# ---------------------------------------------------------------------------
# 樣式工廠
# ---------------------------------------------------------------------------
func _bar_style() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.024, 0.028, 0.046, 0.84)
	style.border_color = CyberUI.HAIRLINE
	style.border_width_left = 0
	style.border_width_right = 0
	style.border_width_bottom = 0
	style.border_width_top = 1
	style.corner_radius_top_left = 0
	style.corner_radius_top_right = 0
	style.corner_radius_bottom_left = 0
	style.corner_radius_bottom_right = 0
	return style

func _dot_style(accent: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = accent
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_left = 4
	style.corner_radius_bottom_right = 4
	style.shadow_color = Color(accent.r, accent.g, accent.b, 0.62)
	style.shadow_size = 3
	return style

func _chip_box(fill: Color, border: Color, border_w: int, shadow_px: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_w)
	style.corner_radius_top_left = 3
	style.corner_radius_top_right = 3
	style.corner_radius_bottom_left = 3
	style.corner_radius_bottom_right = 3
	if shadow_px > 0:
		style.shadow_color = Color(border.r, border.g, border.b, 0.20)
		style.shadow_size = shadow_px
	return style

## 按鈕四態樣式：平時無框微透 → 懸停亮起語意微光＋1px 細線 → 按下強化反饋。
func _style_chip(button: Button, accent: Color) -> void:
	var normal: StyleBoxFlat = _chip_box(
		Color(1.0, 1.0, 1.0, 0.03), Color(0.0, 0.0, 0.0, 0.0), 0, 0)
	var hover: StyleBoxFlat = _chip_box(
		Color(accent.r, accent.g, accent.b, 0.14),
		Color(accent.r, accent.g, accent.b, 0.58), 1, 4)
	var pressed: StyleBoxFlat = _chip_box(
		Color(accent.r, accent.g, accent.b, 0.28),
		Color(accent.r, accent.g, accent.b, 0.92), 1, 6)
	var hover_pressed: StyleBoxFlat = _chip_box(
		Color(accent.r, accent.g, accent.b, 0.34), Color.WHITE, 1, 6)

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("hover_pressed", hover_pressed)
	button.add_theme_stylebox_override("focus", normal)
	button.add_theme_stylebox_override("disabled", normal)

func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

# ---------------------------------------------------------------------------
# 對外 API
# ---------------------------------------------------------------------------
## 依 `GameManager` / `SettingsManager` 現況刷新 4 枚狀態模組（文字、語意色、LED、精準寬度）。
func refresh() -> void:
	if _chips_row == null:
		return
	var artifact: bool = GameManager.is_artifact_mode()
	_update_chip("mode",
		"賽博煉器" if artifact else "常規地牢",
		CyberUI.AMBER if artifact else CyberUI.CYAN)

	if SettingsManager.is_fullscreen():
		_update_chip("display", "全螢幕", CyberUI.GOLD)
	else:
		var resolution: String = SettingsManager.get_window_resolution_label().replace(" ", "")
		_update_chip("display", "視窗 %s" % resolution, CyberUI.CYAN)

	if SettingsManager.is_muted():
		_update_chip("audio", "已靜音", CyberUI.CRIMSON)
	else:
		var percent: int = int(round(SettingsManager.get_master_volume() * 100.0))
		_update_chip("audio", "%d%%" % percent, CyberUI.CYAN)

	var aim_mode: String = SettingsManager.get_aim_mode()
	if aim_mode == SettingsManager.AIM_MODE_AUTO:
		_update_chip("aim", "強制鎖敵", CyberUI.GOLD)
	elif aim_mode == SettingsManager.AIM_MODE_MOUSE:
		_update_chip("aim", "僅滑鼠", CyberUI.CYAN)
	else:
		_update_chip("aim", "混合瞄準", CyberUI.MINT)

## 進場動畫：底板自下方 18px 滑升並淡入（0.30s TRANS_QUAD / EASE_OUT）。
func play_entrance() -> void:
	if _bar_frame == null:
		return
	if _entrance_tween != null and _entrance_tween.is_valid():
		_entrance_tween.kill()
	_bar_frame.position = Vector2(0.0, 18.0)
	_bar_frame.modulate.a = 0.0
	_entrance_tween = create_tween()
	_entrance_tween.set_parallel(true)
	_entrance_tween.tween_property(_bar_frame, "position:y", 0.0, 0.30) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_entrance_tween.tween_property(_bar_frame, "modulate:a", 1.0, 0.30) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

## 取得狀態模組按鈕（"mode" / "display" / "audio" / "aim"；其餘回傳 null）。
func get_chip(key: String) -> Button:
	var data: Dictionary = _chips.get(key, {})
	if data.is_empty():
		return null
	return data.get("button") as Button

# ---------------------------------------------------------------------------
# 狀態模組刷新與互動
# ---------------------------------------------------------------------------
func _update_chip(key: String, value_text: String, accent: Color) -> void:
	var data: Dictionary = _chips.get(key, {})
	if data.is_empty():
		return
	var button: Button = data.get("button") as Button
	var led: Panel = data.get("led") as Panel
	var prefix: Label = data.get("prefix") as Label
	var value: Label = data.get("value") as Label
	if button == null or value == null:
		return

	value.text = value_text
	value.add_theme_color_override("font_color", accent)
	if led != null:
		led.add_theme_stylebox_override("panel", _dot_style(accent))
	_style_chip(button, accent)

	var prefix_text: String = "" if prefix == null else prefix.text
	button.custom_minimum_size = Vector2(_measure_chip_width(prefix_text, value_text), CHIP_HEIGHT)

## 以實際字體量測「LED ＋ 類別 ＋ 數值」所需精準寬度（含左右內距），保證零截字、零多餘空洞。
func _measure_chip_width(prefix_text: String, value_text: String) -> float:
	var prefix_width: float = CyberUI.body_font().get_string_size(
		prefix_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, CHIP_FONT_PREFIX).x
	var value_width: float = CyberUI.mono_font().get_string_size(
		value_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, CHIP_FONT_VALUE).x
	return CHIP_PAD_X * 2.0 + LED_SIZE + float(CHIP_SEP) * 2.0 + prefix_width + value_width + 4.0

func _on_chip_pressed(key: String) -> void:
	match key:
		"mode":
			_toggle_game_mode()
		"display":
			_play_sfx("orb")
			settings_requested.emit(0)
		"audio":
			_play_sfx("orb")
			SettingsManager.set_muted(not SettingsManager.is_muted())
		"aim":
			_play_sfx("orb")
			_cycle_aim_mode()
		_:
			pass

func _toggle_game_mode() -> void:
	_play_sfx("chest")
	var next_mode: String = GameManager.MODE_STANDARD if GameManager.is_artifact_mode() \
		else GameManager.MODE_ARTIFACT
	GameManager.set_game_mode(next_mode)
	mode_toggled.emit(GameManager.game_mode)

func _cycle_aim_mode() -> void:
	var next_mode: String = SettingsManager.AIM_MODE_HYBRID
	var current: String = SettingsManager.get_aim_mode()
	if current == SettingsManager.AIM_MODE_HYBRID:
		next_mode = SettingsManager.AIM_MODE_AUTO
	elif current == SettingsManager.AIM_MODE_AUTO:
		next_mode = SettingsManager.AIM_MODE_MOUSE
	SettingsManager.set_aim_mode(next_mode)

func _play_sfx(sound_name: String) -> void:
	if AudioManager.has_sfx(sound_name):
		AudioManager.play_sfx(sound_name, 1.0, -8.0)

func _play_hover() -> void:
	if AudioManager.has_sfx("orb"):
		AudioManager.play_sfx("orb", 1.2, -10.0)

# ---------------------------------------------------------------------------
# 事件訂閱
# ---------------------------------------------------------------------------
func _on_settings_changed() -> void:
	refresh()

func _on_game_mode_changed(_mode: String) -> void:
	refresh()
