class_name ArtLibrary
extends RefCounted
## Phase 7.2 像素美術載入層（Zero-Crash Fallback）。
##
## 規則（AGENTS.md §7）：
##   - 資產位於 `res://assets/sprites/<category>/<name>.png`
##   - 角色／敵人／武器／道具單幀 32×32，Boss 與傳送門 64×64
##   - 節點 `scale = 2.0`（Boss 2.5）＋ `TEXTURE_FILTER_NEAREST`
##   - **圖檔不存在時一律回傳 null**，呼叫端保留原本的程式幾何視覺
##
## Sprite Sheet 格式：單列橫向條帶，幀序固定為「先 idle、後 run」，
## 例如 6 幀 = idle 0–1、run 2–5。

const ROOT: String = "res://assets/sprites/"

const SCALE_CHARACTER: float = 2.0
const SCALE_BOSS: float = 2.5

const FRAME_32: Vector2i = Vector2i(32, 32)
const FRAME_64: Vector2i = Vector2i(64, 64)

const IDLE_FPS: int = 5
const RUN_FPS: int = 10

## 由分類與檔名組出完整路徑（category 例如 "characters"）。
static func path_for(category: String, base_name: String) -> String:
	return "%s%s/%s.png" % [ROOT, category, base_name]

## 由 "characters/taoist_aoxuan" 這種 key 組路徑。
static func path_for_key(key: String) -> String:
	return "%s%s.png" % [ROOT, key]

static func exists(path: String) -> bool:
	return ResourceLoader.exists(path)

## 從橫向 Sprite Sheet 切出 `idle`（前 idle_count 幀）與 `run`（其後 run_count 幀）。
## 任何一步失敗都回傳 null，呼叫端據此保留幾何降級。
static func build_frames(path: String, frame_size: Vector2i, idle_count: int,
		run_count: int) -> SpriteFrames:
	if not exists(path):
		return null
	var texture: Texture2D = load(path) as Texture2D
	if texture == null:
		return null
	var columns: int = int(texture.get_width()) / maxi(frame_size.x, 1)
	if columns <= 0:
		return null

	var frames: SpriteFrames = SpriteFrames.new()
	frames.remove_animation("default")

	var total: int = columns
	var idle_end: int = mini(idle_count, total)
	_add_animation(frames, "idle", texture, 0, idle_end, IDLE_FPS, frame_size, columns)

	var run_start: int = idle_end
	var run_end: int = mini(run_start + run_count, total)
	_add_animation(frames, "run", texture, run_start, run_end - run_start, RUN_FPS, frame_size, columns)

	if not frames.has_animation("idle") and not frames.has_animation("run"):
		return null
	if not frames.has_animation("idle"):
		frames.add_animation("idle")
		frames.add_frame("idle", _frame_atlas(texture, 0, frame_size, columns))
	return frames

static func _add_animation(frames: SpriteFrames, anim: String, texture: Texture2D,
		start_index: int, count: int, fps: int, frame_size: Vector2i, columns: int) -> void:
	if count <= 0:
		return
	frames.add_animation(anim)
	frames.set_animation_speed(anim, float(fps))
	frames.set_animation_loop(anim, true)
	for i: int in range(count):
		frames.add_frame(anim, _frame_atlas(texture, start_index + i, frame_size, columns))

static func _frame_atlas(texture: Texture2D, index: int, frame_size: Vector2i, columns: int) -> AtlasTexture:
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = texture
	var column: int = index % columns
	var row: int = index / columns
	atlas.region = Rect2(
		float(column * frame_size.x), float(row * frame_size.y),
		float(frame_size.x), float(frame_size.y)
	)
	return atlas

## 建立設定好縮放與 NEAREST 的 AnimatedSprite2D；`frames` 為 null 時回傳 null。
static func make_sprite(frames: SpriteFrames, node_scale: float) -> AnimatedSprite2D:
	if frames == null:
		return null
	var sprite: AnimatedSprite2D = AnimatedSprite2D.new()
	sprite.name = "Sprite"
	sprite.sprite_frames = frames
	sprite.scale = Vector2(node_scale, node_scale)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = true
	return sprite

## 一行式：載入＋切片＋建立節點；缺檔回傳 null。
static func load_sprite(key: String, frame_size: Vector2i, idle_count: int,
		run_count: int, node_scale: float) -> AnimatedSprite2D:
	return make_sprite(build_frames(path_for_key(key), frame_size, idle_count, run_count), node_scale)

# --- Phase 7.2 第二批：武器 / 道具精靈 ---
const WEAPON_SHEETS: Dictionary = {
	"鎮煞電子符槍": "weapons/weapon_talisman_gun",
	"高壓雷擊桃木劍": "weapons/weapon_peach_sword",
	"五雷轟頂散彈砲": "weapons/weapon_thunder_shotgun",
	"紅蓮業火噴射器": "weapons/weapon_lotus_flamer",
	"青冥風雷摺扇": "weapons/weapon_wind_fan",
	"八卦算力浮游砲": "weapons/weapon_bagua_pod",
}

static func weapon_key(weapon_name: String) -> String:
	return String(WEAPON_SHEETS.get(weapon_name, ""))

# --- Phase 11.4：法器分層部件（3 原型 × 3 槽位 × 3 外型變體，32×32）---
const ARTIFACT_SLOT_KEYS: Array[String] = ["core", "frame", "grip"]

## 回傳 "artifacts/{archetype}_{slot}_{variant}"；slot 0/1/2 對應 core/frame/grip。
static func artifact_part_key(archetype: String, slot: int, variant_index: int) -> String:
	var safe_archetype: String = "sword"
	match archetype:
		"gun":
			safe_archetype = "gun"
		"bagua":
			safe_archetype = "bagua"
		_:
			safe_archetype = "sword"
	var safe_slot: int = clampi(slot, 0, ARTIFACT_SLOT_KEYS.size() - 1)
	var safe_variant: int = clampi(variant_index, 0, 2)
	return "artifacts/%s_%s_%d" % [safe_archetype, ARTIFACT_SLOT_KEYS[safe_slot], safe_variant]

## 於 `parent` 掛一張（可多幀的）Sprite2D；缺檔回傳 null（Zero-Crash Fallback）。
static func attach_sprite(parent: Node2D, key: String, frame_count: int,
		frame_size: Vector2i, node_scale: float, offset: Vector2) -> Sprite2D:
	if parent == null:
		return null
	var path: String = path_for_key(key)
	if not exists(path):
		return null
	var texture: Texture2D = load(path) as Texture2D
	if texture == null:
		return null
	var sprite: Sprite2D = Sprite2D.new()
	sprite.name = "ArtSprite"
	sprite.texture = texture
	sprite.hframes = maxi(frame_count, 1)
	sprite.frame = 0
	sprite.centered = true
	sprite.scale = Vector2(node_scale, node_scale)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = offset
	parent.add_child(sprite)
	return sprite
