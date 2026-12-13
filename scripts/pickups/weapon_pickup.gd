class_name WeaponPickup
extends Area2D
## 地面武器掉落物（Phase 3）。
##
## 行為：
##   - 固定在原地懸浮旋轉，不參與磁吸。
##   - 玩家進入 PROMPT_RADIUS 時，頭頂顯示「武器名稱 + 元素標籤」與「按 E 交換」提示。
##   - 按 `interact`（E）與**手上當前裝備的武器**互換：舊武器在玩家腳邊原地掉回地面，
##     形成可重複的武器循環測試（也支援 Phase 4 的寶箱掉落）。
##
## 契約：`collision_layer = 32`（Layer 6: Pickup）、`collision_mask = 2`（Layer 2: Player）。
## 群組："weapon_pickups"（用於「只讓最近的那把回應 E 鍵」的判定）。

const PROMPT_RADIUS: float = 152.0
const HOVER_HEIGHT: float = 12.0
const BOB_SPEED: float = 3.0
const SPIN_SPEED: float = 1.1
const LABEL_WIDTH: float = 560.0
const COLOR_RING: Color = Color(0.0, 0.94, 1.0, 0.5)
const COLOR_TEXT: Color = Color("#FFE600")

var weapon_data: WeaponData = null

var _visual: Node2D
var _icon: Node2D
var _label: Label
var _hint: Label
var _bob_time: float = 0.0
var _in_reach: bool = false
var _taken: bool = false

## 必須在 add_child() 之前呼叫。
func configure(data: WeaponData) -> void:
	weapon_data = data

var _art_sprite: Node2D = null
var _art_tried: bool = false

func _ready() -> void:
	call_deferred("_attach_art")
	collision_layer = 32
	collision_mask = 2
	monitoring = false
	monitorable = true
	add_to_group("weapon_pickups")

	_visual = Node2D.new()
	_visual.name = "Visual"
	add_child(_visual)

	_icon = Node2D.new()
	_icon.name = "Icon"
	_visual.add_child(_icon)

	_build_look()
	_build_labels()

# ---------------------------------------------------------------------------
# 每幀：懸浮、旋轉、靠近判定、E 交換
# ---------------------------------------------------------------------------
func _physics_process(delta: float) -> void:
	_bob_time += delta
	_visual.position.y = -HOVER_HEIGHT + sin(_bob_time * BOB_SPEED) * 6.0
	_icon.rotation = sin(_bob_time * SPIN_SPEED) * 0.18

	var target: Node2D = _get_player()
	if target == null:
		return

	var in_reach: bool = global_position.distance_to(target.global_position) <= PROMPT_RADIUS
	if in_reach != _in_reach:
		_in_reach = in_reach
		_label.visible = in_reach
		_hint.visible = in_reach

	if not _in_reach:
		return
	if Input.is_action_just_pressed("interact") and _is_nearest_pickup(target):
		_swap_with_player(target)

# ---------------------------------------------------------------------------
# 交換
# ---------------------------------------------------------------------------
func _swap_with_player(target: Node2D) -> void:
	if _taken or weapon_data == null:
		return
	if not target.has_method("equip_weapon"):
		return
	var slot_index: int = int(target.get("active_slot"))
	var dropped: WeaponData = target.call("equip_weapon", slot_index, weapon_data) as WeaponData
	if dropped == null:
		return
	_taken = true
	_spawn_dropped_weapon(dropped, target)
	EventBus.pickup_collected.emit("weapon", 0)
	queue_free()

func _spawn_dropped_weapon(data: WeaponData, target: Node2D) -> void:
	var root: Node = _effects_root()
	if root == null:
		return
	# 以 load() 而非 preload()：避免腳本載入自身所屬場景造成的循環參考。
	var scene: PackedScene = load("res://scenes/pickups/WeaponPickup.tscn") as PackedScene
	if scene == null:
		return
	var node: Node2D = scene.instantiate() as Node2D
	node.call("configure", data)
	root.add_child(node)
	node.global_position = target.global_position + Vector2(0.0, 48.0)

## 一次只讓「離玩家最近的武器掉落物」回應 E 鍵，避免重疊時同時觸發。
func _is_nearest_pickup(target: Node2D) -> bool:
	var my_dist: float = global_position.distance_to(target.global_position)
	for node: Node in get_tree().get_nodes_in_group("weapon_pickups"):
		var other: Node2D = node as Node2D
		if other == null or other == self or not is_instance_valid(other):
			continue
		if other.global_position.distance_to(target.global_position) < my_dist - 0.01:
			return false
	return true

