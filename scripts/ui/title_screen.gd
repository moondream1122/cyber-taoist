class_name TitleScreen
extends Control
## Phase 7.3：開局主選單（遊戲啟動後的第一個畫面）。
## Phase 10–12：Katana ZERO × Cyberpunk 2077 × Sekiro / Ghostwire: Tokyo 視覺重塑：
##   - 動態賽博道場背景（旋轉全息八卦幾何、斜向賽博細雨、右半浮動符紙、微距掃描線）
##   - 標題朱印落款組（特粗宋體「賽博道士」＋ 朱紅「電子符咒」印章 ＋ 不對稱雙段細光線）
##   - 無框斜切發光刀鋒選單（動態追蹤焦點刀鋒、動態項目摘要、錯落進場）
##   - 底部無框賽博終端狀態列（`TitleStatusBar`）、系統設定（`SettingsPanel`）與 FPS 疊層。
##
## 節點樹（scenes/ui/TitleScreen.tscn，所有既定節點路徑不可更動）：
##   TitleScreen (Control, PROCESS_MODE_ALWAYS)
##   ├─ Background  （TextureRect，封面整數縮放、NEAREST）
##   ├─ Vignette    （ColorRect，極輕壓暗讓右側封面美術發光）
##   ├─ Content
##   │   ├─ TitleGlow    （暖金柔和呼吸光暈，於主標題之下）
##   │   ├─ TitleLabel   （賽博道士，象牙白特粗宋體 ＋ 細墨描邊）
##   │   ├─ SubtitleLabel（CYBER TAOIST // ELECTRONIC TALISMAN）
##   │   ├─ Menu（VBoxContainer）→ StartButton / TutorialButton / SettingsButton / GuideButton / QuitButton
##   │   └─ Footer       （執行期隱藏保留節點契約，操作導覽整合至 TitleStatusBar）
##   └─ GuidePanel（Control，預設隱藏）→ Dim / Frame(GuideTitle + GuideBody + CloseButton)

const LOBBY_SCENE: String = "res://scenes/Lobby.tscn"
const BG_TEXTURE: String = "res://assets/ui/title_bg.png"

const TITLE_FONT_SIZE: int = 112
const SUBTITLE_FONT_SIZE: int = 19
const BUTTON_FONT_SIZE: int = 32
const FOOTER_FONT_SIZE: int = 24

const COLOR_TITLE_IVORY: Color = Color("#FFF7E6")
const COLOR_MENU_IDLE: Color = Color("#B8C7DC")
const COLOR_MENU_ACTIVE: Color = Color("#FFF5D6")
const COLOR_MENU_QUIT_ACTIVE: Color = Color("#FF7A90")
const COLOR_BLADE_GOLD_FILL: Color = Color(0.18, 0.12, 0.04, 0.86)
const COLOR_BLADE_CRIMSON_FILL: Color = Color(0.18, 0.04, 0.08, 0.86)

const MENU_MARGIN_IDLE_X: float = 26.0
const MENU_SHIFT_ACTIVE_X: float = 16.0
const BLADE_WIDTH: float = 536.0
const BLADE_HEIGHT: float = 66.0
const BLADE_SLASH_INSET: float = 22.0

const GUIDE_TEXT: String = """[color=#00E5FF][font_size=28][b]基礎操作與混合瞄準[/b][/font_size][/color]
[color=#C9D6E6][font_size=24]· [b]WASD[/b] 移動　·　[b]滑鼠游標[/b] 精準瞄準（按 [b]J[/b] 退回近敵鎖定）　·　[b]Q[/b] / [b]右鍵[/b] 切槍[/font_size][/color]

[color=#FFD447][font_size=28][b]電子符陣 ＆ 擦彈以彈養盾[/b][/font_size][/color]
[color=#C9D6E6][font_size=24]· [b]F[/b] / [b]滑鼠中鍵[/b] [b]朝準星投擲[/b]元素符釘（最多 4 枚，落點震擊清彈）；單釘超頻己彈、雙釘高壓雷索截彈、3 釘起成結界緩速敵彈並提供站陣射速與回靈；按 [b]X[/b] 聚怪收陣引爆並以彈養爆！[/font_size][/color]
[color=#C9D6E6][font_size=24]· [b]擦彈回盾[/b]：貼近敵彈擦彈（或摺扇/桃木劍斬彈）充能回復護體金光；[b]Space / Shift[/b] 釋放職業主動技[/font_size][/color]

[color=#00E5FF][font_size=28][b]互動與賽博起卦[/b][/font_size][/color]
[color=#C9D6E6][font_size=24]· [b]E[/b] 轉職／開寶箱／購物／進傳送門　·　過關三選一必現「改寫樓層規則」[b]賽博卦象[/b]　·　[b]ESC[/b] 暫停[/font_size][/color]

[color=#FFD447][font_size=28][b]雙武結印公式速查（切槍 1.2 秒內開火，冷卻 6 秒）[/b][/font_size][/color]
[color=#FF6B6B][font_size=24]· 火 ＋ 雷 → [b]天雷地火陣[/b][/font_size][/color]　[color=#9CC8FF][font_size=24]· 雷 ＋ 風 → [b]九霄連鎖閃電[/b][/font_size][/color]　[color=#FFB36B][font_size=24]· 火 ＋ 風 → [b]三昧焚風護環[/b][/font_size][/color]
"""

@onready var _background: TextureRect = $Background
@onready var _vignette: ColorRect = $Vignette
@onready var _title_glow: Label = $Content/TitleGlow
@onready var _title_label: Label = $Content/TitleLabel
@onready var _subtitle_label: Label = $Content/SubtitleLabel
@onready var _menu: VBoxContainer = $Content/Menu
@onready var _start_button: Button = $Content/Menu/StartButton
@onready var _settings_button: Button = $Content/Menu/SettingsButton
@onready var _guide_button: Button = $Content/Menu/GuideButton
@onready var _quit_button: Button = $Content/Menu/QuitButton
@onready var _footer: Label = $Content/Footer
@onready var _guide_panel: Control = $GuidePanel
@onready var _guide_frame: Panel = $GuidePanel/Frame
@onready var _guide_title: Label = $GuidePanel/Frame/GuideTitle
@onready var _guide_body: RichTextLabel = $GuidePanel/Frame/GuideBody
@onready var _close_button: Button = $GuidePanel/Frame/CloseButton

var _fade: ColorRect
var _hover_unlocked: bool = false
var _leaving: bool = false
var _tutorial_button: Button
var _guide_tutorial_button: Button
var _menu_buttons: Array[Button] = []
var _backdrop_fx: _TitleBackdropFx

var _focus_blade: Control
var _blade_fill: Polygon2D
var _blade_left_bar: ColorRect
var _blade_top_sheen: Line2D
var _blade_bottom_sheen: Line2D
var _blade_slash_edge: Line2D
var _blade_tween: Tween

