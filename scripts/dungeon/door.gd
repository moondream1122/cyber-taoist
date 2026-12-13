class_name DungeonDoor
extends StaticBody2D
## 電子柵欄門（Phase 4）— Layer 1（World），與牆壁同層，能同時阻擋玩家、敵人與子彈。
##
## 每條房間連線有一扇門，佔據兩房之間牆上的 2 x 2 格缺口（32 x 32 px）。
##   - 解鎖：碰撞關閉、只留一道微弱門檻光。
##   - 鎖死：碰撞啟用、紅色霓虹柵欄亮起並播一次輕微震屏。

const SIZE: float = 128.0
const BAR_COUNT: int = 5
const COLOR_LOCKED: Color = Color("#FF0055")
const COLOR_OPEN: Color = Color("#00F0FF")

var bars_horizontal: bool = false

var _locked: bool = false
var _shape: CollisionShape2D
var _barrier: Node2D
var _threshold: Line2D = null
var _open_color: Color = COLOR_OPEN

func setup(p_bars_horizontal: bool) -> void:
	bars_horizontal = p_bars_horizontal

## 套用大關主題門檻光色（可於 add_child 前後呼叫）；鎖門警示紅保留高對比。
func apply_theme(open_color: Color) -> void:
	_open_color = open_color
	if _threshold != null and not _locked:
		_threshold.default_color = Color(_open_color.r, _open_color.g, _open_color.b, 0.25)

func _ready() -> void:
	call_deferred("_attach_gate_art")
	collision_layer = 1
	collision_mask = 0
	_shape = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(SIZE, SIZE)
	_shape.shape = rect
	_shape.position = Vector2.ZERO
	add_child(_shape)
	_build_visual()
	_apply_locked(false)

func _build_visual() -> void:
	_barrier = Node2D.new()
	_barrier.name = "Barrier"
	add_child(_barrier)

	# 門檻光（未鎖時仍可見，提示這裡是通道）。
	_threshold = Line2D.new()
	var direction: Vector2 = Vector2(0.0, 1.0) if bars_horizontal else Vector2(1.0, 0.0)
	_threshold.points = PackedVector2Array([
		-direction * SIZE * 0.5,
		direction * SIZE * 0.5,
	])
	_threshold.width = 4.0
	_threshold.default_color = Color(_open_color.r, _open_color.g, _open_color.b, 0.25)
	_barrier.add_child(_threshold)

	var bars: Node2D = Node2D.new()
	bars.name = "Bars"
	_barrier.add_child(bars)

	for i: int in range(BAR_COUNT):
		var t: float = (float(i) + 0.5) / float(BAR_COUNT)
		var offset: float = -SIZE * 0.5 + t * SIZE
		var line: Line2D = Line2D.new()
		if bars_horizontal:
			line.points = PackedVector2Array([Vector2(offset, -SIZE * 0.5), Vector2(offset, SIZE * 0.5)])
		else:
			line.points = PackedVector2Array([Vector2(-SIZE * 0.5, offset), Vector2(SIZE * 0.5, offset)])
		line.width = 8.0
		line.default_color = COLOR_LOCKED
		bars.add_child(line)

	# 門框。
	var frame: Line2D = Line2D.new()
	frame.points = PackedVector2Array([
		Vector2(-SIZE * 0.5, -SIZE * 0.5),
		Vector2(SIZE * 0.5, -SIZE * 0.5),
		Vector2(SIZE * 0.5, SIZE * 0.5),
		Vector2(-SIZE * 0.5, SIZE * 0.5),
		Vector2(-SIZE * 0.5, -SIZE * 0.5),
	])
	frame.width = 6.0
	frame.default_color = COLOR_LOCKED.lightened(0.35)
	bars.add_child(frame)

func lock() -> void:
	if _locked:
		return
	_apply_locked(true)
	EventBus.screen_shake_requested.emit(2.4)

func unlock() -> void:
	if not _locked:
		return
	_apply_locked(false)

func is_locked() -> bool:
	return _locked

func _apply_locked(locked: bool) -> void:
	_locked = locked
	# Phase 7.2：電子門柵精靈跟隨鎖門狀態（有圖才顯示）。
	if _gate_sprite != null:
		_gate_sprite.visible = locked
	_shape.set_deferred("disabled", not locked)
	var bars: Node = _barrier.get_node_or_null("Bars")
	if bars is CanvasItem:
		(bars as CanvasItem).visible = locked
	if not locked:
		if _threshold != null:
			_threshold.default_color = Color(_open_color.r, _open_color.g, _open_color.b, 0.25)
		return
	# 關門瞬間的縮放脈衝。
	_barrier.scale = Vector2(1.35, 1.35)
	var tween: Tween = create_tween()
	tween.tween_property(_barrier, "scale", Vector2.ONE, 0.16)

# --- Phase 7.2：高壓電漿門柵（有圖才顯示，跟隨鎖門狀態）---
var _gate_sprite: Sprite2D = null
var _gate_timer: Timer = null

func _attach_gate_art() -> void:
	if _gate_sprite != null:
		return
	_gate_sprite = ArtLibrary.attach_sprite(self, "props/laser_gate", 1,
		Vector2i(32, 32), 2.0, Vector2.ZERO)
	if _gate_sprite == null:
		return
	_gate_sprite.z_index = 6
	_gate_timer = Timer.new()
	_gate_timer.wait_time = 0.08
	_gate_timer.autostart = true
	_gate_timer.timeout.connect(_sync_gate_art)
	add_child(_gate_timer)
	_sync_gate_art()

func _sync_gate_art() -> void:
	if _gate_sprite == null:
		return
	_gate_sprite.visible = is_locked()
