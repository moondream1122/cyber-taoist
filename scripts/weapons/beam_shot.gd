class_name BeamShot
extends Node2D
## 八卦算力浮游砲的貫穿雷射。
## 以 PhysicsDirectSpaceState2D.intersect_ray 連續查詢，逐層穿透敵人直到撞牆為止。

const MAX_PIERCE: int = 8
const FADE_TIME: float = 0.16
const BEAM_WIDTH: float = 10.0

var beam_color: Color = Color("#FFE600")

## outer 由玩家在 add_child() 之後呼叫；origin / direction 為世界座標與方向。
func fire(origin: Vector2, direction: Vector2, max_distance: float, damage: int, knockback: float) -> void:
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var furthest: Vector2 = origin + direction * max_distance
	var line_end: Vector2 = furthest
	var exclude: Array[RID] = []

	for i: int in range(MAX_PIERCE):
		# 每次都從 origin 射到最遠點，只靠 exclude 排除已命中目標，才能真正貫穿多個敵人。
		var params: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(origin, furthest, 1 | 4, exclude)
		var hit: Dictionary = space.intersect_ray(params)
		if hit.is_empty():
			break
		var collider: Object = hit.get("collider")
		var hit_point: Vector2 = hit.get("position", furthest)
		var rid: RID = hit.get("rid", RID())
		if collider is Node:
			var node: Node = collider as Node
			if node.has_method("take_damage"):
				node.call("take_damage", damage, direction, knockback)
				exclude.append(rid)
				continue
		# 撞到牆（Layer 1）或其他不可受傷物件：光束到此為止。
		line_end = hit_point
		break

	_draw_beam(origin, line_end)
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, FADE_TIME)
	tween.tween_callback(queue_free)

func _draw_beam(from: Vector2, to: Vector2) -> void:
	var core: Line2D = Line2D.new()
	core.points = PackedVector2Array([from, to])
	core.width = BEAM_WIDTH
	core.default_color = beam_color
	add_child(core)

	var halo: Line2D = Line2D.new()
	halo.points = PackedVector2Array([from, to])
	halo.width = BEAM_WIDTH * 3.0
	halo.default_color = Color(beam_color.r, beam_color.g, beam_color.b, 0.28)
	add_child(halo)
