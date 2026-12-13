class_name Minimap
extends Control
## 右上角地牢探勘雷達小地圖（Phase 5.3 / Phase 9 UI 美術升級）。
##
## 資料來源：`DungeonGenerator` 的公開狀態（`rooms` / `connections`），由
## `EventBus.minimap_updated(level)` 在每層生成時注入；房間與走廊只在**已探索**後才亮起。
##
## 分色契約：
##   Start `#00F0FF`｜Combat 已清理 暗藍（未清理紅框 `#FF0055`）｜Treasure `#FFD700`
##   Shop `#00FF88`｜Exit `#FF0055`｜Boss `#FF0033` + 金核
## 玩家位置以世界座標換算成格座標，繪製為白色脈動光點。

const GRID: int = 5
const REFRESH_INTERVAL: float = 0.08
const CELL_W_PX: float = 1472.0
const CELL_H_PX: float = 960.0

const COLOR_START: Color = Color("#00F0FF")
const COLOR_COMBAT_CLEARED: Color = Color("#1E4470")
const COLOR_COMBAT_ALIVE: Color = Color("#340B1B")
const COLOR_COMBAT_ALIVE_FRAME: Color = Color("#FF2A6D")
const COLOR_TREASURE: Color = Color("#FFD700")
const COLOR_SHOP: Color = Color("#00FF88")
const COLOR_EXIT: Color = Color("#FF0055")
const COLOR_LINK: Color = Color(0.0, 0.94, 1.0, 0.50)
const COLOR_PLAYER: Color = Color("#FFFFFF")

var _level: Node = null
var _timer: float = 0.0
var _pulse: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## 由 HUD 在 `EventBus.minimap_updated` 時呼叫。
func set_level(level: Node) -> void:
	_level = level
	queue_redraw()

func _process(delta: float) -> void:
	_pulse += delta
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = REFRESH_INTERVAL
	queue_redraw()

func _draw() -> void:
	# 深墨雷達底槽＋微透細網格＋中央戰術準星刻度
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.022, 0.026, 0.048, 0.82), true)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.72, 0.82, 0.96, 0.14), false, 1.0)
	var cell: Vector2 = Vector2(size.x / float(GRID), size.y / float(GRID))
	var grid_color: Color = Color(0.0, 0.90, 1.0, 0.06)
	for i: int in range(1, GRID):
		var gx: float = cell.x * float(i)
		var gy: float = cell.y * float(i)
		draw_line(Vector2(gx, 0.0), Vector2(gx, size.y), grid_color, 1.0)
		draw_line(Vector2(0.0, gy), Vector2(size.x, gy), grid_color, 1.0)
	var mid: Vector2 = size * 0.5
	var tick_color: Color = Color(0.0, 0.90, 1.0, 0.18)
	draw_line(mid + Vector2(-7.0, 0.0), mid + Vector2(-2.5, 0.0), tick_color, 1.0)
	draw_line(mid + Vector2(2.5, 0.0), mid + Vector2(7.0, 0.0), tick_color, 1.0)
	draw_line(mid + Vector2(0.0, -7.0), mid + Vector2(0.0, -2.5), tick_color, 1.0)
	draw_line(mid + Vector2(0.0, 2.5), mid + Vector2(0.0, 7.0), tick_color, 1.0)

	if _level == null or not is_instance_valid(_level):
		return

	var rooms: Array = _level.get("rooms") as Array
	if rooms.is_empty():
		return
	var connections: Array = _level.get("connections") as Array
	var origin: Vector2 = Vector2.ZERO

	# 走廊（兩端都探索過才顯示，雙層發光連線）
	for link: Dictionary in connections:
		var a: Object = rooms[int(link["a"])]
		var b: Object = rooms[int(link["b"])]
		if a == null or b == null:
			continue
		if not bool(a.get("visited")) or not bool(b.get("visited")):
			continue
		var pa: Vector2 = _cell_center(origin, cell, a.get("grid_pos"))
		var pb: Vector2 = _cell_center(origin, cell, b.get("grid_pos"))
		draw_line(pa, pb, Color(COLOR_LINK.r, COLOR_LINK.g, COLOR_LINK.b, 0.22), 7.0)
		draw_line(pa, pb, COLOR_LINK, 3.0)

	# 房間
	var current_room: Object = _current_room()
	var glow_alpha: float = 0.35 + 0.35 * (0.5 + 0.5 * sin(_pulse * 5.0))
	for room: Object in rooms:
		if room == null or not bool(room.get("visited")):
			continue
		var kind: String = String(room.call("kind_name"))
		var frame: Color = _room_frame(room, kind)
		var fill: Color = _room_fill(room, kind)
		var center: Vector2 = _cell_center(origin, cell, room.get("grid_pos"))
		var box_size: Vector2 = Vector2(cell.x * 0.68, cell.y * 0.64)
		var box: Rect2 = Rect2(center - box_size * 0.5, box_size)

		if room == current_room:
			var halo: Rect2 = box.grow(3.5)
			draw_rect(halo, Color(frame.r, frame.g, frame.b, glow_alpha), false, 2.0)

		draw_rect(box, fill, true)
		var width: float = 3.0 if room == current_room else 2.0
		draw_rect(box, frame, false, width)

		# 房型精緻迷你符號
		match kind:
			"TREASURE":
				var r: float = 4.5
				draw_colored_polygon(PackedVector2Array([
					center + Vector2(0.0, -r), center + Vector2(r, 0.0),
					center + Vector2(0.0, r), center + Vector2(-r, 0.0),
				]), COLOR_TREASURE)
			"SHOP":
				draw_line(center + Vector2(-4.5, 0.0), center + Vector2(4.5, 0.0), COLOR_SHOP, 2.2)
				draw_line(center + Vector2(0.0, -4.5), center + Vector2(0.0, 4.5), COLOR_SHOP, 2.2)
			"EXIT":
				draw_arc(center, 5.5, 0.0, TAU, 14, COLOR_EXIT, 2.0)
			"BOSS":
				draw_circle(center, 6.0, Color("#FF0033"))
				draw_circle(center, 2.8, Color("#FFD700"))

	# 玩家脈動光點
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player != null:
		var grid_pos: Vector2 = Vector2(
			player.global_position.x / CELL_W_PX,
			player.global_position.y / CELL_H_PX
		)
		var dot: Vector2 = origin + Vector2(grid_pos.x * cell.x, grid_pos.y * cell.y)
		var ring_r: float = 6.5 + 3.0 * (0.5 + 0.5 * sin(_pulse * 6.0))
		draw_arc(dot, ring_r, 0.0, TAU, 16, Color(0.0, 0.94, 1.0, 0.65), 1.8)
		draw_circle(dot, 4.2, COLOR_PLAYER)

