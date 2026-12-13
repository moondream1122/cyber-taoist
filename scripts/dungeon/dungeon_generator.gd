class_name DungeonGenerator
extends Node2D
## Phase 4 隨機網格地牢生成器（5 x 5 Grid）。
##
## 流程：生長式選格（保證連通）→ 挖房間與走廊 → 依 BFS 距離分配房型
##       → 合併地板／牆體方塊（貪心矩形合併）→ 生成牆體碰撞 → 建門 → 放置寶箱與傳送門。
##
## 節點契約：
##   - 自身加入群組 `"level_root"`：所有執行期生成的彈幕／掉落物都會掛在這裡，
##     換層時整個關卡 `queue_free()` 即一次清乾淨（見 `EffectsRoot`）。
##   - 牆與門皆為 `collision_layer = 1`（Layer 1: World），能同時阻擋玩家、敵人與子彈。
##   - 敵人一律生成為本節點的子節點，並呼叫 `scale_for_floor()` 依層數強化。
##
## 幾何：TILE 16px；房間內部 21 x 13 格（336 x 208 px）；格距 23 x 15 格；
##       兩房之間的牆上留 2 x 2 格缺口（32 x 32 px）放置電子柵欄門。

signal exit_reached

const GRID: int = 5
const TILE: int = 64
const ROOM_W: int = 21
const ROOM_H: int = 13
const CELL_W: int = ROOM_W + 2
const CELL_H: int = ROOM_H + 2
const MIN_ROOMS: int = 6
const MAX_ROOMS: int = 8
const STANDARD_LATE_MIN_ROOMS: int = 7
const STANDARD_LATE_MAX_ROOMS: int = 9
## 煉器模式中後期第二間寶箱房——升級後仍須保留的最少戰鬥房數。
const SECOND_TREASURE_MIN_COMBAT: int = 4
const GRID_STEP: int = 128
const PLAYER_CLEARANCE: float = 304.0
const SPAWN_TRIES: int = 24
## 5.2 機關生成防呆：離房間中央與走廊口的淨空距離，以及數量。
const OBSTACLE_CENTER_CLEARANCE: float = 200.0
const OBSTACLE_DOOR_CLEARANCE: float = 200.0
const OBSTACLE_PILLARS: int = 2
const OBSTACLE_BARRELS: int = 1
## 地牢可視範圍外擴的格數：房間可能長在 5x5 的最外圈（cell 0 / 4），
## 其圍牆會落在「格線原點」之外，因此邊界必須留一格餘裕，
## 否則相機 limit 會把外牆裁掉、玩家也會被夾在畫面邊緣。
const BOUNDS_MARGIN_CELLS: int = 1
## 煉器模式 4 大關（12 層）＋第 13 層「太古天庭」終局單房。
const FINAL_FLOOR: int = WorldTheme.ARTIFACT_FINAL_FLOOR
const FINAL_ARENA_W: int = 27
const FINAL_ARENA_H: int = 19
const DEFAULT_TILESET_PATH: String = "res://assets/sprites/tilesets/dungeon_tileset.png"

const COLOR_VOID: Color = Color("#07060C")
const COLOR_FLOOR: Color = Color("#0D0B14")
const COLOR_GRID: Color = Color("#161327")
const COLOR_WALL: Color = Color("#1E243B")
const COLOR_WALL_EDGE: Color = Color("#00F0FF")

const ZOMBIE_SCENE: PackedScene = preload("res://scenes/enemies/CyberZombie.tscn")
const PAPER_DOLL_SCENE: PackedScene = preload("res://scenes/enemies/GlitchPaperDoll.tscn")
const WRAITH_SCENE: PackedScene = preload("res://scenes/enemies/WraithServer.tscn")
const MP_ORB_SCENE: PackedScene = preload("res://scenes/pickups/MpOrb.tscn")
const COIN_PICKUP_SCENE: PackedScene = preload("res://scenes/pickups/CoinPickup.tscn")

var rooms: Array[DungeonRoom] = []
## 每筆為 { a: int, b: int, door: DungeonDoor }
var connections: Array[Dictionary] = []
var start_position: Vector2 = Vector2.ZERO
var current_room: DungeonRoom = null

var _floor_number: int = 1
## 本層大關主題表（由 `WorldTheme.for_floor()` 產生）。
var _theme: Dictionary = {}
## 本層是否為煉器模式第 13 層「太古天庭」終局單房。
var _final_arena: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _floor_tiles: Dictionary = {}
var _wall_tiles: Dictionary = {}
var _floor_rects: Array[Rect2] = []
var _wall_rects: Array[Rect2] = []
var _active_room: DungeonRoom = null

func _ready() -> void:
	add_to_group("level_root")

# ---------------------------------------------------------------------------
# 對外 API
# ---------------------------------------------------------------------------
func current_theme() -> Dictionary:
	return _theme

