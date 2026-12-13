class_name OverloadBarrel
extends StaticBody2D
## 過載電池桶（爆炸機關）— Phase 5.2。
##
## 契約（AGENTS.md §3）：
##   - 本體：`Layer 1 (World)`、`mask = 0` → 阻擋角色移動。
##   - 子節點 `Area2D`：`mask = 8 | 16`（Layer 4 玩家子彈 ＋ Layer 5 敵彈）→ 偵測雙方子彈引爆。
##   兩種引爆路徑都實作：`area_entered`（Area2D 子彈）與 `take_damage()`（實體子彈直接命中），
##   以 `_exploded` 旗標保證只爆一次。
##
## 爆炸：震屏、清除半徑 `180 px` 內所有 EnemyBullet、對敵人造成高傷、對玩家造成低傷。

signal exploded

const BODY_RADIUS: float = 40.0
const BLAST_RADIUS: float = 180.0
const ENEMY_DAMAGE: int = 30
const PLAYER_DAMAGE: int = 2
const BULLET_CLEAR_RADIUS: float = 180.0

const COLOR_BODY: Color = Color("#FF5500")
const COLOR_WARN: Color = Color("#FFE600")
const COLOR_EDGE: Color = Color("#FF9A3C")

var blast_radius_scale: float = 1.0
var _exploded: bool = false
var _pulse: float = 0.0
var _core: Polygon2D
var _halo: Line2D
var _detector: Area2D

var _art_sprite: Sprite2D = null
var _art_tried: bool = false

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("explosives")
	_build_shape()
	_build_visual()
	_attach_art()
	_build_detector()

func _process(delta: float) -> void:
	_pulse += delta
	var blink: float = 0.5 + 0.5 * sin(_pulse * 4.0)
	if _core != null:
		_core.color = COLOR_WARN.lerp(COLOR_BODY, blink)
	if _halo != null:
		_halo.modulate.a = 0.35 + 0.45 * blink

# ---------------------------------------------------------------------------
# 建構
# ---------------------------------------------------------------------------
func _build_shape() -> void:
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = BODY_RADIUS
	shape.shape = circle
	add_child(shape)

func _build_visual() -> void:
	# 八角桶身。
	var body: Polygon2D = Polygon2D.new()
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(8):
		var a: float = TAU * float(i) / 8.0 + PI / 8.0
		points.append(Vector2(cos(a), sin(a)) * BODY_RADIUS)
	body.polygon = points
	body.color = COLOR_BODY
	add_child(body)

	var inner: Polygon2D = Polygon2D.new()
	var inner_points: PackedVector2Array = PackedVector2Array()
	for i: int in range(8):
		var a: float = TAU * float(i) / 8.0 + PI / 8.0
		inner_points.append(Vector2(cos(a), sin(a)) * (BODY_RADIUS - 10.0))
	inner.polygon = inner_points
	inner.color = Color(0.22, 0.07, 0.02, 1.0)
	add_child(inner)

	_core = Polygon2D.new()
	_core.polygon = PackedVector2Array([
		Vector2(0.0, -14.0),
		Vector2(14.0, -6.0),
		Vector2(10.0, 12.0),
		Vector2(-10.0, 12.0),
		Vector2(-14.0, -6.0),
	])
	_core.color = COLOR_WARN
	add_child(_core)

	var frame: Line2D = Line2D.new()
	var closed: PackedVector2Array = points.duplicate()
	closed.append(points[0])
	frame.points = closed
	frame.width = 5.0
	frame.default_color = COLOR_EDGE
	add_child(frame)

	# 危險預警光環（脈動）。
	_halo = Line2D.new()
	_halo.points = PackedVector2Array()
	for i: int in range(25):
		var a: float = TAU * float(i) / 24.0
		_halo.points.append(Vector2(cos(a), sin(a)) * (BODY_RADIUS + 12.0))
	_halo.width = 4.0
	_halo.default_color = Color(1.0, 0.33, 0.0, 0.6)
	add_child(_halo)

