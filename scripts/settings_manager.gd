class_name SettingsManager
extends RefCounted
## 全域設定管理（Phase 10 主選單設定系統）。
##
## 設計要点：
##   - 以 `RefCounted` ＋ `static` 狀態管理，**不新增 Autoload**（`project.godot` 的
##     `[autoload]` 順序與數量完全不變，`AudioManager` 仍是最後一個）。
##   - 以 `ConfigFile` 持久化至 `user://settings.cfg`；`AudioManager._ready()` 會呼叫
##     `ensure_loaded()` ＋ `apply_all()`，因此任何場景啟動都會自動套用已儲存設定。
##   - 修改任一設定（setter）會即時套用、存檔並發出 `EventBus.settings_changed`，
##     主選單狀態徽章／`SettingsPanel` 據此即時刷新。
##   - `apply_display()` 於 `DisplayServer.get_name() == "headless"`（無頭測試／CI）
##     時安全跳過所有視窗與 VSync API，避免無頭環境報錯。
##
## 對外 API：
##   `ensure_loaded()` / `save()` / `apply_all()` / `apply_audio()` / `apply_display()` /
##   `reset_defaults()` ＋ 各欄位靜態 getter / setter。

const CONFIG_PATH: String = "user://settings.cfg"

const SECTION_AUDIO: String = "audio"
const SECTION_DISPLAY: String = "display"
const SECTION_CONTROL: String = "control"
const SECTION_PROGRESS: String = "progress"

# --- 預設值（reset_defaults 與首次啟動的基準）---
const DEFAULT_MASTER_VOLUME: float = 0.8
const DEFAULT_MUTED: bool = false
const DEFAULT_FULLSCREEN: bool = true
const DEFAULT_WINDOW_RESOLUTION_INDEX: int = 1
const DEFAULT_VSYNC: bool = true
const DEFAULT_GLOW_ENABLED: bool = true
const DEFAULT_SCREEN_SHAKE_SCALE: float = 1.0
const DEFAULT_AIM_MODE: String = "hybrid"
const DEFAULT_SHOW_DAMAGE_NUMBERS: bool = true
const DEFAULT_SHOW_FPS: bool = false
const DEFAULT_TUTORIAL_COMPLETED: bool = false

## 視窗化可選解析度（1920x1080 / 1600x900 / 1280x720）。
const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1920, 1080),
	Vector2i(1600, 900),
	Vector2i(1280, 720),
]
const RESOLUTION_LABELS: Array[String] = ["1920 × 1080", "1600 × 900", "1280 × 720"]

const AIM_MODE_HYBRID: String = "hybrid"
const AIM_MODE_AUTO: String = "auto"
const AIM_MODE_MOUSE: String = "mouse"

const AIM_MODE_LABELS: Array[String] = ["混合瞄準", "強制鎖敵", "僅滑鼠瞄準"]

# ---------------------------------------------------------------------------
# 靜態狀態（全專案唯一真相）
# ---------------------------------------------------------------------------
static var _loaded: bool = false
static var _master_volume: float = DEFAULT_MASTER_VOLUME
static var _muted: bool = DEFAULT_MUTED
static var _fullscreen: bool = DEFAULT_FULLSCREEN
static var _window_resolution_index: int = DEFAULT_WINDOW_RESOLUTION_INDEX
static var _vsync: bool = DEFAULT_VSYNC
static var _glow_enabled: bool = DEFAULT_GLOW_ENABLED
static var _screen_shake_scale: float = DEFAULT_SCREEN_SHAKE_SCALE
static var _aim_mode: String = DEFAULT_AIM_MODE
static var _show_damage_numbers: bool = DEFAULT_SHOW_DAMAGE_NUMBERS
static var _show_fps: bool = DEFAULT_SHOW_FPS
static var _tutorial_completed: bool = DEFAULT_TUTORIAL_COMPLETED

