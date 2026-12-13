class_name ArtifactStarterPanel
extends CanvasLayer
## Phase 11：煉器模式開局「法器原型三選一」面板（Hades 武器形態選卡風格）。
##
## 保持既有契約：
##   - 群組 `"artifact_starter_panel"`、`PROCESS_MODE_ALWAYS`、`layer = 23`
##   - `signal archetype_chosen(archetype: String)`、`is_open()`、`open()`、`close()`
##   - 三張卡片 `ArchetypeCard_0..2`，支援 `← →` 焦點切換、`Enter` 與滑鼠點擊確立原型。

signal archetype_chosen(archetype: String)

const ARCHETYPES: Array[String] = [
	ArtifactAssembler.ARCHETYPE_SWORD,
	ArtifactAssembler.ARCHETYPE_GUN,
	ArtifactAssembler.ARCHETYPE_BAGUA,
]
const ARCHETYPE_TITLES: Array[String] = ["雷擊飛劍", "鎮煞符槍", "八卦算器"]
const ARCHETYPE_SEALS: Array[String] = ["近戰", "彈幕", "雷射"]
const ARCHETYPE_TAGS: Array[String] = [
	"近戰斬彈・可反彈敵彈",
	"高速遠程彈幕・穩定輸出",
	"貫穿雷射・直線掃射",
]
const ARCHETYPE_DESCS: Array[String] = [
	"以太古劍骨馭使雷擊飛劍，揮劍可斬碎或反彈敵彈。\n貼身作戰、高風險高回報，神威「萬劍亂舞」清場。",
	"以太古符管驅動鎮煞符槍，高射速符彈覆蓋全場。\n保持距離穩定輸出，神威「超頻鎖定」追獵全場。",
	"以太古卦輪凝聚八卦算器，蓄能貫穿雷射燒穿直線。\n無視掩體持續灼燒，神威「算力解放」全場壓制。",
]
const ACCENTS: Array[Color] = [Color("#B44BFF"), Color("#00F0FF"), Color("#FFE600")]

const FRAME_RECT: Rect2 = Rect2(180.0, 86.0, 1560.0, 908.0)
const CARD_W: float = 456.0
const CARD_H: float = 610.0
const CARD_GAP: float = 26.0
const CARD_TOP: float = 176.0

var _root: Control
var _frame: Panel
var _cards: Array[Button] = []
var _cta_panels: Array[Panel] = []
var _chosen: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if layer == 1:
		layer = 23
	add_to_group("artifact_starter_panel")
	_build()
	visible = false

func is_open() -> bool:
	return visible

func open() -> void:
	_chosen = false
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
	if not _cards.is_empty():
		_cards[0].grab_focus()
	AudioManager.play_sfx("divine_cast", 1.0, -8.0)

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
	left_bar.size = Vector2(4.0, 164.0)
	left_bar.color = CyberUI.VERMILION
	left_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(left_bar)

	CyberUI.add_ceremonial_header(
		_frame, "太古法器 · 鑄胚三選一",
		"ANCIENT ARTIFACT  //  選擇本局法器原型（陣核・法身・符座於冒險中拼裝）",
		1180.0, 24.0, CyberUI.GOLD, 42)

	CyberUI.make_seal_stamp(
		_frame, "鑄胚", Vector2(FRAME_RECT.size.x - 102.0, 26.0),
		Vector2(62.0, 62.0), 21, CyberUI.VERMILION)

	CyberUI.add_divider(_frame, Vector2(70.0, 148.0), FRAME_RECT.size.x - 140.0, CyberUI.GOLD)

	var total_w: float = CARD_W * 3.0 + CARD_GAP * 2.0
	var start_x: float = (FRAME_RECT.size.x - total_w) * 0.5
	for i: int in range(ARCHETYPES.size()):
		var button: Button = _build_card(i, Vector2(start_x + float(i) * (CARD_W + CARD_GAP), CARD_TOP))
		_cards.append(button)

	# 底部鍵帽操作提示列
	var foot_y: float = FRAME_RECT.size.y - 66.0
	CyberUI.make_keycap(_frame, "← →", Vector2(468.0, foot_y), CyberUI.CYAN, 14)
	CyberUI.make_label(_frame, "切換焦點", 19, CyberUI.TEXT_SOFT,
		Vector2(534.0, foot_y - 1.0), Vector2(104.0, 30.0), HORIZONTAL_ALIGNMENT_LEFT)
	CyberUI.make_keycap(_frame, "ENTER", Vector2(648.0, foot_y), CyberUI.GOLD, 14)
	CyberUI.make_label(_frame, "確立原型  ·  本局將以單武拼裝出征", 19, CyberUI.TEXT_SOFT,
		Vector2(734.0, foot_y - 1.0), Vector2(380.0, 30.0), HORIZONTAL_ALIGNMENT_LEFT)