var _menu_desc_tick: ColorRect
var _menu_desc_label: Label
var _desc_tween: Tween
var _button_shift_tweens: Dictionary = {}
var _button_styleboxes: Dictionary = {}

var _settings_panel: SettingsPanel
var _fps_overlay: FpsOverlay
var _status_bar: TitleStatusBar
var _active_button: Button = null


# ---------------------------------------------------------------------------
# 輕量程式化動態背景層（旋轉全息八卦 ＋ 賽博斜雨 ＋ 漂浮符紙 ＋ 微距掃描線）
# ---------------------------------------------------------------------------
class _TitleBackdropFx extends Control:
	const VIEW_W: float = 1920.0
	const VIEW_H: float = 1080.0
	const BAGUA_CENTER: Vector2 = Vector2(1200.0, 390.0)
	const BAGUA_OUTER_R: float = 178.0
	const BAGUA_MID_R: float = 154.0
	const BAGUA_INNER_R: float = 128.0
	const BAGUA_SPEED: float = 0.08
	const RAIN_COUNT: int = 42
	const RAIN_SLOPE: float = -0.22
	const TALISMAN_COUNT: int = 7

	var _time: float = 0.0
	var _bagua_angle: float = 0.0

	var _rain_pos: PackedVector2Array = PackedVector2Array()
	var _rain_len: PackedFloat32Array = PackedFloat32Array()
	var _rain_speed: PackedFloat32Array = PackedFloat32Array()
	var _rain_width: PackedFloat32Array = PackedFloat32Array()
	var _rain_color: PackedColorArray = PackedColorArray()

	var _talisman_base_x: PackedFloat32Array = PackedFloat32Array()
	var _talisman_y: PackedFloat32Array = PackedFloat32Array()
	var _talisman_size: PackedVector2Array = PackedVector2Array()
	var _talisman_speed: PackedFloat32Array = PackedFloat32Array()
	var _talisman_sway_amp: PackedFloat32Array = PackedFloat32Array()
	var _talisman_sway_freq: PackedFloat32Array = PackedFloat32Array()
	var _talisman_phase: PackedFloat32Array = PackedFloat32Array()

	var _scanlines: PackedVector2Array = PackedVector2Array()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		z_index = 1
		_init_elements()

	func _init_elements() -> void:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = 20770808

		_rain_pos.resize(RAIN_COUNT)
		_rain_len.resize(RAIN_COUNT)
		_rain_speed.resize(RAIN_COUNT)
		_rain_width.resize(RAIN_COUNT)
		_rain_color.resize(RAIN_COUNT)
		for i: int in range(RAIN_COUNT):
			_rain_pos[i] = Vector2(rng.randf_range(0.0, VIEW_W), rng.randf_range(0.0, VIEW_H))
			_rain_len[i] = rng.randf_range(28.0, 68.0)
			_rain_speed[i] = rng.randf_range(460.0, 840.0)
			_rain_width[i] = rng.randf_range(1.0, 1.4)
			var alpha: float = rng.randf_range(0.10, 0.24)
			if i % 5 == 0:
				_rain_color[i] = Color(1.0, 0.84, 0.46, alpha * 0.85)
			else:
				_rain_color[i] = Color(0.62, 0.91, 1.0, alpha)

		_talisman_base_x.resize(TALISMAN_COUNT)
		_talisman_y.resize(TALISMAN_COUNT)
		_talisman_size.resize(TALISMAN_COUNT)
		_talisman_speed.resize(TALISMAN_COUNT)
		_talisman_sway_amp.resize(TALISMAN_COUNT)
		_talisman_sway_freq.resize(TALISMAN_COUNT)
		_talisman_phase.resize(TALISMAN_COUNT)
		for i: int in range(TALISMAN_COUNT):
			var lane_t: float = (float(i) + 0.5) / float(TALISMAN_COUNT)
			var jitter: float = rng.randf_range(-42.0, 42.0)
			_talisman_base_x[i] = clampf(980.0 + lane_t * 780.0 + jitter, 960.0, 1780.0)
			_talisman_y[i] = rng.randf_range(80.0, VIEW_H - 60.0)
			var w: float = rng.randf_range(8.0, 12.0)
			var h: float = rng.randf_range(20.0, 28.0)
			_talisman_size[i] = Vector2(w, h)
			_talisman_speed[i] = rng.randf_range(18.0, 34.0)
			_talisman_sway_amp[i] = rng.randf_range(14.0, 32.0)
			_talisman_sway_freq[i] = rng.randf_range(0.65, 1.25)
			_talisman_phase[i] = rng.randf_range(0.0, TAU)

		var line_count: int = int(VIEW_H / 4.0)
		_scanlines.resize(line_count * 2)
		for i: int in range(line_count):
			var y: float = float(i * 4)
			_scanlines[i * 2] = Vector2(0.0, y)
			_scanlines[i * 2 + 1] = Vector2(VIEW_W, y)

	func _process(delta: float) -> void:
		_time += delta
		_bagua_angle = fmod(_bagua_angle + BAGUA_SPEED * delta, TAU)

		for i: int in range(RAIN_COUNT):
			var pos: Vector2 = _rain_pos[i]
			var spd: float = _rain_speed[i]
			pos.x += RAIN_SLOPE * spd * delta
			pos.y += spd * delta
			if pos.y - _rain_len[i] > VIEW_H:
				pos.y = -_rain_len[i]
				pos.x = fposmod(pos.x + 317.0, VIEW_W + 260.0)
			if pos.x < -80.0:
				pos.x += VIEW_W + 160.0
			_rain_pos[i] = pos

		for i: int in range(TALISMAN_COUNT):
			var ty: float = _talisman_y[i] - _talisman_speed[i] * delta
			if ty < -48.0:
				ty = VIEW_H + 36.0
			_talisman_y[i] = ty

		queue_redraw()

	func _draw() -> void:
		_draw_bagua()
		_draw_rain()
		_draw_talismans()
		if not _scanlines.is_empty():
			draw_multiline(_scanlines, Color(0.0, 0.0, 0.0, 0.05), 1.0)

	func _draw_bagua() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 1.1)
		var gold_col: Color = Color(1.0, 0.83, 0.28, lerpf(0.18, 0.27, pulse))
		var cyan_col: Color = Color(0.0, 0.90, 1.0, lerpf(0.18, 0.25, 1.0 - pulse))
		var faint_col: Color = Color(0.0, 0.90, 1.0, 0.14)

		# 外環 8 段細光弧（金）
		var seg_step: float = TAU / 8.0
		for i: int in range(8):
			var a0: float = _bagua_angle + float(i) * seg_step + 0.07
			var a1: float = _bagua_angle + float(i + 1) * seg_step - 0.07
			draw_arc(BAGUA_CENTER, BAGUA_OUTER_R, a0, a1, 14, gold_col, 1.2, true)

		# 中環反向緩轉細弧（青）
		var rev_angle: float = -_bagua_angle * 0.65
		for i: int in range(4):
			var b0: float = rev_angle + float(i) * (TAU * 0.25) + 0.14
			var b1: float = rev_angle + float(i + 1) * (TAU * 0.25) - 0.14
			draw_arc(BAGUA_CENTER, BAGUA_MID_R, b0, b1, 16, cyan_col, 1.1, true)

		# 內環全圓與八角星框
		draw_arc(BAGUA_CENTER, BAGUA_INNER_R, 0.0, TAU, 48, cyan_col, 1.2, true)
		var oct_pts: PackedVector2Array = PackedVector2Array()
		oct_pts.resize(9)
		for i: int in range(9):
			var a: float = _bagua_angle + float(i % 8) * seg_step
			oct_pts[i] = BAGUA_CENTER + Vector2(cos(a), sin(a)) * BAGUA_INNER_R
		draw_polyline(oct_pts, faint_col, 1.0, true)

		# 8 道八卦輻射刻度與三爻微紋
		for i: int in range(8):
			var spoke_a: float = _bagua_angle + float(i) * seg_step
			var dir: Vector2 = Vector2(cos(spoke_a), sin(spoke_a))
			draw_line(
				BAGUA_CENTER + dir * BAGUA_INNER_R,
				BAGUA_CENTER + dir * (BAGUA_OUTER_R + 6.0),
				gold_col, 1.1, true)

			var mid_a: float = spoke_a + seg_step * 0.5
			var radial: Vector2 = Vector2(cos(mid_a), sin(mid_a))
			var tangent: Vector2 = Vector2(-radial.y, radial.x)
			var trigram_col: Color = Color(1.0, 0.84, 0.34, 0.22)
			for bit_idx: int in range(3):
				var r: float = BAGUA_INNER_R + 12.0 + float(bit_idx) * 11.0
				var center_pt: Vector2 = BAGUA_CENTER + radial * r
				var half_w: float = 11.0
				var is_solid: bool = ((i >> bit_idx) & 1) == 0
				if is_solid:
					draw_line(center_pt - tangent * half_w, center_pt + tangent * half_w, trigram_col, 1.2, true)
				else:
					draw_line(center_pt - tangent * half_w, center_pt - tangent * 3.0, trigram_col, 1.2, true)
					draw_line(center_pt + tangent * 3.0, center_pt + tangent * half_w, trigram_col, 1.2, true)

	func _draw_rain() -> void:
		for i: int in range(RAIN_COUNT):
			var head: Vector2 = _rain_pos[i]
			var seg_len: float = _rain_len[i]
			var tail: Vector2 = Vector2(head.x - RAIN_SLOPE * seg_len, head.y - seg_len)
			draw_line(tail, head, _rain_color[i], _rain_width[i], true)

	func _draw_talismans() -> void:
		for i: int in range(TALISMAN_COUNT):
			var y: float = _talisman_y[i]
			var sway_t: float = _time * _talisman_sway_freq[i] + _talisman_phase[i]
			var x: float = _talisman_base_x[i] + sin(sway_t) * _talisman_sway_amp[i]
			var tilt: float = cos(sway_t) * 0.14
			var sz: Vector2 = _talisman_size[i]
			var half_sz: Vector2 = sz * 0.5

			var edge_fade: float = 1.0
			if y < 140.0:
				edge_fade = clampf((y + 40.0) / 180.0, 0.0, 1.0)
			elif y > VIEW_H - 140.0:
				edge_fade = clampf((VIEW_H + 30.0 - y) / 170.0, 0.0, 1.0)
			var base_a: float = 0.58 * edge_fade
			if base_a <= 0.01:
				continue

			draw_set_transform(Vector2(x, y), tilt, Vector2.ONE)
			# 柔和暖金外光暈
			draw_rect(Rect2(-half_sz - Vector2(3.0, 3.0), sz + Vector2(6.0, 6.0)),
				Color(1.0, 0.72, 0.22, base_a * 0.24), true)
			# 黃紙符身＋朱紅細邊
			draw_rect(Rect2(-half_sz, sz), Color(0.98, 0.78, 0.26, base_a * 0.82), true)
			draw_rect(Rect2(-half_sz, sz), Color(0.90, 0.16, 0.24, base_a * 0.90), false, 1.0)
			# 符紙內朱砂符紋
			var rune_col: Color = Color(0.90, 0.16, 0.24, base_a)
			var inner_w: float = sz.x * 0.28
			draw_line(Vector2(0.0, -half_sz.y + 3.0), Vector2(0.0, half_sz.y - 3.0), rune_col, 1.1)
			draw_line(Vector2(-inner_w, -half_sz.y + 6.0), Vector2(inner_w, -half_sz.y + 6.0), rune_col, 1.1)
			draw_line(Vector2(-inner_w, 0.0), Vector2(inner_w, -2.0), rune_col, 1.1)
			draw_line(Vector2(-inner_w, half_sz.y - 6.0), Vector2(inner_w, half_sz.y - 6.0), rune_col, 1.1)

		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _ready() -> void:
	# 標題畫面永遠在可操作狀態：從任何來源回到這裡都先解除暫停。
	get_tree().paused = false
	SettingsManager.ensure_loaded()
	theme = CyberUI.build_theme()

	var content: Control = $Content as Control
	content.z_index = 2
	_guide_panel.z_index = 10

	_apply_background()
	_apply_title()
	_apply_menu()
	_apply_guide()
	_build_side_decor()
	_build_backdrop_fx()
	_build_status_bar()
	_build_focus_blade()
	_build_menu_tagline()
	_build_particles()
	_build_fade()
	_build_fps_overlay()
	_build_settings_panel()
	_connect_signals()
	_refresh_status_badges()
	_start_button.grab_focus()
	_animate_menu_entrance()
	await get_tree().process_frame
	_hover_unlocked = true

