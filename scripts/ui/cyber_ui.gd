class_name CyberUI
extends RefCounted
## 賽博道士統一 UI 視覺系統（AAA-Indie 設計語言：Cyberpunk 2077 × Hades × Katana ZERO × Sekiro/Ghostwire）。
##
## 設計語言：「深墨曜石銳利幾何底板 ＋ 朱印落款 ＋ 符金與電青高對比點綴 ＋ 精密角飾與刻槽儀表」。
## 全遊戲介面（TitleScreen、LobbyHud、ClassStand、CyberHud、PerkCardPanel、PauseMenu、GameOverPanel 等）
## 共用此處的色票、中文字型 Theme、StyleBox 工廠與儀式感元件，確保整體視覺一致且無外部圖片依賴。

const BG_VOID: Color = Color(0.028, 0.032, 0.052, 0.94)
const BG_PANEL: Color = Color(0.045, 0.052, 0.086, 0.88)
const BG_CARD: Color = Color(0.064, 0.074, 0.118, 0.94)
const BG_CARD_HEX: Color = Color(0.105, 0.042, 0.075, 0.95)
const BG_SLOT: Color = Color(0.034, 0.039, 0.066, 0.86)

const VERMILION: Color = Color("#E6283E")
const HAIRLINE: Color = Color(0.72, 0.82, 0.96, 0.16)
const CYAN: Color = Color("#00E5FF")
const GOLD: Color = Color("#FFD447")
const AMBER: Color = Color("#FFAE33")
const CRIMSON: Color = Color("#FF2E54")
const MINT: Color = Color("#3CE8B8")
const PURPLE: Color = Color("#B44BFF")
const FLAME: Color = Color("#FF5A1F")
const TEXT: Color = Color("#F2F6FC")
const TEXT_SOFT: Color = Color("#A8B8D0")
const TEXT_DIM: Color = Color(0.55, 0.64, 0.78, 0.90)
const INK: Color = Color("#090710")

## 快取字體資源（避免每個 Label 重複建立 SystemFont / FontVariation）
static var _title_font_cache: Font = null
static var _heading_font_cache: Font = null
static var _body_font_cache: Font = null
static var _bold_body_font_cache: Font = null
static var _mono_font_cache: Font = null
static var _cyber_latin_font_cache: Font = null

const WGHT_TAG: int = 2003265652 # OpenType 'wght'
const WDTH_TAG: int = 2003072104 # OpenType 'wdth'

## 共用建構器：同時設定 SystemFont.font_weight 與 FontVariation.variation_opentype['wght']，
## 避免 Variable Font（如 Noto Serif TC / Noto Sans TC）在 FontVariation 內退回最細預設字重（100/200）。
static func _make_var_font(names: PackedStringArray, weight: int, glyph_spacing: int,
		fallback_fonts: Array[Font] = [], width_axis: int = 0) -> Font:
	var base: SystemFont = SystemFont.new()
	base.font_names = names
	base.font_weight = weight
	base.allow_system_fallback = true
	base.oversampling = 2.0
	if not fallback_fonts.is_empty():
		base.fallbacks = fallback_fonts

	var v: FontVariation = FontVariation.new()
	v.base_font = base
	v.spacing_glyph = glyph_spacing
	var ot: Dictionary = { WGHT_TAG: weight }
	if width_axis > 0:
		ot[WDTH_TAG] = width_axis
	v.variation_opentype = ot
	return v

## 大標題字體：特粗思源宋體（Noto Serif TC wght=900，刀鋒起筆收筆，東方道籙×賽博視覺張力）
static func title_font() -> Font:
	if _title_font_cache == null:
		_title_font_cache = _make_var_font(PackedStringArray([
			"Noto Serif TC", "Noto Serif HK", "Noto Serif SC",
			"Noto Sans TC", "Microsoft JhengHei",
		]), 900, 3)
	return _title_font_cache

## 次標題與按鈕字體：思源宋體 Bold（Noto Serif TC wght=700，用於按鈕／武器名／卡片子標）
static func heading_font() -> Font:
	if _heading_font_cache == null:
		_heading_font_cache = _make_var_font(PackedStringArray([
			"Noto Serif TC", "Noto Serif HK", "Noto Serif SC",
			"Noto Sans TC", "Microsoft JhengHei",
		]), 700, 1)
	return _heading_font_cache

