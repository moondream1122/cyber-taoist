class_name DataPillar
extends StaticBody2D
## 數據石柱（掩體）— Phase 5.2。
##
## 契約：本體固定於 `Layer 1 (World)`、`mask = 0`，
## 因此可同時阻擋玩家（mask 1）、敵人（mask 1）與雙方子彈（mask 1）。
## 視覺：賽博暗藍方柱 + 霓虹青描邊 + 電路刻線，全部程式生成。

const SIZE: float = 96.0
const COLOR_BODY: Color = Color("#1E243B")
const COLOR_EDGE: Color = Color("#00F0FF")
const COLOR_CIRCUIT: Color = Color(0.0, 0.94, 1.0, 0.35)

var _body_color: Color = COLOR_BODY
var _edge_color: Color = COLOR_EDGE
var _sprite_tint: Color = Color.WHITE

var _body_poly: Polygon2D = null
var _traces: Array[Line2D] = []
var _core_poly: Polygon2D = null
var _frame_line: Line2D = null

var _art_sprite: Sprite2D = null
var _art_tried: bool = false

## 套用大關主題配色（可於 add_child 前或後呼叫，同步更新精靈色調與降級幾何色）。
func apply_theme(body_color: Color, edge_color: Color, sprite_tint: Color = Color.WHITE) -> void:
	_body_color = body_color
	_edge_color = edge_color
	_sprite_tint = sprite_tint
	_apply_visual_colors()

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_build_shape()
	_build_visual()
	_attach_art()

func _build_shape() -> void:
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(SIZE, SIZE)
	shape.shape = rect
	add_child(shape)

func _build_visual() -> void:
	var half: float = SIZE * 0.5

	_body_poly = Polygon2D.new()
	_body_poly.polygon = PackedVector2Array([
		Vector2(-half, -half),
		Vector2(half, -half),
		Vector2(half, half),
		Vector2(-half, half),
	])
	_body_poly.color = _body_color
	add_child(_body_poly)

	# 內縮的霓虹面板。
	var panel: Polygon2D = Polygon2D.new()
	panel.polygon = PackedVector2Array([
		Vector2(-half + 10.0, -half + 10.0),
		Vector2(half - 10.0, -half + 10.0),
		Vector2(half - 10.0, half - 10.0),
		Vector2(-half + 10.0, half - 10.0),
	])
	panel.color = Color(0.08, 0.11, 0.18, 1.0)
	add_child(panel)

	# 電路刻線（橫向 + 一個轉折）。
	_traces.clear()
	var circuit_color: Color = Color(_edge_color.r, _edge_color.g, _edge_color.b, 0.35)
	for i: int in range(3):
		var y: float = -half + 26.0 + float(i) * 22.0
		var trace: Line2D = Line2D.new()
		trace.points = PackedVector2Array([
			Vector2(-half + 18.0, y),
			Vector2(half - 30.0, y),
			Vector2(half - 30.0, y + 10.0),
		])
		trace.width = 3.0
		trace.default_color = circuit_color
		add_child(trace)
		_traces.append(trace)

	# 中央核心。
	_core_poly = Polygon2D.new()
	_core_poly.polygon = PackedVector2Array([
		Vector2(0.0, -12.0),
		Vector2(12.0, 0.0),
		Vector2(0.0, 12.0),
		Vector2(-12.0, 0.0),
	])
	_core_poly.color = Color(_edge_color.r, _edge_color.g, _edge_color.b, 0.9)
	add_child(_core_poly)

	# 四邊霓虹描邊。
	_frame_line = Line2D.new()
	_frame_line.points = PackedVector2Array([
		Vector2(-half, -half),
		Vector2(half, -half),
		Vector2(half, half),
		Vector2(-half, half),
		Vector2(-half, -half),
	])
	_frame_line.width = 5.0
	_frame_line.default_color = _edge_color
	add_child(_frame_line)

func _apply_visual_colors() -> void:
	if _body_poly != null:
		_body_poly.color = _body_color
	var circuit_color: Color = Color(_edge_color.r, _edge_color.g, _edge_color.b, 0.35)
	for trace: Line2D in _traces:
		if trace != null:
			trace.default_color = circuit_color
	if _core_poly != null:
		_core_poly.color = Color(_edge_color.r, _edge_color.g, _edge_color.b, 0.9)
	if _frame_line != null:
		_frame_line.default_color = _edge_color
	if _art_sprite != null:
		_art_sprite.modulate = _sprite_tint

## Phase 7.2：場景物件精靈（有圖時隱藏幾何，缺圖維持降級）。
func _attach_art() -> void:
	if _art_tried:
		return
	_art_tried = true
	_art_sprite = ArtLibrary.attach_sprite(self, "props/data_pillar", 1, Vector2i(32, 48), 2.0, Vector2(0.0, -14.0))
	if _art_sprite == null:
		return
	_art_sprite.modulate = _sprite_tint
	for child: Node in get_children():
		if child is Polygon2D or child is Line2D:
			(child as CanvasItem).visible = false