# ---------------------------------------------------------------------------
# 背景層
# ---------------------------------------------------------------------------
func _apply_background() -> void:
	_background.stretch_mode = TextureRect.STRETCH_SCALE
	_background.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if not ResourceLoader.exists(BG_TEXTURE):
		_background.visible = false
		_vignette.color = Color(0.035, 0.027, 0.063, 0.96)
		push_warning("TitleScreen：找不到 %s，已退回純色夜空背景。" % BG_TEXTURE)
		return
	var texture: Resource = load(BG_TEXTURE)
	if texture is Texture2D:
		_background.texture = texture as Texture2D
		# 極輕量壓暗，保留右側封面道觀與賽博道士生動光影。
		_vignette.color = Color(0.02, 0.016, 0.04, 0.08)
	else:
		_background.visible = false
		_vignette.color = Color(0.035, 0.027, 0.063, 0.96)
		push_warning("TitleScreen：%s 不是有效貼圖，已退回純色背景。" % BG_TEXTURE)

func _build_backdrop_fx() -> void:
	_backdrop_fx = _TitleBackdropFx.new()
	_backdrop_fx.name = "TitleBackdropFx"
	add_child(_backdrop_fx)

# ---------------------------------------------------------------------------
# 標題朱印落款組（Sekiro / Ghostwire: Tokyo 風格）
# ---------------------------------------------------------------------------
func _apply_title() -> void:
	var content: Control = $Content as Control

	# 無框微標頭（朱紅發光菱形 ＋ 寬字距協議編號）
	var micro_glow: Polygon2D = Polygon2D.new()
	micro_glow.name = "MicroHeaderDiamondGlow"
	micro_glow.position = Vector2(120.0, 145.0)
	micro_glow.polygon = PackedVector2Array([
		Vector2(0.0, -7.0), Vector2(7.0, 0.0), Vector2(0.0, 7.0), Vector2(-7.0, 0.0),
	])
	micro_glow.color = Color(CyberUI.VERMILION.r, CyberUI.VERMILION.g, CyberUI.VERMILION.b, 0.30)
	content.add_child(micro_glow)

	var micro_diamond: Polygon2D = Polygon2D.new()
	micro_diamond.name = "MicroHeaderDiamond"
	micro_diamond.position = Vector2(120.0, 145.0)
	micro_diamond.polygon = PackedVector2Array([
		Vector2(0.0, -4.0), Vector2(4.0, 0.0), Vector2(0.0, 4.0), Vector2(-4.0, 0.0),
	])
	micro_diamond.color = CyberUI.VERMILION
	content.add_child(micro_diamond)

	var micro_label: Label = Label.new()
	micro_label.name = "MicroHeaderLabel"
	micro_label.text = "NEON EXORCIST PROTOCOL  //  VER 1.2"
	micro_label.position = Vector2(134.0, 134.0)
	micro_label.size = Vector2(560.0, 22.0)
	micro_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	micro_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	micro_label.add_theme_font_override("font", CyberUI.cyber_latin_font())
	micro_label.add_theme_font_size_override("font_size", 16)
	micro_label.add_theme_color_override("font_color", Color("#9EB4CC"))
	content.add_child(micro_label)

	# 暖金呼吸光暈層
	_title_glow.text = "賽博道士"
	_title_glow.position = Vector2(110.0, 168.0)
	_title_glow.size = Vector2(640.0, 146.0)
	_title_glow.add_theme_font_override("font", CyberUI.title_font())
	_title_glow.add_theme_font_size_override("font_size", TITLE_FONT_SIZE)
	_title_glow.add_theme_color_override("font_color", Color(1.0, 0.80, 0.32, 0.14))
	_title_glow.add_theme_color_override("font_outline_color", Color(0.90, 0.22, 0.30, 0.08))
	_title_glow.add_theme_constant_override("outline_size", 18)

	# 象牙白特粗宋體主標（細墨描邊＋深投影，摒棄廉價粗青描邊）
	_title_label.text = "賽博道士"
	_title_label.position = Vector2(110.0, 168.0)
	_title_label.size = Vector2(640.0, 146.0)
	_title_label.add_theme_font_override("font", CyberUI.title_font())
	_title_label.add_theme_font_size_override("font_size", TITLE_FONT_SIZE)
	_title_label.add_theme_color_override("font_color", COLOR_TITLE_IVORY)
	_title_label.add_theme_color_override("font_outline_color", CyberUI.INK)
	_title_label.add_theme_constant_override("outline_size", 3)
	_title_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.78))
	_title_label.add_theme_constant_override("shadow_offset_x", 4)
	_title_label.add_theme_constant_override("shadow_offset_y", 6)

	# 朱紅道家落款印章「電子符咒」（緊貼主標右側）
	var measured_w: float = CyberUI.title_font().get_string_size(
		"賽博道士", HORIZONTAL_ALIGNMENT_LEFT, -1.0, TITLE_FONT_SIZE).x
	var seal: Panel = CyberUI.make_seal_stamp(
		content, "電子符咒", Vector2(110.0 + measured_w + 22.0, 202.0),
		Vector2(166.0, 56.0), 26, CyberUI.VERMILION)
	seal.name = "TitleSealStamp"

	# 標題下方不對稱三段細光線（y = 326：210px 朱紅 2px + 290px 淡金 1px + 140px 髮絲線 1px）
	var rule_vermilion: ColorRect = ColorRect.new()
	rule_vermilion.name = "TitleRuleVermilion"
	rule_vermilion.position = Vector2(114.0, 326.0)
	rule_vermilion.size = Vector2(210.0, 2.0)
	rule_vermilion.color = CyberUI.VERMILION
	rule_vermilion.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(rule_vermilion)

	var rule_gold: ColorRect = ColorRect.new()
	rule_gold.name = "TitleRuleGold"
	rule_gold.position = Vector2(324.0, 326.5)
	rule_gold.size = Vector2(290.0, 1.0)
	rule_gold.color = Color(CyberUI.GOLD.r, CyberUI.GOLD.g, CyberUI.GOLD.b, 0.55)
	rule_gold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(rule_gold)

	var rule_hair: ColorRect = ColorRect.new()
	rule_hair.name = "TitleRuleHairline"
	rule_hair.position = Vector2(614.0, 326.5)
	rule_hair.size = Vector2(140.0, 1.0)
	rule_hair.color = CyberUI.HAIRLINE
	rule_hair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(rule_hair)

	# 英文副標
	_subtitle_label.text = "CYBER TAOIST  //  ELECTRONIC TALISMAN"
	_subtitle_label.position = Vector2(114.0, 342.0)
	_subtitle_label.size = Vector2(660.0, 34.0)
	_subtitle_label.add_theme_font_override("font", CyberUI.cyber_latin_font())
	_subtitle_label.add_theme_font_size_override("font_size", SUBTITLE_FONT_SIZE)
	_subtitle_label.add_theme_color_override("font_color", Color("#B8C9DF"))
	_subtitle_label.add_theme_color_override("font_outline_color", CyberUI.INK)
	_subtitle_label.add_theme_constant_override("outline_size", 2)

	# 保留 Footer 節點契約但隱藏（改由底部 TitleStatusBar 呈現）
	_footer.add_theme_font_size_override("font_size", FOOTER_FONT_SIZE)
	_footer.add_theme_color_override("font_color", Color(0.62, 0.78, 0.88, 0.90))
	_footer.visible = false

	# 主標暖金光暈柔和慢呼吸
	var pulse: Tween = create_tween()
	pulse.set_loops()
	pulse.tween_property(_title_glow, "modulate:a", 0.50, 2.2) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pulse.tween_property(_title_glow, "modulate:a", 1.0, 2.2) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

