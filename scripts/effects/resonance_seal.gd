class_name ResonanceSeal
extends Node2D
## 雙武結印（Dual-Weapon Resonance）三種法陣。
## 全部以 Polygon2D / Line2D 程式生成，無外部圖檔。
## 距離以原生 1080p 邏輯像素為單位（原 480x270 值 ×4）。

enum Kind { FIRE_THUNDER, THUNDER_WIND, FIRE_WIND }

const FIRE_THUNDER_RADIUS: float = 320.0
const FIRE_THUNDER_DAMAGE: int = 15
const CHAIN_MAX_JUMPS: int = 4
const CHAIN_DAMAGE: int = 8
const CHAIN_RANGE: float = 600.0
const ORBIT_COUNT: int = 3
const ORBIT_RADIUS: float = 104.0
const ORBIT_DURATION: float = 4.0
const ORBIT_BURN_DAMAGE: int = 4
const ORBIT_BURN_INTERVAL: float = 0.15
const ORBIT_HIT_PADDING: float = 48.0

var _orbs: Array[Polygon2D] = []
var _orbit_angle: float = 0.0
var _orbit_life: float = ORBIT_DURATION
var _burn_timer: float = 0.0
var _orbit_active: bool = false

static func spawn(parent: Node, kind: Kind, player: Node2D, target: Node2D) -> void:
	match kind:
		Kind.FIRE_THUNDER:
			_spawn_fire_thunder(parent, player, target)
		Kind.THUNDER_WIND:
			_spawn_thunder_wind(parent, player)
		Kind.FIRE_WIND:
			_spawn_fire_wind(parent, player)

# ---------------------------------------------------------------------------
# 天雷地火陣（FIRE + THUNDER）：半徑 320 法陣，15 範圍傷 + 清彈
# ---------------------------------------------------------------------------
static func _spawn_fire_thunder(parent: Node, player: Node2D, target: Node2D) -> void:
	var center: Vector2 = player.global_position
	if target != null and is_instance_valid(target):
		center = target.global_position

	var seal: ResonanceSeal = ResonanceSeal.new()
	seal.position = center
	parent.add_child(seal)
	seal._build_rings()

	for node: Node in seal.get_tree().get_nodes_in_group("enemies"):
		var enemy: Node2D = node as Node2D
		if enemy == null or not is_instance_valid(enemy):
			continue
		if enemy.global_position.distance_to(center) <= FIRE_THUNDER_RADIUS:
			if enemy.has_method("take_damage"):
				enemy.call("take_damage", FIRE_THUNDER_DAMAGE, (enemy.global_position - center).normalized(), 240.0)

	for node: Node in seal.get_tree().get_nodes_in_group("enemy_bullets"):
		var bullet: Node2D = node as Node2D
		if bullet == null or not is_instance_valid(bullet):
			continue
		if bullet.global_position.distance_to(center) <= FIRE_THUNDER_RADIUS:
			bullet.queue_free()

	var tween: Tween = seal.create_tween()
	tween.set_parallel(true)
	tween.tween_property(seal, "rotation", TAU * 1.5, 0.45)
	tween.tween_property(seal, "modulate:a", 0.0, 0.45)
	tween.set_parallel(false)
	tween.tween_callback(seal.queue_free)

# ---------------------------------------------------------------------------
# 九霄連鎖閃電（THUNDER + WIND）：最多 4 跳，每跳 8 傷
# ---------------------------------------------------------------------------
static func _spawn_thunder_wind(parent: Node, player: Node2D) -> void:
	var seal: ResonanceSeal = ResonanceSeal.new()
	parent.add_child(seal)

	var current: Vector2 = player.global_position
	var hit_set: Array[Node] = []

	for jump: int in range(CHAIN_MAX_JUMPS):
		var next_target: Node2D = null
		var best_dist: float = CHAIN_RANGE
		for node: Node in seal.get_tree().get_nodes_in_group("enemies"):
			var enemy: Node2D = node as Node2D
			if enemy == null or not is_instance_valid(enemy) or hit_set.has(enemy):
				continue
			var dist: float = current.distance_to(enemy.global_position)
			if dist < best_dist:
				best_dist = dist
				next_target = enemy
		if next_target == null:
			break
		hit_set.append(next_target)
		var end_point: Vector2 = next_target.global_position
		seal._add_lightning(current, end_point)
		if next_target.has_method("take_damage"):
			next_target.call("take_damage", CHAIN_DAMAGE, (end_point - current).normalized(), 160.0)
		current = end_point

	var tween: Tween = seal.create_tween()
	tween.tween_property(seal, "modulate:a", 0.0, 0.3)
	tween.tween_callback(seal.queue_free)

