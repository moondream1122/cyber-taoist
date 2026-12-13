class_name ShieldWave
extends Node2D
## 破盾清屏衝擊波（Phase 4 天賦「破盾・清屏衝擊波」）。
## 護體被打穿的瞬間釋放：清除半徑內敵彈、對敵人造成範圍傷害，並以擴散霓虹環呈現。

const RADIUS: float = 336.0
const DAMAGE: int = 12
const KNOCKBACK: float = 480.0
const DURATION: float = 0.45
const COLOR_CORE: Color = Color("#00F0FF")
const COLOR_RIM: Color = Color("#8BF7D0")

static func spawn(parent: Node, center: Vector2) -> void:
	if parent == null:
		return
	var wave: ShieldWave = ShieldWave.new()
	wave.position = center
	parent.add_child(wave)
	wave._apply_effect()
	wave._play()

func _apply_effect() -> void:
	var tree: SceneTree = get_tree()
	for node: Node in tree.get_nodes_in_group("enemy_bullets"):
		var bullet: Node2D = node as Node2D
		if bullet == null or not is_instance_valid(bullet):
			continue
		if bullet.global_position.distance_to(global_position) <= RADIUS:
			bullet.queue_free()

	for node: Node in tree.get_nodes_in_group("enemies"):
		var enemy: Node2D = node as Node2D
		if enemy == null or not is_instance_valid(enemy):
			continue
		var offset: Vector2 = enemy.global_position - global_position
		if offset.length() > RADIUS:
			continue
		if enemy.has_method("take_damage"):
			enemy.call("take_damage", DAMAGE, offset.normalized(), KNOCKBACK)

func _play() -> void:
	var ring: Line2D = Line2D.new()
	ring.points = _circle_points(RADIUS * 0.3, 32)
	ring.width = 12.0
	ring.default_color = COLOR_CORE
	add_child(ring)

	var rim: Line2D = Line2D.new()
	rim.points = _circle_points(RADIUS * 0.3, 32)
	rim.width = 32.0
	rim.default_color = Color(COLOR_RIM.r, COLOR_RIM.g, COLOR_RIM.b, 0.25)
	add_child(rim)

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2.ONE * 3.4, DURATION)
	tween.tween_property(rim, "scale", Vector2.ONE * 3.4, DURATION)
	tween.tween_property(self, "modulate:a", 0.0, DURATION)
	tween.set_parallel(false)
	tween.tween_callback(queue_free)

func _circle_points(radius: float, segments: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(segments + 1):
		var a: float = TAU * float(i) / float(segments)
		points.append(Vector2(cos(a), sin(a)) * radius)
	return points
