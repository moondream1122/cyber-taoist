class_name BaguaField
extends Node2D
## 符籙術士・丹青 的主動技「八門遁甲・超頻法陣」（Phase 7.1）。
##
## 在腳下展開半徑 `260 px` 的金紅旋轉八卦陣，持續 `3.5 秒`：
##   - 持續銷毀「接觸到邊緣」的敵方子彈（半徑 + 24 容差）。
##   - 每秒為陣內的玩家回復 12 點靈力。
##   - 陣內玩家射速 +35%（透過 `player.set_field_buff()` 通知玩家）。
## 視覺：三層同心八卦環 + 8 根卦象刻度 + 中央旋轉符文，全部程式生成。

const RADIUS: float = 260.0
const DURATION: float = 3.5
const MP_PER_SECOND: float = 12.0
const FIRE_RATE_MULTIPLIER: float = 1.35
const BULLET_CLEAR_PADDING: float = 24.0
const TICK_INTERVAL: float = 0.1

const COLOR_FIRE: Color = Color("#FF4500")
const COLOR_GOLD: Color = Color("#FFD700")

var _life_left: float = DURATION
var _tick_timer: float = 0.0
var _mp_accum: float = 0.0
var _player: Node2D = null
var _rings: Array[Line2D] = []
var _rune_root: Node2D
var _inside: bool = false

static func spawn(parent: Node, center: Vector2, player: Node2D) -> void:
	if parent == null:
		return
	var field: BaguaField = BaguaField.new()
	field.position = center
	field._player = player
	parent.add_child(field)
	field._build()

func _build() -> void:
	# 三層同心環。
	var radii: Array[float] = [RADIUS, RADIUS * 0.72, RADIUS * 0.42]
	var widths: Array[float] = [8.0, 5.0, 3.0]
	for i: int in range(radii.size()):
		var ring: Line2D = Line2D.new()
		ring.points = _circle_points(radii[i], 48)
		ring.width = widths[i]
		ring.default_color = COLOR_FIRE if i % 2 == 0 else COLOR_GOLD
		add_child(ring)
		_rings.append(ring)

	# 中央旋轉符文。
	_rune_root = Node2D.new()
	_rune_root.name = "Runes"
	add_child(_rune_root)
	for i: int in range(8):
		var angle: float = TAU * float(i) / 8.0
		var tick: Line2D = Line2D.new()
		tick.points = PackedVector2Array([
			Vector2(cos(angle), sin(angle)) * RADIUS * 0.42,
			Vector2(cos(angle), sin(angle)) * RADIUS * 0.72,
		])
		tick.width = 6.0
		tick.default_color = Color(COLOR_GOLD.r, COLOR_GOLD.g, COLOR_GOLD.b, 0.85)
		_rune_root.add_child(tick)

	# 外圈八門刻度。
	for i: int in range(8):
		var angle: float = TAU * float(i) / 8.0 + PI / 8.0
		var gate: Polygon2D = Polygon2D.new()
		var dir: Vector2 = Vector2(cos(angle), sin(angle))
		var tangent: Vector2 = dir.orthogonal() * 14.0
		gate.polygon = PackedVector2Array([
			dir * (RADIUS - 18.0) - tangent,
			dir * (RADIUS - 18.0) + tangent,
			dir * (RADIUS - 42.0) + tangent * 0.4,
			dir * (RADIUS - 42.0) - tangent * 0.4,
		])
		gate.color = Color(COLOR_FIRE.r, COLOR_FIRE.g, COLOR_FIRE.b, 0.55)
		add_child(gate)

	AudioManager.play_sfx("resonance", 1.2, -4.0)
	EventBus.screen_shake_requested.emit(10.0)

func _process(delta: float) -> void:
	_life_left -= delta
	_tick_timer -= delta

	_rune_root.rotation += delta * 1.6
	for i: int in range(_rings.size()):
		var direction: float = 1.0 if i % 2 == 0 else -1.0
		_rings[i].rotation += delta * direction * (0.6 + 0.3 * float(i))
	modulate.a = clampf(_life_left / 0.4, 0.0, 1.0) if _life_left < 0.4 else 1.0

	if _player != null and not is_instance_valid(_player):
		_player = null

	if _tick_timer <= 0.0:
		_tick_timer = TICK_INTERVAL
		_clear_edge_bullets()
		_update_player_buff(delta)

	if _life_left <= 0.0:
		_end()

func _clear_edge_bullets() -> void:
	var center: Vector2 = global_position
	var limit: float = RADIUS + BULLET_CLEAR_PADDING
	for node: Node in get_tree().get_nodes_in_group("enemy_bullets"):
		var bullet: Node2D = node as Node2D
		if bullet == null or not is_instance_valid(bullet):
			continue
		if bullet.global_position.distance_to(center) <= limit:
			bullet.queue_free()

func _update_player_buff(delta: float) -> void:
	if _player == null:
		return
	var inside: bool = _player.global_position.distance_to(global_position) <= RADIUS
	if inside != _inside:
		_inside = inside
		_player.call("set_field_buff", inside)

	if not inside:
		return
	_mp_accum += MP_PER_SECOND * TICK_INTERVAL
	if _mp_accum >= 1.0:
		var heal: int = int(_mp_accum)
		_mp_accum -= float(heal)
		_player.call("add_mp", heal)

func _end() -> void:
	set_process(false)
	if _player != null and is_instance_valid(_player):
		_player.call("set_field_buff", false)
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_callback(queue_free)

func _circle_points(radius: float, segments: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(segments + 1):
		var a: float = TAU * float(i) / float(segments)
		points.append(Vector2(cos(a), sin(a)) * radius)
	return points
