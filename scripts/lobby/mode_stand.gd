class_name ModeStand
extends Area2D
## Phase 11：出征模式切換台（常規出征 ↔ 賽博煉器）。
##
## 契約：`collision_layer = 32`（Layer 6: Pickup）、`collision_mask = 2`（Layer 2: Player），距離判定互動。
## 靠近時顯示模式資訊卡與「按 E 切換」提示；切換時由 `Lobby` 負責呼叫 `GameManager.set_game_mode()`
## 並更新 HUD 徽章（本節點只負責視覺與互動請求）。

signal toggle_requested

const PROMPT_RADIUS: float = 170.0
const CARD_SIZE: Vector2 = Vector2(760.0, 250.0)

var current_mode: String = GameManager.MODE_STANDARD

var _in_reach: bool = false
var _bob: float = 0.0
var _visual: Node2D
var _halo: Line2D
var _title_label: Label
var _mode_label: Label
var _card_root: Control
var _card_body: RichTextLabel

func _ready() -> void:
	collision_layer = 32
	collision_mask = 2
	monitorable = true
	add_to_group("mode_stands")
	_build_shape()
	_build_visual()
	_build_card()
	_refresh_mode_visual()

func _process(delta: float) -> void:
	_bob += delta
	if _visual != null:
		_visual.position.y = sin(_bob * 1.6) * 6.0
	if _halo != null:
		_halo.rotation += delta * 0.6

	var player: Node2D = _get_player()
	if player == null:
		return
	var in_reach: bool = global_position.distance_to(player.global_position) <= PROMPT_RADIUS
	if in_reach != _in_reach:
		_in_reach = in_reach
		_card_root.visible = in_reach
	if _in_reach and Input.is_action_just_pressed("interact"):
		toggle_requested.emit()

## 由 `Lobby` 同步目前的出征模式（更新顏色與文字）。
func set_mode(mode: String) -> void:
	current_mode = GameManager.MODE_ARTIFACT if mode == GameManager.MODE_ARTIFACT else GameManager.MODE_STANDARD
	_refresh_mode_visual()

# ---------------------------------------------------------------------------
# 視覺
# ---------------------------------------------------------------------------
func _build_shape() -> void:
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 88.0
	shape.shape = circle
	add_child(shape)

func _build_visual() -> void:
	_visual = Node2D.new()
	_visual.name = "Visual"
	add_child(_visual)

	_halo = Line2D.new()
	_halo.points = _circle_points(96.0, 32)
	_halo.width = 4.0
	_halo.default_color = Color("#00F0FF")
	_visual.add_child(_halo)

	var dash_ring: Line2D = Line2D.new()
	dash_ring.points = _circle_points(72.0, 28)
	dash_ring.width = 3.0
	dash_ring.default_color = Color(1.0, 0.9, 0.0, 0.45)
	_visual.add_child(dash_ring)

	# 底座
	var pedestal: Polygon2D = Polygon2D.new()
	pedestal.polygon = PackedVector2Array([
		Vector2(-58.0, 34.0), Vector2(58.0, 34.0),
		Vector2(42.0, 70.0), Vector2(-42.0, 70.0),
	])
	pedestal.color = Color(0.12, 0.09, 0.18, 1.0)
	_visual.add_child(pedestal)

	# 中央「煉器鼎」剪影（三足＋爐身）
	var furnace: Polygon2D = Polygon2D.new()
	furnace.polygon = PackedVector2Array([
		Vector2(-34.0, -6.0), Vector2(34.0, -6.0), Vector2(26.0, 34.0), Vector2(-26.0, 34.0),
	])
	furnace.color = Color("#2A1A4A")
	_visual.add_child(furnace)

	var flame: Polygon2D = Polygon2D.new()
	flame.polygon = PackedVector2Array([
		Vector2(0.0, -46.0), Vector2(18.0, -8.0), Vector2(0.0, 6.0), Vector2(-18.0, -8.0),
	])
	flame.color = Color(1.0, 0.55, 0.15, 0.85)
	_visual.add_child(flame)

	var tripod: Line2D = Line2D.new()
	tripod.points = PackedVector2Array([
		Vector2(-22.0, 34.0), Vector2(-28.0, 58.0), Vector2(-8.0, 46.0),
	])
	tripod.width = 6.0
	tripod.default_color = Color("#7F8FA8")
	_visual.add_child(tripod)
	var tripod2: Line2D = Line2D.new()
	tripod2.points = PackedVector2Array([
		Vector2(22.0, 34.0), Vector2(28.0, 58.0), Vector2(8.0, 46.0),
	])
	tripod2.width = 6.0
	tripod2.default_color = Color("#7F8FA8")
	_visual.add_child(tripod2)

	_title_label = Label.new()
	_title_label.text = "◈ 出征模式切換台"
	_title_label.size = Vector2(520.0, 44.0)
	_title_label.position = Vector2(-260.0, -150.0)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_override("font", CyberUI.heading_font())
	_title_label.add_theme_font_size_override("font_size", 28)
	_title_label.add_theme_color_override("font_color", CyberUI.GOLD)
	_title_label.add_theme_color_override("font_outline_color", CyberUI.INK)
	_title_label.add_theme_constant_override("outline_size", 10)
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title_label)

	_mode_label = Label.new()
	_mode_label.size = Vector2(520.0, 44.0)
	_mode_label.position = Vector2(-260.0, -112.0)
	_mode_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mode_label.add_theme_font_override("font", CyberUI.mono_font())
	_mode_label.add_theme_font_size_override("font_size", 24)
	_mode_label.add_theme_color_override("font_outline_color", CyberUI.INK)
	_mode_label.add_theme_constant_override("outline_size", 10)
	_mode_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_mode_label)