# ---------------------------------------------------------------------------
# 程式生成外觀
# ---------------------------------------------------------------------------
func _build_look() -> void:
	var element_color: Color = Color("#FFE600")
	if weapon_data != null:
		element_color = weapon_data.element_color()

	# 地面光環（元素色）。
	var ring: Line2D = Line2D.new()
	ring.points = _circle_points(36.0, 18)
	ring.width = 4.0
	ring.default_color = Color(element_color.r, element_color.g, element_color.b, 0.55)
	_visual.add_child(ring)

	var dot: Line2D = Line2D.new()
	dot.points = _circle_points(48.0, 20)
	dot.width = 4.0
	dot.default_color = Color(element_color.r, element_color.g, element_color.b, 0.2)
	_visual.add_child(dot)

	if weapon_data == null:
		_add_rect(Vector2(-24.0, -8.0), Vector2(48.0, 16.0), COLOR_RING)
		return

	var tint: Color = weapon_data.projectile_color
	if weapon_data.is_beam:
		_add_rect(Vector2(-12.0, -12.0), Vector2(24.0, 24.0), tint.darkened(0.35))
		_add_rect(Vector2(12.0, -4.0), Vector2(44.0, 8.0), tint)
	elif weapon_data.is_melee:
		# 刀刃：細長刀身 + 護手。
		_add_polygon(PackedVector2Array([
			Vector2(-32.0, -5.6), Vector2(24.0, -5.6), Vector2(36.0, 0.0),
			Vector2(24.0, 5.6), Vector2(-32.0, 5.6),
		]), tint)
		_add_rect(Vector2(-40.0, -12.0), Vector2(8.0, 24.0), tint.darkened(0.4))
	else:
		# 槍管 + 握把。
		_add_rect(Vector2(-8.0, -8.0), Vector2(48.0, 16.0), tint)
		_add_rect(Vector2(-16.0, 0.0), Vector2(16.0, 20.0), tint.darkened(0.35))

	# 元素標籤方塊（右下角）。
	_add_rect(Vector2(16.0, 20.0), Vector2(16.0, 16.0), element_color)

func _build_labels() -> void:
	var element_name: String = "NONE"
	var display_name: String = "未知武器"
	var element_color: Color = COLOR_TEXT
	if weapon_data != null:
		element_name = weapon_data.element_name()
		display_name = weapon_data.weapon_name
		element_color = weapon_data.element_color()

	_label = Label.new()
	_label.text = "%s [%s]" % [display_name, element_name]
	_label.size = Vector2(LABEL_WIDTH, 48.0)
	_label.position = Vector2(-LABEL_WIDTH * 0.5, -152.0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_override("font", CyberUI.heading_font())
	_label.add_theme_font_size_override("font_size", 32)
	_label.add_theme_color_override("font_color", element_color)
	_label.add_theme_color_override("font_outline_color", Color("#0D0B14"))
	_label.add_theme_constant_override("outline_size", 12)
	_label.z_index = 60
	_label.visible = false
	add_child(_label)

	_hint = Label.new()
	_hint.text = "按 E 交換"
	_hint.size = Vector2(LABEL_WIDTH, 48.0)
	_hint.position = Vector2(-LABEL_WIDTH * 0.5, -108.0)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_override("font", CyberUI.body_font())
	_hint.add_theme_font_size_override("font_size", 28)
	_hint.add_theme_color_override("font_color", COLOR_TEXT)
	_hint.add_theme_color_override("font_outline_color", Color("#0D0B14"))
	_hint.add_theme_constant_override("outline_size", 12)
	_hint.z_index = 60
	_hint.visible = false
	add_child(_hint)

# ---------------------------------------------------------------------------
# 工具
# ---------------------------------------------------------------------------
func _add_rect(top_left: Vector2, size: Vector2, color: Color) -> Polygon2D:
	return _add_polygon(PackedVector2Array([
		top_left,
		top_left + Vector2(size.x, 0.0),
		top_left + size,
		top_left + Vector2(0.0, size.y),
	]), color)

func _add_polygon(points: PackedVector2Array, color: Color) -> Polygon2D:
	var poly: Polygon2D = Polygon2D.new()
	poly.polygon = points
	poly.color = color
	_icon.add_child(poly)
	return poly

func _circle_points(radius: float, segments: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(segments + 1):
		var a: float = TAU * float(i) / float(segments)
		points.append(Vector2(cos(a), sin(a)) * radius)
	return points

func _get_player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D

func _effects_root() -> Node:
	return EffectsRoot.of(self)


## Phase 7.2：精靈圖（有圖才掛；缺圖保留幾何）。
func _attach_art() -> void:
	if _art_tried:
		return
	_art_tried = true
	var key: String = "weapons/__WEAPON__"
	if key == "weapons/__WEAPON__":
		var weapon: WeaponData = weapon_data
		if weapon == null:
			return
		key = ArtLibrary.weapon_key(weapon.weapon_name)
		if key == "":
			return
	_art_sprite = ArtLibrary.load_sprite(key, Vector2i(32, 32), 1, 0, 2.0)
	if _art_sprite == null:
		return
	_art_sprite.position = Vector2(0.0, 0.0)
	add_child(_art_sprite)
	_art_sprite.play("idle")