# ---------------------------------------------------------------------------
# 主選單按鈕（無框斜切刀鋒軌道）
# ---------------------------------------------------------------------------
func _apply_menu() -> void:
	_tutorial_button = Button.new()
	_tutorial_button.name = "TutorialButton"
	_menu.add_child(_tutorial_button)
	_menu.move_child(_tutorial_button, 1)

	_menu.offset_left = 112.0
	_menu.offset_top = 424.0
	_menu.offset_right = 640.0
	_menu.offset_bottom = 804.0
	_menu.add_theme_constant_override("separation", 8)

	_start_button.text = "01   踏 入 道 觀"
	_tutorial_button.text = "02   入 道 試 煉"
	_settings_button.text = "03   系 統 設 定"
	_guide_button.text = "04   道 法 指 南"
	_quit_button.text = "05   斷 開 連 線"

	_menu_buttons = [_start_button, _tutorial_button, _settings_button, _guide_button, _quit_button]
	for button: Button in _menu_buttons:
		_style_rail_button(button)

func _style_rail_button(button: Button) -> void:
	button.custom_minimum_size = Vector2(520.0, BLADE_HEIGHT)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", CyberUI.heading_font())
	button.add_theme_font_size_override("font_size", BUTTON_FONT_SIZE)
	button.add_theme_color_override("font_outline_color", CyberUI.INK)
	button.add_theme_constant_override("outline_size", 2)
	button.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.72))
	button.add_theme_constant_override("shadow_offset_x", 2)
	button.add_theme_constant_override("shadow_offset_y", 2)

	var clear_box: StyleBoxFlat = StyleBoxFlat.new()
	clear_box.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	clear_box.set_border_width_all(0)
	clear_box.content_margin_left = MENU_MARGIN_IDLE_X
	clear_box.content_margin_right = 18.0
	clear_box.content_margin_top = 8.0
	clear_box.content_margin_bottom = 8.0
	_button_styleboxes[button] = clear_box

	button.add_theme_stylebox_override("normal", clear_box)
	button.add_theme_stylebox_override("hover", clear_box)
	button.add_theme_stylebox_override("focus", clear_box)
	button.add_theme_stylebox_override("pressed", clear_box)
	button.add_theme_stylebox_override("hover_pressed", clear_box)

	_apply_button_text_color(button, false)

