class_name ClassStand
extends Area2D
## 三清道脈傳承台（Phase 7.1）— Layer 6（Pickup）。
##
## 契約：`collision_layer = 32`、`collision_mask = 2`，距離判定互動。
## 靠近時頭頂浮現賽博資訊卡（職業稱號／三維數值／初始武器／主動技），
## 按 `E` 立即切換為該職業（由 `Lobby` 接手套用並播音效）。

signal chosen(class_id: String)

const PROMPT_RADIUS: float = 170.0
const CARD_SIZE: Vector2 = Vector2(820.0, 300.0)

var data: CharacterData = null
var is_active: bool = false

var _in_reach: bool = false
var _bob: float = 0.0
var _visual: Node2D
var _halo: Line2D
var _card_root: Control
var _card_text: Label
var _active_mark: Label

func _ready() -> void:
	collision_layer = 32
	collision_mask = 2
	monitorable = true
	add_to_group("class_stands")
	_build_shape()
	_build_visual()
	_build_card()

func setup(character: CharacterData) -> void:
	data = character
	if data == null:
		return
	# `_ready()` 已用預設色建過一次外觀／資訊卡，設定資料後必須整個重建成該職業配色。
	if _visual != null:
		remove_child(_visual)
		_visual.queue_free()
		_visual = null
	if _card_root != null:
		remove_child(_card_root)
		_card_root.queue_free()
		_card_root = null
	if _active_mark != null:
		remove_child(_active_mark)
		_active_mark.queue_free()
		_active_mark = null
	_build_visual()
	_build_card()
	_refresh_card()
	_in_reach = false

# ---------------------------------------------------------------------------
# 每幀
# ---------------------------------------------------------------------------
func _process(delta: float) -> void:
	if data == null:
		return
	_bob += delta
	_visual.position.y = sin(_bob * 1.8) * 6.0
	_halo.rotation += delta * 0.7

	var player: Node2D = _get_player()
	if player == null:
		return
	var in_reach: bool = global_position.distance_to(player.global_position) <= PROMPT_RADIUS
	if in_reach != _in_reach:
		_in_reach = in_reach
		_card_root.visible = in_reach
	if _in_reach and Input.is_action_just_pressed("interact"):
		chosen.emit(data.class_id)

func set_active(active: bool) -> void:
	is_active = active
	if _active_mark != null:
		_active_mark.visible = active
	if _halo != null:
		_halo.modulate.a = 1.0 if active else 0.55

# ---------------------------------------------------------------------------
# 視覺
# ---------------------------------------------------------------------------
func _build_shape() -> void:
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 90.0
	shape.shape = circle
	add_child(shape)

func _build_visual() -> void:
	if _visual != null:
		return
	_visual = Node2D.new()
	_visual.name = "Visual"
	add_child(_visual)

	_halo = Line2D.new()
	_halo.points = _circle_points(104.0, 32)
	_halo.width = 4.0
	_halo.default_color = data.accent_color if data != null else Color("#00F0FF")
	_visual.add_child(_halo)

	# 底座
	var pedestal: Polygon2D = Polygon2D.new()
	pedestal.polygon = PackedVector2Array([
		Vector2(-64.0, 40.0), Vector2(64.0, 40.0),
		Vector2(48.0, 78.0), Vector2(-48.0, 78.0),
	])
	pedestal.color = Color(0.12, 0.09, 0.18, 1.0)
	_visual.add_child(pedestal)

	# 道士分身（斗笠＋長袍）
	var hat: Polygon2D = Polygon2D.new()
	hat.polygon = PackedVector2Array([
		Vector2(-40.0, -18.0), Vector2(40.0, -18.0), Vector2(0.0, -66.0),
	])
	hat.color = data.accent_color if data != null else Color("#FFE600")
	_visual.add_child(hat)

	var torso: Polygon2D = Polygon2D.new()
	torso.polygon = PackedVector2Array([
		Vector2(-20.0, -20.0), Vector2(20.0, -20.0),
		Vector2(20.0, 42.0), Vector2(-20.0, 42.0),
	])
	torso.color = data.primary_color if data != null else Color("#00F0FF")
	_visual.add_child(torso)

	var frame: Line2D = Line2D.new()
	frame.points = PackedVector2Array([
		Vector2(-20.0, -20.0), Vector2(20.0, -20.0),
		Vector2(20.0, 42.0), Vector2(-20.0, 42.0), Vector2(-20.0, -20.0),
	])
	frame.width = 4.0
	frame.default_color = Color(1.0, 1.0, 1.0, 0.7)
	_visual.add_child(frame)

