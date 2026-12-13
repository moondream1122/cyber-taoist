class_name LobbyPortal
extends Area2D
## 深淵地牢傳送陣（Phase 7.1）— 大廳正上方，按 `E` 出征。
## 契約：`Layer 6 (Pickup)`、`mask = 2`、距離判定互動。

signal entered

const RADIUS: float = 110.0
const PROMPT_RADIUS: float = 260.0

var _rings: Array[Line2D] = []
var _time: float = 0.0
var _in_reach: bool = false
var _used: bool = false
var _label: Label

func _ready() -> void:
	collision_layer = 32
	collision_mask = 2
	monitorable = true
	add_to_group("lobby_portal")
	_build_shape()
	_build_visual()
	_build_label()

func _build_shape() -> void:
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = RADIUS
	shape.shape = circle
	add_child(shape)

func _build_visual() -> void:
	var glow: Polygon2D = Polygon2D.new()
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(25):
		var a: float = TAU * float(i) / 24.0
		points.append(Vector2(cos(a), sin(a)) * (RADIUS + 26.0))
	glow.polygon = points
	glow.color = Color(0.55, 0.98, 1.0, 0.18)
	add_child(glow)

	for i: int in range(3):
		var ring: Line2D = Line2D.new()
		var radius: float = RADIUS - float(i) * 26.0
		ring.points = PackedVector2Array()
		for j: int in range(41):
			var a: float = TAU * float(j) / 40.0
			ring.points.append(Vector2(cos(a), sin(a)) * radius)
		ring.width = 7.0 - float(i) * 1.5
		ring.default_color = Color("#FFD700") if i % 2 == 0 else Color("#00F0FF")
		add_child(ring)
		_rings.append(ring)

	var beam: Line2D = Line2D.new()
	beam.points = PackedVector2Array([
		Vector2(0.0, -RADIUS - 30.0),
		Vector2(0.0, RADIUS + 30.0),
	])
	beam.width = 18.0
	beam.default_color = Color(0.0, 0.94, 1.0, 0.35)
	add_child(beam)

func _build_label() -> void:
	_label = Label.new()
	_label.text = "深淵地牢・按 E 出征"
	_label.size = Vector2(520.0, 48.0)
	_label.position = Vector2(-260.0, -RADIUS - 130.0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_override("font", CyberUI.heading_font())
	_label.add_theme_font_size_override("font_size", 30)
	_label.add_theme_color_override("font_color", Color("#FFD700"))
	_label.add_theme_color_override("font_outline_color", Color("#0D0B14"))
	_label.add_theme_constant_override("outline_size", 12)
	_label.visible = false
	add_child(_label)

func _process(delta: float) -> void:
	_time += delta
	_label.visible = _in_reach
	for i: int in range(_rings.size()):
		var direction: float = 1.0 if i % 2 == 0 else -1.0
		_rings[i].rotation += delta * direction * (0.5 + 0.3 * float(i))
	modulate.a = 0.85 + 0.15 * sin(_time * 3.0)

	if _used:
		return
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	_in_reach = global_position.distance_to(player.global_position) <= PROMPT_RADIUS
	if _in_reach and Input.is_action_just_pressed("interact"):
		_used = true
		entered.emit()