func _apply_button_text_color(button: Button, active: bool) -> void:
	if button == null or not is_instance_valid(button):
		return
	var col: Color = COLOR_MENU_IDLE
	if active:
		col = COLOR_MENU_QUIT_ACTIVE if button == _quit_button else COLOR_MENU_ACTIVE
	button.add_theme_color_override("font_color", col)
	button.add_theme_color_override("font_hover_color", col)
	button.add_theme_color_override("font_focus_color", col)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)

func _menu_button_accent(button: Button) -> Color:
	if button == _start_button:
		return CyberUI.GOLD
	if button == _tutorial_button:
		return CyberUI.MINT
	if button == _quit_button:
		return CyberUI.VERMILION
	return CyberUI.CYAN

func _menu_button_tagline(button: Button) -> String:
	if button == _start_button:
		return "進入備戰道觀，選擇道士職業或切換賽博煉器出征地牢"
	if button == _tutorial_button:
		return "實戰演練混合瞄準、擦彈回盾與電子符陣連線引爆"
	if button == _settings_button:
		return "調整顯示解析度、音量混音、瞄準模式與介面顯示選項"
	if button == _guide_button:
		return "查閱基礎按鍵、電子符陣倍率與雙武元素結印公式"
	if button == _quit_button:
		return "中斷賽博神經連線並安全結束程式"
	return ""

# ---------------------------------------------------------------------------
# 道法指南彈窗
# ---------------------------------------------------------------------------
func _apply_guide() -> void:
	_guide_frame.add_theme_stylebox_override(
		"panel", CyberUI.make_panel_style(CyberUI.CYAN, CyberUI.BG_VOID, 1, 2, 18))

	# 頂部髮絲細線 ＋ 左上朱紅／電青點火飾條
	var top_hairline: ColorRect = ColorRect.new()
	top_hairline.name = "GuideTopHairline"
	top_hairline.position = Vector2(1.0, 1.0)
	top_hairline.size = Vector2(_guide_frame.size.x - 2.0, 1.0)
	top_hairline.color = CyberUI.HAIRLINE
	top_hairline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guide_frame.add_child(top_hairline)

	var ignition_red: ColorRect = ColorRect.new()
	ignition_red.name = "GuideIgnitionVermilion"
	ignition_red.position = Vector2(1.0, 1.0)
	ignition_red.size = Vector2(160.0, 2.0)
	ignition_red.color = CyberUI.VERMILION
	ignition_red.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guide_frame.add_child(ignition_red)

	var ignition_cyan: ColorRect = ColorRect.new()
	ignition_cyan.name = "GuideIgnitionCyan"
	ignition_cyan.position = Vector2(161.0, 1.0)
	ignition_cyan.size = Vector2(140.0, 2.0)
	ignition_cyan.color = CyberUI.CYAN
	ignition_cyan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guide_frame.add_child(ignition_cyan)

	CyberUI.add_corner_brackets(_guide_frame, _guide_frame.size, CyberUI.CYAN, 16.0, 1.8)
	CyberUI.add_divider(_guide_frame, Vector2(56.0, 100.0), _guide_frame.size.x - 112.0, CyberUI.CYAN)
	_guide_frame.pivot_offset = _guide_frame.size * 0.5

	_guide_title.add_theme_font_override("font", CyberUI.title_font())
	_guide_title.add_theme_font_size_override("font_size", 42)
	_guide_title.add_theme_color_override("font_color", COLOR_TITLE_IVORY)
	_guide_title.add_theme_color_override("font_outline_color", CyberUI.INK)
	_guide_title.add_theme_constant_override("outline_size", 3)

	_guide_body.text = GUIDE_TEXT

	CyberUI.style_button(_close_button, CyberUI.GOLD, 26, true)
	_close_button.text = "▸  收式 · 關閉"
	_close_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_close_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	_guide_tutorial_button = Button.new()
	_guide_tutorial_button.name = "GuideTutorialButton"
	_guide_tutorial_button.position = Vector2(56.0, 680.0)
	_guide_tutorial_button.size = Vector2(380.0, 60.0)
	_guide_tutorial_button.process_mode = Node.PROCESS_MODE_ALWAYS
	_guide_frame.add_child(_guide_tutorial_button)
	CyberUI.style_button(_guide_tutorial_button, CyberUI.MINT, 26, true)
	_guide_tutorial_button.text = "▸  進入實戰教學"
	_guide_tutorial_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_guide_tutorial_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_guide_tutorial_button.add_theme_color_override("font_color", Color("#A8FFE6"))

	_guide_panel.visible = false