## 介面正文字體：思源黑體 Medium-SemiBold（Noto Sans TC wght=550，現代幾何、高可讀性，取代微軟正黑體）
static func body_font() -> Font:
	if _body_font_cache == null:
		_body_font_cache = _make_var_font(PackedStringArray([
			"Noto Sans TC", "Noto Sans HK", "Noto Sans CJK TC",
			"PingFang TC", "Microsoft JhengHei", "sans-serif",
		]), 550, 1)
	return _body_font_cache

## 介面粗體正文（Noto Sans TC wght=800，供 RichTextLabel `[b]` 與強調文字使用）
static func bold_body_font() -> Font:
	if _bold_body_font_cache == null:
		_bold_body_font_cache = _make_var_font(PackedStringArray([
			"Noto Sans TC", "Noto Sans HK", "Noto Sans CJK TC",
			"Microsoft JhengHei", "sans-serif",
		]), 800, 1)
	return _bold_body_font_cache

## 賽博終端數值／按鍵等寬字體（Cascadia Code wght=650，中文無縫銜接思源黑體）
static func mono_font() -> Font:
	if _mono_font_cache == null:
		_mono_font_cache = _make_var_font(PackedStringArray([
			"Cascadia Code", "Bahnschrift", "Consolas", "monospace",
		]), 650, 1, [body_font()])
	return _mono_font_cache

## 工業賽博科幻英文副標字體（Bahnschrift wght=700, wdth=92 + 寬字距，中文無縫銜接思源黑體）
static func cyber_latin_font() -> Font:
	if _cyber_latin_font_cache == null:
		_cyber_latin_font_cache = _make_var_font(PackedStringArray([
			"Bahnschrift", "Cascadia Code", "Consolas",
		]), 700, 3, [body_font()], 92)
	return _cyber_latin_font_cache

## 共用高質感字型 Theme：全介面預設思源黑體 Medium、按鈕思源宋體 SemiBold、粗體字思源黑體 Black。
static func build_theme() -> Theme:
	var theme: Theme = Theme.new()
	theme.default_font = body_font()
	theme.set_font("font", "Button", heading_font())
	theme.set_font("normal_font", "RichTextLabel", body_font())
	theme.set_font("bold_font", "RichTextLabel", bold_body_font())
	return theme

## 建立銳利建築風賽博面板底板（StyleBoxFlat，微圓角、收斂細框與深邃環境陰影）。
static func make_panel_style(accent: Color, bg: Color = BG_PANEL,
		border_width: int = 2, radius: int = 8, shadow_size: int = 16) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	var sharp_radius: int = mini(maxi(radius, 0), 3)
	var capped_bw: int = mini(maxi(border_width, 0), 2)
	var border_alpha: float = 0.36 if border_width <= 1 else 0.48
	style.bg_color = bg
	style.border_color = Color(accent.r, accent.g, accent.b, border_alpha)
	style.set_border_width_all(capped_bw)
	style.corner_radius_top_left = sharp_radius
	style.corner_radius_top_right = sharp_radius
	style.corner_radius_bottom_left = sharp_radius
	style.corner_radius_bottom_right = sharp_radius
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.48)
	style.shadow_offset = Vector2(0.0, 4.0)
	style.shadow_size = shadow_size
	return style

## 在父節點上建立帶深墨曜石底板、頂部點火光條與精密四角符印刻度的賽博面板。
static func add_panel(parent: Node, rect: Rect2, accent: Color,
		bg: Color = BG_PANEL, corner_len: float = 14.0,
		radius: int = 8, with_top_sheen: bool = true) -> Panel:
	var panel: Panel = Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", make_panel_style(accent, bg, 1, radius, 14))
	parent.add_child(panel)

	if with_top_sheen and rect.size.x > 32.0:
		var hairline: ColorRect = ColorRect.new()
		hairline.position = Vector2(1.0, 1.0)
		hairline.size = Vector2(maxf(rect.size.x - 2.0, 1.0), 1.0)
		hairline.color = HAIRLINE
		hairline.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(hairline)

		var ignition: ColorRect = ColorRect.new()
		ignition.position = Vector2(1.0, 1.0)
		ignition.size = Vector2(minf(rect.size.x * 0.24, 96.0), 2.0)
		ignition.color = Color(accent.r, accent.g, accent.b, 0.92)
		ignition.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(ignition)

	if corner_len > 0.0:
		add_corner_brackets(panel, rect.size, accent, corner_len, 1.8)
	return panel