func _build_card() -> void:
	_card_root = Control.new()
	_card_root.name = "ModeCard"
	_card_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_root.position = Vector2(-CARD_SIZE.x * 0.5, -CARD_SIZE.y - 176.0)
	_card_root.size = CARD_SIZE
	_card_root.z_index = 60
	_card_root.visible = false
	_card_root.theme = CyberUI.build_theme()
	add_child(_card_root)

	var panel: Panel = CyberUI.add_panel(_card_root, Rect2(Vector2.ZERO, CARD_SIZE),
		CyberUI.CYAN, Color(0.045, 0.055, 0.105, 0.95), 16.0, 10, true)
	_card_body = RichTextLabel.new()
	_card_body.position = Vector2(28.0, 20.0)
	_card_body.size = Vector2(CARD_SIZE.x - 56.0, CARD_SIZE.y - 78.0)
	_card_body.bbcode_enabled = true
	_card_body.scroll_active = false
	_card_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_body.add_theme_font_override("normal_font", CyberUI.body_font())
	_card_body.add_theme_font_size_override("normal_font_size", 21)
	panel.add_child(_card_body)

	CyberUI.make_pill(panel, "按 E 切換出征模式", CyberUI.GOLD,
		Vector2(28.0, CARD_SIZE.y - 52.0), Vector2(280.0, 34.0), 19, true, CyberUI.heading_font())

func _refresh_mode_visual() -> void:
	var artifact: bool = current_mode == GameManager.MODE_ARTIFACT
	var accent: Color = CyberUI.PURPLE if artifact else CyberUI.CYAN
	if _halo != null:
		_halo.default_color = accent
	if _mode_label != null:
		_mode_label.text = "目前：%s" % ("賽博煉器（太古電子法器）" if artifact else "常規出征")
		_mode_label.add_theme_color_override("font_color", accent)
	if _card_body != null:
		var text: String = ""
		if artifact:
			text = "[color=#B44BFF][b]▸ 賽博煉器模式（目前啟用）[/b][/color]\n"
			text += "[color=#C9D6E6]· 開局三選一原型（飛劍／符槍／算器），單武拼裝陣核・法身・符座\n"
			text += "· 過關進入「太上煉器爐」：回收部件 → 起卦 → 鍛造 → 下一層\n"
			text += "· %d 大關（%d 層探索）＋ 第 %d 層太古終局，四位守關判官鎮守\n" % [
				WorldTheme.TOTAL_WORLDS,
				WorldTheme.TOTAL_WORLDS * WorldTheme.FLOORS_PER_WORLD,
				WorldTheme.ARTIFACT_FINAL_FLOOR,
			]
			text += "· 敵人血量 ×1.6，詞條與神話紅詞條全部即時生效[/color]\n"
			text += "[color=#7F8FA8]切換後在大廳即時生效，踏入傳送陣時套用。[/color]"
		else:
			text = "[color=#00F0FF][b]▸ 常規出征模式（目前啟用）[/b][/color]\n"
			text += "[color=#C9D6E6]· 三職業雙武、雙武結印、道術天賦三選一\n"
			text += "· 四大主題大關輪迴探索，每大關第 3 層迎戰守關判官\n"
			text += "· 按 E 切換至「賽博煉器（太古電子法器）」[/color]\n"
			text += "\n[color=#7F8FA8]切換後在大廳即時生效，踏入傳送陣時套用。[/color]"
		_card_body.text = text

# ---------------------------------------------------------------------------
# 工具
# ---------------------------------------------------------------------------
func _circle_points(radius: float, segments: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(segments + 1):
		var a: float = TAU * float(i) / float(segments)
		points.append(Vector2(cos(a), sin(a)) * radius)
	return points

func _get_player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D
