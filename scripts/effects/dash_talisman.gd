class_name DashTalisman
extends Node2D
## 賽博縮地術起點留下的「爆破符咒」（Phase 5）。
## 0.6 秒引信：發光黃色符咒閃爍升溫並顯示爆炸半徑預警環；
## 引爆時對半徑內所有敵人造成傷害、清除半徑內敵彈，並放出擴散衝擊環。

const FUSE_TIME: float = 0.6
const BLAST_RADIUS: float = 150.0
const BLAST_DAMAGE: int = 12
const BLAST_KNOCKBACK: float = 240.0

const COLOR_PAPER: Color = Color("#FFE066")
const COLOR_SEAL: Color = Color("#FF0033")
const COLOR_WARN: Color = Color("#FF5500")
const COLOR_RING: Color = Color(1.0, 0.9, 0.3, 0.45)

var _fuse_left: float = FUSE_TIME
var _paper: Polygon2D
var _seal: Polygon2D
var _warning_ring: Line2D

static func spawn(parent: Node, at: Vector2) -> void:
	if parent == null:
		return
	var talisman: DashTalisman = DashTalisman.new()
	talisman.position = at
	parent.add_child(talisman)

func _ready() -> void:
	_build()

func _build() -> void:
	# 爆炸半徑預警環（虛實線交替，快速脈動）。
	_warning_ring = Line2D.new()
	_warning_ring.points = _circle_points(BLAST_RADIUS, 40)
	_warning_ring.width = 4.0
	_warning_ring.default_color = COLOR_RING
	add_child(_warning_ring)

	var halo: Polygon2D = Polygon2D.new()
	halo.polygon = _circle_points(40.0, 20)
	halo.color = Color(COLOR_WARN.r, COLOR_WARN.g, COLOR_WARN.b, 0.22)
	add_child(halo)

	# 符紙本體。
	_paper = Polygon2D.new()
	_paper.polygon = PackedVector2Array([
		Vector2(-18.0, -27.0),
		Vector2(18.0, -27.0),
		Vector2(18.0, 27.0),
		Vector2(-18.0, 27.0),
	])
	_paper.color = COLOR_PAPER
	add_child(_paper)

	var frame: Line2D = Line2D.new()
	frame.points = PackedVector2Array([
		Vector2(-18.0, -27.0),
		Vector2(18.0, -27.0),
		Vector2(18.0, 27.0),
		Vector2(-18.0, 27.0),
		Vector2(-18.0, -27.0),
	])
	frame.width = 3.0
	frame.default_color = COLOR_SEAL
	add_child(frame)

	_seal = Polygon2D.new()
	_seal.polygon = PackedVector2Array([
		Vector2(-8.0, -8.0),
		Vector2(8.0, -8.0),
		Vector2(8.0, 8.0),
		Vector2(-8.0, 8.0),
	])
	_seal.color = COLOR_SEAL
	add_child(_seal)

	for i: int in range(3):
		var rune: Line2D = Line2D.new()
		var y: float = -18.0 + float(i) * 6.0
		rune.points = PackedVector2Array([Vector2(-12.0, y), Vector2(12.0, y)])
		rune.width = 2.0
		rune.default_color = Color(COLOR_SEAL.r, COLOR_SEAL.g, COLOR_SEAL.b, 0.7)
		add_child(rune)

func _process(delta: float) -> void:
	_fuse_left -= delta
	var burned: float = 1.0 - clampf(_fuse_left / FUSE_TIME, 0.0, 1.0)

	# 引信升溫：紙面轉橘、抖動加劇、預警環收縮。
	if _paper != null:
		_paper.color = COLOR_PAPER.lerp(COLOR_WARN, burned)
	if _seal != null:
		_seal.color = COLOR_SEAL.lerp(Color.WHITE, burned * 0.6)
	rotation = sin(_fuse_left * 46.0) * 0.1 * burned
	if _warning_ring != null:
		_warning_ring.modulate.a = 0.25 + 0.75 * burned
		_warning_ring.scale = Vector2.ONE * (1.2 - 0.2 * burned)

	if _fuse_left <= 0.0:
		_explode()

func _explode() -> void:
	set_process(false)
	var tree: SceneTree = get_tree()
	var center: Vector2 = global_position

	for node: Node in tree.get_nodes_in_group("enemies"):
		var enemy: Node2D = node as Node2D
		if enemy == null or not is_instance_valid(enemy):
			continue
		var offset: Vector2 = enemy.global_position - center
		if offset.length() > BLAST_RADIUS:
			continue
		if enemy.has_method("take_damage"):
			enemy.call("take_damage", BLAST_DAMAGE, offset.normalized(), BLAST_KNOCKBACK)

	for node: Node in tree.get_nodes_in_group("enemy_bullets"):
		var bullet: Node2D = node as Node2D
		if bullet == null or not is_instance_valid(bullet):
			continue
		if bullet.global_position.distance_to(center) <= BLAST_RADIUS:
			bullet.queue_free()

	EventBus.screen_shake_requested.emit(20.0)
	_spawn_blast_visual()
	queue_free()

func _spawn_blast_visual() -> void:
	var parent: Node = get_parent()
	if parent == null:
		return
	var ring: Line2D = Line2D.new()
	ring.points = _circle_points(BLAST_RADIUS * 0.25, 40)
	ring.width = 16.0
	ring.default_color = Color(1.0, 0.42, 0.1, 0.95)
	ring.z_index = 160
	parent.add_child(ring)
	ring.global_position = global_position

	var core: Polygon2D = Polygon2D.new()
	core.polygon = _circle_points(BLAST_RADIUS * 0.25, 24)
	core.color = Color(1.0, 0.85, 0.4, 0.5)
	ring.add_child(core)

	var tween: Tween = ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2.ONE * 4.0, 0.35)
	tween.tween_property(ring, "modulate:a", 0.0, 0.35)
	tween.set_parallel(false)
	tween.tween_callback(ring.queue_free)

func _circle_points(radius: float, segments: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(segments + 1):
		var a: float = TAU * float(i) / float(segments)
		points.append(Vector2(cos(a), sin(a)) * radius)
	return points