func generate(floor_number: int) -> void:
	_floor_number = floor_number
	_clear_level()
	_rng.randomize()
	_theme = WorldTheme.for_floor(floor_number, GameManager.is_artifact_mode())
	_final_arena = WorldTheme.is_final_floor(floor_number, GameManager.is_artifact_mode())
	if _final_arena:
		_carve_final_arena()
	else:
		_carve_layout()
	_build_geometry()
	_build_tile_layer()
	_spawn_room_objects()
	queue_redraw()
	EventBus.minimap_updated.emit(self)

func start_pos() -> Vector2:
	return start_position

func dungeon_bounds() -> Rect2:
	var cell_size: Vector2 = Vector2(float(CELL_W * TILE), float(CELL_H * TILE))
	var margin: Vector2 = cell_size * float(BOUNDS_MARGIN_CELLS)
	return Rect2(-margin, cell_size * float(GRID) + margin * 2.0)

func room_at(world_pos: Vector2) -> DungeonRoom:
	for room: DungeonRoom in rooms:
		if room.rect.has_point(world_pos):
			return room
	return null

func is_encounter_active() -> bool:
	return _active_room != null and _active_room.active

func room_count() -> int:
	return rooms.size()

func rooms_of_kind(kind: DungeonRoom.Kind) -> Array[DungeonRoom]:
	var result: Array[DungeonRoom] = []
	for room: DungeonRoom in rooms:
		if room.kind == kind:
			result.append(room)
	return result

# ---------------------------------------------------------------------------
# 主迴圈：房間偵測與清房判定
# ---------------------------------------------------------------------------
func _process(_delta: float) -> void:
	var player: Node2D = _player()
	if player == null:
		return

	var room: DungeonRoom = room_at(player.global_position)
	if room != null and room != current_room:
		current_room = room
		if not room.visited:
			room.visited = true
			EventBus.room_explored.emit(room.index, room.kind_name())
		EventBus.room_entered.emit(room.index, room.kind_name())
		if room.kind == DungeonRoom.Kind.COMBAT and not room.cleared and not room.active:
			_start_encounter(room)
		elif room.kind == DungeonRoom.Kind.BOSS and not room.cleared and not room.active:
			_start_boss_encounter(room)

	if _active_room != null and _active_room.active:
		if _living_enemy_count() == 0:
			_clear_room(_active_room)

# ---------------------------------------------------------------------------
# 1. 版面：生長式選格 + 挖地板
# ---------------------------------------------------------------------------
## 本層目標房間數：
## 煉器模式依 4 大關拉長漸進（W1 7..8 → W2 8..9 → W3 8..10 → W4 9..11）；
## 常規模式 W1–2 維持 6..8、W3+ 擴充為 7..9。
func _target_room_count() -> int:
	if not GameManager.is_artifact_mode():
		if _floor_number <= 6:
			return _rng.randi_range(MIN_ROOMS, MAX_ROOMS)
		return _rng.randi_range(STANDARD_LATE_MIN_ROOMS, STANDARD_LATE_MAX_ROOMS)
	if _floor_number <= 3:
		return _rng.randi_range(7, 8)
	if _floor_number <= 6:
		return _rng.randi_range(8, 9)
	if _floor_number <= 9:
		return _rng.randi_range(8, 10)
	return _rng.randi_range(9, 11)

func _carve_layout() -> void:
	var start_cell: Vector2i = Vector2i(
		_rng.randi_range(1, GRID - 2),
		_rng.randi_range(1, GRID - 2)
	)
	var target: int = _target_room_count()
	var cells: Array[Vector2i] = [start_cell]
	var edges: Array[Dictionary] = []

	while cells.size() < target:
		var candidates: Array[Dictionary] = []
		for cell: Vector2i in cells:
			for dir: Vector2i in _directions():
				var neighbor: Vector2i = cell + dir
				if _in_grid(neighbor) and not cells.has(neighbor):
					candidates.append({"from": cell, "to": neighbor})
		if candidates.is_empty():
			break
		var pick: Dictionary = candidates[_rng.randi_range(0, candidates.size() - 1)]
		cells.append(pick["to"])
		edges.append(pick)

	for i: int in range(cells.size()):
		var room: DungeonRoom = DungeonRoom.new()
		room.index = i
		room.grid_pos = cells[i]
		room.rect = _room_rect(cells[i])
		rooms.append(room)

	for room: DungeonRoom in rooms:
		_carve_room(room.grid_pos)
	for edge: Dictionary in edges:
		_carve_corridor(edge["from"], edge["to"])

	for edge: Dictionary in edges:
		var a: int = cells.find(edge["from"])
		var b: int = cells.find(edge["to"])
		_add_connection(a, b)

	_assign_kinds(0)

