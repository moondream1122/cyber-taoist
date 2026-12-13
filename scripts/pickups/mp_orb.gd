class_name MpOrb
extends PickupBase
## 數據靈珠（回復靈力）— Phase 3。
## 青藍色發光球體：外圈光環 + 內部菱形核心 + 4 顆環繞小點。拾取回復 12 點靈力。
## 尺寸以原生 1080p 邏輯像素為單位（原 480x270 值 ×4）。

const MP_RESTORE: int = 12
const COLOR_CORE: Color = Color("#3CE8B8")
const COLOR_RIM: Color = Color("#8BF7D0")
const COLOR_HALO: Color = Color(0.24, 0.91, 0.72, 0.55)

var _art_sprite: Node2D = null
var _art_tried: bool = false

func _build_look() -> void:
	_add_ring(28.0, COLOR_HALO, 4.0, 14)

	_add_polygon(PackedVector2Array([
		Vector2(0.0, -18.0),
		Vector2(14.4, 0.0),
		Vector2(0.0, 18.0),
		Vector2(-14.4, 0.0),
	]), COLOR_CORE)

	_add_ring(12.0, COLOR_RIM, 4.0, 10)

	for i: int in range(4):
		var a: float = TAU * float(i) / 4.0
		var dot: Polygon2D = _add_polygon(PackedVector2Array([
			Vector2(-3.2, -3.2), Vector2(3.2, -3.2), Vector2(3.2, 3.2), Vector2(-3.2, 3.2),
		]), COLOR_RIM)
		dot.position = Vector2(cos(a), sin(a)) * 22.4

func _ready() -> void:
	super._ready()
	call_deferred("_attach_art")

func _apply_effect(target: Node2D) -> void:
	if target.has_method("add_mp"):
		target.call("add_mp", MP_RESTORE)
	AudioManager.play_sfx("orb", 1.0, -4.0)
	EventBus.pickup_collected.emit("mp_orb", MP_RESTORE)


## Phase 7.2：掉落物精靈（多幀循環；有圖時隱藏幾何色塊）。
func _attach_art() -> void:
	if _art_tried:
		return
	_art_tried = true
	_art_sprite = ArtLibrary.load_sprite("pickups/mp_orb", Vector2i(16, 16), 2, 0, 2.0)
	if _art_sprite == null:
		return
	add_child(_art_sprite)
	_art_sprite.play("idle")
	for child: Node in get_children():
		if child is Polygon2D or child is Line2D:
			(child as CanvasItem).visible = false
