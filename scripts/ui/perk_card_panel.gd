class_name PerkCardPanel
extends CanvasLayer
## 過關「三選一」道術天賦與天機起卦介面（Hades × Cyberpunk 2077 × Sekiro 儀式感神諭選卡）。
##
## 保持既有契約：
##   - 群組 `"perk_panel"`、`PROCESS_MODE_ALWAYS`、`layer = 20`、`signal perk_chosen(data: PerkData)`
##   - 支援鍵盤 `1/2/3`（`weapon_slot_1..3`）與滑鼠點擊；滑鼠懸停提供上浮縮放動畫與音效回饋。

signal perk_chosen(data: PerkData)

const CARD_W: float = 464.0
const CARD_H: float = 600.0
const CARD_GAP: float = 48.0
const CARD_TOP: float = 266.0

var _root: Control
var _cards: Array[Dictionary] = []
var _choices: Array[PerkData] = []
var _title: Label
var _subtitle: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if layer == 1:
		layer = 20
	add_to_group("perk_panel")
	_build()
	visible = false

func _process(_delta: float) -> void:
	if not visible:
		return
	if Input.is_action_just_pressed("weapon_slot_1"):
		_choose(0)
	elif Input.is_action_just_pressed("weapon_slot_2"):
		_choose(1)
	elif Input.is_action_just_pressed("weapon_slot_3"):
		_choose(2)