# ---------------------------------------------------------------------------
# 三昧焚風護環（FIRE + WIND）：3 顆旋轉火球，持續 4 秒
# ---------------------------------------------------------------------------
static func _spawn_fire_wind(parent: Node, player: Node2D) -> void:
	var seal: ResonanceSeal = ResonanceSeal.new()
	parent.add_child(seal)
	seal._build_orbs()
	seal._orbit_active = true

func _build_orbs() -> void:
	for i: int in range(ORBIT_COUNT):
		var orb: Polygon2D = Polygon2D.new()
		orb.polygon = _circle_polygon(18.0, 8)
		orb.color = Color("#FF7A2F")
		add_child(orb)
		_orbs.append(orb)
		var halo: Line2D = Line2D.new()
		halo.points = _circle_points(28.0, 10)
		halo.width = 4.0
		halo.default_color = Color("#FFE600")
		orb.add_child(halo)

func _process(delta: float) -> void:
	if not _orbit_active:
		return
	_orbit_angle += delta * 5.0
	_orbit_life -= delta
	_burn_timer += delta

	for i: int in range(_orbs.size()):
		var a: float = _orbit_angle + TAU * float(i) / float(_orbs.size())
		_orbs[i].position = Vector2(cos(a), sin(a)) * ORBIT_RADIUS

	if _burn_timer >= ORBIT_BURN_INTERVAL:
		_burn_timer = 0.0
		_burn_nearby()

	if _orbit_life <= 0.0:
		_orbit_active = false
		var tween: Tween = create_tween()
		tween.tween_property(self, "modulate:a", 0.0, 0.2)
		tween.tween_callback(queue_free)

func _burn_nearby() -> void:
	var center: Vector2 = global_position
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var enemy: Node2D = node as Node2D
		if enemy == null or not is_instance_valid(enemy):
			continue
		if enemy.global_position.distance_to(center) <= ORBIT_RADIUS + ORBIT_HIT_PADDING:
			if enemy.has_method("take_damage"):
				enemy.call("take_damage", ORBIT_BURN_DAMAGE, (enemy.global_position - center).normalized(), 80.0)

	for node: Node in get_tree().get_nodes_in_group("enemy_bullets"):
		var bullet: Node2D = node as Node2D
		if bullet == null or not is_instance_valid(bullet):
			continue
		if bullet.global_position.distance_to(center) <= ORBIT_RADIUS + ORBIT_HIT_PADDING:
			bullet.queue_free()

# ---------------------------------------------------------------------------
# 視覺工具
# ---------------------------------------------------------------------------
func _build_rings() -> void:
	_add_ring(FIRE_THUNDER_RADIUS, 8.0, Color("#FFE600"))
	_add_ring(FIRE_THUNDER_RADIUS * 0.78, 6.0, Color("#B44BFF"))
	_add_ring(FIRE_THUNDER_RADIUS * 0.55, 4.0, Color("#FFE600"))

	for i: int in range(8):
		var a: float = TAU * float(i) / 8.0
		var spoke: Line2D = Line2D.new()
		spoke.points = PackedVector2Array([
			Vector2(cos(a), sin(a)) * FIRE_THUNDER_RADIUS * 0.55,
			Vector2(cos(a), sin(a)) * FIRE_THUNDER_RADIUS,
		])
		spoke.width = 4.0
		spoke.default_color = Color(0.71, 0.29, 1.0, 0.55)
		add_child(spoke)

func _add_ring(radius: float, width: float, color: Color) -> void:
	var line: Line2D = Line2D.new()
	line.points = _circle_points(radius, 36)
	line.width = width
	line.default_color = color
	add_child(line)

func _add_lightning(from: Vector2, to: Vector2) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	var steps: int = 7
	var perp: Vector2 = (to - from).normalized().orthogonal()
	for i: int in range(steps + 1):
		var t: float = float(i) / float(steps)
		var point: Vector2 = from.lerp(to, t)
		if i > 0 and i < steps:
			point += perp * randf_range(-20.0, 20.0)
		points.append(point)

	var line: Line2D = Line2D.new()
	line.points = points
	line.width = 8.0
	line.default_color = Color("#8BF7D0")
	add_child(line)

	var faint: Line2D = Line2D.new()
	faint.points = points
	faint.width = 20.0
	faint.default_color = Color(0.55, 0.97, 0.82, 0.25)
	add_child(faint)

func _circle_points(radius: float, segments: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(segments + 1):
		var a: float = TAU * float(i) / float(segments)
		points.append(Vector2(cos(a), sin(a)) * radius)
	return points

func _circle_polygon(radius: float, segments: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(segments):
		var a: float = TAU * float(i) / float(segments)
		points.append(Vector2(cos(a), sin(a)) * radius)
	return points