func _build_card() -> void:
	if _card_root != null:
		return
	var accent: Color = data.accent_color if data != null else CyberUI.CYAN
	_card_root = Control.new()
	_card_root.name = "InfoCard"
	_card_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_root.position = Vector2(170.0, -CARD_SIZE.y * 0.5)
	_card_root.size = CARD_SIZE
	_card_root.visible = false
	_card_root.z_index = 60
	_card_root.theme = CyberUI.build_theme()
	add_child(_card_root)

	var card_panel: Panel = CyberUI.add_panel(
		_card_root, Rect2(Vector2.ZERO, CARD_SIZE),
		accent, Color(0.045, 0.055, 0.105, 0.95), 16.0, 10, true)

	var bar: ColorRect = ColorRect.new()
	bar.position = Vector2(3.0, 12.0)
	bar.size = Vector2(5.0, CARD_SIZE.y - 24.0)
	bar.color = accent
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_panel.add_child(bar)

	_card_text = Label.new()
	_card_text.position = Vector2(28.0, 20.0)
	_card_text.size = Vector2(CARD_SIZE.x - 56.0, CARD_SIZE.y - 84.0)
	_card_text.add_theme_font_size_override("font_size", 24)
	_card_text.add_theme_color_override("font_color", CyberUI.TEXT)
	_card_text.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.7))
	_card_text.add_theme_constant_override("shadow_offset_y", 2)
	_card_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_panel.add_child(_card_text)

	CyberUI.make_pill(card_panel, "按 E 切換為此道脈", CyberUI.GOLD,
		Vector2(28.0, CARD_SIZE.y - 54.0), Vector2(260.0, 36.0), 20, true, CyberUI.heading_font())

	_active_mark = Label.new()
	_active_mark.text = "◆ 目前道脈"
	_active_mark.position = Vector2(-120.0, 96.0)
	_active_mark.size = Vector2(240.0, 40.0)
	_active_mark.add_theme_font_override("font", CyberUI.heading_font())
	_active_mark.add_theme_font_size_override("font_size", 28)
	_active_mark.add_theme_color_override("font_color", CyberUI.GOLD)
	_active_mark.add_theme_color_override("font_outline_color", CyberUI.INK)
	_active_mark.add_theme_constant_override("outline_size", 10)
	_active_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_active_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_active_mark.visible = false
	add_child(_active_mark)

func _refresh_card() -> void:
	if data == null or _card_text == null:
		return
	var weapons: String = ""
	for i: int in range(data.starting_weapons.size()):
		if i > 0:
			weapons += " ＋ "
		weapons += data.starting_weapons[i]
	_card_text.text = "【%s】%s\n%s\n初始雙武：%s\n主動技能：%s（冷卻 %.1fs）\n%s" % [
		data.class_label, data.title,
		data.stats_summary(),
		weapons,
		data.skill_name, data.skill_cooldown,
		data.skill_desc,
	]
	_card_text.add_theme_color_override("font_color", CyberUI.TEXT)

func _circle_points(radius: float, segments: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(segments + 1):
		var a: float = TAU * float(i) / float(segments)
		points.append(Vector2(cos(a), sin(a)) * radius)
	return points

func _get_player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D