func _directions() -> Array[Vector2i]:
	return [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

## Phase 11.5：煉器模式第 7 層——單一寬敞終局戰場（南側安全出生點）。
func _carve_final_arena() -> void:
	var origin_x: int = (GRID * CELL_W - FINAL_ARENA_W) / 2
	var origin_y: int = (GRID * CELL_H - FINAL_ARENA_H) / 2
	for y: int in range(origin_y, origin_y + FINAL_ARENA_H):
		for x: int in range(origin_x, origin_x + FINAL_ARENA_W):
			_floor_tiles[Vector2i(x, y)] = true

	var room: DungeonRoom = DungeonRoom.new()
	room.index = 0
	room.kind = DungeonRoom.Kind.BOSS
	room.grid_pos = Vector2i(GRID / 2, GRID / 2)
	room.rect = Rect2(
		float(origin_x + 1) * TILE,
		float(origin_y + 1) * TILE,
		float(FINAL_ARENA_W - 2) * TILE,
		float(FINAL_ARENA_H - 2) * TILE
	)
	rooms.append(room)
	start_position = Vector2(
		room.center().x,
		room.rect.position.y + room.rect.size.y - 200.0
	)

func _in_grid(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < GRID and cell.y >= 0 and cell.y < GRID

func _room_rect(cell: Vector2i) -> Rect2:
	return Rect2(
		float(cell.x * CELL_W + 1) * TILE,
		float(cell.y * CELL_H + 1) * TILE,
		float(ROOM_W) * TILE,
		float(ROOM_H) * TILE
	)

func _carve_room(cell: Vector2i) -> void:
	var x0: int = cell.x * CELL_W + 1
	var y0: int = cell.y * CELL_H + 1
	for y: int in range(y0, y0 + ROOM_H):
		for x: int in range(x0, x0 + ROOM_W):
			_floor_tiles[Vector2i(x, y)] = true

func _carve_corridor(a: Vector2i, b: Vector2i) -> void:
	if a.y == b.y:
		var left: int = mini(a.x, b.x)
		var x_from: int = left * CELL_W + ROOM_W
		var x_to: int = (left + 1) * CELL_W + 1
		for y: int in _corridor_rows(a.y):
			for x: int in range(x_from, x_to + 1):
				_floor_tiles[Vector2i(x, y)] = true
	else:
		var top: int = mini(a.y, b.y)
		var y_from: int = top * CELL_H + ROOM_H
		var y_to: int = (top + 1) * CELL_H + 1
		for x: int in _corridor_cols(a.x):
			for y: int in range(y_from, y_to + 1):
				_floor_tiles[Vector2i(x, y)] = true

func _corridor_rows(cell_y: int) -> Array[int]:
	var mid: int = cell_y * CELL_H + CELL_H / 2
	return [mid - 1, mid]

func _corridor_cols(cell_x: int) -> Array[int]:
	var mid: int = cell_x * CELL_W + CELL_W / 2
	return [mid - 1, mid]

# ---------------------------------------------------------------------------
# 2. 房型分配（以連線圖 BFS 距離決定）
# ---------------------------------------------------------------------------
func _assign_kinds(start_index: int) -> void:
	rooms[start_index].kind = DungeonRoom.Kind.START

	var distance: Dictionary = {start_index: 0}
	var queue: Array[int] = [start_index]
	while not queue.is_empty():
		var current: int = queue.pop_front()
		for neighbor: int in _neighbors_of(current):
			if not distance.has(neighbor):
				distance[neighbor] = int(distance[current]) + 1
				queue.append(neighbor)

	var exit_index: int = start_index
	var best: int = -1
	for i: int in range(rooms.size()):
		if i == start_index:
			continue
		var d: int = int(distance.get(i, -1))
		if d > best:
			best = d
			exit_index = i
	# 大關守門層由 WorldTheme 統一判定為 Boss 房（Boss 死後才顯現傳送門）。
	if WorldTheme.is_boss_floor(_floor_number, GameManager.is_artifact_mode()):
		rooms[exit_index].kind = DungeonRoom.Kind.BOSS
	else:
		rooms[exit_index].kind = DungeonRoom.Kind.EXIT

	var treasure_index: int = -1
	var second: int = -1
	for i: int in range(rooms.size()):
		if i == start_index or i == exit_index:
			continue
		var d: int = int(distance.get(i, -1))
		if d > second:
			second = d
			treasure_index = i
	if treasure_index >= 0:
		rooms[treasure_index].kind = DungeonRoom.Kind.TREASURE

	# Phase 5.4：再挑一間「離出生房最近」的剩餘房間作為黑市商店房（不刷怪、不鎖門）。
	var shop_index: int = -1
	var closest: int = 9999
	for i: int in range(rooms.size()):
		if i == start_index or i == exit_index or i == treasure_index:
			continue
		var shop_dist: int = int(distance.get(i, -1))
		if shop_dist < closest:
			closest = shop_dist
			shop_index = i
	if shop_index >= 0:
		rooms[shop_index].kind = DungeonRoom.Kind.SHOP

	# Phase 11.5：煉器模式第 4 層起追加「第 2 間寶箱房」，加快橙裝／雙紅裝的成型節奏。
	# 僅在煉器模式、第 4 層以上、房間數 >= 8 時生效，且升級後仍保留 >= 4 間戰鬥房，
	# 因此常規模式與煉器第 1–3 層的房型分佈完全不受影響。
	if GameManager.is_artifact_mode() and _floor_number >= 4 and rooms.size() >= 8:
		_assign_second_treasure(distance)

## 從「尚未指派房型」的剩餘房間中，把離出生房最遠的一間升級為第 2 間寶箱房。
func _assign_second_treasure(distance: Dictionary) -> void:
	var combat_count: int = 0
	for room: DungeonRoom in rooms:
		if room.kind == DungeonRoom.Kind.COMBAT:
			combat_count += 1
	if combat_count <= SECOND_TREASURE_MIN_COMBAT:
		return

	var candidate: int = -1
	var best: int = -1
	for i: int in range(rooms.size()):
		if rooms[i].kind != DungeonRoom.Kind.COMBAT:
			continue
		var room_distance: int = int(distance.get(i, -1))
		if room_distance > best:
			best = room_distance
			candidate = i
	if candidate < 0:
		return
	rooms[candidate].kind = DungeonRoom.Kind.TREASURE

func _neighbors_of(index: int) -> Array[int]:
	var result: Array[int] = []
	for link: Dictionary in connections:
		if int(link["a"]) == index:
			result.append(int(link["b"]))
		elif int(link["b"]) == index:
			result.append(int(link["a"]))
	return result

# ---------------------------------------------------------------------------
# 3. 門
# ---------------------------------------------------------------------------
func _add_connection(a: int, b: int) -> void:
	var cell_a: Vector2i = rooms[a].grid_pos
	var cell_b: Vector2i = rooms[b].grid_pos
	var horizontal: bool = cell_a.y == cell_b.y

	var door: DungeonDoor = DungeonDoor.new()
	door.name = "Door_%d_%d" % [a, b]
	door.setup(horizontal)
	door.apply_theme(_theme_color("door_open_color", COLOR_WALL_EDGE))
	var rect: Rect2 = _door_rect(cell_a, cell_b, horizontal)
	add_child(door)
	door.global_position = rect.position + rect.size * 0.5

	connections.append({"a": a, "b": b, "door": door})
	rooms[a].doors.append(door)
	rooms[b].doors.append(door)

func _door_rect(cell_a: Vector2i, cell_b: Vector2i, horizontal: bool) -> Rect2:
	if horizontal:
		var left: int = mini(cell_a.x, cell_b.x)
		var rows: Array[int] = _corridor_rows(cell_a.y)
		return Rect2(
			float(left * CELL_W + ROOM_W + 1) * TILE,
			float(rows[0]) * TILE,
			float(TILE * 2),
			float(TILE * 2)
		)
	var top: int = mini(cell_a.y, cell_b.y)
	var cols: Array[int] = _corridor_cols(cell_a.x)
	return Rect2(
		float(cols[0]) * TILE,
		float(top * CELL_H + ROOM_H + 1) * TILE,
		float(TILE * 2),
		float(TILE * 2)
	)

func _set_doors_locked(room: DungeonRoom, locked: bool) -> void:
	for door: DungeonDoor in room.doors:
		if not is_instance_valid(door):
			continue
		if locked:
			door.lock()
		else:
			door.unlock()

# ---------------------------------------------------------------------------
# 4. 幾何：牆體 + 貪心矩形合併
# ---------------------------------------------------------------------------
func _build_geometry() -> void:
	_wall_tiles = {}
	for key: Vector2i in _floor_tiles.keys():
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				var neighbor: Vector2i = key + Vector2i(dx, dy)
				if not _floor_tiles.has(neighbor):
					_wall_tiles[neighbor] = true

	_floor_rects = _merge_tiles(_floor_tiles)
	_wall_rects = _merge_tiles(_wall_tiles)

	var body: StaticBody2D = StaticBody2D.new()
	body.name = "Walls"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	for rect: Rect2 in _wall_rects:
		var shape: CollisionShape2D = CollisionShape2D.new()
		var rect_shape: RectangleShape2D = RectangleShape2D.new()
		rect_shape.size = rect.size
		shape.shape = rect_shape
		shape.position = rect.position + rect.size * 0.5
		body.add_child(shape)

## 貪心矩形合併：先向右擴張，再向下擴張，可把整圈牆壓成十幾個碰撞方塊。
func _merge_tiles(tiles: Dictionary) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if tiles.is_empty():
		return rects

	var keys: Array[Vector2i] = []
	for key: Vector2i in tiles.keys():
		keys.append(key)
	keys.sort_custom(_compare_cells)

	var visited: Dictionary = {}
	for key: Vector2i in keys:
		if visited.has(key):
			continue
		var width: int = 0
		while true:
			var probe: Vector2i = Vector2i(key.x + width, key.y)
			if not tiles.has(probe) or visited.has(probe):
				break
			width += 1
		var height: int = 1
		while true:
			var row_ok: bool = true
			for i: int in range(width):
				var probe: Vector2i = Vector2i(key.x + i, key.y + height)
				if not tiles.has(probe) or visited.has(probe):
					row_ok = false
					break
			if not row_ok:
				break
			height += 1
		for yy: int in range(key.y, key.y + height):
			for xx: int in range(key.x, key.x + width):
				visited[Vector2i(xx, yy)] = true
		rects.append(Rect2(
			float(key.x * TILE),
			float(key.y * TILE),
			float(width * TILE),
			float(height * TILE)
		))
	return rects

func _compare_cells(a: Vector2i, b: Vector2i) -> bool:
	if a.y != b.y:
		return a.y < b.y
	return a.x < b.x

func _theme_color(key: String, fallback: Color) -> Color:
	var value: Variant = _theme.get(key, fallback)
	return value as Color if value is Color else fallback

func _draw() -> void:
	if _floor_rects.is_empty():
		return
	# 有像素地磚時完全交給 TileVisualLayer（z=-5）；虛空底由相機 clear color 提供。
	if _tile_layer != null and _tile_layer.ready_for_art:
		return

	var void_color: Color = _theme_color("void_color", COLOR_VOID)
	var floor_color: Color = _theme_color("floor_color", COLOR_FLOOR)
	var grid_color: Color = _theme_color("grid_color", COLOR_GRID)
	var wall_color: Color = _theme_color("wall_color", COLOR_WALL)
	var accent_color: Color = _theme_color("accent_color", COLOR_WALL_EDGE)

	draw_rect(dungeon_bounds(), void_color, true)

	for rect: Rect2 in _floor_rects:
		draw_rect(rect, floor_color, true)

	for rect: Rect2 in _floor_rects:
		_draw_grid_inside(rect, grid_color)

	for rect: Rect2 in _wall_rects:
		draw_rect(rect, wall_color, true)

	for rect: Rect2 in _wall_rects:
		draw_rect(rect, Color(accent_color.r, accent_color.g, accent_color.b, 0.55), false, 6.0)

func _draw_grid_inside(rect: Rect2, grid_color: Color = COLOR_GRID) -> void:
	var step: float = float(GRID_STEP)
	var x: float = ceilf(rect.position.x / step) * step
	while x < rect.position.x + rect.size.x:
		draw_line(Vector2(x, rect.position.y), Vector2(x, rect.position.y + rect.size.y), grid_color, 4.0)
		x += step
	var y: float = ceilf(rect.position.y / step) * step
	while y < rect.position.y + rect.size.y:
		draw_line(Vector2(rect.position.x, y), Vector2(rect.position.x + rect.size.x, y), grid_color, 4.0)
		y += step

# ---------------------------------------------------------------------------
# 5. 房內物件
# ---------------------------------------------------------------------------
func _spawn_room_objects() -> void:
	if _final_arena:
		_spawn_final_arena_objects()
		return
	for room: DungeonRoom in rooms:
		match room.kind:
			DungeonRoom.Kind.START:
				start_position = room.center()
			DungeonRoom.Kind.COMBAT:
				_spawn_obstacles(room)
			DungeonRoom.Kind.TREASURE:
				_spawn_chest(room, TreasureChest.Size.BIG)
			DungeonRoom.Kind.SHOP:
				_spawn_shop(room)
			DungeonRoom.Kind.EXIT:
				_spawn_portal(room)

## 終局單房布置——四個象限角落各 1 根 DataPillar 掩體。
func _spawn_final_arena_objects() -> void:
	var pillar_body: Color = _theme_color("pillar_body", COLOR_WALL)
	var pillar_edge: Color = _theme_color("pillar_edge", COLOR_WALL_EDGE)
	var pillar_tint: Color = _theme_color("pillar_tint", Color.WHITE)
	for room: DungeonRoom in rooms:
		var center: Vector2 = room.center()
		var half: Vector2 = room.rect.size * 0.5
		var fractions: Array[Vector2] = [
			Vector2(-0.42, -0.36), Vector2(0.42, -0.36),
			Vector2(-0.42, 0.30), Vector2(0.42, 0.30),
		]
		for i: int in range(fractions.size()):
			var pillar: DataPillar = DataPillar.new()
			pillar.name = "FinalPillar_%d" % i
			pillar.apply_theme(pillar_body, pillar_edge, pillar_tint)
			add_child(pillar)
			var fraction: Vector2 = fractions[i]
			pillar.global_position = center + Vector2(fraction.x * half.x, fraction.y * half.y)

# ---------------------------------------------------------------------------
# 5.2 戰鬥房掩體與可引爆機關
# ---------------------------------------------------------------------------## 候選點：房間內 4 個對角 ＋ 左右中點（皆遠離房間中央與四個走廊口）。
func _obstacle_candidates(room: DungeonRoom) -> Array[Vector2]:
	var center: Vector2 = room.center()
	var half: Vector2 = room.rect.size * 0.5
	var door_points: Array[Vector2] = []
	for door: DungeonDoor in room.doors:
		if is_instance_valid(door):
			door_points.append(door.global_position)

	var fractions: Array[Vector2] = [
		Vector2(-0.40, -0.28), Vector2(0.40, -0.28),
		Vector2(-0.40, 0.28), Vector2(0.40, 0.28),
		Vector2(-0.44, 0.0), Vector2(0.44, 0.0),
	]

	var result: Array[Vector2] = []
	for fraction: Vector2 in fractions:
		var point: Vector2 = center + Vector2(fraction.x * half.x, fraction.y * half.y)
		# 防呆 1：避開房間中央（玩家進場點與獎勵寶箱位置）。
		if point.distance_to(center) < OBSTACLE_CENTER_CLEARANCE:
			continue
		# 防呆 2：避開四個方向的走廊出入口，避免封死通道。
		var blocked: bool = false
		for door_point: Vector2 in door_points:
			if point.distance_to(door_point) < OBSTACLE_DOOR_CLEARANCE:
				blocked = true
				break
		if blocked:
			continue
		result.append(point)
	return result

func _spawn_obstacles(room: DungeonRoom) -> void:
	var candidates: Array[Vector2] = _obstacle_candidates(room)
	if candidates.is_empty():
		return

	# 洗牌後依序放置：2 根石柱 + 1 個電池桶。
	for i: int in range(candidates.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: Vector2 = candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = tmp

	var pillar_body: Color = _theme_color("pillar_body", COLOR_WALL)
	var pillar_edge: Color = _theme_color("pillar_edge", COLOR_WALL_EDGE)
	var pillar_tint: Color = _theme_color("pillar_tint", Color.WHITE)
	var pillar_target: int = maxi(OBSTACLE_PILLARS + int(_theme.get("extra_pillars", 0)), 0)
	var pillar_count: int = mini(pillar_target, candidates.size())
	for i: int in range(pillar_count):
		var pillar: DataPillar = DataPillar.new()
		pillar.name = "Pillar_%d_%d" % [room.index, i]
		pillar.apply_theme(pillar_body, pillar_edge, pillar_tint)
		add_child(pillar)
		pillar.global_position = candidates[i]

	var player_node: Node2D = _player()
	var li_fire: bool = player_node != null and bool(player_node.get("li_fire_active"))
	var barrel_target: int = maxi(OBSTACLE_BARRELS + int(_theme.get("extra_barrels", 0)), 0) + (2 if li_fire else 0)
	var barrel_slots: int = maxi(candidates.size() - pillar_count, 0)
	for i: int in range(mini(barrel_target, barrel_slots)):
		var barrel: OverloadBarrel = OverloadBarrel.new()
		barrel.name = "Barrel_%d_%d" % [room.index, i]
		if li_fire:
			barrel.blast_radius_scale = 1.45
		add_child(barrel)
		barrel.global_position = candidates[pillar_count + i]

# ---------------------------------------------------------------------------
# 5.4 賽博黑市商店房
# ---------------------------------------------------------------------------
func _spawn_shop(room: DungeonRoom) -> void:
	var center: Vector2 = room.center()
	var offsets: Array[Vector2] = [Vector2(-260.0, 40.0), Vector2(0.0, 40.0), Vector2(260.0, 40.0)]
	for i: int in range(3):
		var stand: ShopStand = ShopStand.new()
		stand.name = "ShopStand_%d_%d" % [room.index, i]
		stand.item = i
		add_child(stand)
		stand.global_position = center + offsets[i]

func _spawn_chest(room: DungeonRoom, size: int) -> TreasureChest:
	var chest: TreasureChest = TreasureChest.new()
	chest.name = "Chest_%d" % room.index
	chest.chest_size = size
	add_child(chest)
	chest.global_position = room.center() + Vector2(
		_rng.randf_range(-104.0, 104.0),
		_rng.randf_range(-80.0, 80.0)
	)
	return chest

func _spawn_portal(room: DungeonRoom) -> void:
	var portal: ExitPortal = ExitPortal.new()
	if _final_arena:
		portal.golden = true
	else:
		portal.apply_theme(
			_theme_color("portal_ring", Color("#B44BFF")),
			_theme_color("portal_core", COLOR_WALL_EDGE),
			_theme_color("portal_tint", Color.WHITE)
		)
	portal.name = "ExitPortal"
	add_child(portal)
	portal.global_position = room.center()
	portal.player_reached.connect(_on_portal_reached)

func _on_portal_reached() -> void:
	exit_reached.emit()

# ---------------------------------------------------------------------------
# 6. 戰鬥封鎖與波次
# ---------------------------------------------------------------------------
func _start_encounter(room: DungeonRoom) -> void:
	room.active = true
	_active_room = room
	_set_doors_locked(room, true)
	_spawn_wave(room)
	EventBus.screen_shake_requested.emit(10.0)

# ---------------------------------------------------------------------------
# 6.1 關底 Boss 房
# ---------------------------------------------------------------------------
func _start_boss_encounter(room: DungeonRoom) -> void:
	room.active = true
	_active_room = room
	_set_doors_locked(room, true)

	var boss: Node2D = null
	if _final_arena:
		# Phase 11.5：終局 Boss「天道核心・超頻崔珏」。
		var final_boss: OverclockedJudge = OverclockedJudge.new()
		final_boss.name = "OverclockedJudge"
		add_child(final_boss)
		final_boss.global_position = room.center()
		if final_boss.has_method("scale_stats"):
			final_boss.call("scale_stats", GameManager.hp_multiplier_for_floor(_floor_number))
		final_boss.defeated.connect(_on_boss_defeated.bind(room))
		boss = final_boss
	else:
		var judge: MechanicalJudge = MechanicalJudge.new()
		judge.name = "MechanicalJudge"
		add_child(judge)
		judge.global_position = room.center() + Vector2(0.0, -120.0)
		if judge.has_method("scale_stats"):
			judge.call("scale_stats", GameManager.hp_multiplier_for_floor(_floor_number))
		var variant_raw: Variant = _theme.get("boss_variant", {})
		if variant_raw is Dictionary and not (variant_raw as Dictionary).is_empty():
			judge.apply_theme_variant(variant_raw as Dictionary)
		judge.defeated.connect(_on_boss_defeated.bind(room))
		boss = judge

	EventBus.boss_spawned.emit(String(boss.call("display_name")), int(boss.get("max_hp")))
	EventBus.screen_shake_requested.emit(20.0)
	AudioManager.play_sfx("boss_roar", 1.0, -2.0)

func _on_boss_defeated(room: DungeonRoom) -> void:
	room.active = false
	room.cleared = true
	_active_room = null
	_set_doors_locked(room, false)
	_spawn_boss_reward(room)
	EventBus.room_cleared.emit(room.index)

## Boss 獎勵：高級寶箱 ＋ 大量數據靈珠／賽博銅錢 ＋ 過關傳送門。
func _spawn_boss_reward(room: DungeonRoom) -> void:
	var chest: TreasureChest = _spawn_chest(room, TreasureChest.Size.BIG)
	# 煉器模式下依大關主題分階保底：大關 1 紫、大關 2 橙、大關 3/4/終局 紅。
	if chest != null and GameManager.is_artifact_mode():
		var min_rarity: int = int(_theme.get("boss_min_rarity", ArtifactPartData.Rarity.RED))
		if min_rarity >= ArtifactPartData.Rarity.RED:
			chest.force_red_part = true
		else:
			chest.guaranteed_min_rarity = min_rarity
	if chest != null and _final_arena:
		# 終局單房：寶箱移開中央，讓飛升傳送門立於正中。
		chest.global_position = room.center() + Vector2(0.0, -260.0)
	_spawn_portal(room)

	var center: Vector2 = room.center()
	var orb_count: int = 4
	var coin_count: int = 6
	for i: int in range(orb_count + coin_count):
		var angle: float = TAU * float(i) / float(orb_count + coin_count)
		var radius: float = 150.0 + float(i % 3) * 40.0
		var point: Vector2 = center + Vector2(cos(angle), sin(angle)) * radius
		if i < orb_count:
			var orb: Node2D = MP_ORB_SCENE.instantiate() as Node2D
			add_child(orb)
			orb.global_position = point
		else:
			var coin: Node2D = COIN_PICKUP_SCENE.instantiate() as Node2D
			add_child(coin)
			coin.call("configure_amount", 2)
			coin.global_position = point

func _spawn_wave(room: DungeonRoom) -> void:
	var count: int = GameManager.enemy_count_for_floor(_floor_number)
	var mods_raw: Variant = _theme.get("enemy_mods", {})
	var mods: Dictionary = mods_raw as Dictionary if mods_raw is Dictionary else {}
	for i: int in range(count):
		var scene: PackedScene = _pick_enemy_scene()
		var enemy: Node2D = scene.instantiate() as Node2D
		add_child(enemy)
		enemy.global_position = _random_point_in(room.rect)
		if enemy.has_method("scale_stats"):
			enemy.call("scale_stats", GameManager.hp_multiplier_for_floor(_floor_number))
		if not mods.is_empty() and enemy.has_method("apply_theme_modifiers"):
			enemy.call("apply_theme_modifiers", mods)

func _pick_enemy_scene() -> PackedScene:
	var weights_raw: Variant = _theme.get("enemy_weights", {})
	var weights: Dictionary = weights_raw as Dictionary if weights_raw is Dictionary else {}
	var w_zombie: float = maxf(float(weights.get("zombie", 0.40)), 0.0)
	var w_doll: float = maxf(float(weights.get("doll", 0.35)), 0.0)
	var w_wraith: float = maxf(float(weights.get("wraith", 0.25)), 0.0)
	var total: float = w_zombie + w_doll + w_wraith
	if total <= 0.0:
		w_zombie = 0.40
		w_doll = 0.35
		w_wraith = 0.25
		total = 1.0
	var roll: float = _rng.randf() * total
	if roll < w_zombie:
		return ZOMBIE_SCENE
	if roll < w_zombie + w_doll:
		return PAPER_DOLL_SCENE
	return WRAITH_SCENE

func _random_point_in(rect: Rect2) -> Vector2:
	var inset: Rect2 = rect.grow(-112.0)
	var player: Node2D = _player()
	var fallback: Vector2 = rect.position + rect.size * 0.5
	for i: int in range(SPAWN_TRIES):
		var point: Vector2 = Vector2(
			_rng.randf_range(inset.position.x, inset.position.x + inset.size.x),
			_rng.randf_range(inset.position.y, inset.position.y + inset.size.y)
		)
		fallback = point
		if player == null:
			return point
		if point.distance_to(player.global_position) >= PLAYER_CLEARANCE:
			return point
	return fallback

## 存活敵人數（Phase 7.2 修正）：排除已 `queue_free()` 但尚未真正離開群組的節點，
## 避免最後一隻在同一幀死亡時被誤判為「場上還有敵人」而讓房門鎖死。
func _living_enemy_count() -> int:
	var count: int = 0
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		if node == null or not is_instance_valid(node):
			continue
		if node.is_queued_for_deletion():
			continue
		count += 1
	return count

func _clear_room(room: DungeonRoom) -> void:
	room.active = false
	room.cleared = true
	_active_room = null
	_set_doors_locked(room, false)
	if room.kind == DungeonRoom.Kind.COMBAT:
		_spawn_chest(room, TreasureChest.Size.SMALL)
	EventBus.room_cleared.emit(room.index)

# ---------------------------------------------------------------------------
# 7. 除錯輔助（F1 / F2）
# ---------------------------------------------------------------------------
func debug_kill_all_enemies() -> void:
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		if node.has_method("take_damage"):
			node.call("take_damage", 9999)

## 立刻把目前所在房間標記為已清理（供測試開門與寶箱流程）。
func debug_force_clear() -> void:
	if _active_room != null and _active_room.active:
		debug_kill_all_enemies()

# ---------------------------------------------------------------------------
# 內部工具
# ---------------------------------------------------------------------------
func _clear_level() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	rooms.clear()
	connections.clear()
	_floor_tiles.clear()
	_wall_tiles.clear()
	_floor_rects.clear()
	_wall_rects.clear()
	current_room = null
	_active_room = null
	start_position = Vector2.ZERO

func _player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D

# ---------------------------------------------------------------------------
# Phase 7.2：地磚視覺層（零碰撞，缺圖則保留 _draw 純色）
# ---------------------------------------------------------------------------
var _tile_layer: TileVisualLayer = null

func _build_tile_layer() -> void:
	if _floor_rects.is_empty():
		return
	_tile_layer = TileVisualLayer.new()
	_tile_layer.name = "TileFloor"
	add_child(_tile_layer)

	var tileset_path: String = String(_theme.get("tileset_path", DEFAULT_TILESET_PATH))
	var ready: bool = _tile_layer.setup(tileset_path, 4)
	if not ready and tileset_path != DEFAULT_TILESET_PATH:
		ready = _tile_layer.setup(DEFAULT_TILESET_PATH, 4)
	if not ready:
		_tile_layer.queue_free()
		_tile_layer = null
		return

	_tile_layer.modulate = _theme_color("tile_tint", Color.WHITE)
	_tile_layer.paint_floors(_floor_rects)
	_tile_layer.paint_walls(_wall_rects)
	queue_redraw()