# ---------------------------------------------------------------------------
# 載入 / 儲存 / 套用
# ---------------------------------------------------------------------------
## 首次呼叫時自 `user://settings.cfg` 載入；重複呼叫為 no-op（可安全隨處呼叫）。
static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var config: ConfigFile = ConfigFile.new()
	var error: Error = config.load(CONFIG_PATH)
	if error != OK:
		return
	_master_volume = clampf(
		_read_float(config, SECTION_AUDIO, "master_volume", DEFAULT_MASTER_VOLUME), 0.0, 1.0)
	_muted = _read_bool(config, SECTION_AUDIO, "muted", DEFAULT_MUTED)
	_fullscreen = _read_bool(config, SECTION_DISPLAY, "fullscreen", DEFAULT_FULLSCREEN)
	_window_resolution_index = clampi(
		_read_int(config, SECTION_DISPLAY, "window_resolution_index", DEFAULT_WINDOW_RESOLUTION_INDEX),
		0, RESOLUTIONS.size() - 1)
	_vsync = _read_bool(config, SECTION_DISPLAY, "vsync", DEFAULT_VSYNC)
	_glow_enabled = _read_bool(config, SECTION_DISPLAY, "glow_enabled", DEFAULT_GLOW_ENABLED)
	_screen_shake_scale = clampf(
		_read_float(config, SECTION_DISPLAY, "screen_shake_scale", DEFAULT_SCREEN_SHAKE_SCALE), 0.0, 1.0)
	_aim_mode = _sanitize_aim_mode(_read_string(config, SECTION_CONTROL, "aim_mode", DEFAULT_AIM_MODE))
	_show_damage_numbers = _read_bool(
		config, SECTION_CONTROL, "show_damage_numbers", DEFAULT_SHOW_DAMAGE_NUMBERS)
	_show_fps = _read_bool(config, SECTION_CONTROL, "show_fps", DEFAULT_SHOW_FPS)
	_tutorial_completed = _read_bool(
		config, SECTION_PROGRESS, "tutorial_completed", DEFAULT_TUTORIAL_COMPLETED)

## 將目前設定寫回 `user://settings.cfg`。
static func save() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value(SECTION_AUDIO, "master_volume", _master_volume)
	config.set_value(SECTION_AUDIO, "muted", _muted)
	config.set_value(SECTION_DISPLAY, "fullscreen", _fullscreen)
	config.set_value(SECTION_DISPLAY, "window_resolution_index", _window_resolution_index)
	config.set_value(SECTION_DISPLAY, "vsync", _vsync)
	config.set_value(SECTION_DISPLAY, "glow_enabled", _glow_enabled)
	config.set_value(SECTION_DISPLAY, "screen_shake_scale", _screen_shake_scale)
	config.set_value(SECTION_CONTROL, "aim_mode", _aim_mode)
	config.set_value(SECTION_CONTROL, "show_damage_numbers", _show_damage_numbers)
	config.set_value(SECTION_CONTROL, "show_fps", _show_fps)
	config.set_value(SECTION_PROGRESS, "tutorial_completed", _tutorial_completed)
	var error: Error = config.save(CONFIG_PATH)
	if error != OK:
		push_warning("SettingsManager：無法寫入 %s（錯誤碼 %d）" % [CONFIG_PATH, error])

## 一次套用全部設定（視窗／VSync ＋ 主音量 ＋ 靜音）。
static func apply_all() -> void:
	apply_display()
	apply_audio()

## 套用音訊設定到 `AudioManager`（Master bus 音量與靜音）。
## 以執行期節點查詢取得 Autoload 單例，避免 `AudioManager` ↔ `SettingsManager`
## 在 GDScript 編譯期形成循環相依（AudioManager 會反向呼叫本模組）。
static func apply_audio() -> void:
	var audio: Node = _audio_manager()
	if audio == null:
		return
	if audio.has_method("set_muted"):
		audio.call("set_muted", _muted)
	if audio.has_method("set_master_volume"):
		audio.call("set_master_volume", _master_volume)