func _build_card(index: int, pos: Vector2) -> Button:
	var archetype: String = ARCHETYPES[index]
	var accent: Color = ACCENTS[index]
	var starter_parts: Array[ArtifactPartData] = ArtifactAffixLibrary.generate_starter_parts(archetype)
	var compiled: Dictionary = ArtifactAssembler.compile(archetype, starter_parts)
	var weapon: WeaponData = compiled.get("weapon") as WeaponData
	var divine: Dictionary = compiled.get("divine", {}) as Dictionary

	var button: Button = Button.new()
	button.name = "ArchetypeCard_%d" % index
	button.text = ""
	button.position = pos
	button.size = Vector2(CARD_W, CARD_H)
	button.custom_minimum_size = Vector2(CARD_W, CARD_H)
	button.process_mode = Node.PROCESS_MODE_ALWAYS
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_card_styles(button, accent)
	button.pivot_offset = Vector2(CARD_W, CARD_H) * 0.5
	button.pressed.connect(_on_card_pressed.bind(index))
	button.mouse_entered.connect(_on_card_hover.bind(index, button))
	button.mouse_exited.connect(_on_card_exit.bind(index, button))
	button.focus_entered.connect(_on_card_hover.bind(index, button))
	button.focus_exited.connect(_on_card_exit.bind(index, button))
	_frame.add_child(button)

	# 頂部 4px 原型色點火刃條
	var top_bar: ColorRect = ColorRect.new()
	top_bar.position = Vector2(1.0, 1.0)
	top_bar.size = Vector2(CARD_W - 2.0, 4.0)
	top_bar.color = accent
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(top_bar)

	# 內縮 10px 細線框
	var inner_frame: Panel = Panel.new()
	inner_frame.position = Vector2(10.0, 10.0)
	inner_frame.size = Vector2(CARD_W - 20.0, CARD_H - 20.0)
	inner_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inner_style: StyleBoxFlat = StyleBoxFlat.new()
	inner_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	inner_style.border_color = Color(accent.r, accent.g, accent.b, 0.16)
	inner_style.set_border_width_all(1)
	inner_frame.add_theme_stylebox_override("panel", inner_style)
	button.add_child(inner_frame)

	# 頂部編號與戰鬥風格標籤
	CyberUI.make_label(button, "ASPECT 0%d" % (index + 1), 15, accent.lightened(0.28),
		Vector2(24.0, 22.0), Vector2(180.0, 24.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.cyber_latin_font())
	CyberUI.make_pill(button, ARCHETYPE_SEALS[index], accent,
		Vector2(CARD_W - 96.0, 20.0), Vector2(72.0, 26.0), 15, false, CyberUI.heading_font())

	# 發光幾何法器紋章（外光環 ＋ 八卦底紋 ＋ 原型專屬幾何圖騰）
	_add_archetype_emblem(button, index, Vector2(CARD_W * 0.5, 114.0), accent)

	# 法器名稱與定位副標
	CyberUI.make_label(button, ARCHETYPE_TITLES[index], 38, CyberUI.TEXT,
		Vector2(24.0, 174.0), Vector2(CARD_W - 48.0, 48.0), HORIZONTAL_ALIGNMENT_CENTER, 6, CyberUI.title_font())
	CyberUI.make_label(button, ARCHETYPE_TAGS[index], 19, accent.lightened(0.18),
		Vector2(24.0, 224.0), Vector2(CARD_W - 48.0, 28.0), HORIZONTAL_ALIGNMENT_CENTER, 0, CyberUI.heading_font())

	CyberUI.add_divider(button, Vector2(30.0, 264.0), CARD_W - 60.0, accent)

	# 描述文案
	var desc: Label = CyberUI.make_label(button, ARCHETYPE_DESCS[index], 20, Color("#D6E1F0"),
		Vector2(28.0, 278.0), Vector2(CARD_W - 56.0, 96.0), HORIZONTAL_ALIGNMENT_LEFT)
	desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_constant_override("line_spacing", 4)

	# 清晰數值條塊
	var stat_strip: Panel = Panel.new()
	stat_strip.position = Vector2(24.0, 382.0)
	stat_strip.size = Vector2(CARD_W - 48.0, 42.0)
	stat_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s_style: StyleBoxFlat = StyleBoxFlat.new()
	s_style.bg_color = Color(0.032, 0.038, 0.068, 0.90)
	s_style.border_color = CyberUI.HAIRLINE
	s_style.set_border_width_all(1)
	s_style.border_width_left = 3
	stat_strip.add_theme_stylebox_override("panel", s_style)
	button.add_child(stat_strip)

	var stat_lines: String = "傷害 %d · 間隔 %.2fs" % [weapon.damage, weapon.fire_interval]
	if weapon.is_melee:
		stat_lines += " · 範圍 %d" % int(weapon.melee_range)
	elif weapon.is_beam:
		stat_lines += " · 貫穿光束"
	else:
		stat_lines += " · 彈速 %d · 彈道 %d" % [int(weapon.bullet_speed), weapon.bullets_per_shot]
	CyberUI.make_label(stat_strip, stat_lines, 18, CyberUI.MINT,
		Vector2(14.0, 6.0), Vector2(CARD_W - 76.0, 30.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.mono_font())

	# 本源神威預覽
	CyberUI.make_label(button, "三才本源 ▸ 神威「%s」" % String(divine.get("name", "—")),
		21, CyberUI.GOLD, Vector2(26.0, 438.0), Vector2(CARD_W - 52.0, 30.0),
		HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())
	var divine_desc: Label = CyberUI.make_label(button, String(divine.get("desc", "")), 17,
		CyberUI.TEXT_SOFT, Vector2(26.0, 470.0), Vector2(CARD_W - 52.0, 58.0), HORIZONTAL_ALIGNMENT_LEFT)
	divine_desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	divine_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	# 底部觸覺 [ENTER] 確認條
	var cta: Panel = Panel.new()
	cta.position = Vector2(24.0, CARD_H - 68.0)
	cta.size = Vector2(CARD_W - 48.0, 46.0)
	cta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(cta)
	CyberUI.make_keycap(cta, "ENTER", Vector2(18.0, 10.0), accent, 13)
	var cta_lbl: Label = CyberUI.make_label(cta, "確立此法器原型", 20, accent.lightened(0.24),
		Vector2(102.0, 6.0), Vector2(CARD_W - 166.0, 34.0), HORIZONTAL_ALIGNMENT_CENTER, 0, CyberUI.heading_font())
	cta_lbl.name = "Label"
	_cta_panels.append(cta)
	_style_cta_panel(cta, accent, false)

	return button

func _add_archetype_emblem(parent: Control, index: int, center: Vector2, accent: Color) -> void:
	var halo_fill: Polygon2D = Polygon2D.new()
	halo_fill.position = center
	var hpts: PackedVector2Array = PackedVector2Array()
	for s: int in range(32):
		var a: float = TAU * float(s) / 32.0
		hpts.append(Vector2(cos(a), sin(a)) * 48.0)
	halo_fill.polygon = hpts
	halo_fill.color = Color(accent.r, accent.g, accent.b, 0.11)
	parent.add_child(halo_fill)

	var ring: Line2D = Line2D.new()
	ring.position = center
	var rpts: PackedVector2Array = PackedVector2Array()
	for s: int in range(33):
		var a: float = TAU * float(s) / 32.0
		rpts.append(Vector2(cos(a), sin(a)) * 50.0)
	ring.points = rpts
	ring.width = 1.2
	ring.default_color = Color(accent.r, accent.g, accent.b, 0.34)
	parent.add_child(ring)

	CyberUI.add_bagua_emblem(parent, center, 40.0, accent, 1.8)

	# 原型專屬內核幾何圖騰（飛劍菱刃／符槍準星／八卦三道）
	var glyph: Node2D = Node2D.new()
	glyph.position = center
	parent.add_child(glyph)
	if index == 0:
		var blade: Polygon2D = Polygon2D.new()
		blade.polygon = PackedVector2Array([
			Vector2(0.0, -26.0), Vector2(7.0, 2.0), Vector2(0.0, 22.0), Vector2(-7.0, 2.0),
		])
		blade.color = accent.lightened(0.35)
		glyph.add_child(blade)
	elif index == 1:
		var cross_h: Line2D = Line2D.new()
		cross_h.points = PackedVector2Array([Vector2(-24.0, 0.0), Vector2(24.0, 0.0)])
		cross_h.width = 2.4
		cross_h.default_color = accent.lightened(0.35)
		glyph.add_child(cross_h)
		var cross_v: Line2D = Line2D.new()
		cross_v.points = PackedVector2Array([Vector2(0.0, -24.0), Vector2(0.0, 24.0)])
		cross_v.width = 2.4
		cross_v.default_color = accent.lightened(0.35)
		glyph.add_child(cross_v)
	else:
		for dy: float in [-12.0, 0.0, 12.0]:
			var bar: Line2D = Line2D.new()
			bar.points = PackedVector2Array([Vector2(-18.0, dy), Vector2(18.0, dy)])
			bar.width = 2.6
			bar.default_color = accent.lightened(0.35)
			glyph.add_child(bar)

func _apply_card_styles(button: Button, accent: Color) -> void:
	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = CyberUI.BG_CARD
	normal.border_color = Color(accent.r, accent.g, accent.b, 0.36)
	normal.set_border_width_all(1)
	normal.corner_radius_top_left = 2
	normal.corner_radius_top_right = 2
	normal.corner_radius_bottom_left = 2
	normal.corner_radius_bottom_right = 2
	normal.shadow_color = Color(0.0, 0.0, 0.0, 0.48)
	normal.shadow_offset = Vector2(0.0, 5.0)
	normal.shadow_size = 14

	var active: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	active.bg_color = CyberUI.BG_CARD.lightened(0.05)
	active.border_color = Color(accent.r, accent.g, accent.b, 0.96)
	active.set_border_width_all(2)
	active.shadow_color = Color(accent.r, accent.g, accent.b, 0.28)
	active.shadow_size = 26

	var pressed: StyleBoxFlat = active.duplicate() as StyleBoxFlat
	pressed.border_color = CyberUI.GOLD

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", active)
	button.add_theme_stylebox_override("focus", active)
	button.add_theme_stylebox_override("pressed", pressed)

func _style_cta_panel(cta: Panel, accent: Color, active: bool) -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(accent.r, accent.g, accent.b, 0.24) if active else Color(0.036, 0.044, 0.076, 0.92)
	style.border_color = Color(CyberUI.GOLD.r, CyberUI.GOLD.g, CyberUI.GOLD.b, 0.92) if active else Color(accent.r, accent.g, accent.b, 0.36)
	style.set_border_width_all(1)
	style.border_width_left = 4
	style.corner_radius_top_left = 2
	style.corner_radius_top_right = 2
	style.corner_radius_bottom_left = 2
	style.corner_radius_bottom_right = 2
	cta.add_theme_stylebox_override("panel", style)
	var lbl: Label = cta.get_node_or_null("Label") as Label
	if lbl != null:
		lbl.add_theme_color_override("font_color", Color("#FFF4CC") if active else accent.lightened(0.24))

func _on_card_hover(index: int, button: Button) -> void:
	if button == null:
		return
	AudioManager.play_sfx("orb", 1.25, -12.0)
	if index >= 0 and index < _cta_panels.size():
		_style_cta_panel(_cta_panels[index], ACCENTS[index], true)
	var tween: Tween = create_tween()
	tween.tween_property(button, "scale", Vector2(1.03, 1.03), 0.12) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _on_card_exit(index: int, button: Button) -> void:
	if button == null:
		return
	if button.has_focus() or button.is_hovered():
		return
	if index >= 0 and index < _cta_panels.size():
		_style_cta_panel(_cta_panels[index], ACCENTS[index], false)
	var tween: Tween = create_tween()
	tween.tween_property(button, "scale", Vector2.ONE, 0.12) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _on_card_pressed(index: int) -> void:
	if _chosen:
		return
	_chosen = true
	if index < 0 or index >= ARCHETYPES.size():
		return
	AudioManager.play_sfx("forge_upgrade", 0.9, -4.0)
	close()
	archetype_chosen.emit(ARCHETYPES[index])
