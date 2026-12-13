class_name MeleeSwing
extends Node2D
## 近戰刀光／扇風（高壓雷擊桃木劍、青冥風雷摺扇）。
## 以扇形判定命中 "enemies"；桃木劍摧毀範圍內 Layer 5 敵彈，摺扇則把敵彈反彈為 Layer 4 友彈。
## 視覺全部由 Polygon2D / Line2D 生成。距離以原生 1080p 邏輯像素為單位。

const FADE_TIME: float = 0.2
const ARC_SEGMENTS: int = 14

var range_px: float = 136.0
var arc_degrees: float = 110.0
var damage: int = 10
var tint: Color = Color("#C77DFF")
var destroy_bullets: bool = false
var reflect_bullets: bool = false
var knockback_force: float = 360.0
## Phase 8：反彈敵彈的傷害倍率（「太極逆轉」時 > 1.2）。
var reflect_damage_mult: float = 1.0
## Phase 8：持有者玩家（近戰反彈／斬彈時回饋擦彈充能）。
var owner_player: Node = null

func _ready() -> void:
	_build_arc()
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, FADE_TIME)
	tween.tween_callback(queue_free)

## 由玩家在設定 global_position / global_rotation 之後呼叫，確保扇形判定位置正確。
func begin() -> void:
	_apply_hits()

# ---------------------------------------------------------------------------
# 判定
# ---------------------------------------------------------------------------
func _apply_hits() -> void:
	var facing: float = global_rotation
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var enemy: Node2D = node as Node2D
		if enemy == null or not is_instance_valid(enemy):
			continue
		var to_enemy: Vector2 = enemy.global_position - global_position
		if to_enemy.length() > range_px + 32.0:
			continue
		var diff_deg: float = absf(rad_to_deg(angle_difference(facing, to_enemy.angle())))
		if diff_deg > arc_degrees * 0.5:
			continue
		if enemy.has_method("take_damage"):
			enemy.call("take_damage", damage, to_enemy.normalized(), knockback_force)

	var reflected_count: int = 0
	var destroyed_count: int = 0
	for node: Node in get_tree().get_nodes_in_group("enemy_bullets"):
		var bullet: Node2D = node as Node2D
		if bullet == null or not is_instance_valid(bullet):
			continue
		var to_bullet: Vector2 = bullet.global_position - global_position
		if to_bullet.length() > range_px + 48.0:
			continue
		if reflect_bullets and bullet.has_method("reflect"):
			var reflect_dir: Vector2 = to_bullet.normalized() if to_bullet.length() > 0.01 else Vector2.RIGHT.rotated(facing)
			bullet.call("reflect", reflect_dir, reflect_damage_mult)
			reflected_count += 1
		elif destroy_bullets:
			bullet.queue_free()
			destroyed_count += 1

	if owner_player != null and is_instance_valid(owner_player) and owner_player.has_method("add_graze_charge"):
		var gain: float = float(reflected_count) * 0.30 + float(destroyed_count) * 0.15
		if gain > 0.0:
			owner_player.call("add_graze_charge", gain)

# ---------------------------------------------------------------------------
# 視覺
# ---------------------------------------------------------------------------
func _build_arc() -> void:
	var poly: Polygon2D = Polygon2D.new()
	poly.polygon = _arc_polygon()
	poly.color = tint
	poly.modulate.a = 0.5
	add_child(poly)

	var rim: Line2D = Line2D.new()
	var half: float = deg_to_rad(arc_degrees) * 0.5
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(ARC_SEGMENTS + 1):
		var a: float = -half + (2.0 * half) * float(i) / float(ARC_SEGMENTS)
		points.append(Vector2(cos(a), sin(a)) * range_px)
	rim.points = points
	rim.width = 6.0
	rim.default_color = tint.lightened(0.5)
	add_child(rim)

func _arc_polygon() -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	var half: float = deg_to_rad(arc_degrees) * 0.5
	var inner: float = range_px * 0.3
	for i: int in range(ARC_SEGMENTS + 1):
		var a: float = -half + (2.0 * half) * float(i) / float(ARC_SEGMENTS)
		points.append(Vector2(cos(a), sin(a)) * range_px)
	for i: int in range(ARC_SEGMENTS + 1):
		var a: float = half - (2.0 * half) * float(i) / float(ARC_SEGMENTS)
		points.append(Vector2(cos(a), sin(a)) * inner)
	return points
