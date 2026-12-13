class_name DashAfterimage
extends Node2D
## 賽博縮地術的殘影（Phase 5）。半透明青色道士剪影，0.3 秒內淡出並略微內縮。
## 純 Polygon2D 程式生成，尺寸對齊原生 1080p 的玩家外觀。

const LIFETIME: float = 0.3
const COLOR_BODY: Color = Color(0.0, 0.94, 1.0, 0.55)
const COLOR_HAT: Color = Color(1.0, 0.9, 0.0, 0.5)
const COLOR_EDGE: Color = Color(0.55, 0.98, 1.0, 0.75)

static func spawn(parent: Node, at: Vector2) -> void:
	if parent == null:
		return
	var afterimage: DashAfterimage = DashAfterimage.new()
	afterimage.position = at
	parent.add_child(afterimage)

func _ready() -> void:
	_build()
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "modulate:a", 0.0, LIFETIME)
	tween.tween_property(self, "scale", Vector2(0.82, 0.82), LIFETIME)
	tween.set_parallel(false)
	tween.tween_callback(queue_free)

func _build() -> void:
	var hat: Polygon2D = Polygon2D.new()
	hat.polygon = PackedVector2Array([
		Vector2(-36.0, -20.0),
		Vector2(36.0, -20.0),
		Vector2(0.0, -60.0),
	])
	hat.color = COLOR_HAT
	add_child(hat)

	var torso: Polygon2D = Polygon2D.new()
	torso.polygon = PackedVector2Array([
		Vector2(-16.0, -24.0),
		Vector2(16.0, -24.0),
		Vector2(16.0, 28.0),
		Vector2(-16.0, 28.0),
	])
	torso.color = COLOR_BODY
	add_child(torso)

	var outline: Line2D = Line2D.new()
	outline.points = PackedVector2Array([
		Vector2(-16.0, -24.0),
		Vector2(16.0, -24.0),
		Vector2(16.0, 28.0),
		Vector2(-16.0, 28.0),
		Vector2(-16.0, -24.0),
	])
	outline.width = 4.0
	outline.default_color = COLOR_EDGE
	add_child(outline)