# ---------------------------------------------------------------------------
# 對外 API
# ---------------------------------------------------------------------------
func show_choices(cards: Array[PerkData], stacks: Dictionary) -> void:
	_choices = cards
	var has_hexagram: bool = false
	for i: int in range(_cards.size()):
		var card: Dictionary = _cards[i]
		var root_node: Control = card["root"] as Control
		if i >= cards.size():
			root_node.visible = false
			continue
		root_node.visible = true
		var data: PerkData = cards[i]
		var stack: int = int(stacks.get(data.id, 0))
		var hex: bool = PerkLibrary.is_hexagram(data.id)
		if hex:
			has_hexagram = true

		card["accent_color"] = data.accent
		card["is_hex"] = hex

		var bg_panel: Panel = card["panel"] as Panel
		var bg_col: Color = CyberUI.BG_CARD_HEX if hex else CyberUI.BG_CARD
		var border_col: Color = CyberUI.GOLD if hex else data.accent
		bg_panel.add_theme_stylebox_override(
			"panel", _make_card_style(border_col, bg_col, hex, false))

		var top_blade: ColorRect = card["top_strip"] as ColorRect
		top_blade.color = CyberUI.VERMILION if hex else data.accent

		var inner_frame: Panel = card["inner_frame"] as Panel
		inner_frame.add_theme_stylebox_override("panel", _make_inner_frame_style(hex, data.accent, false))

		var emblem_holder: Node2D = card["emblem_holder"] as Node2D
		emblem_holder.modulate = CyberUI.GOLD if hex else data.accent

		var halo_fill: Polygon2D = card["halo_fill"] as Polygon2D
		var halo_col: Color = CyberUI.VERMILION if hex else data.accent
		halo_fill.color = Color(halo_col.r, halo_col.g, halo_col.b, 0.14 if hex else 0.09)

		var halo_ring: Line2D = card["halo_ring"] as Line2D
		var ring_col: Color = CyberUI.GOLD if hex else data.accent
		halo_ring.default_color = Color(ring_col.r, ring_col.g, ring_col.b, 0.34 if hex else 0.24)

		var hex_seal: Panel = card["hex_seal"] as Panel
		hex_seal.visible = hex

		var badge: Panel = card["badge"] as Panel
		_style_badge(badge, hex, data.accent)

		var name_label: Label = card["name"] as Label
		name_label.text = ("【卦】" + data.perk_name) if hex else data.perk_name
		name_label.add_theme_color_override(
			"font_color", Color("#FFE8A3") if hex else data.accent.lightened(0.22))

		var divider_holder: Control = card["divider_holder"] as Control
		divider_holder.modulate = CyberUI.GOLD if hex else data.accent

		(card["desc"] as Label).text = data.description

		var stack_label: Label = card["stack"] as Label
		if hex:
			stack_label.text = "UNIQUE HEXAGRAM  ·  唯一卦象（持續至本局結束）"
			stack_label.add_theme_color_override("font_color", CyberUI.GOLD)
		elif data.max_stack > 1:
			stack_label.text = "STACK  %d / %d 層" % [stack, data.max_stack]
			stack_label.add_theme_color_override("font_color", CyberUI.TEXT_SOFT)
		else:
			stack_label.text = "UNIQUE ART  ·  唯一祕法"
			stack_label.add_theme_color_override("font_color", CyberUI.TEXT_SOFT)

		var cta_bar: Panel = card["key_pill"] as Panel
		_style_cta(cta_bar, i, hex, data.accent, false)

		# 依序浮現進場動畫
		root_node.position = Vector2(float(card["base_x"]), CARD_TOP + 28.0)
		root_node.scale = Vector2(0.95, 0.95)
		root_node.modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.set_parallel(true)
		tw.tween_property(root_node, "position:y", CARD_TOP, 0.24).set_delay(float(i) * 0.06).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(root_node, "scale", Vector2.ONE, 0.24).set_delay(float(i) * 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(root_node, "modulate:a", 1.0, 0.20).set_delay(float(i) * 0.06)

	_title.text = "天機起卦 × 道術天賦" if has_hexagram else "道術天賦 · 三選一"
	_subtitle.text = "FATE HEXAGRAM  //  以卦改命或精進道術 · 按 1 / 2 / 3 或點擊卡片領悟" if has_hexagram else "TAOIST BLESSING  //  精進道術修為 · 按 1 / 2 / 3 或點擊卡片領悟"
	visible = true

func close() -> void:
	visible = false
	_choices.clear()

# ---------------------------------------------------------------------------
# 選擇與懸停反饋
# ---------------------------------------------------------------------------
func _choose(index: int) -> void:
	if not visible:
		return
	if index < 0 or index >= _choices.size():
		return
	var data: PerkData = _choices[index]
	visible = false
	perk_chosen.emit(data)

func _on_card_hover(index: int, entered: bool) -> void:
	if not visible or index < 0 or index >= _cards.size():
		return
	var card: Dictionary = _cards[index]
	var root_node: Control = card["root"] as Control
	var bg_panel: Panel = card["panel"] as Panel
	var inner_frame: Panel = card["inner_frame"] as Panel
	var cta_bar: Panel = card["key_pill"] as Panel
	var accent: Color = card.get("accent_color", CyberUI.CYAN) as Color
	var hex: bool = bool(card.get("is_hex", false))
	var bg_col: Color = CyberUI.BG_CARD_HEX if hex else CyberUI.BG_CARD
	var border_col: Color = CyberUI.GOLD if hex else accent

	var target_y: float = CARD_TOP - 16.0 if entered else CARD_TOP
	var target_scale: Vector2 = Vector2(1.03, 1.03) if entered else Vector2.ONE
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(root_node, "position:y", target_y, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(root_node, "scale", target_scale, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	bg_panel.add_theme_stylebox_override(
		"panel", _make_card_style(CyberUI.GOLD if entered else border_col, bg_col, hex, entered))
	inner_frame.add_theme_stylebox_override("panel", _make_inner_frame_style(hex, accent, entered))
	_style_cta(cta_bar, index, hex, accent, entered)

	if entered and AudioManager.has_sfx("orb"):
		AudioManager.play_sfx("orb", 1.22, -10.0)

# ---------------------------------------------------------------------------
# 樣式工廠
# ---------------------------------------------------------------------------
func _make_card_style(accent: Color, bg: Color, hex: bool, hovered: bool) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = bg.lightened(0.05) if hovered else bg
	style.border_color = Color(accent.r, accent.g, accent.b, 0.96 if hovered else (0.68 if hex else 0.42))
	style.set_border_width_all(2 if (hovered or hex) else 1)
	style.corner_radius_top_left = 2
	style.corner_radius_top_right = 2
	style.corner_radius_bottom_left = 2
	style.corner_radius_bottom_right = 2
	style.shadow_color = Color(accent.r, accent.g, accent.b, 0.28) if hovered else Color(0.0, 0.0, 0.0, 0.56)
	style.shadow_offset = Vector2(0.0, 8.0 if hovered else 5.0)
	style.shadow_size = 28 if hovered else (20 if hex else 14)
	return style

func _make_inner_frame_style(hex: bool, accent: Color, hovered: bool) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	if hovered:
		style.border_color = Color(CyberUI.GOLD.r, CyberUI.GOLD.g, CyberUI.GOLD.b, 0.42)
	elif hex:
		style.border_color = Color(CyberUI.GOLD.r, CyberUI.GOLD.g, CyberUI.GOLD.b, 0.24)
	else:
		style.border_color = Color(accent.r, accent.g, accent.b, 0.16) if accent != Color.WHITE else CyberUI.HAIRLINE
	style.set_border_width_all(1)
	style.corner_radius_top_left = 1
	style.corner_radius_top_right = 1
	style.corner_radius_bottom_left = 1
	style.corner_radius_bottom_right = 1
	return style

func _style_badge(badge: Panel, hex: bool, accent: Color) -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	if hex:
		style.bg_color = Color(CyberUI.VERMILION.r, CyberUI.VERMILION.g, CyberUI.VERMILION.b, 0.28)
		style.border_color = Color(CyberUI.GOLD.r, CyberUI.GOLD.g, CyberUI.GOLD.b, 0.78)
	else:
		style.bg_color = Color(0.04, 0.052, 0.088, 0.90)
		style.border_color = Color(accent.r, accent.g, accent.b, 0.48)
	style.set_border_width_all(1)
	style.corner_radius_top_left = 2
	style.corner_radius_top_right = 2
	style.corner_radius_bottom_left = 2
	style.corner_radius_bottom_right = 2
	badge.add_theme_stylebox_override("panel", style)
	var lbl: Label = badge.get_node_or_null("Label") as Label
	if lbl != null:
		lbl.text = "◈ 天機起卦 · 改寫規則" if hex else "◇ 道術天賦"
		lbl.add_theme_color_override("font_color", Color("#FFE8A3") if hex else accent.lightened(0.28))

func _style_cta(cta_bar: Panel, index: int, hex: bool, accent: Color, hovered: bool) -> void:
	var col: Color = CyberUI.GOLD if (hex or hovered) else accent
	var style: StyleBoxFlat = StyleBoxFlat.new()
	if hovered:
		style.bg_color = Color(col.r, col.g, col.b, 0.28)
		style.border_color = Color(col.r, col.g, col.b, 0.96)
	elif hex:
		style.bg_color = Color(CyberUI.VERMILION.r, CyberUI.VERMILION.g, CyberUI.VERMILION.b, 0.20)
		style.border_color = Color(CyberUI.GOLD.r, CyberUI.GOLD.g, CyberUI.GOLD.b, 0.56)
	else:
		style.bg_color = Color(0.04, 0.048, 0.082, 0.92)
		style.border_color = Color(accent.r, accent.g, accent.b, 0.36)
	style.set_border_width_all(1)
	style.border_width_left = 4
	style.corner_radius_top_left = 2
	style.corner_radius_top_right = 2
	style.corner_radius_bottom_left = 2
	style.corner_radius_bottom_right = 2
	cta_bar.add_theme_stylebox_override("panel", style)

	var lbl: Label = cta_bar.get_node_or_null("Label") as Label
	if lbl != null:
		lbl.text = "[%d] 領悟" % (index + 1)
		lbl.add_theme_color_override(
			"font_color", Color("#FFF4CC") if hovered else (CyberUI.GOLD if hex else accent.lightened(0.26)))

# ---------------------------------------------------------------------------
# 程式生成 UI
# ---------------------------------------------------------------------------
func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = CyberUI.build_theme()
	add_child(_root)

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.018, 0.020, 0.036, 0.88)
	dim.size = Vector2(1920.0, 1080.0)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)

	# 頂部儀式感神諭標題
	var header: Control = CyberUI.add_ceremonial_header(
		_root, "天機起卦 × 道術天賦 ▸ 三選一", "FATE HEXAGRAM  //  CHOOSE ONE BLESSING",
		1360.0, 56.0, CyberUI.GOLD, 46)
	_title = header.get_node("TitleLabel") as Label
	_subtitle = header.get_node("SubtitleLabel") as Label

	# 快捷鍵帽提示帶
	var hint_y: float = 198.0
	CyberUI.make_keycap(_root, "1", Vector2(768.0, hint_y), CyberUI.GOLD, 14)
	CyberUI.make_keycap(_root, "2", Vector2(804.0, hint_y), CyberUI.GOLD, 14)
	CyberUI.make_keycap(_root, "3", Vector2(840.0, hint_y), CyberUI.GOLD, 14)
	CyberUI.make_label(_root, "快速領悟  ·  或滑鼠點擊卡片", 18, CyberUI.TEXT_DIM,
		Vector2(886.0, hint_y - 1.0), Vector2(300.0, 30.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())

	var total_w: float = CARD_W * 3.0 + CARD_GAP * 2.0
	var start_x: float = (1920.0 - total_w) * 0.5
	for i: int in range(3):
		var x: float = start_x + float(i) * (CARD_W + CARD_GAP)
		_cards.append(_build_card(i, x))

func _build_card(index: int, x: float) -> Dictionary:
	var root_node: Control = Control.new()
	root_node.name = "Card%d" % index
	root_node.position = Vector2(x, CARD_TOP)
	root_node.size = Vector2(CARD_W, CARD_H)
	root_node.pivot_offset = Vector2(CARD_W * 0.5, CARD_H * 0.5)
	root_node.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(root_node)

	var panel: Panel = CyberUI.add_panel(
		root_node, Rect2(Vector2.ZERO, Vector2(CARD_W, CARD_H)),
		CyberUI.GOLD, CyberUI.BG_CARD, 14.0, 2, false)

	# 5px 頂部鋒銳點火刃條
	var top_strip: ColorRect = ColorRect.new()
	top_strip.position = Vector2(1.0, 1.0)
	top_strip.size = Vector2(CARD_W - 2.0, 5.0)
	top_strip.color = CyberUI.GOLD
	top_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(top_strip)

	# 內縮 10px 細線儀式內框
	var inner_frame: Panel = Panel.new()
	inner_frame.position = Vector2(10.0, 10.0)
	inner_frame.size = Vector2(CARD_W - 20.0, CARD_H - 20.0)
	inner_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner_frame.add_theme_stylebox_override("panel", _make_inner_frame_style(false, CyberUI.CYAN, false))
	panel.add_child(inner_frame)

	# 頂部類別徽章
	var badge: Panel = Panel.new()
	badge.position = Vector2(82.0, 24.0)
	badge.size = Vector2(CARD_W - 164.0, 32.0)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(badge)
	var badge_lbl: Label = CyberUI.make_label(badge, "◇ 道術天賦", 17, CyberUI.CYAN,
		Vector2.ZERO, badge.size, HORIZONTAL_ALIGNMENT_CENTER, 0, CyberUI.heading_font())
	badge_lbl.name = "Label"

	# 卦象專屬右上朱印落款
	var hex_seal: Panel = CyberUI.make_seal_stamp(
		panel, "卦", Vector2(CARD_W - 58.0, 20.0), Vector2(38.0, 38.0), 19, CyberUI.VERMILION)
	hex_seal.visible = false

	# 中央光暈與八卦紋章
	var emblem_center: Vector2 = Vector2(CARD_W * 0.5, 134.0)
	var halo_fill: Polygon2D = Polygon2D.new()
	halo_fill.position = emblem_center
	var hpts: PackedVector2Array = PackedVector2Array()
	for s: int in range(32):
		var a: float = TAU * float(s) / 32.0
		hpts.append(Vector2(cos(a), sin(a)) * 54.0)
	halo_fill.polygon = hpts
	halo_fill.color = Color(CyberUI.CYAN.r, CyberUI.CYAN.g, CyberUI.CYAN.b, 0.09)
	panel.add_child(halo_fill)

	var halo_ring: Line2D = Line2D.new()
	halo_ring.position = emblem_center
	var rpts: PackedVector2Array = PackedVector2Array()
	for s: int in range(33):
		var a: float = TAU * float(s) / 32.0
		rpts.append(Vector2(cos(a), sin(a)) * 56.0)
	halo_ring.points = rpts
	halo_ring.width = 1.2
	halo_ring.default_color = Color(CyberUI.CYAN.r, CyberUI.CYAN.g, CyberUI.CYAN.b, 0.24)
	panel.add_child(halo_ring)

	var emblem_holder: Node2D = CyberUI.add_bagua_emblem(
		panel, emblem_center, 44.0, Color.WHITE, 2.2)

	# 標題
	var name_label: Label = CyberUI.make_label(
		panel, "", 34, CyberUI.TEXT, Vector2(28.0, 200.0), Vector2(CARD_W - 56.0, 74.0),
		HORIZONTAL_ALIGNMENT_CENTER, 6, CyberUI.title_font())
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	# 精密分隔線（包裹在 Control 方便依卡色上色）
	var divider_holder: Control = Control.new()
	divider_holder.position = Vector2(38.0, 282.0)
	divider_holder.size = Vector2(CARD_W - 76.0, 6.0)
	divider_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(divider_holder)
	CyberUI.add_divider(divider_holder, Vector2.ZERO, CARD_W - 76.0, Color.WHITE)

	# 高對比說明文槽
	var desc: Label = CyberUI.make_label(
		panel, "", 23, Color("#D8E2F0"), Vector2(36.0, 300.0), Vector2(CARD_W - 72.0, 168.0),
		HORIZONTAL_ALIGNMENT_LEFT)
	desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_constant_override("line_spacing", 5)

	# 層數 / 唯一說明
	var stack: Label = CyberUI.make_label(
		panel, "", 18, CyberUI.TEXT_DIM, Vector2(28.0, 478.0), Vector2(CARD_W - 56.0, 30.0),
		HORIZONTAL_ALIGNMENT_CENTER, 0, CyberUI.mono_font())

	# 底部觸覺操作條
	var key_pill: Panel = Panel.new()
	key_pill.position = Vector2(24.0, 522.0)
	key_pill.size = Vector2(CARD_W - 48.0, 52.0)
	key_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(key_pill)
	var cta_lbl: Label = CyberUI.make_label(
		key_pill, "[%d] 領悟" % (index + 1), 23, CyberUI.GOLD,
		Vector2.ZERO, key_pill.size, HORIZONTAL_ALIGNMENT_CENTER, 0, CyberUI.heading_font())
	cta_lbl.name = "Label"

	var button: Button = Button.new()
	button.flat = true
	button.size = Vector2(CARD_W, CARD_H)
	button.position = Vector2.ZERO
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(_choose.bind(index))
	button.mouse_entered.connect(_on_card_hover.bind(index, true))
	button.mouse_exited.connect(_on_card_hover.bind(index, false))
	root_node.add_child(button)

	return {
		"root": root_node,
		"panel": panel,
		"top_strip": top_strip,
		"inner_frame": inner_frame,
		"badge": badge,
		"hex_seal": hex_seal,
		"halo_fill": halo_fill,
		"halo_ring": halo_ring,
		"emblem_holder": emblem_holder,
		"name": name_label,
		"divider_holder": divider_holder,
		"desc": desc,
		"stack": stack,
		"key_pill": key_pill,
		"base_x": x,
		"accent_color": CyberUI.GOLD,
		"is_hex": false,
	}
