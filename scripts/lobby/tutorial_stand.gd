class_name TutorialStand
extends Area2D
## 大廳「入道教學碑」互動立碑（新手教學入口／重播點）。
##
## 契約：`collision_layer = 32`（Layer 6: Pickup）、`collision_mask = 2`（Layer 2: Player）、
## 群組 `"tutorial_stands"`、距離 `PROMPT_RADIUS = 170.0` 判定互動。
## 靠近時展開浮動資訊卡並提示「按 E 啟動／重播入道教學」；按下 `interact` 發出 `start_requested`。

signal start_requested

const PROMPT_RADIUS: float = 170.0
const CARD_SIZE: Vector2 = Vector2(680.0, 310.0)

var _in_reach: bool = false
var _bob: float = 0.0
var _visual: Node2D
var _halo: Line2D
var _inner_halo: Line2D
var _core_rune: Polygon2D
var _title_label: Label
var _status_label: Label
var _card_root: Control
var _card_status_pill: Panel
var _card_body: RichTextLabel

func _ready() -> void:
	collision_layer = 32
	collision_mask = 2
	monitorable = true
	add_to_group("tutorial_stands")
	_build_shape()
	_build_visual()
	_build_card()
	refresh_status()

func _process(delta: float) -> void:
	_bob += delta
	if _visual != null:
		_visual.position.y = sin(_bob * 1.7) * 6.0
	if _halo != null:
		_halo.rotation += delta * 0.55
	if _inner_halo != null:
		_inner_halo.rotation -= delta * 0.40

	var player: Node2D = _get_player()
	if player == null or not is_instance_valid(player):
		return
	var in_reach: bool = global_position.distance_to(player.global_position) <= PROMPT_RADIUS
	if in_reach != _in_reach:
		_in_reach = in_reach
		if _card_root != null:
			_card_root.visible = in_reach
	if _in_reach and Input.is_action_just_pressed("interact"):
		start_requested.emit()

## 依 `SettingsManager.is_tutorial_completed()` 即時更新頭頂狀態副標與卡片完成徽章。
func refresh_status() -> void:
	SettingsManager.ensure_loaded()
	var completed: bool = SettingsManager.is_tutorial_completed()
	if _status_label != null:
		if completed:
			_status_label.text = "✓ 已結業 · 可重播"
			_status_label.add_theme_color_override("font_color", CyberUI.MINT)
		else:
			_status_label.text = "▸ 未完成 · 推薦體驗"
			_status_label.add_theme_color_override("font_color", CyberUI.GOLD)
	if _card_status_pill != null:
		if completed:
			CyberUI.update_pill(_card_status_pill, "✓ 已結業 · 可隨時重播", CyberUI.MINT, true)
		else:
			CyberUI.update_pill(_card_status_pill, "▸ 未完成 · 推薦體驗", CyberUI.GOLD, true)
	if _core_rune != null:
		_core_rune.color = CyberUI.MINT if completed else CyberUI.GOLD

