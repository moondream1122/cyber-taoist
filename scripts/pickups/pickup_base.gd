class_name PickupBase
extends Area2D
## Phase 3 掉落物基底（數據靈珠 / 賽博銅錢）。
##
## 契約（AGENTS.md 第 3 節）：`collision_layer = 32`（Layer 6: Pickup）、`collision_mask = 2`（Layer 2: Player）。
## 行為：玩家進入 MAGNET_RADIUS 後被「磁吸」加速飛向玩家，抵達 COLLECT_RADIUS 立即自動拾取。
## 拾取後播放放大淡出動畫並 queue_free()，不留節點殘骸。
##
## 子類別覆寫：
##   - `_build_look()`：以 Polygon2D / Line2D 生成外觀
##   - `_apply_effect(player)`：實際效果（回復靈力／增加銅錢）

const MAGNET_RADIUS: float = 192.0
const COLLECT_RADIUS: float = 36.0
const MAGNET_ACCEL: float = 1840.0
const MAX_MAGNET_SPEED: float = 1120.0
const BOB_HEIGHT: float = 6.4
const BOB_SPEED: float = 4.2
const POP_TIME: float = 0.16

var _visual: Node2D
var _magnet_speed: float = 0.0
var _bob_time: float = 0.0
var _collected: bool = false

func _ready() -> void:
	collision_layer = 32
	collision_mask = 2
	monitoring = false
	monitorable = true
	_bob_time = randf_range(0.0, TAU)
	_visual = Node2D.new()
	_visual.name = "Visual"
	add_child(_visual)
	_build_look()

func _physics_process(delta: float) -> void:
	_bob_time += delta
	_visual.position.y = sin(_bob_time * BOB_SPEED) * BOB_HEIGHT

	var target: Node2D = _get_player()
	if target == null:
		return
	var to_target: Vector2 = target.global_position - global_position
	var dist: float = to_target.length()
	if dist <= COLLECT_RADIUS:
		_collect(target)
		return
	if dist <= MAGNET_RADIUS:
		_magnet_speed = minf(_magnet_speed + MAGNET_ACCEL * delta, MAX_MAGNET_SPEED)
		global_position += to_target.normalized() * _magnet_speed * delta

# ---------------------------------------------------------------------------
# 子類別掛鉤
# ---------------------------------------------------------------------------
func _build_look() -> void:
	pass

func _apply_effect(_player: Node2D) -> void:
	pass

# ---------------------------------------------------------------------------
# 拾取
# ---------------------------------------------------------------------------
func _collect(target: Node2D) -> void:
	if _collected:
		return
	_collected = true
	set_physics_process(false)
	_apply_effect(target)

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(_visual, "scale", Vector2(2.0, 2.0), POP_TIME)
	tween.tween_property(self, "modulate:a", 0.0, POP_TIME)
	tween.set_parallel(false)
	tween.tween_callback(queue_free)

func _get_player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D

# ---------------------------------------------------------------------------
# 視覺工具
# ---------------------------------------------------------------------------
func _circle_points(radius: float, segments: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(segments + 1):
		var a: float = TAU * float(i) / float(segments)
		points.append(Vector2(cos(a), sin(a)) * radius)
	return points

func _add_polygon(points: PackedVector2Array, color: Color) -> Polygon2D:
	var poly: Polygon2D = Polygon2D.new()
	poly.polygon = points
	poly.color = color
	_visual.add_child(poly)
	return poly

func _add_ring(radius: float, color: Color, width: float = 1.0, segments: int = 16) -> Line2D:
	var line: Line2D = Line2D.new()
	line.points = _circle_points(radius, segments)
	line.width = width
	line.default_color = color
	_visual.add_child(line)
	return line
