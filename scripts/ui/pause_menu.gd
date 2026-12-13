class_name PauseMenu
extends CanvasLayer
## 戰術暫停選單（Cyberpunk 2077 × Sekiro 建築風戰術介面）— 按 `Escape` 開關。
##
## 保持既有契約：
##   - `PROCESS_MODE_ALWAYS`、`layer = 30`、`signal restart_requested`、`signal title_requested`
##   - 支援「地牢（4 鈕）／備戰道觀大廳（3 鈕）」雙模式版面（`set_lobby_mode()`）
##   - 內嵌 `SettingsPanel`（`open_settings()`）與雙層 `Escape` 返回、即時音量同步
##   - `_blocked_by_other_panel()` 完整保留 5 群組阻擋契約。

signal restart_requested
signal title_requested

const MODAL_RECT: Rect2 = Rect2(420.0, 96.0, 1080.0, 888.0)

var _root: Control
var _modal: Panel
var _title: Label
var _subtitle_label: Label
var _volume_slider: HSlider
var _volume_value: Label
var _perk_list: VBoxContainer
var _perk_empty: Label
var _resume_button: Button
var _settings_button: Button
var _lobby_button: Button
var _title_button: Button
var _settings_panel: SettingsPanel
## `true` 時為「備戰道觀大廳」模式（隱藏返回道觀按鈕、改寫文案與按鈕幾何）。
var _lobby_mode: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if layer == 1:
		layer = 30
	_build()
	visible = false
	EventBus.settings_changed.connect(_on_settings_changed)

func _exit_tree() -> void:
	if EventBus != null and EventBus.settings_changed.is_connected(_on_settings_changed):
		EventBus.settings_changed.disconnect(_on_settings_changed)

## 切換「地牢／大廳」場景模式版面（可在 `_ready()` 前或後安全呼叫）。
func set_lobby_mode(enabled: bool) -> void:
	_lobby_mode = enabled
	_apply_mode_layout()

## 依 `_lobby_mode` 重新配置底部按鈕與說明文案；地牢模式與 `Main.tscn` 100% 相容。
func _apply_mode_layout() -> void:
	if _modal == null or _subtitle_label == null:
		return
	var btn_y: float = 788.0
	if _lobby_mode:
		if _lobby_button != null:
			_lobby_button.visible = false
		_style_action_button(_resume_button, "▸  繼續備戰", CyberUI.CYAN,
			CyberUI.GOLD, Vector2(56.0, btn_y), 306.0, 24)
		_style_action_button(_settings_button, "⚙  系統設定", CyberUI.MINT,
			CyberUI.MINT.lightened(0.25), Vector2(387.0, btn_y), 306.0, 24)
		_style_action_button(_title_button, "⌂  返回標題", CyberUI.VERMILION,
			Color("#FF9BB0"), Vector2(718.0, btn_y), 306.0, 24)
		_subtitle_label.text = "SYSTEM PAUSED  //  按 Escape 繼續備戰"
		if _perk_empty != null:
			_perk_empty.text = "目前位於備戰道觀（踏入北方傳送陣後即可出征地牢）"
	else:
		if _lobby_button != null:
			_lobby_button.visible = true
		_style_action_button(_resume_button, "▸ 繼續戰鬥", CyberUI.CYAN,
			CyberUI.GOLD, Vector2(57.0, btn_y), 228.0, 23)
		_style_action_button(_settings_button, "⚙ 系統設定", CyberUI.MINT,
			CyberUI.MINT.lightened(0.25), Vector2(303.0, btn_y), 228.0, 23)
		_style_action_button(_lobby_button, "◈ 返回道觀", CyberUI.AMBER,
			CyberUI.AMBER.lightened(0.25), Vector2(549.0, btn_y), 228.0, 23)
		_style_action_button(_title_button, "⌂ 返回標題", CyberUI.VERMILION,
			Color("#FF9BB0"), Vector2(795.0, btn_y), 228.0, 23)
		_subtitle_label.text = "SYSTEM PAUSED  //  按 Escape 繼續戰鬥"
		if _perk_empty != null:
			_perk_empty.text = "尚未取得任何道術天賦或卦象（突破樓層後可三選一）"

func _style_action_button(button: Button, text: String, accent: Color,
		font_color: Color, pos: Vector2, width: float, font_size: int = 24) -> void:
	if button == null:
		return
	button.text = text
	button.position = pos
	button.size = Vector2(width, 72.0)
	CyberUI.style_button(button, accent, font_size, true)
	button.add_theme_color_override("font_color", font_color)