func _build_detector() -> void:
	_detector = Area2D.new()
	_detector.name = "BulletDetector"
	_detector.collision_layer = 0
	# Layer 4（PlayerBullet = 8）＋ Layer 5（EnemyBullet = 16）
	_detector.collision_mask = 8 | 16
	_detector.monitoring = true
	_detector.monitorable = false
	add_child(_detector)

	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = BODY_RADIUS + 8.0
	shape.shape = circle
	_detector.add_child(shape)
	_detector.area_entered.connect(_on_area_entered)

# ---------------------------------------------------------------------------
# 引爆
# ---------------------------------------------------------------------------
func _on_area_entered(_area: Area2D) -> void:
	_explode()

## 實體子彈直接命中時也會走這條路徑（Bullet／EnemyBullet 會呼叫 take_damage）。
func take_damage(_amount: int, _knockback_dir: Vector2 = Vector2.ZERO, _force: float = 0.0) -> void:
	_explode()

func _explode() -> void:
	if _exploded:
		return
	_exploded = true
	set_process(false)

	var tree: SceneTree = get_tree()
	var center: Vector2 = global_position
	var player: Node2D = tree.get_first_node_in_group("player") as Node2D
	var radius_scale: float = blast_radius_scale
	if player != null and bool(player.get("li_fire_active")):
		radius_scale = maxf(radius_scale, 1.45)
	var blast_r: float = BLAST_RADIUS * radius_scale
	var clear_r: float = BULLET_CLEAR_RADIUS * radius_scale

	for node: Node in tree.get_nodes_in_group("enemy_bullets"):
		var bullet: Node2D = node as Node2D
		if bullet == null or not is_instance_valid(bullet):
			continue
		if bullet.global_position.distance_to(center) <= clear_r:
			bullet.queue_free()

	for node: Node in tree.get_nodes_in_group("enemies"):
		var enemy: Node2D = node as Node2D
		if enemy == null or not is_instance_valid(enemy):
			continue
		var offset: Vector2 = enemy.global_position - center
		if offset.length() > blast_r:
			continue
		if enemy.has_method("take_damage"):
			enemy.call("take_damage", ENEMY_DAMAGE, offset.normalized(), 400.0)

	if player != null and player.global_position.distance_to(center) <= blast_r:
		if player.has_method("take_damage"):
			player.call("take_damage", PLAYER_DAMAGE)

	EventBus.screen_shake_requested.emit(22.0)
	AudioManager.play_sfx("explosion", 1.0, 2.0)
	exploded.emit()
	_spawn_blast(radius_scale)
	queue_free()

func _spawn_blast(radius_scale: float = 1.0) -> void:
	var parent: Node = get_parent()
	if parent == null:
		return
	var ring: Line2D = Line2D.new()
	ring.points = PackedVector2Array()
	for i: int in range(33):
		var a: float = TAU * float(i) / 32.0
		ring.points.append(Vector2(cos(a), sin(a)) * BLAST_RADIUS * 0.35)
	ring.width = 18.0
	ring.default_color = Color(1.0, 0.42, 0.1, 0.95)
	ring.z_index = 160
	parent.add_child(ring)
	ring.global_position = global_position

	var core: Polygon2D = Polygon2D.new()
	var core_points: PackedVector2Array = PackedVector2Array()
	for i: int in range(16):
		var a: float = TAU * float(i) / 16.0
		core_points.append(Vector2(cos(a), sin(a)) * BLAST_RADIUS * 0.3)
	core.polygon = core_points
	core.color = Color(1.0, 0.85, 0.35, 0.55)
	ring.add_child(core)

	var tween: Tween = ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2.ONE * 3.2 * radius_scale, 0.4)
	tween.tween_property(ring, "modulate:a", 0.0, 0.4)
	tween.set_parallel(false)
	tween.tween_callback(ring.queue_free)

## Phase 7.2：場景物件精靈（有圖時隱藏幾何，缺圖維持降級）。
func _attach_art() -> void:
	if _art_tried:
		return
	_art_tried = true
	_art_sprite = ArtLibrary.attach_sprite(self, "props/overload_barrel", 2, Vector2i(32, 32), 2.0, Vector2(0.0, -6.0))
	if _art_sprite == null:
		return
	for child: Node in get_children():
		if child is Polygon2D or child is Line2D:
			(child as CanvasItem).visible = false