## 取得執行中的 AudioManager 節點（不在樹上或無此 Autoload 時回傳 null）。
static func _audio_manager() -> Node:
	var loop: MainLoop = Engine.get_main_loop()
	if not loop is SceneTree:
		return null
	var tree: SceneTree = loop as SceneTree
	if tree.root == null:
		return null
	return tree.root.get_node_or_null("AudioManager")

## 套用視窗模式、視窗解析度（視窗化時）與 VSync。
## 無頭環境（`headless`）直接跳過，避免 DisplayServer 呼叫在 CI／無頭測試報錯。
static func apply_display() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		var size: Vector2i = _clamped_window_size(get_window_resolution())
		DisplayServer.window_set_size(size)
		_center_window(size)
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if _vsync else DisplayServer.VSYNC_DISABLED)

## 全部欄位回復預設值並套用、存檔、通知 UI。
static func reset_defaults() -> void:
	_master_volume = DEFAULT_MASTER_VOLUME
	_muted = DEFAULT_MUTED
	_fullscreen = DEFAULT_FULLSCREEN
	_window_resolution_index = DEFAULT_WINDOW_RESOLUTION_INDEX
	_vsync = DEFAULT_VSYNC
	_glow_enabled = DEFAULT_GLOW_ENABLED
	_screen_shake_scale = DEFAULT_SCREEN_SHAKE_SCALE
	_aim_mode = DEFAULT_AIM_MODE
	_show_damage_numbers = DEFAULT_SHOW_DAMAGE_NUMBERS
	_show_fps = DEFAULT_SHOW_FPS
	apply_all()
	save()
	_emit_changed()

# ---------------------------------------------------------------------------
# 音訊
# ---------------------------------------------------------------------------
static func get_master_volume() -> float:
	return _master_volume

static func set_master_volume(value: float) -> void:
	var clamped: float = clampf(value, 0.0, 1.0)
	if is_equal_approx(_master_volume, clamped):
		return
	_master_volume = clamped
	apply_audio()
	save()
	_emit_changed()

static func is_muted() -> bool:
	return _muted

static func set_muted(value: bool) -> void:
	if _muted == value:
		return
	_muted = value
	apply_audio()
	save()
	_emit_changed()

# ---------------------------------------------------------------------------
# 顯示與畫面
# ---------------------------------------------------------------------------
static func is_fullscreen() -> bool:
	return _fullscreen

static func set_fullscreen(value: bool) -> void:
	if _fullscreen == value:
		return
	_fullscreen = value
	apply_display()
	save()
	_emit_changed()

static func get_window_resolution_index() -> int:
	return _window_resolution_index

static func set_window_resolution_index(index: int) -> void:
	var clamped: int = clampi(index, 0, RESOLUTIONS.size() - 1)
	if _window_resolution_index == clamped:
		return
	_window_resolution_index = clamped
	apply_display()
	save()
	_emit_changed()

## 目前選定的視窗化解析度（Vector2i）。
static func get_window_resolution() -> Vector2i:
	return RESOLUTIONS[_window_resolution_index]

## 目前選定解析度的顯示文字（例：「1600 × 900」）。
static func get_window_resolution_label() -> String:
	return RESOLUTION_LABELS[_window_resolution_index]

static func get_vsync() -> bool:
	return _vsync

static func set_vsync(value: bool) -> void:
	if _vsync == value:
		return
	_vsync = value
	apply_display()
	save()
	_emit_changed()

static func get_glow_enabled() -> bool:
	return _glow_enabled

static func set_glow_enabled(value: bool) -> void:
	if _glow_enabled == value:
		return
	_glow_enabled = value
	save()
	_emit_changed()

static func get_screen_shake_scale() -> float:
	return _screen_shake_scale

static func set_screen_shake_scale(value: float) -> void:
	var clamped: float = clampf(value, 0.0, 1.0)
	if is_equal_approx(_screen_shake_scale, clamped):
		return
	_screen_shake_scale = clamped
	save()
	_emit_changed()