## 在容器四角繪製超銳利精密賽博符印 L 形角飾（Corner Ticks）。
static func add_corner_brackets(parent: Node, size: Vector2, accent: Color,
		length: float = 14.0, width: float = 2.5) -> void:
	var color: Color = Color(accent.r, accent.g, accent.b, 0.75)
	var line_w: float = minf(width, 1.8)
	var m: float = 1.0
	var corners: Array[PackedVector2Array] = [
		PackedVector2Array([Vector2(m, m + length), Vector2(m, m), Vector2(m + length, m)]),
		PackedVector2Array([Vector2(size.x - m - length, m), Vector2(size.x - m, m), Vector2(size.x - m, m + length)]),
		PackedVector2Array([Vector2(m, size.y - m - length), Vector2(m, size.y - m), Vector2(m + length, size.y - m)]),
		PackedVector2Array([Vector2(size.x - m - length, size.y - m), Vector2(size.x - m, size.y - m), Vector2(size.x - m, size.y - m - length)]),
	]
	for pts: PackedVector2Array in corners:
		var line: Line2D = Line2D.new()
		line.points = pts
		line.width = line_w
		line.default_color = color
		line.joint_mode = Line2D.LINE_JOINT_SHARP
		parent.add_child(line)

## 橫向精密 1px 漸層感分隔線（淡底＋高亮核心＋中央 4px 菱形錨點）。
static func add_divider(parent: Node, pos: Vector2, width_px: float, accent: Color) -> void:
	var base: ColorRect = ColorRect.new()
	base.position = pos
	base.size = Vector2(width_px, 1.0)
	base.color = Color(accent.r, accent.g, accent.b, 0.18)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(base)

	var core: ColorRect = ColorRect.new()
	core.position = Vector2(pos.x + width_px * 0.2, pos.y)
	core.size = Vector2(width_px * 0.6, 1.0)
	core.color = Color(accent.r, accent.g, accent.b, 0.55)
	core.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(core)

	var diamond: Polygon2D = Polygon2D.new()
	diamond.position = Vector2(pos.x + width_px * 0.5, pos.y + 0.5)
	diamond.polygon = PackedVector2Array([
		Vector2(0.0, -2.0), Vector2(2.0, 0.0), Vector2(0.0, 2.0), Vector2(-2.0, 0.0),
	])
	diamond.color = Color(accent.r, accent.g, accent.b, 0.90)
	parent.add_child(diamond)

## 統一的清晰文字 Label（自帶柔和暗影，可選指定專用字體如 title_font / heading_font / mono_font）。
static func make_label(parent: Node, text: String, font_size: int, color: Color,
		pos: Vector2, size: Vector2 = Vector2.ZERO,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT,
		outline: int = 0, font_override: Font = null) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.position = pos
	if size != Vector2.ZERO:
		label.size = size
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if font_override != null:
		label.add_theme_font_override("font", font_override)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.68))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 2)
	if outline > 0:
		label.add_theme_color_override("font_outline_color", INK)
		label.add_theme_constant_override("outline_size", outline)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

static func _pill_style(accent: Color, filled: bool) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(accent.r, accent.g, accent.b, 0.22 if filled else 0.09)
	style.border_color = Color(accent.r, accent.g, accent.b, 0.55 if filled else 0.35)
	style.set_border_width_all(1)
	style.corner_radius_top_left = 2
	style.corner_radius_top_right = 2
	style.corner_radius_bottom_left = 2
	style.corner_radius_bottom_right = 2
	return style

## 精緻銳角標籤徽章（用於元素標籤、按鍵提示、狀態標籤）。
static func make_pill(parent: Node, text: String, accent: Color, pos: Vector2,
		size: Vector2, font_size: int = 20, filled: bool = false,
		font_override: Font = null) -> Panel:
	var pill: Panel = Panel.new()
	pill.position = pos
	pill.size = size
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel", _pill_style(accent, filled))
	parent.add_child(pill)

	var label: Label = make_label(pill, text, font_size,
		accent.lightened(0.28), Vector2.ZERO, size, HORIZONTAL_ALIGNMENT_CENTER, 0, font_override)
	label.name = "Label"
	return pill

