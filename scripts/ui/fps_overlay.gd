class_name FpsOverlay
extends Control
## 輕量 FPS 幀率疊層（Phase 10 系統設定「顯示 FPS」）。
##
## 用法（掛在 1920x1080 全螢幕根 Control 之下，靠右上角對齊，不與小地圖／其他 HUD 重疊）：
##   var overlay: FpsOverlay = FpsOverlay.new()
##   overlay.setup(252.0)   # 距畫面頂端 252px（CyberHud 右上小地圖下緣 246px 之下）
##   root.add_child(overlay)
##
## 由 `SettingsManager.get_show_fps()` 即時控制顯隱；`PROCESS_MODE_ALWAYS` 確保暫停時仍可顯示。
## 本節點 `mouse_filter = IGNORE`，完全不攔截滑鼠。

const PANEL_SIZE: Vector2 = Vector2(188.0, 36.0)
const MARGIN_RIGHT: float = 24.0
const UPDATE_INTERVAL: float = 0.2

var _panel: Panel
var _label: Label
var _elapsed: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	SettingsManager.ensure_loaded()
	_build()
	EventBus.settings_changed.connect(_on_settings_changed)
	_refresh_visibility()

## 靠右上角定位；top_offset 為距畫面頂端的像素（原生 1080p 邏輯像素）。
func setup(top_offset: float) -> void:
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 0.0
	anchor_bottom = 0.0
	offset_left = -MARGIN_RIGHT - PANEL_SIZE.x
	offset_right = -MARGIN_RIGHT
	offset_top = top_offset
	offset_bottom = top_offset + PANEL_SIZE.y
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	if not visible:
		return
	_elapsed += delta
	if _elapsed < UPDATE_INTERVAL:
		return
	_elapsed = 0.0
	_update_text()

func _build() -> void:
	_panel = Panel.new()
	_panel.name = "FpsPanel"
	_panel.position = Vector2.ZERO
	_panel.size = PANEL_SIZE
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_theme_stylebox_override(
		"panel", CyberUI.make_panel_style(CyberUI.MINT, Color(0.03, 0.04, 0.075, 0.72), 1, 8, 0))
	add_child(_panel)

	_label = CyberUI.make_label(_panel, "FPS --", 20, CyberUI.MINT,
		Vector2(10.0, 2.0), Vector2(PANEL_SIZE.x - 20.0, PANEL_SIZE.y - 4.0),
		HORIZONTAL_ALIGNMENT_RIGHT, 2, CyberUI.mono_font())
	_label.name = "FpsLabel"

func _refresh_visibility() -> void:
	visible = SettingsManager.get_show_fps()
	set_process(visible)
	if visible:
		_update_text()

func _update_text() -> void:
	if _label == null:
		return
	var fps: int = int(Engine.get_frames_per_second())
	_label.text = "FPS %d" % fps
	var color: Color = CyberUI.MINT
	if fps < 30:
		color = CyberUI.CRIMSON
	elif fps < 55:
		color = CyberUI.GOLD
	_label.add_theme_color_override("font_color", color)

func _on_settings_changed() -> void:
	_refresh_visibility()