# ---------------------------------------------------------------------------
# 碰撞與視覺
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

	# 外圈青金雙色旋轉光環
	_halo = Line2D.new()
	_halo.points = _circle_points(94.0, 36)
	_halo.width = 4.0
	_halo.default_color = CyberUI.CYAN
	var halo_grad: Gradient = Gradient.new()
	halo_grad.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	halo_grad.colors = PackedColorArray([
		CyberUI.CYAN,
		CyberUI.GOLD,
		CyberUI.CYAN,
		CyberUI.GOLD,
		CyberUI.CYAN,
	])
	_halo.gradient = halo_grad
	_visual.add_child(_halo)

	# 內圈逆旋金色八卦細環
	_inner_halo = Line2D.new()
	_inner_halo.points = _circle_points(70.0, 8)
	_inner_halo.width = 2.5
	_inner_halo.default_color = Color(CyberUI.GOLD.r, CyberUI.GOLD.g, CyberUI.GOLD.b, 0.55)
	_visual.add_child(_inner_halo)

	# 暗曜石碑座
	var pedestal: Polygon2D = Polygon2D.new()
	pedestal.polygon = PackedVector2Array([
		Vector2(-56.0, 36.0), Vector2(56.0, 36.0),
		Vector2(42.0, 70.0), Vector2(-42.0, 70.0),
	])
	pedestal.color = Color(0.10, 0.09, 0.17, 1.0)
	_visual.add_child(pedestal)

	var pedestal_edge: Line2D = Line2D.new()
	pedestal_edge.points = PackedVector2Array([
		Vector2(-56.0, 36.0), Vector2(56.0, 36.0),
		Vector2(42.0, 70.0), Vector2(-42.0, 70.0), Vector2(-56.0, 36.0),
	])
	pedestal_edge.width = 2.5
	pedestal_edge.default_color = Color(CyberUI.CYAN.r, CyberUI.CYAN.g, CyberUI.CYAN.b, 0.65)
	_visual.add_child(pedestal_edge)

	# 賽博道碑主體（上尖下寬的符籙石碑剪影）
	var stele: Polygon2D = Polygon2D.new()
	stele.polygon = PackedVector2Array([
		Vector2(0.0, -56.0),
		Vector2(28.0, -34.0),
		Vector2(32.0, 36.0),
		Vector2(-32.0, 36.0),
		Vector2(-28.0, -34.0),
	])
	stele.color = Color("#18213A")
	_visual.add_child(stele)

	var stele_outline: Line2D = Line2D.new()
	stele_outline.points = PackedVector2Array([
		Vector2(0.0, -56.0),
		Vector2(28.0, -34.0),
		Vector2(32.0, 36.0),
		Vector2(-32.0, 36.0),
		Vector2(-28.0, -34.0),
		Vector2(0.0, -56.0),
	])
	stele_outline.width = 3.0
	stele_outline.default_color = CyberUI.CYAN
	_visual.add_child(stele_outline)

	# 碑面賽博符紋線條（中軸電紋＋兩側敕令折線）
	var spine: Line2D = Line2D.new()
	spine.points = PackedVector2Array([
		Vector2(0.0, -40.0), Vector2(0.0, 24.0),
	])
	spine.width = 3.0
	spine.default_color = Color(CyberUI.GOLD.r, CyberUI.GOLD.g, CyberUI.GOLD.b, 0.85)
	_visual.add_child(spine)

	var rune_left: Line2D = Line2D.new()
	rune_left.points = PackedVector2Array([
		Vector2(-16.0, -20.0), Vector2(-6.0, -20.0),
		Vector2(-16.0, -4.0), Vector2(-6.0, -4.0),
		Vector2(-16.0, 14.0),
	])
	rune_left.width = 2.5
	rune_left.default_color = Color(CyberUI.CYAN.r, CyberUI.CYAN.g, CyberUI.CYAN.b, 0.85)
	_visual.add_child(rune_left)

	var rune_right: Line2D = Line2D.new()
	rune_right.points = PackedVector2Array([
		Vector2(16.0, -20.0), Vector2(6.0, -20.0),
		Vector2(16.0, -4.0), Vector2(6.0, -4.0),
		Vector2(16.0, 14.0),
	])
	rune_right.width = 2.5
	rune_right.default_color = Color(CyberUI.CYAN.r, CyberUI.CYAN.g, CyberUI.CYAN.b, 0.85)
	_visual.add_child(rune_right)

	# 碑頂靈印菱核
	_core_rune = Polygon2D.new()
	_core_rune.polygon = PackedVector2Array([
		Vector2(0.0, -36.0), Vector2(10.0, -24.0),
		Vector2(0.0, -12.0), Vector2(-10.0, -24.0),
	])
	_core_rune.color = CyberUI.GOLD
	_visual.add_child(_core_rune)

	# 頭頂常駐標籤與完成狀態副標
	_title_label = Label.new()
	_title_label.text = "入道教學碑"
	_title_label.size = Vector2(440.0, 36.0)
	_title_label.position = Vector2(-220.0, -162.0)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_override("font", CyberUI.heading_font())
	_title_label.add_theme_font_size_override("font_size", 24)
	_title_label.add_theme_color_override("font_color", CyberUI.GOLD)
	_title_label.add_theme_color_override("font_outline_color", CyberUI.INK)
	_title_label.add_theme_constant_override("outline_size", 10)
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title_label)

	_status_label = Label.new()
	_status_label.text = "▸ 未完成 · 推薦體驗"
	_status_label.size = Vector2(440.0, 32.0)
	_status_label.position = Vector2(-220.0, -130.0)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_override("font", CyberUI.mono_font())
	_status_label.add_theme_font_size_override("font_size", 20)
	_status_label.add_theme_color_override("font_color", CyberUI.GOLD)
	_status_label.add_theme_color_override("font_outline_color", CyberUI.INK)
	_status_label.add_theme_constant_override("outline_size", 10)
	_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_status_label)