## 更新標籤徽章文字與顏色。
static func update_pill(pill: Panel, text: String, accent: Color, filled: bool = false) -> void:
	if pill == null:
		return
	pill.add_theme_stylebox_override("panel", _pill_style(accent, filled))
	var label: Label = pill.get_node_or_null("Label") as Label
	if label != null:
		label.text = text
		label.add_theme_color_override("font_color", accent.lightened(0.28))

## 訂製 Cyberpunk 2077 / Hades 風格銳利建築按鈕樣式。
static func style_button(button: Button, accent: Color,
		font_size: int = 32, left_accent_bar: bool = true) -> void:
	button.add_theme_font_override("font", heading_font())
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", GOLD)
	button.add_theme_color_override("font_focus_color", GOLD)
	button.add_theme_color_override("font_pressed_color", INK)

	var normal: StyleBoxFlat = _button_box(
		Color(0.055, 0.065, 0.105, 0.88),
		Color(accent.r, accent.g, accent.b, 0.36),
		1, 4 if left_accent_bar else 0, 10, Color(0.0, 0.0, 0.0, 0.35))
	var hover: StyleBoxFlat = _button_box(
		Color(accent.r * 0.16 + 0.065, accent.g * 0.16 + 0.075, accent.b * 0.18 + 0.115, 0.95),
		Color(accent.r, accent.g, accent.b, 0.96),
		1, 6 if left_accent_bar else 0, 14, Color(accent.r, accent.g, accent.b, 0.22))
	var pressed: StyleBoxFlat = _button_box(
		Color(accent.r, accent.g, accent.b, 0.95),
		accent.lightened(0.32),
		1, 6 if left_accent_bar else 0, 6, Color(0.0, 0.0, 0.0, 0.40))
	var focus: StyleBoxFlat = _button_box(
		Color(0.072, 0.084, 0.138, 0.94),
		GOLD,
		2, 6 if left_accent_bar else 0, 14, Color(GOLD.r, GOLD.g, GOLD.b, 0.22))

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", focus)

static func _button_box(fill: Color, border: Color, border_w: int, left_bar_w: int,
		shadow_px: int, shadow_col: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_w)
	if left_bar_w > 0:
		style.border_width_left = left_bar_w
	style.corner_radius_top_left = 2
	style.corner_radius_top_right = 2
	style.corner_radius_bottom_left = 2
	style.corner_radius_bottom_right = 2
	style.content_margin_left = 22.0
	style.content_margin_right = 22.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	style.shadow_color = shadow_col
	style.shadow_offset = Vector2(0.0, 3.0)
	style.shadow_size = shadow_px
	return style

## 訂製賽博精密 HSlider（取代 Godot 預設灰色細條滑桿）。
static func style_slider(slider: HSlider, accent: Color = CYAN) -> void:
	var track: StyleBoxFlat = StyleBoxFlat.new()
	track.bg_color = Color(0.032, 0.038, 0.068, 0.94)
	track.border_color = Color(accent.r, accent.g, accent.b, 0.34)
	track.set_border_width_all(1)
	track.corner_radius_top_left = 2
	track.corner_radius_top_right = 2
	track.corner_radius_bottom_left = 2
	track.corner_radius_bottom_right = 2
	track.content_margin_top = 5.0
	track.content_margin_bottom = 5.0

	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = Color(accent.r, accent.g, accent.b, 0.88)
	fill.corner_radius_top_left = 2
	fill.corner_radius_top_right = 2
	fill.corner_radius_bottom_left = 2
	fill.corner_radius_bottom_right = 2
	fill.content_margin_top = 5.0
	fill.content_margin_bottom = 5.0

	var fill_hl: StyleBoxFlat = fill.duplicate() as StyleBoxFlat
	fill_hl.bg_color = accent.lightened(0.2)

	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill_hl)

	var grabber_tex: Texture2D = _make_grabber_texture(accent, false)
	var grabber_hl: Texture2D = _make_grabber_texture(GOLD, true)
	slider.add_theme_icon_override("grabber", grabber_tex)
	slider.add_theme_icon_override("grabber_highlight", grabber_hl)