func _unhandled_input(event: InputEvent) -> void:
	# 系統設定面板開啟中時由其自行處理 Escape 關閉並退回暫停選單。
	if _settings_panel != null and _settings_panel.is_open():
		return
	if event.is_action_pressed("pause"):
		toggle()
		get_viewport().set_input_as_handled()

func toggle() -> void:
	if visible:
		close()
		return
	open()

func open() -> void:
	if _blocked_by_other_panel():
		return
	SettingsManager.ensure_loaded()
	_sync_volume_controls()
	_refresh_perk_list()
	if _settings_panel != null:
		_settings_panel.force_close()
	if _modal != null:
		_modal.visible = true
	visible = true
	get_tree().paused = true
	if _modal != null:
		_modal.scale = Vector2(0.96, 0.96)
		_modal.modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.set_parallel(true)
		tw.tween_property(_modal, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_modal, "modulate:a", 1.0, 0.14)
	AudioManager.play_sfx("buy", 1.0, -8.0)

func close() -> void:
	if _settings_panel != null:
		_settings_panel.force_close()
	if _modal != null:
		_modal.visible = true
	visible = false
	get_tree().paused = false

## 局內開啟完整系統設定面板（若尚未暫停會先進入暫停狀態）。
func open_settings(initial_tab: int = 0) -> void:
	if not visible:
		open()
		if not visible:
			return
	if _settings_panel == null or _settings_panel.is_open():
		return
	if _modal != null:
		_modal.visible = false
	_settings_panel.open(initial_tab)

func _blocked_by_other_panel() -> bool:
	for group_name: String in ["perk_panel", "game_over_panel", "artifact_starter_panel", "forge_panel", "tutorial_modal"]:
		var node: Node = get_tree().get_first_node_in_group(group_name)
		if node is CanvasLayer and (node as CanvasLayer).visible:
			return true
	return false

# ---------------------------------------------------------------------------
# 邏輯
# ---------------------------------------------------------------------------
func _on_volume_changed(value: float) -> void:
	var volume: float = value / 100.0
	SettingsManager.set_master_volume(volume)
	_update_volume_label(SettingsManager.get_master_volume())

func _update_volume_label(volume: float) -> void:
	if _volume_value != null:
		_volume_value.text = "%d%%" % int(round(volume * 100.0))

func _sync_volume_controls() -> void:
	if _volume_slider == null:
		return
	var volume: float = SettingsManager.get_master_volume()
	_volume_slider.set_value_no_signal(clampf(volume * 100.0, 0.0, 100.0))
	_update_volume_label(volume)

func _on_settings_changed() -> void:
	_sync_volume_controls()