# ---------------------------------------------------------------------------
# 操控與體驗
# ---------------------------------------------------------------------------
static func get_aim_mode() -> String:
	return _aim_mode

static func set_aim_mode(mode: String) -> void:
	var sanitized: String = _sanitize_aim_mode(mode)
	if _aim_mode == sanitized:
		return
	_aim_mode = sanitized
	save()
	_emit_changed()

## 瞄準模式的中文標籤（混合瞄準 / 強制鎖敵 / 僅滑鼠瞄準）。
static func get_aim_mode_label() -> String:
	match _aim_mode:
		AIM_MODE_AUTO:
			return AIM_MODE_LABELS[1]
		AIM_MODE_MOUSE:
			return AIM_MODE_LABELS[2]
		_:
			return AIM_MODE_LABELS[0]

static func get_show_damage_numbers() -> bool:
	return _show_damage_numbers

static func set_show_damage_numbers(value: bool) -> void:
	if _show_damage_numbers == value:
		return
	_show_damage_numbers = value
	save()
	_emit_changed()

static func get_show_fps() -> bool:
	return _show_fps

static func set_show_fps(value: bool) -> void:
	if _show_fps == value:
		return
	_show_fps = value
	save()
	_emit_changed()

# ---------------------------------------------------------------------------
# 進度（不受 reset_defaults 影響）
# ---------------------------------------------------------------------------
static func is_tutorial_completed() -> bool:
	ensure_loaded()
	return _tutorial_completed

static func set_tutorial_completed(value: bool) -> void:
	ensure_loaded()
	if _tutorial_completed == value:
		return
	_tutorial_completed = value
	save()
	_emit_changed()

# ---------------------------------------------------------------------------
# 內部工具
# ---------------------------------------------------------------------------
## 音訊狀態的簡短文字（給主選單狀態徽章用）。
static func get_audio_status_label() -> String:
	if _muted:
		return "靜音"
	return "音量 %d%%" % int(round(_master_volume * 100.0))

## 顯示模式的簡短文字（給主選單狀態徽章用）。
static func get_display_status_label() -> String:
	if _fullscreen:
		return "全螢幕"
	return "視窗化 %s" % get_window_resolution_label()

static func _emit_changed() -> void:
	if EventBus == null:
		return
	EventBus.settings_changed.emit()

static func _sanitize_aim_mode(mode: String) -> String:
	match mode:
		AIM_MODE_AUTO:
			return AIM_MODE_AUTO
		AIM_MODE_MOUSE:
			return AIM_MODE_MOUSE
		_:
			return AIM_MODE_HYBRID

## 依目前螢幕可用範圍夾限視窗尺寸（解析度大於螢幕時不超出邊界）。
static func _clamped_window_size(size: Vector2i) -> Vector2i:
	var usable: Rect2i = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	if usable.size.x <= 0 or usable.size.y <= 0:
		return size
	return Vector2i(mini(size.x, usable.size.x), mini(size.y, usable.size.y))

static func _center_window(size: Vector2i) -> void:
	var usable: Rect2i = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var pos: Vector2i = usable.position + (usable.size - size) / 2
	DisplayServer.window_set_position(pos)

static func _read_float(config: ConfigFile, section: String, key: String, fallback: float) -> float:
	var raw: Variant = config.get_value(section, key, fallback)
	if raw is float or raw is int:
		return float(raw)
	return fallback

static func _read_int(config: ConfigFile, section: String, key: String, fallback: int) -> int:
	var raw: Variant = config.get_value(section, key, fallback)
	if raw is float or raw is int:
		return int(raw)
	return fallback

static func _read_bool(config: ConfigFile, section: String, key: String, fallback: bool) -> bool:
	var raw: Variant = config.get_value(section, key, fallback)
	if raw is bool:
		return bool(raw)
	return fallback

static func _read_string(config: ConfigFile, section: String, key: String, fallback: String) -> String:
	var raw: Variant = config.get_value(section, key, fallback)
	if raw is String:
		return String(raw)
	return fallback