static func _make_grabber_texture(color: Color, bright: bool) -> Texture2D:
	var img: Image = Image.create(24, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	for y: int in range(24):
		for x: int in range(24):
			var d: float = absf(float(x) - 11.5) + absf(float(y) - 11.5)
			if d <= 5.5:
				img.set_pixel(x, y, Color.WHITE if bright else color.lightened(0.45))
			elif d <= 9.0:
				img.set_pixel(x, y, color)
			elif d <= 10.8:
				img.set_pixel(x, y, Color(INK.r, INK.g, INK.b, 0.95))
	return ImageTexture.create_from_image(img)

## 建立銳利精密儀表進度條（深墨凹槽＋殘影條＋主填充＋頂緣細高光＋前端高光尖點＋可選分段刻度）。
## 回傳 Dictionary：{ "root", "trail", "fill", "gloss", "tip", "width", "height" }
static func create_bar(parent: Node, pos: Vector2, size: Vector2, color: Color,
		with_trail: bool = true, segments: int = 0) -> Dictionary:
	var holder: Panel = Panel.new()
	holder.position = pos
	holder.size = size
	holder.clip_contents = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg_style: StyleBoxFlat = StyleBoxFlat.new()
	bg_style.bg_color = Color(0.02, 0.024, 0.045, 0.94)
	bg_style.border_color = Color(color.r, color.g, color.b, 0.28)
	bg_style.set_border_width_all(1)
	bg_style.corner_radius_top_left = 1
	bg_style.corner_radius_top_right = 1
	bg_style.corner_radius_bottom_left = 1
	bg_style.corner_radius_bottom_right = 1
	holder.add_theme_stylebox_override("panel", bg_style)
	parent.add_child(holder)

	var inner_w: float = maxf(size.x - 2.0, 1.0)
	var inner_h: float = maxf(size.y - 2.0, 1.0)

	var trail: ColorRect = null
	if with_trail:
		trail = ColorRect.new()
		trail.position = Vector2(1.0, 1.0)
		trail.size = Vector2(inner_w, inner_h)
		trail.color = Color(1.0, 1.0, 1.0, 0.55)
		trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(trail)

	var fill: ColorRect = ColorRect.new()
	fill.position = Vector2(1.0, 1.0)
	fill.size = Vector2(inner_w, inner_h)
	fill.color = color
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(fill)

	var gloss: ColorRect = ColorRect.new()
	gloss.position = Vector2(1.0, 1.0)
	gloss.size = Vector2(inner_w, maxf(inner_h * 0.30, 1.0))
	gloss.color = Color(1.0, 1.0, 1.0, 0.24)
	gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(gloss)

	var tip: ColorRect = ColorRect.new()
	tip.position = Vector2(maxf(1.0 + inner_w - 2.0, 1.0), 1.0)
	tip.size = Vector2(2.0, inner_h)
	tip.color = Color(1.0, 1.0, 1.0, 0.90)
	tip.visible = false
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(tip)

	if segments > 1:
		var step_w: float = inner_w / float(segments)
		for i: int in range(1, segments):
			var notch: ColorRect = ColorRect.new()
			notch.position = Vector2(1.0 + step_w * float(i) - 0.75, 1.0)
			notch.size = Vector2(1.5, inner_h)
			notch.color = Color(0.015, 0.018, 0.036, 0.92)
			notch.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(notch)

	return {
		"root": holder,
		"trail": trail,
		"fill": fill,
		"gloss": gloss,
		"tip": tip,
		"width": inner_w,
		"height": inner_h,
	}

## 設定進度條比例（0.0 ~ 1.0），若數值降低則自動平滑回落殘影條，並同步前端高光尖點。
static func set_bar_ratio(bar: Dictionary, ratio: float, color_override: Color = Color(-1.0, 0.0, 0.0, 0.0)) -> void:
	if bar.is_empty():
		return
	var r: float = clampf(ratio, 0.0, 1.0)
	var w: float = float(bar["width"]) * r
	var h: float = float(bar["height"])
	var fill: ColorRect = bar["fill"] as ColorRect
	var gloss: ColorRect = bar["gloss"] as ColorRect
	fill.size = Vector2(w, h)
	gloss.size = Vector2(w, maxf(h * 0.30, 1.0))
	if color_override.r >= 0.0:
		fill.color = color_override

	var tip: ColorRect = bar.get("tip") as ColorRect
	if tip != null:
		var show_tip: bool = r > 0.02 and r < 0.995
		tip.visible = show_tip
		if show_tip:
			tip.position = Vector2(maxf(1.0 + w - 2.0, 1.0), 1.0)
			tip.size = Vector2(2.0, h)

	var trail: ColorRect = bar.get("trail") as ColorRect
	if trail != null:
		if w >= trail.size.x:
			trail.size = Vector2(w, h)
		else:
			var holder: Node = bar["root"] as Node
			if holder != null and holder.is_inside_tree():
				var tw: Tween = holder.create_tween()
				tw.tween_property(trail, "size:x", w, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

## 元素中文短標記與配色（統一武器與結印視覺）。
static func element_label(element_name: String) -> String:
	match element_name:
		"FIRE":
			return "炎火"
		"THUNDER":
			return "紫雷"
		"WIND":
			return "青風"
		_:
			return "無相"

static func element_color(element_name: String) -> Color:
	match element_name:
		"FIRE":
			return FLAME
		"THUNDER":
			return PURPLE
		"WIND":
			return MINT
		_:
			return GOLD

## 建立八卦幾何裝飾線（用於卡片徽章或面板點綴）。
static func add_bagua_emblem(parent: Node, center: Vector2, radius: float, color: Color, line_w: float = 2.0) -> Node2D:
	var node: Node2D = Node2D.new()
	node.position = center
	parent.add_child(node)

	var outer: Line2D = Line2D.new()
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(9):
		var a: float = TAU * float(i) / 8.0 + PI / 8.0
		pts.append(Vector2(cos(a), sin(a)) * radius)
	outer.points = pts
	outer.width = line_w
	outer.default_color = Color(color.r, color.g, color.b, 0.72)
	node.add_child(outer)

	var inner: Line2D = Line2D.new()
	var ipts: PackedVector2Array = PackedVector2Array()
	for i: int in range(25):
		var a: float = TAU * float(i) / 24.0
		ipts.append(Vector2(cos(a), sin(a)) * (radius * 0.52))
	inner.points = ipts
	inner.width = maxf(line_w * 0.75, 1.4)
	inner.default_color = Color(color.r, color.g, color.b, 0.45)
	node.add_child(inner)

	var core: Polygon2D = Polygon2D.new()
	var r2: float = radius * 0.22
	core.polygon = PackedVector2Array([
		Vector2(0.0, -r2), Vector2(r2, 0.0), Vector2(0.0, r2), Vector2(-r2, 0.0),
	])
	core.color = Color(color.r, color.g, color.b, 0.85)
	node.add_child(core)
	return node

## 建立八角 45° 切角戰術框（Cyberpunk 2077 / Katana ZERO 風格：Polygon2D 底板 ＋ 1.2px 細線外框 ＋ 可選左上高光邊）。
static func add_chamfer_frame(parent: Node, rect: Rect2, accent: Color,
		bg: Color = BG_PANEL, cut_px: float = 12.0, accent_edge: bool = true) -> Control:
	var frame: Control = Control.new()
	frame.position = rect.position
	frame.size = rect.size
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(frame)

	var w: float = maxf(rect.size.x, 4.0)
	var h: float = maxf(rect.size.y, 4.0)
	var c: float = clampf(cut_px, 0.0, minf(w, h) * 0.45)
	var pts: PackedVector2Array = PackedVector2Array([
		Vector2(c, 0.0),
		Vector2(w - c, 0.0),
		Vector2(w, c),
		Vector2(w, h - c),
		Vector2(w - c, h),
		Vector2(c, h),
		Vector2(0.0, h - c),
		Vector2(0.0, c),
	])

	var body: Polygon2D = Polygon2D.new()
	body.polygon = pts
	body.color = bg
	frame.add_child(body)

	var perimeter: Line2D = Line2D.new()
	perimeter.points = pts
	perimeter.closed = true
	perimeter.width = 1.2
	perimeter.default_color = HAIRLINE
	perimeter.joint_mode = Line2D.LINE_JOINT_SHARP
	frame.add_child(perimeter)

	if accent_edge:
		var arm_y: float = minf(h * 0.34, maxf(c * 2.5, 36.0))
		var arm_x: float = minf(w * 0.36, maxf(c * 4.0, 96.0))
		var edge_pts: PackedVector2Array = PackedVector2Array([
			Vector2(0.0, minf(c + arm_y, h - c)),
			Vector2(0.0, c),
			Vector2(c, 0.0),
			Vector2(minf(c + arm_x, w - c), 0.0),
		])

		var glow: Line2D = Line2D.new()
		glow.points = edge_pts
		glow.width = 5.0
		glow.default_color = Color(accent.r, accent.g, accent.b, 0.22)
		glow.joint_mode = Line2D.LINE_JOINT_SHARP
		frame.add_child(glow)

		var edge: Line2D = Line2D.new()
		edge.points = edge_pts
		edge.width = 2.5
		edge.default_color = Color(accent.r, accent.g, accent.b, 0.96)
		edge.joint_mode = Line2D.LINE_JOINT_SHARP
		frame.add_child(edge)

	return frame

## 建立東方朱印落款章（Sekiro / Ghostwire: Tokyo 風格：飽滿朱砂底 ＋ 外細框 ＋ 內嵌牙白細框 ＋ 宋體粗字）。
static func make_seal_stamp(parent: Node, text: String, pos: Vector2, size: Vector2,
		font_size: int = 22, bg_color: Color = VERMILION) -> Panel:
	var seal: Panel = Panel.new()
	seal.position = pos
	seal.size = size
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var outer_style: StyleBoxFlat = StyleBoxFlat.new()
	outer_style.bg_color = bg_color
	outer_style.border_color = Color(1.0, 0.92, 0.82, 0.48)
	outer_style.set_border_width_all(1)
	outer_style.corner_radius_top_left = 2
	outer_style.corner_radius_top_right = 2
	outer_style.corner_radius_bottom_left = 2
	outer_style.corner_radius_bottom_right = 2
	outer_style.shadow_color = Color(0.0, 0.0, 0.0, 0.48)
	outer_style.shadow_offset = Vector2(0.0, 3.0)
	outer_style.shadow_size = 8
	seal.add_theme_stylebox_override("panel", outer_style)
	parent.add_child(seal)

	var inset: float = 3.0
	var inner_frame: Panel = Panel.new()
	inner_frame.position = Vector2(inset, inset)
	inner_frame.size = Vector2(maxf(size.x - inset * 2.0, 2.0), maxf(size.y - inset * 2.0, 2.0))
	inner_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inner_style: StyleBoxFlat = StyleBoxFlat.new()
	inner_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	inner_style.border_color = Color(1.0, 0.95, 0.85, 0.65)
	inner_style.set_border_width_all(1)
	inner_style.corner_radius_top_left = 1
	inner_style.corner_radius_top_right = 1
	inner_style.corner_radius_bottom_left = 1
	inner_style.corner_radius_bottom_right = 1
	inner_frame.add_theme_stylebox_override("panel", inner_style)
	seal.add_child(inner_frame)

	var label: Label = make_label(seal, text, font_size, Color("#FFF8E7"),
		Vector2.ZERO, size, HORIZONTAL_ALIGNMENT_CENTER, 0, title_font())
	label.name = "Label"
	label.add_theme_color_override("font_shadow_color", Color(0.24, 0.02, 0.04, 0.68))
	return seal

## 建立立體機械鍵帽徽章（深色鍵面 #121726 ＋ 1px 細框 ＋ 2px 暗色鍵底唇邊 ＋ 等寬高亮鍵字）。
static func make_keycap(parent: Node, key_text: String, pos: Vector2,
		accent: Color = CYAN, font_size: int = 14) -> PanelContainer:
	var cap: PanelContainer = PanelContainer.new()
	cap.position = pos
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.custom_minimum_size = Vector2(float(font_size) * 1.85, float(font_size) * 1.65)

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
	style.content_margin_top = 3.0
	style.content_margin_bottom = 3.0
	style.shadow_color = Color(0.02, 0.026, 0.052, 0.94)
	style.shadow_offset = Vector2(0.0, 2.0)
	style.shadow_size = 1
	cap.add_theme_stylebox_override("panel", style)
	parent.add_child(cap)

	var label: Label = Label.new()
	label.name = "Label"
	label.text = key_text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", mono_font())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", accent.lightened(0.3))
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.72))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.add_child(label)
	return cap

