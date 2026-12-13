class_name TileVisualLayer
extends TileMapLayer
## Phase 7.2：純視覺地磚層（**零碰撞**）。
##
## 契約（AGENTS.md §7）：
##   - `TileSet` 單格 32×32，節點 `scale = Vector2(2.0, 2.0)` → 世界格 64×64（對齊 `DungeonGenerator.TILE`）
##   - `TEXTURE_FILTER_NEAREST`、`z_index = -5`（永遠在角色／道具／效果之下）
##   - **`TileSet` 內不建立任何物理層**，牆壁碰撞完全沿用既有的 `Layer 1`
##   - 貼圖缺失 → `setup()` 回傳 false，呼叫端保留原本的程式繪製（Zero-Crash Fallback）

const TILE_SIZE: int = 32
const WORLD_TILE: int = 64
const LAYER_Z: int = -5

## 圖集座標（dungeon_tileset.png 4 欄）：0-3 地板變體、4 走廊、5 牆頂、6 牆正面。
const FLOOR_VARIANTS: Array[Vector2i] = [
	Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0),
]
const CORRIDOR_TILE: Vector2i = Vector2i(0, 1)
const WALL_TOP_TILE: Vector2i = Vector2i(1, 1)
const WALL_FRONT_TILE: Vector2i = Vector2i(2, 1)

var ready_for_art: bool = false

## 建立 TileSet 並載入圖集；缺圖回傳 false。
func setup(texture_path: String, columns: int) -> bool:
	if not ResourceLoader.exists(texture_path):
		return false
	var texture: Texture2D = load(texture_path) as Texture2D
	if texture == null:
		return false

	var tile_set: TileSet = TileSet.new()
	tile_set.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)

	var source: TileSetAtlasSource = TileSetAtlasSource.new()
	source.texture = texture
	source.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)
	var rows: int = int(texture.get_height()) / TILE_SIZE
	for row: int in range(rows):
		for column: int in range(columns):
			var coords: Vector2i = Vector2i(column, row)
			if not source.has_tile(coords):
				source.create_tile(coords)
	tile_set.add_source(source, 0)

	self.tile_set = tile_set
	scale = Vector2(2.0, 2.0)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = LAYER_Z
	ready_for_art = true
	return true

## 依世界矩形鋪地板；`seed_offset` 讓每層／每間房的變體不同（確定性雜湊）。
func paint_floors(rects: Array[Rect2], seed_offset: int = 0) -> void:
	if not ready_for_art:
		return
	for rect: Rect2 in rects:
		paint_floor_rect(rect, seed_offset)

func paint_floor_rect(rect: Rect2, seed_offset: int = 0) -> void:
	var start_x: int = int(floor(rect.position.x / float(WORLD_TILE)))
	var start_y: int = int(floor(rect.position.y / float(WORLD_TILE)))
	var end_x: int = int(ceil((rect.position.x + rect.size.x) / float(WORLD_TILE)))
	var end_y: int = int(ceil((rect.position.y + rect.size.y) / float(WORLD_TILE)))
	for y: int in range(start_y, end_y):
		for x: int in range(start_x, end_x):
			var hash_value: int = absi((x * 73856093) ^ (y * 19349663) ^ (seed_offset * 83492791))
			var variant: Vector2i = FLOOR_VARIANTS[hash_value % FLOOR_VARIANTS.size()]
			set_cell(Vector2i(x, y), 0, variant)

## 牆壁：外框一圈畫「牆正面」，其餘較高的列畫「牆頂面」，拉出 3/4 立體層次。
func paint_walls(rects: Array[Rect2], seed_offset: int = 0) -> void:
	if not ready_for_art:
		return
	for rect: Rect2 in rects:
		var start_x: int = int(floor(rect.position.x / float(WORLD_TILE)))
		var start_y: int = int(floor(rect.position.y / float(WORLD_TILE)))
		var end_x: int = int(ceil((rect.position.x + rect.size.x) / float(WORLD_TILE)))
		var end_y: int = int(ceil((rect.position.y + rect.size.y) / float(WORLD_TILE)))
		for y: int in range(start_y, end_y):
			for x: int in range(start_x, end_x):
				var is_front: bool = y >= end_y - 1
				var tile: Vector2i = WALL_FRONT_TILE if is_front else WALL_TOP_TILE
				set_cell(Vector2i(x, y), 0, tile)
		seed_offset += 1

## 走廊格：以世界座標逐一鋪設（供走廊矩形使用）。
func paint_corridors(rects: Array[Rect2]) -> void:
	if not ready_for_art:
		return
	for rect: Rect2 in rects:
		var start_x: int = int(floor(rect.position.x / float(WORLD_TILE)))
		var start_y: int = int(floor(rect.position.y / float(WORLD_TILE)))
		var end_x: int = int(ceil((rect.position.x + rect.size.x) / float(WORLD_TILE)))
		var end_y: int = int(ceil((rect.position.y + rect.size.y) / float(WORLD_TILE)))
		for y: int in range(start_y, end_y):
			for x: int in range(start_x, end_x):
				set_cell(Vector2i(x, y), 0, CORRIDOR_TILE)