func _refresh_perk_list() -> void:
	if _perk_list == null:
		return
	for child: Node in _perk_list.get_children():
		child.queue_free()

	var player: Node = get_tree().get_first_node_in_group("player")
	var stacks: Dictionary = {}
	if player != null:
		var raw: Variant = player.get("perk_stacks")
		if raw is Dictionary:
			stacks = raw as Dictionary

	if stacks.is_empty():
		_perk_empty.visible = true
		return
	_perk_empty.visible = false

	for perk_id: String in stacks.keys():
		var data: PerkData = PerkLibrary.find_by_id(perk_id)
		var count: int = int(stacks[perk_id])
		var hex: bool = PerkLibrary.is_hexagram(perk_id)
		var accent: Color = data.accent if data != null else CyberUI.GOLD

		var row_card: Panel = Panel.new()
		row_card.custom_minimum_size = Vector2(916.0, 72.0)
		row_card.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var row_style: StyleBoxFlat = StyleBoxFlat.new()
		row_style.bg_color = CyberUI.BG_CARD_HEX if hex else Color(0.052, 0.060, 0.098, 0.88)
		row_style.border_color = Color(accent.r, accent.g, accent.b, 0.32) if hex else CyberUI.HAIRLINE
		row_style.border_width_left = 0
		row_style.border_width_top = 0
		row_style.border_width_right = 0
		row_style.border_width_bottom = 1
		row_style.corner_radius_top_left = 1
		row_style.corner_radius_top_right = 1
		row_style.corner_radius_bottom_left = 1
		row_style.corner_radius_bottom_right = 1
		row_card.add_theme_stylebox_override("panel", row_style)
		_perk_list.add_child(row_card)

		var bar: ColorRect = ColorRect.new()
		bar.position = Vector2(0.0, 0.0)
		bar.size = Vector2(4.0, 72.0)
		bar.color = CyberUI.VERMILION if hex else accent
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_card.add_child(bar)

		var title_text: String = data.perk_name if data != null else perk_id
		if hex:
			title_text = "【天機卦】" + title_text
		elif count > 1:
			title_text = "%s  ×%d" % [title_text, count]
		CyberUI.make_label(row_card, title_text, 22, Color("#FFE8A3") if hex else accent.lightened(0.2),
			Vector2(20.0, 8.0), Vector2(880.0, 28.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())

		if data != null:
			CyberUI.make_label(row_card, data.description, 18, CyberUI.TEXT_SOFT,
				Vector2(20.0, 38.0), Vector2(880.0, 26.0))

func _on_resume_pressed() -> void:
	AudioManager.play_sfx("buy", 1.0, -8.0)
	close()

func _on_settings_pressed() -> void:
	open_settings(0)

func _on_settings_closed() -> void:
	if not visible:
		return
	_sync_volume_controls()
	if _modal != null:
		_modal.visible = true
	if _settings_button != null and is_instance_valid(_settings_button):
		_settings_button.grab_focus()

func _on_restart_pressed() -> void:
	AudioManager.play_sfx("buy", 0.9, -6.0)
	if _settings_panel != null:
		_settings_panel.force_close()
	if _modal != null:
		_modal.visible = true
	visible = false
	get_tree().paused = false
	restart_requested.emit()

## 返回標題畫面：關閉選單、解除暫停後交由場景端切換到 `TitleScreen.tscn`。
func _on_title_pressed() -> void:
	if AudioManager.has_sfx("buy"):
		AudioManager.play_sfx("buy", 0.85, -6.0)
	if _settings_panel != null:
		_settings_panel.force_close()
	if _modal != null:
		_modal.visible = true
	visible = false
	get_tree().paused = false
	title_requested.emit()

func _on_button_hover() -> void:
	if AudioManager.has_sfx("orb"):
		AudioManager.play_sfx("orb", 1.2, -10.0)

# ---------------------------------------------------------------------------
# 程式生成 UI
# ---------------------------------------------------------------------------
func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.theme = CyberUI.build_theme()
	add_child(_root)

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.018, 0.020, 0.036, 0.86)
	dim.size = Vector2(1920.0, 1080.0)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)

	_modal = CyberUI.add_panel(_root, MODAL_RECT, CyberUI.VERMILION, CyberUI.BG_VOID, 18.0, 2, true)
	_modal.pivot_offset = MODAL_RECT.size * 0.5

	# 左上 4px 朱砂直向點火條
	var left_bar: ColorRect = ColorRect.new()
	left_bar.position = Vector2(0.0, 0.0)
	left_bar.size = Vector2(4.0, 180.0)
	left_bar.color = CyberUI.VERMILION
	left_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal.add_child(left_bar)

	# 儀式感置中標題頭 + 右上朱印落款
	var header: Control = CyberUI.add_ceremonial_header(
		_modal, "戰 術 暫 停", "SYSTEM PAUSED  //  按 Escape 繼續戰鬥",
		820.0, 24.0, CyberUI.GOLD, 44)
	_title = header.get_node("TitleLabel") as Label
	_subtitle_label = header.get_node("SubtitleLabel") as Label

	CyberUI.make_seal_stamp(
		_modal, "暫停", Vector2(MODAL_RECT.size.x - 102.0, 26.0),
		Vector2(62.0, 62.0), 21, CyberUI.VERMILION)

	var content_w: float = MODAL_RECT.size.x - 112.0
	CyberUI.add_divider(_modal, Vector2(56.0, 140.0), content_w, CyberUI.VERMILION)

	# 扁平化音量控制列（1px 細線底框，無厚重圓角次框）
	var vol_row: Panel = Panel.new()
	vol_row.position = Vector2(56.0, 158.0)
	vol_row.size = Vector2(content_w, 72.0)
	vol_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vol_style: StyleBoxFlat = StyleBoxFlat.new()
	vol_style.bg_color = Color(0.048, 0.056, 0.092, 0.72)
	vol_style.border_color = CyberUI.HAIRLINE
	vol_style.border_width_left = 0
	vol_style.border_width_right = 0
	vol_style.border_width_top = 1
	vol_style.border_width_bottom = 1
	vol_row.add_theme_stylebox_override("panel", vol_style)
	_modal.add_child(vol_row)

	var vol_tick: ColorRect = ColorRect.new()
	vol_tick.position = Vector2(0.0, 18.0)
	vol_tick.size = Vector2(3.0, 36.0)
	vol_tick.color = CyberUI.CYAN
	vol_tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vol_row.add_child(vol_tick)

	CyberUI.make_label(vol_row, "主系統音量", 23, CyberUI.TEXT,
		Vector2(20.0, 17.0), Vector2(160.0, 38.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())

	_volume_slider = HSlider.new()
	_volume_slider.min_value = 0.0
	_volume_slider.max_value = 100.0
	_volume_slider.step = 1.0
	_volume_slider.position = Vector2(194.0, 21.0)
	_volume_slider.size = Vector2(648.0, 30.0)
	_volume_slider.process_mode = Node.PROCESS_MODE_ALWAYS
	_volume_slider.value_changed.connect(_on_volume_changed)
	CyberUI.style_slider(_volume_slider, CyberUI.CYAN)
	vol_row.add_child(_volume_slider)

	_volume_value = CyberUI.make_label(vol_row, "80%", 25, CyberUI.CYAN,
		Vector2(854.0, 16.0), Vector2(96.0, 40.0), HORIZONTAL_ALIGNMENT_RIGHT, 0, CyberUI.mono_font())

	# 天賦與卦象清單區段標頭
	CyberUI.make_label(_modal, "◈ 本局道術天賦與天機卦象", 24, CyberUI.GOLD,
		Vector2(56.0, 250.0), Vector2(520.0, 34.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())
	CyberUI.make_label(_modal, "ACTIVE BLESSINGS & HEXAGRAMS", 14, CyberUI.TEXT_DIM,
		Vector2(620.0, 256.0), Vector2(404.0, 24.0), HORIZONTAL_ALIGNMENT_RIGHT, 0, CyberUI.cyber_latin_font())

	# 清單容器（深墨凹槽 ＋ 1px 細框）
	var list_frame: Panel = Panel.new()
	list_frame.position = Vector2(56.0, 290.0)
	list_frame.size = Vector2(content_w, 472.0)
	list_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var list_style: StyleBoxFlat = StyleBoxFlat.new()
	list_style.bg_color = Color(0.022, 0.026, 0.046, 0.86)
	list_style.border_color = CyberUI.HAIRLINE
	list_style.set_border_width_all(1)
	list_style.corner_radius_top_left = 2
	list_style.corner_radius_top_right = 2
	list_style.corner_radius_bottom_left = 2
	list_style.corner_radius_bottom_right = 2
	list_frame.add_theme_stylebox_override("panel", list_style)
	_modal.add_child(list_frame)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.position = Vector2(14.0, 12.0)
	scroll.size = Vector2(content_w - 28.0, 448.0)
	scroll.process_mode = Node.PROCESS_MODE_ALWAYS
	list_frame.add_child(scroll)

	_perk_list = VBoxContainer.new()
	_perk_list.name = "PerkList"
	_perk_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_perk_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_perk_list)

	_perk_empty = CyberUI.make_label(list_frame, "尚未取得任何道術天賦或卦象（突破樓層後可三選一）",
		22, CyberUI.TEXT_DIM, Vector2(24.0, 204.0), Vector2(content_w - 48.0, 44.0),
		HORIZONTAL_ALIGNMENT_CENTER)

	# 底部操作按鈕（地牢四顆／大廳三顆，統一由 `_apply_mode_layout()` 配置）
	_resume_button = _create_action_button("ResumeButton", _on_resume_pressed)
	_settings_button = _create_action_button("SettingsButton", _on_settings_pressed)
	_lobby_button = _create_action_button("LobbyButton", _on_restart_pressed)
	_title_button = _create_action_button("TitleButton", _on_title_pressed)
	_apply_mode_layout()

	# 局內系統設定面板（雙分頁「影音顯示／操控體驗」，疊於暫停選單最頂層）。
	_settings_panel = SettingsPanel.new()
	_settings_panel.name = "SettingsPanel"
	_settings_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	_settings_panel.closed.connect(_on_settings_closed)
	_root.add_child(_settings_panel)

func _create_action_button(node_name: String, handler: Callable) -> Button:
	var button: Button = Button.new()
	button.name = node_name
	button.size = Vector2(306.0, 72.0)
	button.position = Vector2(56.0, 788.0)
	button.process_mode = Node.PROCESS_MODE_ALWAYS
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	CyberUI.style_button(button, CyberUI.CYAN, 24, true)
	button.pressed.connect(handler)
	button.mouse_entered.connect(_on_button_hover)
	_modal.add_child(button)
	return button