# ---------------------------------------------------------------------------
# 左側漸層遮罩、斜切發光刀鋒、動態項目摘要、底部狀態列、設定面板、FPS 疊層
# ---------------------------------------------------------------------------
## 左側平順暗色漸層（x=0..920），凸顯左區文字而不遮蔽右側封面道觀與主角。
func _build_side_decor() -> void:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(0.022, 0.018, 0.045, 0.86))
	gradient.set_color(1, Color(0.022, 0.018, 0.045, 0.0))
	gradient.add_point(0.48, Color(0.022, 0.018, 0.045, 0.48))

	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 256
	texture.height = 8
	texture.fill_from = Vector2(0.0, 0.0)
	texture.fill_to = Vector2(1.0, 0.0)

	var decor: TextureRect = TextureRect.new()
	decor.name = "SideShade"
	decor.texture = texture
	decor.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	decor.stretch_mode = TextureRect.STRETCH_SCALE
	decor.position = Vector2(0.0, 0.0)
	decor.size = Vector2(920.0, 1080.0)
	decor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(decor)
	# 疊在 Background / Vignette 之上、Content 之下。
	move_child(decor, 2)

## 底部賽博終端狀態列（鍵帽操作導覽＋模式／顯示／音量／瞄準互動模組）。
func _build_status_bar() -> void:
	var content: Control = $Content as Control
	_status_bar = TitleStatusBar.new()
	_status_bar.name = "TitleStatusBar"
	content.add_child(_status_bar)
	_status_bar.settings_requested.connect(_on_status_settings_requested)

## 選單後方滑動式斜切發光刀鋒（Cyberpunk 2077 風格，位於 Menu 之下）。
func _build_focus_blade() -> void:
	var content: Control = $Content as Control
	_focus_blade = Control.new()
	_focus_blade.name = "MenuFocusBlade"
	_focus_blade.position = Vector2(112.0, 424.0)
	_focus_blade.size = Vector2(BLADE_WIDTH, BLADE_HEIGHT)
	_focus_blade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_focus_blade.modulate.a = 0.0
	content.add_child(_focus_blade)
	content.move_child(_focus_blade, _menu.get_index())

	var right_bottom_x: float = BLADE_WIDTH - BLADE_SLASH_INSET
	_blade_fill = Polygon2D.new()
	_blade_fill.name = "BladeFill"
	_blade_fill.polygon = PackedVector2Array([
		Vector2(0.0, 0.0),
		Vector2(BLADE_WIDTH, 0.0),
		Vector2(right_bottom_x, BLADE_HEIGHT),
		Vector2(0.0, BLADE_HEIGHT),
	])
	_blade_fill.color = COLOR_BLADE_GOLD_FILL
	_focus_blade.add_child(_blade_fill)

	_blade_left_bar = ColorRect.new()
	_blade_left_bar.name = "BladeLeftBar"
	_blade_left_bar.position = Vector2.ZERO
	_blade_left_bar.size = Vector2(4.0, BLADE_HEIGHT)
	_blade_left_bar.color = CyberUI.GOLD
	_blade_left_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_focus_blade.add_child(_blade_left_bar)

	_blade_top_sheen = Line2D.new()
	_blade_top_sheen.name = "BladeTopSheen"
	_blade_top_sheen.points = PackedVector2Array([Vector2(0.0, 0.75), Vector2(BLADE_WIDTH, 0.75)])
	_blade_top_sheen.width = 1.5
	_blade_top_sheen.default_color = Color(CyberUI.GOLD.r, CyberUI.GOLD.g, CyberUI.GOLD.b, 0.55)
	_focus_blade.add_child(_blade_top_sheen)

	_blade_bottom_sheen = Line2D.new()
	_blade_bottom_sheen.name = "BladeBottomSheen"
	_blade_bottom_sheen.points = PackedVector2Array([Vector2(0.0, BLADE_HEIGHT - 0.75), Vector2(right_bottom_x, BLADE_HEIGHT - 0.75)])
	_blade_bottom_sheen.width = 1.5
	_blade_bottom_sheen.default_color = Color(CyberUI.GOLD.r, CyberUI.GOLD.g, CyberUI.GOLD.b, 0.35)
	_focus_blade.add_child(_blade_bottom_sheen)

	_blade_slash_edge = Line2D.new()
	_blade_slash_edge.name = "BladeSlashEdge"
	_blade_slash_edge.points = PackedVector2Array([Vector2(BLADE_WIDTH, 0.0), Vector2(right_bottom_x, BLADE_HEIGHT)])
	_blade_slash_edge.width = 1.5
	_blade_slash_edge.default_color = Color(CyberUI.GOLD.r, CyberUI.GOLD.g, CyberUI.GOLD.b, 0.42)
	_focus_blade.add_child(_blade_slash_edge)

## 選單下方動態項目說明列（朱紅豎標 ＋ 單行簡述）。
func _build_menu_tagline() -> void:
	var content: Control = $Content as Control
	_menu_desc_tick = ColorRect.new()
	_menu_desc_tick.name = "MenuDescTick"
	_menu_desc_tick.position = Vector2(116.0, 822.0)
	_menu_desc_tick.size = Vector2(3.0, 22.0)
	_menu_desc_tick.color = CyberUI.VERMILION
	_menu_desc_tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(_menu_desc_tick)

	_menu_desc_label = Label.new()
	_menu_desc_label.name = "MenuDescLabel"
	_menu_desc_label.position = Vector2(130.0, 819.0)
	_menu_desc_label.size = Vector2(620.0, 28.0)
	_menu_desc_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_menu_desc_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_desc_label.add_theme_font_override("font", CyberUI.body_font())
	_menu_desc_label.add_theme_font_size_override("font_size", 18)
	_menu_desc_label.add_theme_color_override("font_color", Color("#9EB4CC"))
	_menu_desc_label.text = _menu_button_tagline(_start_button)
	content.add_child(_menu_desc_label)

func _build_fps_overlay() -> void:
	_fps_overlay = FpsOverlay.new()
	_fps_overlay.name = "FpsOverlay"
	_fps_overlay.setup(24.0)
	_fps_overlay.z_index = 50
	add_child(_fps_overlay)

func _build_settings_panel() -> void:
	_settings_panel = SettingsPanel.new()
	_settings_panel.name = "SettingsPanel"
	_settings_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	_settings_panel.z_index = 20
	add_child(_settings_panel)
	_settings_panel.closed.connect(_on_settings_closed)

func _refresh_status_badges() -> void:
	if _status_bar != null:
		_status_bar.refresh()

func _on_settings_changed() -> void:
	_refresh_status_badges()

