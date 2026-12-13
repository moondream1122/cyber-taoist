class_name CoinPickup
extends PickupBase
## 賽博銅錢（金幣）— Phase 3。
## 金色圓環 + 中央方孔（仿古銅錢造型），拾取後累加玩家的賽博銅錢。
## 金額由敵人掉落時以 configure_amount() 指定（預設 1）。
## 尺寸以原生 1080p 邏輯像素為單位（原 480x270 值 ×4）。

const COLOR_COIN: Color = Color("#FFE600")
const COLOR_HOLE: Color = Color("#0D0B14")
const COLOR_RIM: Color = Color("#FFF3A0")

var amount: int = 1

## 必須在 add_child() 之前呼叫（敵人掉落時指定金額）。
func configure_amount(p_value: int) -> void:
	amount = maxi(p_value, 1)

var _art_sprite: Node2D = null
var _art_tried: bool = false

func _build_look() -> void:
	_add_ring(24.0, COLOR_RIM, 4.0, 18)
	_add_polygon(_octagon(20.0), COLOR_COIN)
	_add_polygon(PackedVector2Array([
		Vector2(-6.4, -6.4), Vector2(6.4, -6.4), Vector2(6.4, 6.4), Vector2(-6.4, 6.4),
	]), COLOR_HOLE)

func _octagon(radius: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(8):
		var a: float = TAU * float(i) / 8.0 + PI / 8.0
		points.append(Vector2(cos(a), sin(a)) * radius)
	return points

func _ready() -> void:
	super._ready()
	call_deferred("_attach_art")

func _apply_effect(target: Node2D) -> void:
	if target.has_method("add_currency"):
		target.call("add_currency", amount)
	AudioManager.play_sfx("coin", randf_range(0.95, 1.1), -4.0)
	EventBus.pickup_collected.emit("coin", amount)


## Phase 7.2：掉落物精靈（多幀循環；有圖時隱藏幾何色塊）。
func _attach_art() -> void:
	if _art_tried:
		return
	_art_tried = true
	_art_sprite = ArtLibrary.load_sprite("pickups/coin", Vector2i(16, 16), 4, 0, 2.0)
	if _art_sprite == null:
		return
	add_child(_art_sprite)
	_art_sprite.play("idle")
	for child: Node in get_children():
		if child is Polygon2D or child is Line2D:
			(child as CanvasItem).visible = false