## 建立 Hades / Elden Ring 儀式感置中標題頭（特粗宋體主標 ＋ 兩側漸細光線與菱形飾件 ＋ 寬字距副標）。
static func add_ceremonial_header(parent: Node, title_text: String, subtitle_text: String,
		width_px: float, top_y: float, accent: Color = GOLD, font_size: int = 44) -> Control:
	var header: Control = Control.new()
	var start_x: float = 0.0
	if parent is Control:
		var parent_w: float = (parent as Control).size.x
		if parent_w <= 0.0:
			parent_w = 1920.0
		start_x = (parent_w - width_px) * 0.5
	var title_h: float = float(font_size) * 1.42
	var has_sub: bool = not subtitle_text.is_empty()
	var sub_font_size: int = maxi(int(round(float(font_size) * 0.36)), 14)
	var sub_h: float = float(sub_font_size) * 1.65 if has_sub else 0.0
	var total_h: float = title_h + (sub_h + 14.0 if has_sub else 8.0)

	header.position = Vector2(start_x, top_y)
	header.size = Vector2(width_px, total_h)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(header)

	var t_font: Font = title_font()
	var measured_w: float = t_font.get_string_size(
		title_text, HORIZONTAL_ALIGNMENT_CENTER, -1.0, font_size).x
	var center_x: float = width_px * 0.5
	var line_y: float = title_h * 0.52
	var half_gap: float = clampf(measured_w * 0.5 + 28.0, 48.0, width_px * 0.42)
	var wing_w: float = maxf(center_x - half_gap, 0.0)

	if wing_w >= 24.0:
		var left_inner_x: float = center_x - half_gap
		var right_inner_x: float = center_x + half_gap

		var left_wing: Polygon2D = Polygon2D.new()
		left_wing.polygon = PackedVector2Array([
			Vector2(0.0, line_y),
			Vector2(left_inner_x - 10.0, line_y - 1.1),
			Vector2(left_inner_x - 10.0, line_y + 1.1),
		])
		left_wing.color = Color(accent.r, accent.g, accent.b, 0.62)
		header.add_child(left_wing)

		var right_wing: Polygon2D = Polygon2D.new()
		right_wing.polygon = PackedVector2Array([
			Vector2(width_px, line_y),
			Vector2(right_inner_x + 10.0, line_y - 1.1),
			Vector2(right_inner_x + 10.0, line_y + 1.1),
		])
		right_wing.color = Color(accent.r, accent.g, accent.b, 0.62)
		header.add_child(right_wing)

		for dx: float in [left_inner_x - 2.0, right_inner_x + 2.0]:
			var orn: Polygon2D = Polygon2D.new()
			orn.position = Vector2(dx, line_y)
			orn.polygon = PackedVector2Array([
				Vector2(0.0, -4.5), Vector2(4.5, 0.0), Vector2(0.0, 4.5), Vector2(-4.5, 0.0),
			])
			orn.color = Color(accent.r, accent.g, accent.b, 0.92)
			header.add_child(orn)

	var outline_px: int = maxi(int(round(float(font_size) * 0.16)), 4)
	var title_lbl: Label = make_label(header, title_text, font_size, accent,
		Vector2(0.0, 0.0), Vector2(width_px, title_h),
		HORIZONTAL_ALIGNMENT_CENTER, outline_px, t_font)
	title_lbl.name = "TitleLabel"

	if has_sub:
		var rule_w: float = minf(width_px * 0.42, 320.0)
		add_divider(header, Vector2((width_px - rule_w) * 0.5, title_h + 4.0), rule_w, accent)

		var sub_lbl: Label = make_label(header, subtitle_text, sub_font_size, TEXT_SOFT,
			Vector2(0.0, title_h + 10.0), Vector2(width_px, sub_h),
			HORIZONTAL_ALIGNMENT_CENTER, 0, cyber_latin_font())
		sub_lbl.name = "SubtitleLabel"

	return header