## 選單錯落淡入＋滑入（每顆按鈕延遲 0.06s），同時滑入首項焦點刀鋒與底部狀態列。
func _animate_menu_entrance() -> void:
	await get_tree().process_frame
	_active_button = _start_button
	_apply_button_text_color(_start_button, true)
	_apply_blade_palette(_start_button)
	if _focus_blade != null and _start_button != null and is_instance_valid(_start_button):
		var content: Control = $Content as Control
		_focus_blade.position.y = _start_button.global_position.y - content.global_position.y
		_focus_blade.modulate.a = 0.0
		_blade_tween = create_tween()
		_blade_tween.tween_property(_focus_blade, "modulate:a", 1.0, 0.28) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	for i: int in range(_menu_buttons.size()):
		var button: Button = _menu_buttons[i]
		if button == null or not is_instance_valid(button):
			continue
		var target_margin: float = MENU_MARGIN_IDLE_X + (MENU_SHIFT_ACTIVE_X if button == _active_button else 0.0)
		var stylebox: StyleBoxFlat = _button_styleboxes.get(button) as StyleBoxFlat
		button.modulate.a = 0.0
		var delay: float = 0.06 * float(i)

		if stylebox != null:
			stylebox.content_margin_left = 0.0
			var pos_tw: Tween = create_tween()
			pos_tw.tween_property(stylebox, "content_margin_left", target_margin, 0.30).set_delay(delay) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_button_shift_tweens[button] = pos_tw

		var fade_tw: Tween = create_tween()
		fade_tw.tween_property(button, "modulate:a", 1.0, 0.26).set_delay(delay)

	if _status_bar != null:
		_status_bar.play_entrance()

func _apply_blade_palette(button: Button) -> void:
	var accent: Color = _menu_button_accent(button)
	if _blade_fill != null:
		_blade_fill.color = COLOR_BLADE_GOLD_FILL if button == _start_button else COLOR_BLADE_CRIMSON_FILL
	if _blade_left_bar != null:
		_blade_left_bar.color = accent
	if _blade_top_sheen != null:
		_blade_top_sheen.default_color = Color(accent.r, accent.g, accent.b, 0.55)
	if _blade_bottom_sheen != null:
		_blade_bottom_sheen.default_color = Color(accent.r, accent.g, accent.b, 0.35)
	if _blade_slash_edge != null:
		_blade_slash_edge.default_color = Color(accent.r, accent.g, accent.b, 0.42)

## 懸停／焦點：刀鋒平順滑至目標按鈕、左條著色、按鈕文字右移 +16px 並點亮文字與底部簡述。
func _focus_button(button: Button) -> void:
	if button == null or not is_instance_valid(button):
		return
	if not _hover_unlocked:
		return
	if _active_button == button:
		return
	if _active_button != null and is_instance_valid(_active_button):
		_apply_button_text_color(_active_button, false)
		_shift_button(_active_button, 0.0)

	_active_button = button
	_apply_button_text_color(button, true)
	_shift_button(button, MENU_SHIFT_ACTIVE_X)
	_apply_blade_palette(button)

	if _focus_blade != null:
		var content: Control = $Content as Control
		var target_y: float = button.global_position.y - content.global_position.y
		if _blade_tween != null and _blade_tween.is_valid():
			_blade_tween.kill()
		_blade_tween = create_tween()
		_blade_tween.set_parallel(true)
		_blade_tween.tween_property(_focus_blade, "position:y", target_y, 0.13) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_blade_tween.tween_property(_focus_blade, "modulate:a", 1.0, 0.10)

	if _menu_desc_label != null:
		var next_desc: String = _menu_button_tagline(button)
		if _menu_desc_label.text != next_desc:
			_menu_desc_label.text = next_desc
			if _desc_tween != null and _desc_tween.is_valid():
				_desc_tween.kill()
			_menu_desc_label.modulate.a = 0.35
			_desc_tween = create_tween()
			_desc_tween.tween_property(_menu_desc_label, "modulate:a", 1.0, 0.14) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _unfocus_button(button: Button) -> void:
	if button == null or not is_instance_valid(button):
		return
	if _active_button == button:
		return
	_apply_button_text_color(button, false)
	_shift_button(button, 0.0)

func _shift_button(button: Button, target_x: float) -> void:
	var existing: Tween = _button_shift_tweens.get(button) as Tween
	if existing != null and existing.is_valid():
		existing.kill()
	var stylebox: StyleBoxFlat = _button_styleboxes.get(button) as StyleBoxFlat
	if stylebox == null:
		return
	var target_margin: float = MENU_MARGIN_IDLE_X + target_x
	if is_equal_approx(stylebox.content_margin_left, target_margin):
		return
	var tw: Tween = create_tween()
	tw.tween_property(stylebox, "content_margin_left", target_margin, 0.13) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_button_shift_tweens[button] = tw

# ---------------------------------------------------------------------------
# 漂浮霓虹微塵（程式生成點狀貼圖，與背景雨絲、符紙互補）
# ---------------------------------------------------------------------------
func _build_particles() -> void:
	var dot: Texture2D = _dot_texture()
	_add_emitter(dot, Color(0.0, 0.90, 1.0, 0.36), 44, 16.0, 40.0)
	_add_emitter(dot, Color(1.0, 0.84, 0.28, 0.32), 24, 12.0, 30.0)

func _add_emitter(dot: Texture2D, color: Color, amount: int, speed_min: float, speed_max: float) -> void:
	var particles: CPUParticles2D = CPUParticles2D.new()
	particles.name = "NeonDust"
	particles.texture = dot
	particles.position = Vector2(960.0, 1120.0)
	particles.amount = amount
	particles.lifetime = 7.0
	particles.preprocess = 4.0
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.emission_rect_extents = Vector2(940.0, 46.0)
	particles.direction = Vector2(0.0, -1.0)
	particles.spread = 16.0
	particles.gravity = Vector2(0.0, 0.0)
	particles.initial_velocity_min = speed_min
	particles.initial_velocity_max = speed_max
	particles.scale_amount_min = 1.0
	particles.scale_amount_max = 2.2
	particles.color = color
	particles.z_index = 1
	add_child(particles)

