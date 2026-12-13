class_name SettingsPanel
extends Control
## 系統設定面板（Cyberpunk 2077 社論極簡風）：雙分頁「影音顯示」／「操控體驗」。
##
## 保持既有契約：
##   - 繼承 `Control`、`process_mode = PROCESS_MODE_ALWAYS`、`signal closed`
##   - 對外提供 `open(initial_tab: int = 0)` / `close()` / `is_open()` / `force_close()`
##   - 完整保留所有具名控制項節點：
##     VolumeSlider / MuteToggle / FullscreenToggle / ResolutionButton0..2 / VsyncToggle /
##     GlowToggle / AimButton0..2 / ShakeSlider / DamageToggle / FpsToggle / ResetButton / DoneButton

signal closed

const FRAME_RECT: Rect2 = Rect2(300.0, 100.0, 1320.0, 880.0)
const PAGE_POS: Vector2 = Vector2(70.0, 198.0)
const PAGE_SIZE: Vector2 = Vector2(1180.0, 568.0)
const ROW_H: float = 78.0
const AIM_ROW_H: float = 136.0
const VOLUME_ROW_H: float = 92.0
const TOGGLE_SIZE: Vector2 = Vector2(176.0, 46.0)
const OPTION_SIZE: Vector2 = Vector2(172.0, 48.0)
const OPTION_GAP: float = 12.0

const AIM_MODE_KEYS: Array[String] = [
	SettingsManager.AIM_MODE_HYBRID,
	SettingsManager.AIM_MODE_AUTO,
	SettingsManager.AIM_MODE_MOUSE,
]

var _frame: Panel
var _tab_audio_button: Button
var _tab_control_button: Button
var _page_audio: Control
var _page_control: Control
var _closing: bool = false

var _volume_slider: HSlider
var _volume_value: Label
var _mute_button: Button
var _fullscreen_button: Button
var _resolution_buttons: Array[Button] = []
var _resolution_hint: Label
var _vsync_button: Button
var _glow_button: Button

var _aim_buttons: Array[Button] = []
var _aim_hint: Label
var _shake_slider: HSlider
var _shake_value: Label
var _damage_button: Button
var _fps_button: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SettingsManager.ensure_loaded()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = CyberUI.build_theme()
	_build()
	visible = false
	EventBus.settings_changed.connect(_on_settings_changed)

# ---------------------------------------------------------------------------
# 對外 API
# ---------------------------------------------------------------------------
## 開啟設定面板；`initial_tab` 可指定預設分頁（0 = 影音顯示、1 = 操控體驗），
## 零參數呼叫（`open()`）與舊版行為 100% 相同（跳至影音顯示分頁）。
func open(initial_tab: int = 0) -> void:
	if visible:
		return
	_closing = false
	_refresh_from_settings()
	_show_page(clampi(initial_tab, 0, 1))
	visible = true
	move_to_front()
	if _frame != null:
		_frame.pivot_offset = _frame.size * 0.5
		_frame.scale = Vector2(0.95, 0.95)
		_frame.modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.set_parallel(true)
		tw.tween_property(_frame, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_frame, "modulate:a", 1.0, 0.16)
	if initial_tab == 1 and _aim_buttons.size() > 0:
		_aim_buttons[0].grab_focus()
	elif _volume_slider != null:
		_volume_slider.grab_focus()
	AudioManager.play_sfx("chest", 1.0, -6.0)

func close() -> void:
	if not visible or _closing:
		return
	_closing = true
	AudioManager.play_sfx("orb", 0.95, -8.0)
	if _frame != null:
		var tw: Tween = create_tween()
		tw.set_parallel(true)
		tw.tween_property(_frame, "scale", Vector2(0.96, 0.96), 0.12)
		tw.tween_property(_frame, "modulate:a", 0.0, 0.12)
		await tw.finished
	visible = false
	_closing = false
	closed.emit()

func is_open() -> bool:
	return visible

## 立即關閉（不播淡出動畫，供父層選單強制收起時避免殘留 _closing 狀態）。
func force_close() -> void:
	visible = false
	_closing = false

func _exit_tree() -> void:
	if EventBus != null and EventBus.settings_changed.is_connected(_on_settings_changed):
		EventBus.settings_changed.disconnect(_on_settings_changed)

func _unhandled_input(event: InputEvent) -> void:
	if not visible or _closing:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()