# ---------------------------------------------------------------------------
# 分色
# ---------------------------------------------------------------------------
func _room_fill(room: Object, kind: String) -> Color:
	match kind:
		"START":
			return Color(COLOR_START.r, COLOR_START.g, COLOR_START.b, 0.35)
		"TREASURE":
			return Color(COLOR_TREASURE.r, COLOR_TREASURE.g, COLOR_TREASURE.b, 0.32)
		"SHOP":
			return Color(COLOR_SHOP.r, COLOR_SHOP.g, COLOR_SHOP.b, 0.32)
		"EXIT":
			return Color(COLOR_EXIT.r, COLOR_EXIT.g, COLOR_EXIT.b, 0.40)
		"BOSS":
			return Color(0.85, 0.02, 0.18, 0.65)
		_:
			if bool(room.get("cleared")):
				return Color(COLOR_COMBAT_CLEARED.r, COLOR_COMBAT_CLEARED.g, COLOR_COMBAT_CLEARED.b, 0.78)
			return Color(COLOR_COMBAT_ALIVE.r, COLOR_COMBAT_ALIVE.g, COLOR_COMBAT_ALIVE.b, 0.90)

func _room_frame(room: Object, kind: String) -> Color:
	match kind:
		"START":
			return COLOR_START
		"TREASURE":
			return COLOR_TREASURE
		"SHOP":
			return COLOR_SHOP
		"EXIT":
			return COLOR_EXIT
		"BOSS":
			return Color("#FF0033")
		_:
			if bool(room.get("cleared")):
				return COLOR_COMBAT_CLEARED.lightened(0.5)
			return COLOR_COMBAT_ALIVE_FRAME

func _cell_center(origin: Vector2, cell: Vector2, grid_pos: Vector2i) -> Vector2:
	return origin + Vector2(
		(float(grid_pos.x) + 0.5) * cell.x,
		(float(grid_pos.y) + 0.5) * cell.y
	)

func _current_room() -> Object:
	if _level == null or not is_instance_valid(_level):
		return null
	return _level.get("current_room")
