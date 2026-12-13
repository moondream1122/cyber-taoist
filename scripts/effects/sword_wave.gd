class_name SwordWave
extends Node2D
## 雷法劍修・紫霄 的主動技「萬劍歸宗・電磁斬」環形劍氣（Phase 7.1）。
##
## 效果：半徑 `240 px` 內——
##   - 瞬間劈碎所有敵方子彈（`enemy_bullets` 群組）。
##   - 對敵人造成 18 點斬擊傷害並定身 1 秒（`EnemyBase.stun()`）。
## 視覺：紫青雙環 ＋ 放射狀劍氣刻線，擴散後淡出。

const RADIUS: float = 240.0
const DAMAGE: int = 18
const STUN_TIME: float = 1.0
const KNOCKBACK: float = 300.0
const DURATION: float = 0.38
const BLADE_COUNT: int = 12

const COLOR_A: Color = Color("#9D00FF")
const COLOR_B: Color = Color("#00F0FF")

static func spawn(parent: Node, center: Vector2) -> void:
	if parent == null:
		return
	var wave: SwordWave = SwordWave.new()
	wave.position = center
	parent.add_child(wave)
	wave._apply_effect()
	wave._play()

func _apply_effect() -> void:
	var tree: SceneTree = get_tree()
	var center: Vector2 = global_position

	for node: Node in tree.get_nodes_in_group("enemy_bullets"):
		var bullet: Node2D = node as Node2D
		if bullet == null or not is_instance_valid(bullet):
			continue
		if bullet.global_position.distance_to(center) <= RADIUS:
			bullet.queue_free()

	for node: Node in tree.get_nodes_in_group("enemies"):
		var enemy: Node2D = node as Node2D
		if enemy == null or not is_instance_valid(enemy):
			continue
		var offset: Vector2 = enemy.global_position - center
		if offset.length() > RADIUS:
			continue
		if enemy.has_method("take_damage"):
			enemy.call("take_damage", DAMAGE, offset.normalized(), KNOCKBACK)
		if enemy.has_method("stun"):
			enemy.call("stun", STUN_TIME)

	EventBus.screen_shake_requested.emit(16.0)
	AudioManager.play_sfx("reflect", 0.8, 2.0)
	AudioManager.play_sfx("slash", 0.7, 0.0)

func _play() -> void:
	var inner: Line2D = Line2D.new()
	inner.points = _circle_points(RADIUS * 0.45, 32)
	inner.width = 14.0
	inner.default_color = COLOR_A
	add_child(inner)

	var rim: Line2D = Line2D.new()
	rim.points = _circle_points(RADIUS * 0.45, 32)
	rim.width = 26.0
	rim.default_color = Color(COLOR_B.r, COLOR_B.g, COLOR_B.b, 0.35)
	add_child(rim)

	for i: int in range(BLADE_COUNT):
		var angle: float = TAU * float(i) / float(BLADE_COUNT)
		var blade: Line2D = Line2D.new()
		blade.points = PackedVector2Array([
			Vector2(cos(angle), sin(angle)) * RADIUS * 0.35,
			Vector2(cos(angle), sin(angle)) * RADIUS,
		])
		blade.width = 5.0
		blade.default_color = Color(COLOR_B.r, COLOR_B.g, COLOR_B.b, 0.85)
		add_child(blade)

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(inner, "scale", Vector2.ONE * (1.0 / 0.45), DURATION)
	tween.tween_property(rim, "scale", Vector2.ONE * (1.0 / 0.45), DURATION)
	tween.tween_property(self, "modulate:a", 0.0, DURATION)
	tween.set_parallel(false)
	tween.tween_callback(queue_free)

func _circle_points(radius: float, segments: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(segments + 1):
		var a: float = TAU * float(i) / float(segments)
		points.append(Vector2(cos(a), sin(a)) * radius)
	return points