func _dot_texture() -> Texture2D:
	var image: Image = Image.create(7, 7, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	for y: int in range(7):
		for x: int in range(7):
			var distance: float = Vector2(float(x - 3), float(y - 3)).length()
			if distance <= 1.0:
				image.set_pixel(x, y, Color(1.0, 1.0, 1.0, 1.0))
			elif distance <= 2.2:
				image.set_pixel(x, y, Color(1.0, 1.0, 1.0, 0.42))
			elif distance <= 3.1:
				image.set_pixel(x, y, Color(1.0, 1.0, 1.0, 0.14))
	return ImageTexture.create_from_image(image)

func _build_fade() -> void:
	_fade = ColorRect.new()
	_fade.name = "Fade"
	_fade.color = Color(0.031, 0.024, 0.055, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.z_index = 100
	add_child(_fade)

# ---------------------------------------------------------------------------
# 訊號
# ---------------------------------------------------------------------------
func _connect_signals() -> void:
	_start_button.pressed.connect(_on_start_pressed)
	_tutorial_button.pressed.connect(_on_tutorial_pressed)
	_settings_button.pressed.connect(_on_settings_pressed)
	_guide_button.pressed.connect(_on_guide_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	_close_button.pressed.connect(_on_close_guide_pressed)
	_guide_tutorial_button.pressed.connect(_on_tutorial_pressed)
	EventBus.settings_changed.connect(_on_settings_changed)
	for button: Button in _menu_buttons:
		button.mouse_entered.connect(_on_menu_hover_enter.bind(button))
		button.mouse_exited.connect(_on_menu_hover_exit.bind(button))
		button.focus_entered.connect(_on_menu_focus_enter.bind(button))
	_close_button.mouse_entered.connect(_on_button_hover.bind(_close_button))
	_close_button.focus_entered.connect(_on_button_hover.bind(_close_button))
	_guide_tutorial_button.mouse_entered.connect(_on_button_hover.bind(_guide_tutorial_button))
	_guide_tutorial_button.focus_entered.connect(_on_button_hover.bind(_guide_tutorial_button))

func _unhandled_input(event: InputEvent) -> void:
	# 設定面板自行處理 Esc／關閉（焦點由 `closed` 訊號歸還觸發按鈕）。
	if _settings_panel != null and _settings_panel.is_open():
		return
	if not _guide_panel.visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		_close_guide()
		get_viewport().set_input_as_handled()

# ---------------------------------------------------------------------------
# 按鈕行為
# ---------------------------------------------------------------------------
func _on_menu_hover_enter(button: Button) -> void:
	if button == null or not is_instance_valid(button) or not _hover_unlocked or _leaving:
		return
	if _guide_panel.visible or (_settings_panel != null and _settings_panel.is_open()):
		return
	# 滑鼠懸停同步轉移鍵盤焦點，避免滑鼠劃過按鈕間隙或離開時焦點回彈至首項造成震動。
	if not button.has_focus():
		button.grab_focus()
		return
	if _active_button != button:
		_on_button_hover(button)
	_focus_button(button)

func _on_menu_hover_exit(button: Button) -> void:
	if button == null or not is_instance_valid(button):
		return
	if button.has_focus() or _active_button == button:
		return
	_unfocus_button(button)

func _on_menu_focus_enter(button: Button) -> void:
	if button == null or not is_instance_valid(button):
		return
	if _active_button != button:
		_on_button_hover(button)
	_focus_button(button)

func _on_button_hover(_button: Button) -> void:
	if not _hover_unlocked:
		return
	_play_sfx("orb", 1.2, -8.0)

func _on_settings_pressed() -> void:
	_play_sfx("chest", 1.05, -4.0)
	if _guide_panel.visible:
		_close_guide()
	if _settings_panel != null:
		_settings_panel.open()

func _on_status_settings_requested(tab_index: int) -> void:
	_play_sfx("chest", 1.05, -4.0)
	if _guide_panel.visible:
		_close_guide()
	if _settings_panel != null:
		_settings_panel.open(tab_index)

func _on_settings_closed() -> void:
	_refresh_status_badges()
	if _settings_button != null:
		_settings_button.grab_focus()
		_focus_button(_settings_button)

## 平順縮放＋淡入的彈窗進場動畫（道法指南 / 設定面板共用節奏）。
func _animate_frame_in(frame: Control) -> void:
	if frame == null:
		return
	frame.pivot_offset = frame.size * 0.5
	frame.modulate = Color(1.0, 1.0, 1.0, 0.0)
	frame.scale = Vector2(0.94, 0.94)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(frame, "scale", Vector2.ONE, 0.18) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(frame, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.16)

func _on_start_pressed() -> void:
	if _leaving:
		return
	# 進入道觀前先清掉上一局的進度，確保道觀永遠是乾淨的備戰狀態。
	GameManager.leave_run()
	_transition_to_lobby()

func _on_tutorial_pressed() -> void:
	if _leaving:
		return
	if _guide_panel.visible:
		_guide_panel.visible = false
		if _guide_frame != null:
			_guide_frame.modulate = Color.WHITE
			_guide_frame.scale = Vector2.ONE
	GameManager.leave_run()
	GameManager.request_tutorial_start()
	_transition_to_lobby()

func _transition_to_lobby() -> void:
	_leaving = true
	_play_sfx("buy", 1.0, -3.0)
	_fade.color = Color(_fade.color.r, _fade.color.g, _fade.color.b, 0.0)
	var tween: Tween = create_tween()
	tween.tween_property(_fade, "color:a", 1.0, 0.26)
	await tween.finished
	var error: int = get_tree().change_scene_to_file(LOBBY_SCENE)
	if error != OK:
		_leaving = false
		push_error("TitleScreen：無法載入 %s（錯誤碼 %d）" % [LOBBY_SCENE, error])
		tween = create_tween()
		tween.tween_property(_fade, "color:a", 0.0, 0.26)

func _on_guide_pressed() -> void:
	# 與設定面板互斥：設定開著時先關閉設定。
	if _settings_panel != null and _settings_panel.is_open():
		_settings_panel.close()
		return
	_play_sfx("chest", 1.05, -4.0)
	_guide_panel.visible = true
	_guide_panel.move_to_front()
	_animate_frame_in(_guide_frame)
	_close_button.grab_focus()

func _on_close_guide_pressed() -> void:
	_play_sfx("orb", 0.9, -6.0)
	_close_guide()

func _close_guide() -> void:
	if not _guide_panel.visible:
		return
	if _guide_frame != null:
		var tw: Tween = create_tween()
		tw.set_parallel(true)
		tw.tween_property(_guide_frame, "scale", Vector2(0.96, 0.96), 0.12)
		tw.tween_property(_guide_frame, "modulate", Color(1.0, 1.0, 1.0, 0.0), 0.12)
		await tw.finished
	_guide_panel.visible = false
	if _guide_frame != null:
		_guide_frame.modulate = Color.WHITE
		_guide_frame.scale = Vector2.ONE
	_guide_button.grab_focus()
	_focus_button(_guide_button)

func _on_quit_pressed() -> void:
	if _leaving:
		return
	_leaving = true
	_play_sfx("hurt", 0.85, -4.0)
	await get_tree().create_timer(0.2).timeout
	get_tree().quit()

# ---------------------------------------------------------------------------
# 音效（AudioManager 8-bit 合成音；缺音效名稱時靜默跳過，不影響啟動）
# ---------------------------------------------------------------------------
func _play_sfx(sound_name: String, pitch: float, volume_db: float) -> void:
	if not AudioManager.has_sfx(sound_name):
		return
	AudioManager.play_sfx(sound_name, pitch, volume_db)