func _build_card() -> void:
	_card_root = Control.new()
	_card_root.name = "TutorialCard"
	_card_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 往上方展開並避開頭頂常駐雙行標題（-162..-98）與外圈旋轉光環（r=94），避免貼邊裁切與重疊。
	_card_root.position = Vector2(-CARD_SIZE.x * 0.5, -CARD_SIZE.y - 174.0)
	_card_root.size = CARD_SIZE
	_card_root.z_index = 60
	_card_root.visible = false
	_card_root.theme = CyberUI.build_theme()
	add_child(_card_root)

	var panel: Panel = CyberUI.add_panel(
		_card_root, Rect2(Vector2.ZERO, CARD_SIZE),
		CyberUI.CYAN, Color(0.045, 0.055, 0.105, 0.95), 16.0, 10, true)

	CyberUI.make_label(panel, "◈ 天機接引 · 入道實戰教學", 24, CyberUI.GOLD,
		Vector2(24.0, 14.0), Vector2(390.0, 36.0), HORIZONTAL_ALIGNMENT_LEFT, 4, CyberUI.heading_font())

	_card_status_pill = CyberUI.make_pill(panel, "▸ 未完成 · 推薦體驗", CyberUI.GOLD,
		Vector2(428.0, 16.0), Vector2(228.0, 32.0), 17, true, CyberUI.mono_font())

	CyberUI.add_divider(panel, Vector2(24.0, 58.0), CARD_SIZE.x - 48.0, CyberUI.CYAN)

	_card_body = RichTextLabel.new()
	_card_body.position = Vector2(24.0, 68.0)
	_card_body.size = Vector2(CARD_SIZE.x - 48.0, 180.0)
	_card_body.bbcode_enabled = true
	_card_body.scroll_active = false
	_card_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_body.add_theme_font_override("normal_font", CyberUI.body_font())
	_card_body.add_theme_font_override("bold_font", CyberUI.bold_body_font())
	_card_body.add_theme_font_size_override("normal_font_size", 19)
	_card_body.add_theme_font_size_override("bold_font_size", 19)
	_card_body.text = (
		"[color=#00F0FF][b]01 步法走位[/b][/color] [color=#C9D6E6]WASD 移動身法[/color]　　"
		+ "[color=#00F0FF][b]02 混合瞄準[/b][/color] [color=#C9D6E6]左鍵／J 攻擊木樁[/color]\n"
		+ "[color=#FFE600][b]03 雙武結印[/b][/color] [color=#C9D6E6]Q 切武即刻開火[/color]　　"
		+ "[color=#FFE600][b]04 職業主動技[/b][/color] [color=#C9D6E6]Space／Shift 施放[/color]\n"
		+ "[color=#3CE8B8][b]05 擦彈回盾[/b][/color] [color=#C9D6E6]貼彈充能護體金光[/color]　"
		+ "[color=#B44BFF][b]06 電子符陣[/b][/color] [color=#C9D6E6]F 落釘＋X 轉彈[/color]\n"
		+ "[color=#FFAE33][b]07 道觀設施[/b][/color] [color=#C9D6E6]認識三清傳承台、模式切換台與深淵傳送陣[/color]\n"
		+ "[color=#7F8FA8]全程零傷害安全練習彈 · 約 60 秒精通核心機制（支援 Tab 跳步）[/color]"
	)
	panel.add_child(_card_body)

	CyberUI.make_pill(panel, "按 E 啟動／重播入道教學", CyberUI.GOLD,
		Vector2(24.0, CARD_SIZE.y - 52.0), Vector2(310.0, 36.0), 19, true, CyberUI.heading_font())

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
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group("player") as Node2D