# ---------------------------------------------------------------------------
# 版面建構
# ---------------------------------------------------------------------------
func _build() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.018, 0.020, 0.036, 0.86)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	# 銳利建築曜石主框（border_width = 1, radius = 2）＋ 朱砂符金頂部點火線
	_frame = Panel.new()
	_frame.name = "Frame"
	_frame.position = FRAME_RECT.position
	_frame.size = FRAME_RECT.size
	_frame.mouse_filter = Control.MOUSE_FILTER_STOP
	_frame.add_theme_stylebox_override(
		"panel", CyberUI.make_panel_style(CyberUI.GOLD, CyberUI.BG_VOID, 1, 2, 24))
	add_child(_frame)

	# 頂部朱砂＋符金雙色點火光條
	var top_hairline: ColorRect = ColorRect.new()
	top_hairline.position = Vector2(1.0, 1.0)
	top_hairline.size = Vector2(FRAME_RECT.size.x - 2.0, 1.0)
	top_hairline.color = CyberUI.HAIRLINE
	top_hairline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(top_hairline)

	var vermilion_bar: ColorRect = ColorRect.new()
	vermilion_bar.position = Vector2(1.0, 1.0)
	vermilion_bar.size = Vector2(210.0, 3.0)
	vermilion_bar.color = CyberUI.VERMILION
	vermilion_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(vermilion_bar)

	var gold_bar: ColorRect = ColorRect.new()
	gold_bar.position = Vector2(215.0, 1.0)
	gold_bar.size = Vector2(84.0, 3.0)
	gold_bar.color = CyberUI.GOLD
	gold_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(gold_bar)

	CyberUI.add_corner_brackets(_frame, FRAME_RECT.size, CyberUI.VERMILION, 18.0, 1.6)

	# 社論風標題區：暖象牙金宋體主標 ＋ 朱印「調校」＋ 寬字距英文副標 ＋ 右上 ESC 鍵帽
	CyberUI.make_label(_frame, "系 統 設 定", 44, Color("#F6E6BA"),
		Vector2(70.0, 22.0), Vector2(280.0, 56.0), HORIZONTAL_ALIGNMENT_LEFT, 6, CyberUI.title_font())
	CyberUI.make_seal_stamp(
		_frame, "調校", Vector2(340.0, 26.0), Vector2(54.0, 48.0), 19, CyberUI.VERMILION)
	CyberUI.make_label(_frame, "SYSTEM CONFIGURATION  //  影音顯示 × 操控體驗", 16, CyberUI.TEXT_DIM,
		Vector2(70.0, 82.0), Vector2(680.0, 24.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.cyber_latin_font())

	CyberUI.make_keycap(_frame, "ESC", Vector2(FRAME_RECT.size.x - 188.0, 36.0), CyberUI.GOLD, 14)
	CyberUI.make_label(_frame, "返回", 17, CyberUI.TEXT_DIM,
		Vector2(FRAME_RECT.size.x - 130.0, 34.0), Vector2(60.0, 30.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())

	# 極簡底線分頁列（無厚重外框，底線指示作用中分頁）
	var tab_baseline: ColorRect = ColorRect.new()
	tab_baseline.position = Vector2(70.0, 178.0)
	tab_baseline.size = Vector2(FRAME_RECT.size.x - 140.0, 1.0)
	tab_baseline.color = CyberUI.HAIRLINE
	tab_baseline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(tab_baseline)

	_tab_audio_button = _make_tab_button("◈  影音顯示", Vector2(70.0, 124.0))
	_tab_control_button = _make_tab_button("◈  操控體驗", Vector2(326.0, 124.0))
	_tab_audio_button.name = "TabAudio"
	_tab_control_button.name = "TabControl"
	_tab_audio_button.pressed.connect(_on_tab_audio_pressed)
	_tab_control_button.pressed.connect(_on_tab_control_pressed)

	_page_audio = Control.new()
	_page_audio.name = "PageAudio"
	_page_audio.position = PAGE_POS
	_page_audio.size = PAGE_SIZE
	_frame.add_child(_page_audio)

	_page_control = Control.new()
	_page_control.name = "PageControl"
	_page_control.position = PAGE_POS
	_page_control.size = PAGE_SIZE
	_page_control.visible = false
	_frame.add_child(_page_control)

	_build_audio_page()
	_build_control_page()
	_build_footer()
	_refresh_tabs()
	_refresh_from_settings()

func _make_tab_button(text: String, pos: Vector2) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.position = pos
	button.size = Vector2(240.0, 55.0)
	button.process_mode = Node.PROCESS_MODE_ALWAYS
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", CyberUI.heading_font())
	button.add_theme_font_size_override("font_size", 24)
	button.mouse_entered.connect(_play_hover)
	button.focus_entered.connect(_play_hover)
	_frame.add_child(button)
	return button

func _apply_tab_style(button: Button, active: bool) -> void:
	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = Color(CyberUI.GOLD.r, CyberUI.GOLD.g, CyberUI.GOLD.b, 0.08) if active else Color(0.0, 0.0, 0.0, 0.0)
	normal.border_width_left = 0
	normal.border_width_top = 0
	normal.border_width_right = 0
	normal.border_width_bottom = 3 if active else 0
	normal.border_color = CyberUI.GOLD if active else Color(0.0, 0.0, 0.0, 0.0)
	normal.content_margin_left = 12.0
	normal.content_margin_right = 12.0
	normal.content_margin_top = 6.0
	normal.content_margin_bottom = 6.0

	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(CyberUI.GOLD.r, CyberUI.GOLD.g, CyberUI.GOLD.b, 0.12) if active else Color(1.0, 1.0, 1.0, 0.04)
	if not active:
		hover.border_width_bottom = 2
		hover.border_color = Color(CyberUI.CYAN.r, CyberUI.CYAN.g, CyberUI.CYAN.b, 0.52)

	var pressed: StyleBoxFlat = hover.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(CyberUI.GOLD.r, CyberUI.GOLD.g, CyberUI.GOLD.b, 0.16)

	var focus: StyleBoxFlat = hover.duplicate() as StyleBoxFlat
	focus.border_width_bottom = 3
	focus.border_color = CyberUI.GOLD

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_color_override("font_color", CyberUI.GOLD if active else CyberUI.TEXT_DIM)
	button.add_theme_color_override("font_hover_color", CyberUI.GOLD if active else CyberUI.TEXT)
	button.add_theme_color_override("font_focus_color", CyberUI.GOLD)
	button.add_theme_color_override("font_pressed_color", CyberUI.GOLD)

## 建立極簡扁平曜石設定列（0 外框 ＋ 1px 細線底邊 ＋ 左側 3px 細標記）。
func _make_row(parent: Control, y: float, height: float, accent: Color) -> Panel:
	var row: Panel = Panel.new()
	row.position = Vector2(0.0, y)
	row.size = Vector2(PAGE_SIZE.x, height)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.064, 0.105, 0.65)
	style.border_color = CyberUI.HAIRLINE
	style.border_width_left = 0
	style.border_width_top = 0
	style.border_width_right = 0
	style.border_width_bottom = 1
	row.add_theme_stylebox_override("panel", style)
	parent.add_child(row)

	var tick: ColorRect = ColorRect.new()
	tick.position = Vector2(0.0, 14.0)
	tick.size = Vector2(3.0, maxf(height - 28.0, 12.0))
	tick.color = Color(accent.r, accent.g, accent.b, 0.78)
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(tick)
	return row

func _row_title(row: Panel, text: String, accent: Color) -> void:
	CyberUI.make_label(row, text, 23, accent.lightened(0.24),
		Vector2(22.0, 10.0), Vector2(520.0, 30.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())

func _row_desc(row: Panel, text: String, y: float = 40.0, width: float = 540.0) -> Label:
	return CyberUI.make_label(row, text, 17, CyberUI.TEXT_DIM,
		Vector2(22.0, y), Vector2(width, 24.0))

func _make_toggle(row: Panel, accent: Color, pos: Vector2, node_name: String) -> Button:
	var button: Button = Button.new()
	button.name = node_name
	button.toggle_mode = true
	button.text = "關閉"
	button.position = pos
	button.size = TOGGLE_SIZE
	button.custom_minimum_size = TOGGLE_SIZE
	button.process_mode = Node.PROCESS_MODE_ALWAYS
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	CyberUI.style_button(button, accent, 21, false)
	row.add_child(button)
	button.mouse_entered.connect(_play_hover)
	button.focus_entered.connect(_play_hover)
	return button

func _make_option_button(row: Panel, accent: Color, pos: Vector2, text: String, node_name: String) -> Button:
	var button: Button = Button.new()
	button.name = node_name
	button.text = text
	button.position = pos
	button.size = OPTION_SIZE
	button.custom_minimum_size = OPTION_SIZE
	button.process_mode = Node.PROCESS_MODE_ALWAYS
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	CyberUI.style_button(button, accent, 20, false)
	button.add_theme_color_override("font_color", CyberUI.TEXT_SOFT)
	row.add_child(button)
	button.mouse_entered.connect(_play_hover)
	button.focus_entered.connect(_play_hover)
	return button

func _make_slider(row: Panel, accent: Color, pos: Vector2, width: float, node_name: String) -> HSlider:
	var slider: HSlider = HSlider.new()
	slider.name = node_name
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.position = pos
	slider.size = Vector2(width, 30.0)
	slider.process_mode = Node.PROCESS_MODE_ALWAYS
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	CyberUI.style_slider(slider, accent)
	row.add_child(slider)
	return slider

# --- 分頁一：影音顯示 ---
func _build_audio_page() -> void:
	# 1. 主系統音量 + 試音
	var volume_row: Panel = _make_row(_page_audio, 0.0, VOLUME_ROW_H, CyberUI.CYAN)
	_row_title(volume_row, "主系統音量", CyberUI.CYAN)
	_row_desc(volume_row, "調整全遊戲 8-bit 合成音效音量（0% ~ 100%）", 42.0, 380.0)
	_volume_slider = _make_slider(volume_row, CyberUI.CYAN, Vector2(424.0, 31.0), 426.0, "VolumeSlider")
	_volume_slider.value_changed.connect(_on_volume_slider_changed)
	_volume_value = CyberUI.make_label(volume_row, "80%", 25, CyberUI.CYAN,
		Vector2(860.0, 24.0), Vector2(108.0, 44.0), HORIZONTAL_ALIGNMENT_RIGHT, 0, CyberUI.mono_font())
	_volume_value.name = "VolumeValue"

	var try_button: Button = Button.new()
	try_button.name = "TestSoundButton"
	try_button.text = "♪ 試音"
	try_button.position = Vector2(986.0, 24.0)
	try_button.size = Vector2(170.0, 44.0)
	try_button.process_mode = Node.PROCESS_MODE_ALWAYS
	try_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	CyberUI.style_button(try_button, CyberUI.GOLD, 20, false)
	try_button.pressed.connect(_on_test_sound_pressed)
	try_button.mouse_entered.connect(_play_hover)
	try_button.focus_entered.connect(_play_hover)
	volume_row.add_child(try_button)

	# 2. 音效靜音
	var mute_row: Panel = _make_row(_page_audio, 100.0, ROW_H, CyberUI.AMBER)
	_row_title(mute_row, "音效靜音", CyberUI.AMBER)
	_row_desc(mute_row, "立即靜音所有程式合成音效（不影響作業系統音量）")
	_mute_button = _make_toggle(mute_row, CyberUI.AMBER, Vector2(980.0, 16.0), "MuteToggle")
	_mute_button.toggled.connect(_on_mute_toggled)

	# 3. 顯示模式
	var mode_row: Panel = _make_row(_page_audio, 186.0, ROW_H, CyberUI.MINT)
	_row_title(mode_row, "顯示模式", CyberUI.MINT)
	_row_desc(mode_row, "全螢幕／視窗化切換（視窗化時套用下方解析度並自動置中）")
	_fullscreen_button = _make_toggle(mode_row, CyberUI.MINT, Vector2(980.0, 16.0), "FullscreenToggle")
	_fullscreen_button.toggled.connect(_on_fullscreen_toggled)

	# 4. 視窗解析度
	var resolution_row: Panel = _make_row(_page_audio, 272.0, ROW_H, CyberUI.PURPLE)
	_row_title(resolution_row, "視窗解析度", CyberUI.PURPLE)
	_resolution_hint = _row_desc(resolution_row, "視窗化時生效；大於螢幕可用範圍會自動夾限", 40.0, 540.0)
	_resolution_hint.name = "ResolutionHint"
	for i: int in range(SettingsManager.RESOLUTIONS.size()):
		var option: Button = _make_option_button(
			resolution_row, CyberUI.PURPLE,
			Vector2(616.0 + float(i) * (OPTION_SIZE.x + OPTION_GAP), 15.0),
			SettingsManager.RESOLUTION_LABELS[i], "ResolutionButton%d" % i)
		option.pressed.connect(_on_resolution_pressed.bind(i))
		_resolution_buttons.append(option)

	# 5. 垂直同步
	var vsync_row: Panel = _make_row(_page_audio, 358.0, ROW_H, CyberUI.CYAN)
	_row_title(vsync_row, "垂直同步（VSync）", CyberUI.CYAN)
	_row_desc(vsync_row, "開啟可避免高速彈幕造成的畫面撕裂")
	_vsync_button = _make_toggle(vsync_row, CyberUI.CYAN, Vector2(980.0, 16.0), "VsyncToggle")
	_vsync_button.toggled.connect(_on_vsync_toggled)

	# 6. 霓虹輝光
	var glow_row: Panel = _make_row(_page_audio, 444.0, ROW_H, CyberUI.GOLD)
	_row_title(glow_row, "霓虹輝光特效", CyberUI.GOLD)
	_row_desc(glow_row, "關閉 WorldEnvironment 輝光可提升低階顯示卡效能")
	_glow_button = _make_toggle(glow_row, CyberUI.GOLD, Vector2(980.0, 16.0), "GlowToggle")
	_glow_button.toggled.connect(_on_glow_toggled)

# --- 分頁二：操控體驗 ---
func _build_control_page() -> void:
	# 1. 瞄準模式（三選一）
	var aim_row: Panel = _make_row(_page_control, 0.0, AIM_ROW_H, CyberUI.CYAN)
	_row_title(aim_row, "瞄準模式", CyberUI.CYAN)
	_row_desc(aim_row, "混合瞄準：滑鼠優先，按 J 射擊時退回最近敵人鎖定", 38.0, 560.0)
	_row_desc(aim_row, "強制鎖敵：一律自動瞄準最近敵人　·　僅滑鼠：永遠朝游標方向", 64.0, 560.0)
	_aim_hint = CyberUI.make_label(aim_row, "目前：混合瞄準", 18, CyberUI.MINT,
		Vector2(22.0, 96.0), Vector2(560.0, 26.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.mono_font())
	_aim_hint.name = "AimHint"
	for i: int in range(AIM_MODE_KEYS.size()):
		var option: Button = _make_option_button(
			aim_row, CyberUI.CYAN,
			Vector2(616.0 + float(i) * (OPTION_SIZE.x + OPTION_GAP), 44.0),
			SettingsManager.AIM_MODE_LABELS[i], "AimButton%d" % i)
		option.pressed.connect(_on_aim_mode_pressed.bind(i))
		_aim_buttons.append(option)

	# 2. 螢幕震動強度
	var shake_row: Panel = _make_row(_page_control, 144.0, VOLUME_ROW_H, CyberUI.AMBER)
	_row_title(shake_row, "螢幕震動強度", CyberUI.AMBER)
	_row_desc(shake_row, "0% 完全關閉震動（敏感玩家建議調低）", 42.0, 380.0)
	_shake_slider = _make_slider(shake_row, CyberUI.AMBER, Vector2(424.0, 31.0), 426.0, "ShakeSlider")
	_shake_slider.value_changed.connect(_on_shake_slider_changed)
	_shake_value = CyberUI.make_label(shake_row, "100%", 25, CyberUI.AMBER,
		Vector2(860.0, 24.0), Vector2(160.0, 44.0), HORIZONTAL_ALIGNMENT_RIGHT, 0, CyberUI.mono_font())
	_shake_value.name = "ShakeValue"

	# 3. 顯示傷害數字
	var damage_row: Panel = _make_row(_page_control, 244.0, ROW_H, CyberUI.CRIMSON)
	_row_title(damage_row, "顯示傷害數字", CyberUI.CRIMSON)
	_row_desc(damage_row, "攻擊命中時顯示飄浮傷害數字（關閉可減少視覺干擾）")
	_damage_button = _make_toggle(damage_row, CyberUI.CRIMSON, Vector2(980.0, 16.0), "DamageToggle")
	_damage_button.toggled.connect(_on_damage_numbers_toggled)

	# 4. 顯示 FPS
	var fps_row: Panel = _make_row(_page_control, 330.0, ROW_H, CyberUI.MINT)
	_row_title(fps_row, "顯示 FPS 幀率", CyberUI.MINT)
	_row_desc(fps_row, "於畫面右上角顯示即時幀率疊層")
	_fps_button = _make_toggle(fps_row, CyberUI.MINT, Vector2(980.0, 16.0), "FpsToggle")
	_fps_button.toggled.connect(_on_show_fps_toggled)

	CyberUI.make_label(_page_control, "AUTO-SAVE  //  所有設定即時套用並自動儲存至 user://settings.cfg",
		16, CyberUI.TEXT_DIM, Vector2(0.0, 430.0), Vector2(PAGE_SIZE.x, 26.0),
		HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.cyber_latin_font())

# --- 底部按鈕列 ---
func _build_footer() -> void:
	var footer_line: ColorRect = ColorRect.new()
	footer_line.position = Vector2(70.0, 774.0)
	footer_line.size = Vector2(FRAME_RECT.size.x - 140.0, 1.0)
	footer_line.color = CyberUI.HAIRLINE
	footer_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(footer_line)

	var reset_button: Button = Button.new()
	reset_button.name = "ResetButton"
	reset_button.text = "↺  恢復預設"
	reset_button.position = Vector2(310.0, 792.0)
	reset_button.size = Vector2(336.0, 64.0)
	reset_button.process_mode = Node.PROCESS_MODE_ALWAYS
	reset_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	CyberUI.style_button(reset_button, CyberUI.AMBER, 24, true)
	reset_button.add_theme_color_override("font_color", CyberUI.AMBER.lightened(0.2))
	reset_button.pressed.connect(_on_reset_pressed)
	reset_button.mouse_entered.connect(_play_hover)
	reset_button.focus_entered.connect(_play_hover)
	_frame.add_child(reset_button)

	var done_button: Button = Button.new()
	done_button.name = "DoneButton"
	done_button.text = "▸  完成並關閉"
	done_button.position = Vector2(674.0, 792.0)
	done_button.size = Vector2(336.0, 64.0)
	done_button.process_mode = Node.PROCESS_MODE_ALWAYS
	done_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	CyberUI.style_button(done_button, CyberUI.GOLD, 24, true)
	done_button.add_theme_color_override("font_color", CyberUI.GOLD)
	done_button.pressed.connect(_on_done_pressed)
	done_button.mouse_entered.connect(_play_hover)
	done_button.focus_entered.connect(_play_hover)
	_frame.add_child(done_button)

# ---------------------------------------------------------------------------
# 分頁切換
# ---------------------------------------------------------------------------
func _on_tab_audio_pressed() -> void:
	AudioManager.play_sfx("orb", 1.1, -8.0)
	_show_page(0)

func _on_tab_control_pressed() -> void:
	AudioManager.play_sfx("orb", 1.1, -8.0)
	_show_page(1)

func _show_page(index: int) -> void:
	_page_audio.visible = index == 0
	_page_control.visible = index == 1
	_refresh_tabs()

func _refresh_tabs() -> void:
	var audio_active: bool = _page_audio != null and _page_audio.visible
	if _tab_audio_button != null:
		_apply_tab_style(_tab_audio_button, audio_active)
	if _tab_control_button != null:
		_apply_tab_style(_tab_control_button, not audio_active)

# ---------------------------------------------------------------------------
# 設定同步
# ---------------------------------------------------------------------------
func _refresh_from_settings() -> void:
	if _volume_slider != null:
		_volume_slider.set_value_no_signal(round(SettingsManager.get_master_volume() * 100.0))
	if _volume_value != null:
		_volume_value.text = "%d%%" % int(round(SettingsManager.get_master_volume() * 100.0))
	if _mute_button != null:
		_mute_button.set_pressed_no_signal(SettingsManager.is_muted())
		_set_toggle_text(_mute_button, SettingsManager.is_muted())
	if _fullscreen_button != null:
		_fullscreen_button.set_pressed_no_signal(SettingsManager.is_fullscreen())
		_set_toggle_text(_fullscreen_button, SettingsManager.is_fullscreen(), "全螢幕", "視窗化")
	if _vsync_button != null:
		_vsync_button.set_pressed_no_signal(SettingsManager.get_vsync())
		_set_toggle_text(_vsync_button, SettingsManager.get_vsync())
	if _glow_button != null:
		_glow_button.set_pressed_no_signal(SettingsManager.get_glow_enabled())
		_set_toggle_text(_glow_button, SettingsManager.get_glow_enabled())
	if _damage_button != null:
		_damage_button.set_pressed_no_signal(SettingsManager.get_show_damage_numbers())
		_set_toggle_text(_damage_button, SettingsManager.get_show_damage_numbers())
	if _fps_button != null:
		_fps_button.set_pressed_no_signal(SettingsManager.get_show_fps())
		_set_toggle_text(_fps_button, SettingsManager.get_show_fps())

	for i: int in range(_resolution_buttons.size()):
		var selected: bool = i == SettingsManager.get_window_resolution_index()
		_resolution_buttons[i].set_pressed_no_signal(selected)
		_resolution_buttons[i].add_theme_color_override(
			"font_color", CyberUI.GOLD if selected else CyberUI.TEXT_SOFT)
	if _resolution_hint != null:
		if SettingsManager.is_fullscreen():
			_resolution_hint.text = "全螢幕時解析度由顯示器決定；下方選項於切回視窗化時套用"
		else:
			_resolution_hint.text = "目前視窗：%s（大於螢幕可用範圍會自動夾限）" % SettingsManager.get_window_resolution_label()

	for i: int in range(_aim_buttons.size()):
		var active: bool = AIM_MODE_KEYS[i] == SettingsManager.get_aim_mode()
		_aim_buttons[i].set_pressed_no_signal(active)
		_aim_buttons[i].add_theme_color_override(
			"font_color", CyberUI.GOLD if active else CyberUI.TEXT_SOFT)
	if _aim_hint != null:
		_aim_hint.text = "目前：%s" % SettingsManager.get_aim_mode_label()

	if _shake_slider != null:
		_shake_slider.set_value_no_signal(round(SettingsManager.get_screen_shake_scale() * 100.0))
	if _shake_value != null:
		_shake_value.text = "%d%%" % int(round(SettingsManager.get_screen_shake_scale() * 100.0))

	_refresh_tabs()

func _set_toggle_text(button: Button, enabled: bool, on_text: String = "開啟", off_text: String = "關閉") -> void:
	button.text = on_text if enabled else off_text
	button.add_theme_color_override("font_color", CyberUI.GOLD if enabled else CyberUI.TEXT_SOFT)

# ---------------------------------------------------------------------------
# 控件回呼
# ---------------------------------------------------------------------------
func _on_volume_slider_changed(value: float) -> void:
	SettingsManager.set_master_volume(value / 100.0)
	if _volume_value != null:
		_volume_value.text = "%d%%" % int(round(SettingsManager.get_master_volume() * 100.0))

func _on_test_sound_pressed() -> void:
	AudioManager.play_sfx("orb", 1.1, -4.0)

func _on_mute_toggled(pressed: bool) -> void:
	SettingsManager.set_muted(pressed)

func _on_fullscreen_toggled(pressed: bool) -> void:
	SettingsManager.set_fullscreen(pressed)

func _on_resolution_pressed(index: int) -> void:
	AudioManager.play_sfx("buy", 1.05, -10.0)
	SettingsManager.set_window_resolution_index(index)

func _on_vsync_toggled(pressed: bool) -> void:
	SettingsManager.set_vsync(pressed)

func _on_glow_toggled(pressed: bool) -> void:
	SettingsManager.set_glow_enabled(pressed)

func _on_aim_mode_pressed(index: int) -> void:
	AudioManager.play_sfx("buy", 1.05, -10.0)
	if index < 0 or index >= AIM_MODE_KEYS.size():
		return
	SettingsManager.set_aim_mode(AIM_MODE_KEYS[index])

func _on_shake_slider_changed(value: float) -> void:
	SettingsManager.set_screen_shake_scale(value / 100.0)
	if _shake_value != null:
		_shake_value.text = "%d%%" % int(round(SettingsManager.get_screen_shake_scale() * 100.0))

func _on_damage_numbers_toggled(pressed: bool) -> void:
	SettingsManager.set_show_damage_numbers(pressed)

func _on_show_fps_toggled(pressed: bool) -> void:
	SettingsManager.set_show_fps(pressed)

func _on_reset_pressed() -> void:
	AudioManager.play_sfx("shield_break", 1.0, -6.0)
	SettingsManager.reset_defaults()

func _on_done_pressed() -> void:
	close()

func _on_settings_changed() -> void:
	_refresh_from_settings()

func _play_hover() -> void:
	AudioManager.play_sfx("orb", 1.2, -10.0)
